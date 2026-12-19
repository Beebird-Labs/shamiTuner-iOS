/*
 * Copyright (c) 2016 Chris Stoffel
 *
 */

import Accelerate
import AVFoundation
import Foundation
import Observation

// MARK: - Reading

/// A single, already smoothed pitch reading from the microphone.
struct TunerReading: Equatable {
    var frequency: Double
    var amplitude: Double
    /// How periodic the signal is, 0...1 (the MPM peak height).
    var clarity: Double

    /// Published when no usable signal has been heard for a while.
    static let silence = TunerReading(frequency: 0, amplitude: 0, clarity: 0)

    var isSilence: Bool { frequency == 0 }

    /// The nearest equal-tempered note, if the frequency is in range.
    var note: Note? { isSilence ? nil : Note.closestTo(frequency: frequency) }
}

// MARK: - Tuner

/// Listens to the microphone and publishes the detected pitch.
/// One shared instance drives every screen; views observe `reading`.
@Observable
final class Tuner {
    enum Status: Equatable {
        case idle
        case listening
        case permissionDenied
        case unavailable(String)
    }

    static let shared = Tuner()

    private(set) var reading: TunerReading = .silence
    private(set) var status: Status = .idle

    /// How long without a usable pitch before `reading` goes back to silence.
    @ObservationIgnored private let silenceTimeout: Duration = .seconds(1.5)

    @ObservationIgnored private var engine: AVAudioEngine?
    @ObservationIgnored private var silenceTask: Task<Void, Never>?
    @ObservationIgnored private var lastHeard = ContinuousClock.now
    @ObservationIgnored private var wantsToRun = false
    @ObservationIgnored private var interruptionObserver: NSObjectProtocol?
    @ObservationIgnored private var configurationObserver: NSObjectProtocol?

    private init() {
        interruptionObserver = NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification,
                                            object: nil, queue: .main) { [weak self] note in
            let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            let ended = raw.flatMap(AVAudioSession.InterruptionType.init) == .ended
            MainActor.assumeIsolated { if ended { self?.restartIfNeeded() } }
        }
    }

    func start() {
        guard !wantsToRun else { return }
        wantsToRun = true
        Task { await startEngine() }
    }

    func stop() {
        wantsToRun = false
        stopEngine()
        status = .idle
        reading = .silence
    }

    // MARK: Engine

    private func startEngine() async {
        guard wantsToRun, engine == nil else { return }

        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            break
        case .denied:
            status = .permissionDenied
            return
        default:
            let granted = await AVAudioApplication.requestRecordPermission()
            guard granted else {
                status = .permissionDenied
                return
            }
            guard wantsToRun, engine == nil else { return }
        }

        do {
            let session = AVAudioSession.sharedInstance()
            // .measurement turns off the system's gain control and voice processing.
            try session.setCategory(.record, mode: .measurement)
            try session.setActive(true)

            let engine = AVAudioEngine()
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.channelCount > 0, format.sampleRate > 0 else {
                status = .unavailable(String(localized: "No microphone input is available."))
                return
            }

            let pipeline = PitchPipeline(sampleRate: format.sampleRate)
            let tap = Tuner.makeTapBlock(pipeline: pipeline) { [weak self] result in
                Task { @MainActor in self?.handle(result) }
            }
            input.installTap(onBus: 0, bufferSize: 2048, format: format, block: tap)

            configurationObserver = NotificationCenter.default.addObserver(
                forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.restartIfNeeded() }
            }

            engine.prepare()
            try engine.start()
            self.engine = engine
            status = .listening
            startSilenceWatch()
        } catch {
            stopEngine()
            status = .unavailable(error.localizedDescription)
        }
    }

    private func stopEngine() {
        silenceTask?.cancel()
        silenceTask = nil
        if let engine {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
        }
        if let configurationObserver {
            NotificationCenter.default.removeObserver(configurationObserver)
            self.configurationObserver = nil
        }
        engine = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    /// Route changes (headphones, Bluetooth) and interruptions invalidate the engine; rebuild it.
    private func restartIfNeeded() {
        guard wantsToRun else { return }
        stopEngine()
        Task { await startEngine() }
    }

    /// Built outside the main actor: the tap runs on an audio thread.
    private nonisolated static func makeTapBlock(
        pipeline: PitchPipeline,
        onResult: @escaping @Sendable (PitchResult) -> Void
    ) -> AVAudioNodeTapBlock {
        { buffer, _ in
            guard let channel = buffer.floatChannelData?[0] else { return }
            let samples = UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength))
            if let result = pipeline.process(samples) {
                onResult(result)
            }
        }
    }

    // MARK: Readings

    private func handle(_ result: PitchResult) {
        guard engine != nil else { return }
        lastHeard = .now
        reading = TunerReading(frequency: result.frequency,
                               amplitude: result.amplitude,
                               clarity: result.clarity)
    }

    private func startSilenceWatch() {
        silenceTask?.cancel()
        silenceTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(250))
                guard let self, !Task.isCancelled else { return }
                if !reading.isSilence, ContinuousClock.now - lastHeard > silenceTimeout {
                    reading = .silence
                }
            }
        }
    }
}

