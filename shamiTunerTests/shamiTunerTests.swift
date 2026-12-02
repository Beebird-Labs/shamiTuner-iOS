//
//  shamiTunerTests.swift
//  shamiTunerTests
//
//  Created by Chris Stoffel on 3/9/24.
//

import XCTest
@testable import shamiTuner

@MainActor
final class NoteTests: XCTestCase {
    func testFrequencies() {
        XCTAssertEqual(Note(midi: 69).frequency(a4: 440), 440, accuracy: 1e-9)
        XCTAssertEqual(Note.from(letter: .C, accidental: .natural, octave: 3).frequency(a4: 440), 130.8128, accuracy: 1e-3)
        XCTAssertEqual(Note(midi: 69).frequency(a4: 442), 442, accuracy: 1e-9)
    }

    func testSpellingAndFlats() {
        let bFlat = Note.from(letter: .B, accidental: .flat, octave: 2)
        XCTAssertEqual(bFlat, Note.from(letter: .A, accidental: .sharp, octave: 2))
        XCTAssertEqual(bFlat.description, "A♯")
        XCTAssertEqual(bFlat.octave, 2)
        // C♭4 is B3.
        XCTAssertEqual(Note.from(letter: .C, accidental: .flat, octave: 4).nameWithOctave, "B3")
    }

    func testParsing() {
        XCTAssertEqual(Note.fromString("C3")?.midi, 48)
        XCTAssertEqual(Note.fromString("C#3")?.midi, 49)
        XCTAssertEqual(Note.fromString("C♯3")?.midi, 49)
        XCTAssertEqual(Note.fromString("Bb2")?.midi, 46)
        XCTAssertEqual(Note.fromString("D")?.midi, 50) // octave defaults to 3
        XCTAssertNil(Note.fromString(""))
        XCTAssertNil(Note.fromString("H3"))
        XCTAssertNil(Note.fromString("C3x"))
        let note = Note(midi: 61)
        XCTAssertEqual(Note.fromString(note.persistableDescription), note)
    }

    func testClosestTo() {
        XCTAssertEqual(Note.closestTo(frequency: 440, a4: 440)?.midi, 69)
        // 49 cents sharp of A4 is still A4; 51 cents sharp is A♯4.
        XCTAssertEqual(Note.closestTo(frequency: 440 * pow(2, 49.0 / 1200), a4: 440)?.midi, 69)
        XCTAssertEqual(Note.closestTo(frequency: 440 * pow(2, 51.0 / 1200), a4: 440)?.midi, 70)
        XCTAssertEqual(Note.closestTo(frequency: 442, a4: 442)?.midi, 69)
    }

    func testClosestToRejectsUnusableInput() {
        // These used to loop forever or crash.
        XCTAssertNil(Note.closestTo(frequency: .nan, a4: 440))
        XCTAssertNil(Note.closestTo(frequency: .infinity, a4: 440))
        XCTAssertNil(Note.closestTo(frequency: 0, a4: 440))
        XCTAssertNil(Note.closestTo(frequency: -10, a4: 440))
        XCTAssertNil(Note.closestTo(frequency: 20_000, a4: 440))
        XCTAssertNil(Note.closestTo(frequency: 5, a4: 440))
    }

    func testShiftingIsClamped() {
        XCTAssertEqual(Note(midi: 119).shifted(by: 5).midi, 119)
        XCTAssertEqual(Note(midi: 12).shifted(by: -5).midi, 12)
        XCTAssertEqual(Note(midi: 48).semitones(to: Note(midi: 55)), 7)
    }
}

@MainActor
final class TuningTests: XCTestCase {
    private let c3 = Note.from(letter: .C, accidental: .natural, octave: 3)

    func testTuningIntervals() {
        XCTAssertEqual(Tuning.notes(for: .hounChoshi, base: c3).map(\.nameWithOctave), ["C3", "F3", "C4"])
        XCTAssertEqual(Tuning.notes(for: .niAgari, base: c3).map(\.nameWithOctave), ["C3", "G3", "C4"])
        XCTAssertEqual(Tuning.notes(for: .sanSagari, base: c3).map(\.nameWithOctave), ["C3", "F3", "A♯3"])
    }

