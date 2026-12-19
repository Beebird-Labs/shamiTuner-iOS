//
//  UserPreferencesManager.swift
//  ShamiTuner
//
//  Created by Stoffel, Chris on 2/25/19.
//  Copyright © 2019 Chris Stoffel. All rights reserved.
//

import Foundation
import Observation

@Observable
final class UserPreferencesManager {
    static let manager = UserPreferencesManager()

    /// Allowed A4 calibration range, in Hz.
    static let referenceRange: ClosedRange<Double> = 430...450

    @ObservationIgnored private let defaults = UserDefaults.standard

    private init() {
        selectedTuningIndex = defaults.integer(forKey: "selectedTuning")
        let storedFrequency = defaults.double(forKey: "tuningBaseFrequency")
        tuningBaseFrequency = UserPreferencesManager.referenceRange.contains(storedFrequency) ? storedFrequency : 440.0
        if let index = defaults.object(forKey: "selectedBaseNoteIndex") as? Int,
           (0..<ShamisenKey.count).contains(index) {
            selectedBaseNoteIndex = index
        } else if let legacy = defaults.string(forKey: "selectedBaseNote"),
                  let note = Note.fromString(legacy) {
            // Older versions stored the base note as a string such as "C3".
            selectedBaseNoteIndex = ShamisenKey.index(for: note)
        }
        automaticModeOn = defaults.bool(forKey: "automaticModeOn")
        showFrequency = defaults.bool(forKey: "showFrequency")
        if let data = defaults.data(forKey: "customTunings"),
           let stored = try? JSONDecoder().decode([CustomTuning].self, from: data) {
            customTunings = stored
        }
        if let id = defaults.string(forKey: "selectedCustomTuningID") {
            selectedCustomTuningID = UUID(uuidString: id)
        }
    }

    /// Value of `selectedTuningIndex` while a custom tuning is in use, after the presets.
    static let customTuningIndex = TuningName.allCases.count

    /// Saved custom tunings, in the order shown.
    var customTunings: [CustomTuning] = [] {
        didSet {
            if let data = try? JSONEncoder().encode(customTunings) {
                defaults.set(data, forKey: "customTunings")
            }
            // Removing the tuning in use falls back to honchōshi.
            if selectedTuningIndex == UserPreferencesManager.customTuningIndex && selectedCustomTuning == nil {
                selectedTuningIndex = TuningName.hounChoshi.rawValue
            }
        }
    }

    var selectedCustomTuningID: UUID? {
        didSet { defaults.set(selectedCustomTuningID?.uuidString, forKey: "selectedCustomTuningID") }
    }

    /// The custom tuning in use, or nil when a preset is selected.
    var selectedCustomTuning: CustomTuning? {
        guard selectedTuningIndex == UserPreferencesManager.customTuningIndex else { return nil }
        return customTunings.first { $0.id == selectedCustomTuningID }
    }

    var isCustomTuningSelected: Bool { selectedCustomTuning != nil }

    func selectPreset(_ tuning: TuningName) {
        selectedTuningIndex = tuning.rawValue
    }

    func selectCustomTuning(id: UUID) {
        selectedCustomTuningID = id
        selectedTuningIndex = UserPreferencesManager.customTuningIndex
    }

    var selectedTuningIndex: Int = 0 {
        didSet { defaults.set(selectedTuningIndex, forKey: "selectedTuning") }
    }

    var selectedTuning: TuningName {
        TuningName(rawValue: selectedTuningIndex) ?? .hounChoshi
    }

    /// A4 reference pitch in Hz.
    var tuningBaseFrequency: Double = 440 {
        didSet { defaults.set(tuningBaseFrequency, forKey: "tuningBaseFrequency") }
    }

    /// Shamisen key (本) index: 0 = 一本 (A) ... 11 = 十二本 (G♯).
    var selectedBaseNoteIndex: Int = ShamisenKey.defaultIndex {
        didSet { defaults.set(selectedBaseNoteIndex, forKey: "selectedBaseNoteIndex") }
    }

    var automaticModeOn: Bool = false {
        didSet { defaults.set(automaticModeOn, forKey: "automaticModeOn") }
    }

    /// Whether the tuner shows the target frequency next to the note.
    var showFrequency: Bool = false {
        didSet { defaults.set(showFrequency, forKey: "showFrequency") }
    }
}
