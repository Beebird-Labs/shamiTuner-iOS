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

    @ObservationIgnored private let defaults = UserDefaults.standard

    private init() {
        selectedTuningIndex = defaults.integer(forKey: "selectedTuning")
        showJapaneseNames = defaults.bool(forKey: "showJapaneseNames")
        let storedFrequency = defaults.double(forKey: "tuningBaseFrequency")
        tuningBaseFrequency = storedFrequency == 0 ? 440.0 : storedFrequency
        selectedBaseNote = defaults.string(forKey: "selectedBaseNote") ?? "C3"
        if let index = defaults.object(forKey: "selectedBaseNoteIndex") as? Int {
            selectedBaseNoteIndex = index
        }
        automaticModeOn = defaults.bool(forKey: "automaticModeOn")
    }

    var globalFrequencyOffset: Double {
        440.0 - tuningBaseFrequency
    }

    var selectedTuningIndex: Int = 0 {
        didSet { defaults.set(selectedTuningIndex, forKey: "selectedTuning") }
    }

    var showJapaneseNames: Bool = false {
        didSet { defaults.set(showJapaneseNames, forKey: "showJapaneseNames") }
    }

    var tuningBaseFrequency: Double = 440 {
        didSet { defaults.set(tuningBaseFrequency, forKey: "tuningBaseFrequency") }
    }

    var selectedBaseNote: String = "C3" {
        didSet { defaults.set(selectedBaseNote, forKey: "selectedBaseNote") }
    }

    var selectedBaseNoteIndex: Int = 3 {
        didSet { defaults.set(selectedBaseNoteIndex, forKey: "selectedBaseNoteIndex") }
    }

    var automaticModeOn: Bool = false {
        didSet { defaults.set(automaticModeOn, forKey: "automaticModeOn") }
    }
}
