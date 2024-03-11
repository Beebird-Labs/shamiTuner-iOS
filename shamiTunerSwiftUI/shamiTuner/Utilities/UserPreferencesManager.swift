//
//  UserPreferencesManager.swift
//  ShamiTuner
//
//  Created by Stoffel, Chris on 2/25/19.
//  Copyright © 2019 Chris Stoffel. All rights reserved.
//

import UIKit

class UserPreferencesManager: NSObject, ObservableObject {
    static let manager = UserPreferencesManager()
    
    override init() {
        super.init()
        selectedTuningIndex = UserDefaults.standard.integer(forKey: "selectedTuning")
        showJapaneseNames = UserDefaults.standard.bool(forKey: "showJapaneseNames")
        tuningBaseFrequency = UserDefaults.standard.double(forKey: "tuningBaseFrequency")
        if tuningBaseFrequency == 0.0 {
            tuningBaseFrequency = 440.0
        }
        selectedBaseNote = UserDefaults.standard.string(forKey: "selectedBaseNote") ?? "C3"
        if let indexObj = UserDefaults.standard.object(forKey: "selectedBaseNoteIndex") {
            selectedBaseNoteIndex = indexObj as! Int
        }
        automaticModeOn = UserDefaults.standard.bool(forKey: "automaticModeOn")
    }
    
    var globalFrequencyOffset: Double {
        return 440.0 - tuningBaseFrequency
    }
    
    @Published var selectedTuningIndex: Int = 0 {
        didSet {
            UserDefaults.standard.set(selectedTuningIndex, forKey: "selectedTuning")
            UserDefaults.standard.synchronize()
        }
    }

    @Published var showJapaneseNames: Bool = false {
        didSet {
            UserDefaults.standard.set(showJapaneseNames, forKey: "showJapaneseNames")
            UserDefaults.standard.synchronize()
        }
    }
    
    @Published var tuningBaseFrequency: Double = 440 {
        didSet {
            UserDefaults.standard.set(tuningBaseFrequency, forKey: "tuningBaseFrequency")
            UserDefaults.standard.synchronize()
        }
    }

    @Published var selectedBaseNote: String = "C3" {
        didSet {
            UserDefaults.standard.set(selectedBaseNote, forKey: "selectedBaseNote")
            UserDefaults.standard.synchronize()
        }
    }

    @Published var selectedBaseNoteIndex: Int = 3 {
        didSet {
            UserDefaults.standard.set(selectedBaseNoteIndex, forKey: "selectedBaseNoteIndex")
            UserDefaults.standard.synchronize()
        }
    }
    
    @Published var automaticModeOn: Bool = false {
        didSet {
            UserDefaults.standard.set(automaticModeOn, forKey: "automaticModeOn")
            UserDefaults.standard.synchronize()
        }
    }
}
