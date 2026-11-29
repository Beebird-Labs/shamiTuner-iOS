/*
 * Copyright (c) 2016 Chris Stoffel
 *
 */

import AudioKit
import AudioKitEX
import Foundation
import Observation
import SoundpipeAudioKit

/// A single pitch reading from the microphone.
struct TunerReading: Equatable {
    var frequency: Double
    var amplitude: Double
    var note: Note
    var distance: Double

    /// Published when no usable signal has been heard for a while.
    static var silence: TunerReading {
        TunerReading(frequency: 0, amplitude: 0,
                     note: Note.from(letter: .C, accidental: .natural, octave: 3),
                     distance: 1000)
    }

    var isSilence: Bool { frequency == 0 && amplitude == 0 }
}

/// Listens to the microphone and publishes the detected pitch.
/// One shared instance drives every screen; views observe `reading`.
@Observable
final class Tuner {
    static let shared = Tuner()

    private(set) var reading: TunerReading = .silence

    @ObservationIgnored private var engine: AudioEngine?
    @ObservationIgnored private var tracker: PitchTap?
    @ObservationIgnored private var silenceTask: Task<Void, Never>?
    @ObservationIgnored private var isRunning = false

    private init() {
        #if !targetEnvironment(simulator)
        let engine = AudioEngine()
        guard let input = engine.input else { return }

        let tappableNodeA = Fader(input)
        let tappableNodeB = Fader(tappableNodeA)
        let tappableNodeC = Fader(tappableNodeB)
        engine.output = Fader(tappableNodeC, gain: 0)

        // PitchTap calls back on the audio thread, so hop to the main actor explicitly.
        tracker = PitchTap(input) { @Sendable [weak self] pitch, amp in
            let pitch = pitch[0], amp = amp[0]
            Task { @MainActor in
                self?.update(pitch, amp)
            }
        }
        self.engine = engine
        #endif
    }

    func start() {
        guard !isRunning, let engine, let tracker else { return }
        do {
            try engine.start()
        } catch {
            print(error)
            return
        }
        tracker.start()
        isRunning = true
        resetSilenceTimer()
    }

    func stop() {
        guard isRunning else { return }
        tracker?.stop()
        engine?.stop()
        silenceTask?.cancel()
        silenceTask = nil
        isRunning = false
    }

    private func resetSilenceTimer() {
        silenceTask?.cancel()
        silenceTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            self?.reading = .silence
        }
    }

    private func update(_ pitch: AUValue, _ amp: AUValue) {
        // Reduces sensitivity to background noise to prevent random / fluctuating data.
        guard isRunning, amp > 0.1 else { return }
        resetSilenceTimer()

        let frequency = Double(pitch)
        let note = Note.closestTo(frequency: frequency)
        reading = TunerReading(frequency: frequency,
                               amplitude: Double(amp),
                               note: note,
                               distance: frequency - note.frequency)
    }
}
