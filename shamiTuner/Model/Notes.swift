//
//  Notes.swift
//  ShamiTuner
//
//  Created by Chris Stoffel on 3/3/24.
//  Copyright © 2024 Chris Stoffel. All rights reserved.
//

import Foundation

enum Letter: CaseIterable {
    case C, D, E, F, G, A, B

    /// Semitones above C in the same octave.
    var semitone: Int {
        switch self {
        case .C: 0
        case .D: 2
        case .E: 4
        case .F: 5
        case .G: 7
        case .A: 9
        case .B: 11
        }
    }

    var symbol: String { "\(self)" }

    init?(string: String) {
        guard let first = string.uppercased().first,
              let letter = Letter.allCases.first(where: { $0.symbol == String(first) }) else { return nil }
        self = letter
    }

    /// Lenient parse used for bundled data; unknown input falls back to C.
    static func fromString(_ string: String) -> Letter {
        guard let letter = Letter(string: string) else {
            assertionFailure("Unknown note letter \(string)")
            return .C
        }
        return letter
    }
}

enum Accidental {
    case sharp
    case flat
    case natural

    var offset: Int {
        switch self {
        case .sharp: 1
        case .flat: -1
        case .natural: 0
        }
    }

    static func fromString(_ string: String) -> Accidental {
        switch string {
        case "♯", "#": .sharp
        case "♭", "b": .flat
        default: .natural
        }
    }
}

/// An equal-tempered note, identified by its MIDI number (C4 = 60, A4 = 69).
/// Notes are always spelled with sharps.
struct Note: Hashable, Comparable, CustomStringConvertible {
    /// C0 ... B8: the range the tuner works in.
    static let validRange = 12...119

    let midi: Int

    init(midi: Int) {
        self.midi = min(max(midi, Note.validRange.lowerBound), Note.validRange.upperBound)
    }

    /// The A4 reference pitch the app is calibrated to.
    static var referenceA4: Double {
        UserPreferencesManager.manager.tuningBaseFrequency
    }

    // MARK: Spelling

    private static let sharpSpelling: [(Letter, Accidental)] = [
        (.C, .natural), (.C, .sharp), (.D, .natural), (.D, .sharp), (.E, .natural), (.F, .natural),
        (.F, .sharp), (.G, .natural), (.G, .sharp), (.A, .natural), (.A, .sharp), (.B, .natural),
    ]

    var octave: Int { midi / 12 - 1 }
    var letter: Letter { Note.sharpSpelling[midi % 12].0 }
    var accidental: Accidental { Note.sharpSpelling[midi % 12].1 }

    /// Display name, e.g. "C♯".
    var description: String {
        letter.symbol + (accidental == .sharp ? "♯" : "")
    }

    /// Display name with octave, e.g. "C♯3".
    var nameWithOctave: String { "\(description)\(octave)" }

    /// ASCII name with octave, e.g. "C#3". Round-trips through `fromString`.
    var persistableDescription: String {
        letter.symbol + (accidental == .sharp ? "#" : "") + "\(octave)"
    }

    // MARK: Construction

    /// Flats are converted to their enharmonic sharp (B♭3 → A♯3).
    static func from(letter: Letter, accidental: Accidental, octave: Int) -> Note {
        Note(midi: (octave + 1) * 12 + letter.semitone + accidental.offset)
    }

    /// Parses "C3", "C#3", "C♯3", "Bb2" or "B♭2". The octave defaults to 3 when omitted.
    static func fromString(_ string: String) -> Note? {
        var rest = Substring(string.trimmingCharacters(in: .whitespaces))
        guard let first = rest.first, let letter = Letter(string: String(first)) else { return nil }
        rest = rest.dropFirst()
        var accidental = Accidental.natural
        if let next = rest.first, "#♯b♭".contains(next) {
            accidental = Accidental.fromString(String(next))
            rest = rest.dropFirst()
        }
        let octave: Int
        if rest.isEmpty {
            octave = 3
        } else if let parsed = Int(rest) {
            octave = parsed
        } else {
            return nil
        }
        return from(letter: letter, accidental: accidental, octave: octave)
    }

    // MARK: Pitch

    var frequency: Double { frequency(a4: Note.referenceA4) }

    func frequency(a4: Double) -> Double {
        a4 * pow(2.0, Double(midi - 69) / 12.0)
    }

    /// Nearest note to `frequency`, or nil if the input is not a usable pitch.
    static func closestTo(frequency: Double, a4: Double = Note.referenceA4) -> Note? {
        guard frequency.isFinite, frequency > 0, a4.isFinite, a4 > 0 else { return nil }
        let midi = (69 + 12 * log2(frequency / a4)).rounded()
        guard midi.isFinite, Note.validRange.contains(Int(midi)) else { return nil }
        return Note(midi: Int(midi))
    }

    func shifted(by semitones: Int) -> Note {
        Note(midi: midi + semitones)
    }

    func semitones(to other: Note) -> Int {
        other.midi - midi
    }

    static func < (lhs: Note, rhs: Note) -> Bool { lhs.midi < rhs.midi }
}

/// Cents between two frequencies: positive when `frequency` is sharp of `reference`.
func cents(_ frequency: Double, relativeTo reference: Double) -> Double {
    1200.0 * log2(frequency / reference)
}