    func testShamisenKeys() {
        XCTAssertEqual(ShamisenKey.note(forIndex: 0).nameWithOctave, "A2")
        XCTAssertEqual(ShamisenKey.note(forIndex: ShamisenKey.defaultIndex), c3)
        XCTAssertEqual(ShamisenKey.note(forIndex: 11).nameWithOctave, "G♯3")
        XCTAssertEqual(ShamisenKey.index(for: c3), 3)
        XCTAssertEqual(ShamisenKey.index(for: Note.fromString("C4")!), 3)
    }

    func testFingerPositionsTransposeWithKey() {
        let position = FingerPosition(position: "2", noteString: "D", octave: 3, accidental: nil)
        XCTAssertEqual(position.note(base: c3).nameWithOctave, "D3")
        XCTAssertEqual(position.note(base: ShamisenKey.note(forIndex: 5)).nameWithOctave, "E3") // 六本 = D3
    }

    func testDefaultKeyIsMarked() {
        XCTAssertEqual(ShamisenKey.pickerName(forIndex: ShamisenKey.defaultIndex), "四本 (4 hon) · C (default)")
        XCTAssertEqual(ShamisenKey.pickerName(forIndex: 0), "一本 (1 hon) · A")
        XCTAssertEqual(TuningName.niAgari.displayName, "二上り (ni agari)")
        XCTAssertEqual(ShamisenString.displayName(0), "一の糸 (ichi no ito)")
    }

    func testCustomTuningPlacesStringsInOrder() {
        var tuning = CustomTuning() // C G C
        XCTAssertEqual(tuning.notes.map(\.nameWithOctave), ["C3", "G3", "C4"])
        XCTAssertEqual(tuning.matchingPreset, .niAgari)

        tuning.pitchClasses = [2, 7, 0] // D G C
        XCTAssertEqual(tuning.notes.map(\.nameWithOctave), ["D3", "G3", "C4"])
        XCTAssertEqual(tuning.matchingPreset, .sanSagari)

        tuning.pitchClasses = [9, 2, 9] // A D A: ichi at the bottom of the 本 range
        XCTAssertEqual(tuning.notes.map(\.nameWithOctave), ["A2", "D3", "A3"])
        XCTAssertEqual(tuning.matchingPreset, .hounChoshi)

        tuning.pitchClasses = [0, 0, 0] // unisons go up an octave
        XCTAssertEqual(tuning.notes.map(\.nameWithOctave), ["C3", "C4", "C5"])
        XCTAssertNil(tuning.matchingPreset)
    }

    func testCustomTuningName() {
        var tuning = CustomTuning()
        XCTAssertEqual(tuning.displayName, "Custom")
        tuning.name = "  Gozen  "
        XCTAssertEqual(tuning.displayName, "Gozen")
        tuning.showNotesAfterName = true
        XCTAssertEqual(tuning.displayName, "Gozen (C G C)")
    }

    func testCustomTuningRoundTrips() throws {
        let tuning = CustomTuning(name: "Test", showNotesAfterName: true, pitchClasses: [1, 6, 1])
        let decoded = try JSONDecoder().decode(CustomTuning.self, from: JSONEncoder().encode(tuning))
        XCTAssertEqual(decoded, tuning)
    }

    func testCustomTuningDecodesWithoutIDAndRepairsBadNotes() throws {
        let json = Data(#"[{"name":"Old","pitchClasses":[2,7,2]},{"pitchClasses":[1]}]"#.utf8)
        let decoded = try JSONDecoder().decode([CustomTuning].self, from: json)
        XCTAssertEqual(decoded.map(\.name), ["Old", ""])
        XCTAssertEqual(decoded[0].notesDescription, "D G D")
        XCTAssertEqual(decoded[1].pitchClasses, [0, 7, 0])
        XCTAssertNotEqual(decoded[0].id, decoded[1].id)
    }
}

@MainActor
final class MeterTests: XCTestCase {
    private let a4 = Note(midi: 69)

    private func reading(cents: Double, relativeTo note: Note) -> TunerReading {
        TunerReading(frequency: note.frequency * pow(2, cents / 1200), amplitude: 0.1, clarity: 0.95)
    }