// MARK: - Signal processing

nonisolated struct PitchResult: Sendable, Equatable {
    var frequency: Double
    var clarity: Double
    var amplitude: Double
}

/// Runs on the audio tap thread: windowing, noise gate, onset suppression, pitch detection and smoothing.
/// Not thread-safe; the tap delivers buffers serially.
nonisolated final class PitchPipeline: @unchecked Sendable {
    let sampleRate: Double
    /// Minimum MPM clarity for a reading to count. Plucked strings in a quiet room are ~0.95.
    var minimumClarity = 0.8

    private let detector: PitchDetector
    private let windowSize: Int
    private var window: [Float]
    private var filled = 0
    private var smoother = PitchSmoother()

    // Noise gate
    private var noiseFloor: Float = 0.001
    private let absoluteGate: Float = 0.0015
    private let gateRatio: Float = 4
    /// The floor only adapts to buffers quieter than this multiple of it (steady background noise).
    private let noiseRiseLimit: Float = 1.5

    // Onset (pluck attack) suppression
    private var previousBufferRMS: Float = 0
    private var suppressRemaining = 0
    private let attackSamples: Int

    init(sampleRate: Double) {
        self.sampleRate = sampleRate
        detector = PitchDetector(sampleRate: sampleRate)
        // ~85 ms: at least five periods of the lowest shamisen note.
        windowSize = max(2048, Int(sampleRate * 0.085))
        window = [Float](repeating: 0, count: windowSize)
        attackSamples = Int(sampleRate * 0.09)
    }

    func process(_ samples: UnsafeBufferPointer<Float>) -> PitchResult? {
        guard let base = samples.baseAddress, !samples.isEmpty else { return nil }
        append(samples)

        var bufferRMS: Float = 0
        vDSP_rmsqv(base, 1, &bufferRMS, vDSP_Length(samples.count))
        defer { previousBufferRMS = bufferRMS }

        // Track the background level: fall quickly, rise slowly, and only toward levels close to the
        // current floor. Letting a ringing string (or its fading tail) pull the floor up ratchets the
        // gate higher with every pluck until it shuts out the instrument entirely.
        if bufferRMS < noiseFloor {
            noiseFloor = max(bufferRMS, 1e-5)
        } else if bufferRMS < noiseFloor * noiseRiseLimit {
            // ~2 s time constant regardless of the tap's buffer size.
            let rate = min(1, Float(samples.count) / Float(sampleRate * 2))
            noiseFloor += (bufferRMS - noiseFloor) * rate
        }
        let gate = max(absoluteGate, noiseFloor * gateRatio)

        guard bufferRMS > gate else {
            smoother.reset()
            return nil
        }

        // A sudden jump in level is a new pluck. Its attack is sharp and noisy, so skip it.
        if bufferRMS > previousBufferRMS * 2.5 {
            suppressRemaining = attackSamples
            smoother.reset()
        }
        if suppressRemaining > 0 {
            suppressRemaining -= samples.count
            return nil
        }
        guard filled >= windowSize else { return nil }

        guard let pitch = detector.detect(window), pitch.clarity >= minimumClarity,
              let smoothed = smoother.add(pitch.frequency) else { return nil }
        return PitchResult(frequency: smoothed, clarity: pitch.clarity, amplitude: Double(bufferRMS))
    }

    private func append(_ samples: UnsafeBufferPointer<Float>) {
        let n = samples.count
        if n >= windowSize {
            window = Array(samples[(n - windowSize)...])
        } else {
            window.removeFirst(n)
            window.append(contentsOf: samples)
        }
        filled = min(windowSize, filled + n)
    }
}

