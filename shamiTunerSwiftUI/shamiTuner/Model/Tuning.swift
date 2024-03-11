//
//  Tuning.swift
//  ShamiTuner
//
//  Created by Stoffel, Chris on 2/25/19.
//  Copyright © 2019 Chris Stoffel. All rights reserved.
//

import UIKit
import Tonic

enum TuningName: Int {
    case niAgari
    case honChoshi
    case sanSagari
}

class Tuning: NSObject {
    class func ichiNoItoNote(for tuning: TuningName) -> Note {
        let baseNote = UserPreferencesManager.manager.selectedBaseNote
        return Note.fromString(baseNote)
    }
    
    class func niNoItoNote(for tuning: TuningName) -> Note {
        let baseNote = UserPreferencesManager.manager.selectedBaseNote
        let note = Note.fromString(baseNote)
        
        switch tuning {
        case .niAgari:
            return note.shiftUp(interval: Interval.P5)
        case .honChoshi:
            return note.shiftUp(interval: Interval.P4)
        case .sanSagari:
            return note.shiftUp(interval: Interval.P4)
        }
    }
    
    class func sanNoItoNote(for tuning: TuningName) -> Note {
        let baseNote = UserPreferencesManager.manager.selectedBaseNote
        let note = Note.fromString(baseNote)

        switch tuning {
        case .niAgari:
            return note.shiftUp(interval: Interval.P8)
        case .honChoshi:
            return note.shiftUp(interval: Interval.P8)
        case .sanSagari:
            return note.shiftUp(interval: Interval.m7)
        }
    }
}

extension Letter {
    static func fromString(_ baseNote: String) -> Letter {
        var letter = Letter.C
        switch baseNote.first {
        case "A":
            letter = Letter.A
            break
        case "B":
            letter = Letter.B
            break
        case "C":
            letter = Letter.C
            break
        case "D":
            letter = Letter.D
            break
        case "E":
            letter = Letter.E
            break
        case "F":
            letter = Letter.F
            break
        case "G":
            letter = Letter.G
            break
        default:
            letter = Letter.C
            break
        }
        return letter
    }
}

extension Accidental {
    static func fromString(_ string: String) -> Accidental {
        var accidental = Accidental.natural
        switch string {
        case "♯", "#":
            accidental = Accidental.sharp
            break
        case "♭","b":
            accidental = Accidental.flat
            break
        default:
            accidental = Accidental.natural
            break;
        }
        return accidental
    }
}

//extension Note {
//}