    func testMeterValues() {
        let sharp = TuningMeter(reading: reading(cents: 30, relativeTo: a4), target: a4)
        XCTAssertEqual(sharp.cents!, 30, accuracy: 1e-6)
        XCTAssertEqual(sharp.percent, 0.5, accuracy: 1e-6)
        XCTAssertFalse(sharp.isInTune)

        XCTAssertTrue(TuningMeter(reading: reading(cents: -4, relativeTo: a4), target: a4).isInTune)

        let silent = TuningMeter(reading: .silence, target: a4)
        XCTAssertTrue(silent.isSilent)
        XCTAssertEqual(silent.percent, -1)
    }

    func testFarOffShowsHeardNote() {
        let meter = TuningMeter(reading: reading(cents: -200, relativeTo: a4), target: a4)
        XCTAssertTrue(meter.isFarOff)
        XCTAssertEqual(meter.percent, -1)
        XCTAssertEqual(meter.heardNote?.nameWithOctave, "G4")
    }

    func testOctavesDoNotMatch() {
        // C5 heard against a C4 target (and vice versa) must not read as in tune.
        for offset in [1200.0, -1200.0, 1203.0] {
            let meter = TuningMeter(reading: reading(cents: offset, relativeTo: a4), target: a4)
            XCTAssertEqual(meter.cents!, offset, accuracy: 1e-6)
            XCTAssertFalse(meter.isInTune)
            XCTAssertTrue(meter.isFarOff)
        }
    }

    func testAutoSelectorNeedsAgreement() {
        let targets = [130.81, 174.61, 261.63] // C3, F3, C4
        var selector = AutoStringSelector()
        XCTAssertNil(selector.update(frequency: 175, targets: targets, current: 0))
        XCTAssertNil(selector.update(frequency: 175, targets: targets, current: 0))
        XCTAssertEqual(selector.update(frequency: 175, targets: targets, current: 0), 1)

        // A single stray reading doesn't switch.
        XCTAssertNil(selector.update(frequency: 262, targets: targets, current: 1))
        XCTAssertNil(selector.update(frequency: 175, targets: targets, current: 1))
        XCTAssertNil(selector.update(frequency: 262, targets: targets, current: 1))
        XCTAssertNil(selector.update(frequency: 262, targets: targets, current: 1))
    }

    func testAutoSelectorUsesCents() {
        // Just above the log-scale midpoint is nearer C4 in cents, although it is nearer F3 in Hz.
        let targets = [174.61, 261.63]
        let midpoint = sqrt(174.61 * 261.63) // ≈ 213.7 Hz, equal cents from both
        var selector = AutoStringSelector(requiredAgreement: 1)
        XCTAssertEqual(selector.update(frequency: midpoint + 2, targets: targets, current: 0), 1)
        XCTAssertNil(selector.update(frequency: midpoint - 2, targets: targets, current: 0))
    }
}

final class PitchDetectionTests: XCTestCase {
    private let sampleRate = 48_000.0

    /// A decaying plucked-string-like tone with the given harmonic amplitudes.
    private func pluck(_ frequency: Double, harmonics: [Double], count: Int = 4096,
                       noise: Float = 0) -> [Float] {
        var generator = SystemRandomNumberGenerator()
        return (0..<count).map { i in
            let t = Double(i) / sampleRate
            var value = 0.0
            for (k, amplitude) in harmonics.enumerated() {
                value += amplitude * sin(2 * .pi * frequency * Double(k + 1) * t)
            }
            let decayed = Float(value * exp(-3 * t) * 0.2)
            return decayed + (noise > 0 ? Float.random(in: -noise...noise, using: &generator) : 0)
        }
    }

    private func cents(_ a: Double, _ b: Double) -> Double { 1200 * log2(a / b) }

    func testPureTones() throws {
        let detector = PitchDetector(sampleRate: sampleRate)
        for frequency in [110.0, 130.81, 196.0, 261.63, 440.0, 880.0, 1318.5] {
            let result = try XCTUnwrap(detector.detect(pluck(frequency, harmonics: [1])), "\(frequency)")
            XCTAssertEqual(cents(result.frequency, frequency), 0, accuracy: 1, "\(frequency) Hz")
            XCTAssertGreaterThan(result.clarity, 0.9)
        }
    }