/// McLeod Pitch Method (MPM): normalized square difference function with key-maximum peak picking.
/// Much less prone than FFT peak tracking to locking onto a harmonic of a plucked string.
nonisolated struct PitchDetector: Sendable {
    var sampleRate: Double
    var minFrequency = 60.0
    var maxFrequency = 2000.0
    /// Pick the first key maximum within this fraction of the highest one.
    var peakThreshold: Float = 0.9

    func detect(_ samples: [Float]) -> (frequency: Double, clarity: Double)? {
        let n = samples.count
        let maxLag = min(Int(sampleRate / minFrequency), n / 2)
        let minLag = max(2, Int(sampleRate / maxFrequency))
        guard maxLag > minLag + 2 else { return nil }

        var nsdf = [Float](repeating: 0, count: maxLag + 2)
        samples.withUnsafeBufferPointer { p in
            guard let x = p.baseAddress else { return }
            var energy: Float = 0
            vDSP_svesq(x, 1, &energy, vDSP_Length(n))
            var m = 2 * energy
            for tau in 0...(maxLag + 1) {
                if tau > 0 {
                    m -= x[n - tau] * x[n - tau] + x[tau - 1] * x[tau - 1]
                }
                var r: Float = 0
                vDSP_dotpr(x, 1, x + tau, 1, &r, vDSP_Length(n - tau))
                nsdf[tau] = m > 1e-12 ? 2 * r / m : 0
            }
        }

        // Key maxima: the highest point of each positive lobe after the first zero crossing.
        var keyMaxima: [Int] = []
        var tau = 1
        while tau <= maxLag, nsdf[tau] > 0 { tau += 1 }
        var lobeMax = -1
        while tau <= maxLag {
            if nsdf[tau] > 0 {
                if lobeMax < 0 || nsdf[tau] > nsdf[lobeMax] { lobeMax = tau }
            } else if lobeMax >= 0 {
                keyMaxima.append(lobeMax)
                lobeMax = -1
            }
            tau += 1
        }
        if lobeMax >= 0 { keyMaxima.append(lobeMax) }
        keyMaxima.removeAll { $0 < minLag }

        guard let highest = keyMaxima.map({ nsdf[$0] }).max(), highest > 0,
              let peak = keyMaxima.first(where: { nsdf[$0] >= highest * peakThreshold }) else { return nil }

        // Parabolic interpolation around the peak for sub-sample precision.
        let a = nsdf[peak - 1], b = nsdf[peak], c = nsdf[peak + 1]
        let denominator = a - 2 * b + c
        let shift = denominator == 0 ? 0 : 0.5 * (a - c) / denominator
        let period = Double(peak) + Double(shift)
        let clarity = Double(b - 0.25 * (a - c) * shift)
        guard period > 0 else { return nil }
        return (sampleRate / period, min(clarity, 1))
    }
}

/// Median-of-5 then exponential smoothing, done in cents so it behaves the same in every octave.
nonisolated struct PitchSmoother: Sendable {
    var historySize = 5
    /// Weight of each new median value.
    var alpha = 0.35
    /// Larger jumps mean a new note: snap to it instead of gliding.
    var snapCents = 50.0

    private var history: [Double] = []
    private var smoothed: Double?

    /// Adds a raw frequency and returns the smoothed one, or nil until enough readings agree.
    mutating func add(_ frequency: Double) -> Double? {
        guard frequency.isFinite, frequency > 0 else { return nil }
        history.append(1200 * log2(frequency / 440))
        if history.count > historySize { history.removeFirst() }
        guard history.count >= 3 else { return nil }

        let sorted = history.sorted()
        let median = sorted[sorted.count / 2]
        if let current = smoothed, abs(median - current) < snapCents {
            smoothed = current + alpha * (median - current)
        } else {
            smoothed = median
        }
        return 440 * pow(2, smoothed! / 1200)
    }

    mutating func reset() {
        history.removeAll()
        smoothed = nil
    }
}

// MARK: - Display logic shared by the tuner screens

/// What the meter should show for one reading against one target note.
struct TuningMeter: Equatable {
    /// Within this many cents counts as in tune.
    static let inTuneCents = 5.0
    /// Cents at either end of the meter.
    static let fullScaleCents = 60.0

    /// Cents sharp (positive) or flat (negative) of the target, nil when silent.
    var cents: Double?
    /// The note actually being heard, shown when far from the target.
    var heardNote: Note?

    static let silent = TuningMeter(cents: nil, heardNote: nil)

    /// Measured against the exact target note: a reading an octave off is far off, not in tune.
    init(reading: TunerReading, target: Note) {
        guard !reading.isSilence else {
            self = .silent
            return
        }
        cents = shamiTuner.cents(reading.frequency, relativeTo: target.frequency)
        heardNote = reading.note
    }

    init(cents: Double?, heardNote: Note?) {
        self.cents = cents
        self.heardNote = heardNote
    }

    var isSilent: Bool { cents == nil }
    var isInTune: Bool { cents.map { abs($0) < TuningMeter.inTuneCents } ?? false }
    /// Beyond the meter's range: show the heard note and which way to go.
    var isFarOff: Bool { cents.map { abs($0) > TuningMeter.fullScaleCents } ?? false }

    /// Needle position, -1 (flat) ... 1 (sharp). Rests at the flat end when silent.
    var percent: Double {
        guard let cents else { return -1 }
        return min(max(cents / TuningMeter.fullScaleCents, -1), 1)
    }
}

/// Picks the string being played in automatic mode, with hysteresis so the selection doesn't flicker.
struct AutoStringSelector: Equatable {
    /// Consecutive readings that must agree before switching.
    var requiredAgreement = 3

    private var candidate: Int?
    private var count = 0

    /// Returns the string to switch to, or nil to keep the current one.
    mutating func update(frequency: Double, targets: [Double], current: Int) -> Int? {
        guard frequency > 0, !targets.isEmpty else { return nil }
        // Compare in cents (log scale), not Hz.
        let distances = targets.map { abs(shamiTuner.cents(frequency, relativeTo: $0)) }
        guard let nearest = distances.indices.min(by: { distances[$0] < distances[$1] }) else { return nil }

        if nearest == current {
            reset()
            return nil
        }
        if nearest == candidate {
            count += 1
        } else {
            candidate = nearest
            count = 1
        }
        guard count >= requiredAgreement else { return nil }
        reset()
        return nearest
    }

    mutating func reset() {
        candidate = nil
        count = 0
    }
}
