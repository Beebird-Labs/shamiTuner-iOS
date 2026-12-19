//
//  Tuning.swift
//  ShamiTuner
//
//  Created by Stoffel, Chris on 2/25/19.
//  Copyright © 2019 Chris Stoffel. All rights reserved.
//

import Foundation

enum TuningName: Int, CaseIterable {
    case niAgari
    case hounChoshi
    case sanSagari

    /// Semitones above ichi no ito for ichi, ni and san no ito.
    var intervals: [Int] {
        switch self {
        case .niAgari: [0, 7, 12]    // 1 – 5 – 8
        case .hounChoshi: [0, 5, 12]  // 1 – 4 – 8
        case .sanSagari: [0, 5, 10]  // 1 – 4 – ♭7
        }
    }

    var japaneseName: String {
        switch self {
        case .niAgari: "二上り"
        case .hounChoshi: "本調子"
        case .sanSagari: "三下り"
        }
    }

    var romanizedName: String {
        switch self {
        case .niAgari: "ni agari"
        case .hounChoshi: "hon choushi"
        case .sanSagari: "san sagari"
        }
    }

    /// For example "二上り (ni agari)".
    var displayName: String { AppLocale.showRomaji ? "\(japaneseName) (\(romanizedName))" : japaneseName }

    /// The preset whose intervals match, if any.
    init?(intervals: [Int]) {
        guard let match = TuningName.allCases.first(where: { $0.intervals == intervals }) else { return nil }
        self = match
    }
}

/// A user-defined tuning: one pitch class per string, placed in the usual shamisen range.
struct CustomTuning: Codable, Equatable, Identifiable {
    var id = UUID()
    var name: String = ""
    var showNotesAfterName: Bool = false
    /// Pitch classes (0 = C ... 11 = B) for ichi, ni and san no ito.
    var pitchClasses: [Int] = [0, 7, 0] // C – G – C

    init(id: UUID = UUID(), name: String = "", showNotesAfterName: Bool = false, pitchClasses: [Int] = [0, 7, 0]) {
        self.id = id
        self.name = name
        self.showNotesAfterName = showNotesAfterName
        self.pitchClasses = pitchClasses
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        showNotesAfterName = try container.decodeIfPresent(Bool.self, forKey: .showNotesAfterName) ?? false
        let classes = try container.decodeIfPresent([Int].self, forKey: .pitchClasses) ?? []
        pitchClasses = classes.count == 3 ? classes : [0, 7, 0]
    }

    static let pitchClassNames = (0..<12).map { Note(midi: 60 + $0).description }

    /// Ichi no ito sits in the 本 range (A2 ... G♯3); each higher string is the first
    /// matching note above the one before it.
    var notes: [Note] {
        var previous = ShamisenKey.lowest.shifted(by: ((pitchClass(0) - 9) % 12 + 12) % 12)
        var result = [previous]
        for index in 1..<3 {
            let step = ((pitchClass(index) - previous.midi) % 12 + 12) % 12
            previous = previous.shifted(by: step == 0 ? 12 : step)
            result.append(previous)
        }
        return result
    }

    /// The standard tuning these notes form, regardless of key.
    var matchingPreset: TuningName? {
        let notes = notes
        return TuningName(intervals: notes.map { notes[0].semitones(to: $0) })
    }

    var notesDescription: String {
        (0..<3).map { CustomTuning.pitchClassNames[pitchClass($0)] }.joined(separator: " ")
    }

    var displayName: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = trimmed.isEmpty ? String(localized: "Custom") : trimmed
        return showNotesAfterName ? "\(base) (\(notesDescription))" : base
    }

    private func pitchClass(_ index: Int) -> Int {
        guard pitchClasses.indices.contains(index) else { return 0 }
        return ((pitchClasses[index] % 12) + 12) % 12
    }
}

/// Names of ichi, ni and san no ito.
enum ShamisenString {
    static let japaneseNames = ["一の糸", "二の糸", "三の糸"]
    static let romanizedNames = ["ichi no ito", "ni no ito", "san no ito"]

    /// For example "一の糸 (ichi no ito)".
    static func displayName(_ index: Int) -> String {
        let i = min(max(index, 0), 2)
        return AppLocale.showRomaji ? "\(japaneseNames[i]) (\(romanizedNames[i]))" : japaneseNames[i]
    }
}

enum Tuning {
    /// Target notes for ichi, ni and san no ito.
    static func notes(for tuning: TuningName, base: Note = ShamisenKey.selectedBaseNote) -> [Note] {
        tuning.intervals.map { base.shifted(by: $0) }
    }

    static func note(forString index: Int, tuning: TuningName,
                     base: Note = ShamisenKey.selectedBaseNote) -> Note {
        let intervals = tuning.intervals
        return base.shifted(by: intervals[min(max(index, 0), intervals.count - 1)])
    }

    /// Target notes for the tuning chosen in Settings: a preset in the selected key, or the custom tuning.
    static var current: [Note] {
        let prefs = UserPreferencesManager.manager
        return prefs.selectedCustomTuning?.notes ?? notes(for: prefs.selectedTuning)
    }

    /// Pitch of ichi no ito for the current tuning.
    static var currentBaseNote: Note { current[0] }
}

/// Shamisen keys (本): 一本 = A2 up to 十二本 = G♯3. The key sets the pitch of ichi no ito.
enum ShamisenKey {
    static let count = 12
    static let lowest = Note(midi: 45) // A2
    static let defaultIndex = 3        // 四本 = C3

    static func note(forIndex index: Int) -> Note {
        lowest.shifted(by: min(max(index, 0), count - 1))
    }

    static func index(for note: Note) -> Int {
        ((note.midi - lowest.midi) % 12 + 12) % 12
    }

    private static let kanjiNumbers = ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十", "十一", "十二"]

    /// For example "四本 (4 hon) · C".
    static func name(forIndex index: Int) -> String {
        let i = min(max(index, 0), count - 1)
        let hon = AppLocale.showRomaji ? "本 (\(i + 1) hon)" : "本"
        return "\(kanjiNumbers[i])\(hon) · \(note(forIndex: i).description)"
    }

    /// Picker label, with the default key marked.
    static func pickerName(forIndex index: Int) -> String {
        let name = name(forIndex: index)
        return index == defaultIndex ? String(localized: "\(name) (default)") : name
    }

    static var selectedBaseNote: Note {
        note(forIndex: UserPreferencesManager.manager.selectedBaseNoteIndex)
    }
}