    func testStrongSecondHarmonicStillFindsFundamental() throws {
        // Like ichi no ito with sawari: the 2nd harmonic is louder than the fundamental.
        let detector = PitchDetector(sampleRate: sampleRate)
        let result = try XCTUnwrap(detector.detect(pluck(130.81, harmonics: [0.4, 1.0, 0.6, 0.3, 0.2])))
        XCTAssertEqual(cents(result.frequency, 130.81), 0, accuracy: 2)
    }

    func testNoisyTone() throws {
        let detector = PitchDetector(sampleRate: sampleRate)
        let result = try XCTUnwrap(detector.detect(pluck(174.61, harmonics: [1, 0.5, 0.3], noise: 0.02)))
        XCTAssertEqual(cents(result.frequency, 174.61), 0, accuracy: 3)
    }

    func testNoiseIsNotAPitch() {
        let detector = PitchDetector(sampleRate: sampleRate)
        let noise = (0..<4096).map { _ in Float.random(in: -0.1...0.1) }
        let clarity = detector.detect(noise)?.clarity ?? 0
        XCTAssertLessThan(clarity, 0.8)
    }

    func testSilenceIsNotAPitch() {
        XCTAssertNil(PitchDetector(sampleRate: sampleRate).detect([Float](repeating: 0, count: 4096)))
    }

    func testSmootherRejectsOutliersAndSnapsToNewNotes() throws {
        var smoother = PitchSmoother()
        XCTAssertNil(smoother.add(440))
        XCTAssertNil(smoother.add(440))
        XCTAssertEqual(try XCTUnwrap(smoother.add(440)), 440, accuracy: 1e-6)
        // One wild reading (an octave jump) is removed by the median.
        XCTAssertEqual(try XCTUnwrap(smoother.add(880)), 440, accuracy: 1e-6)
        XCTAssertNil(smoother.add(.nan))
        // A sustained new note takes over within a few readings.
        for _ in 0..<4 { _ = smoother.add(330) }
        XCTAssertEqual(try XCTUnwrap(smoother.add(330)), 330, accuracy: 0.5)
    }

    func testPipelineEndToEnd() {
        let pipeline = PitchPipeline(sampleRate: sampleRate)
        let signal = pluck(196, harmonics: [1, 0.6, 0.3], count: 48_000)
        var results: [PitchResult] = []
        signal.withUnsafeBufferPointer { all in
            var start = 0
            while start + 1024 <= all.count {
                let chunk = UnsafeBufferPointer(rebasing: all[start..<(start + 1024)])
                if let result = pipeline.process(chunk) { results.append(result) }
                start += 1024
            }
        }
        XCTAssertFalse(results.isEmpty)
        for result in results {
            XCTAssertEqual(cents(result.frequency, 196), 0, accuracy: 2)
        }
    }

    func testRepeatedPlucksKeepGivingReadings() {
        // Re-plucking before the string dies away used to ratchet the noise gate upward
        // until it rejected the instrument and the needle froze.
        let pipeline = PitchPipeline(sampleRate: sampleRate)
        let plucks = 8, samplesPerPluck = 48_000, chunk = 4800
        var noise = SystemRandomNumberGenerator()
        var readingsPerPluck: [Int] = []
        for _ in 0..<plucks {
            let signal = pluck(196, harmonics: [1, 0.6, 0.3], count: samplesPerPluck)
                .map { $0 * 0.3 + Float.random(in: -0.0008...0.0008, using: &noise) }
            var count = 0
            signal.withUnsafeBufferPointer { all in
                var start = 0
                while start + chunk <= all.count {
                    if pipeline.process(UnsafeBufferPointer(rebasing: all[start..<(start + chunk)])) != nil {
                        count += 1
                    }
                    start += chunk
                }
            }
            readingsPerPluck.append(count)
        }
        let first = readingsPerPluck[0]
        XCTAssertGreaterThan(first, 0)
        for (index, count) in readingsPerPluck.enumerated() {
            XCTAssertGreaterThanOrEqual(count, first - 1, "pluck \(index + 1): \(readingsPerPluck)")
        }
    }

    func testPipelineIgnoresQuietInput() {
        let pipeline = PitchPipeline(sampleRate: sampleRate)
        let quiet = pluck(196, harmonics: [1], count: 1024).map { $0 * 0.001 }
        let results = (0..<20).compactMap { _ in quiet.withUnsafeBufferPointer { pipeline.process($0) } }
        XCTAssertTrue(results.isEmpty)
    }
}
