//
//  Notes.swift
//  ShamiTuner
//
//  Created by Chris Stoffel on 3/3/24.
//  Copyright © 2024 Chris Stoffel. All rights reserved.
//

import Foundation
import Tonic

enum Letter: CaseIterable {
    case C
    case D
    case E
    case F
    case G
    case A
    case B
}

enum Accidental {
    case sharp
    case flat
    case natural
}

class Note : Equatable {
    let letter: Letter
    let accidental: Accidental
    let octave: Int
    let frequency: Double
    static var _notes = [Note]()
    
    static var _calculatedBaseFrequency = 440.0
    static var baseFrequency = 440.0
    
    static var allNotes: [Note] {
        if (_notes.isNotEmpty && _calculatedBaseFrequency == baseFrequency) {
            return _notes
        }
        var notes = [Note]()
        var count: Double = -57
        for octave in 0..<9 {
            for letter in Letter.allCases {
                var newFreq = baseFrequency * pow(2.0, count/12.0)
                notes.append(Note(letter: letter, accidental: .natural, octave: octave, frequency: newFreq))
                count += 1
                if ![Letter.B, Letter.E].contains(letter) {
                    newFreq = baseFrequency * pow(2.0, count/12.0)
                    notes.append(Note(letter: letter, accidental: .sharp, octave: octave, frequency: newFreq))
                    count += 1
                }
            }
        }
        _calculatedBaseFrequency = baseFrequency
        _notes = notes
        return notes
    }
    
    fileprivate init(letter: Letter, accidental: Accidental, octave: Int, frequency: Double) {
        self.letter = letter
        self.accidental = accidental
        self.octave = octave
        self.frequency = frequency
    }
    
    static func from(letter: Letter, accidental: Accidental, octave: Int) -> Note {
        for note in allNotes {
            if note.letter == letter && note.accidental == accidental && note.octave == octave {
                return note
            }
        }
        return allNotes.first!
    }
    
    func shiftUp(interval: Interval) -> Note {
        let index = Note.allNotes.firstIndex(of: self) ?? 0 // I really shouldn't do this
        return Note.allNotes[index + interval.semitones]
    }
    
    var persistableDescription: String {
        var returnValue = ""
        switch letter {
        case Letter.A:
            returnValue.append("A")
            break
        case Letter.B:
            returnValue.append("B")
            break
        case Letter.C:
            returnValue.append("C")
            break
        case Letter.D:
            returnValue.append("D")
            break
        case Letter.E:
            returnValue.append("E")
            break
        case Letter.F:
            returnValue.append("F")
            break
        case Letter.G:
            returnValue.append("G")
            break
        }
        switch accidental {
        case Accidental.sharp:
            returnValue.append("#")
            break
        case Accidental.flat:
            returnValue.append("b")
            break
        default:
            break
            
        }
        return returnValue
    }
    
    var description: String {
        var returnValue = ""
        switch letter {
        case Letter.A:
            returnValue.append("A")
            break
        case Letter.B:
            returnValue.append("B")
            break
        case Letter.C:
            returnValue.append("C")
            break
        case Letter.D:
            returnValue.append("D")
            break
        case Letter.E:
            returnValue.append("E")
            break
        case Letter.F:
            returnValue.append("F")
            break
        case Letter.G:
            returnValue.append("G")
            break
        }
        switch accidental {
        case Accidental.sharp:
            returnValue.append("♯")
            break
        case Accidental.flat:
            returnValue.append("♭")
            break
        default:
            break
            
        }
        return returnValue
    }
    
    static func fromString(_ noteString: String) -> Note {
        let letter = Letter.fromString(String(noteString.first!))
        var accidental = Accidental.natural
        if noteString.count > 1 {
            let index = noteString.index(noteString.startIndex, offsetBy: 1)
            let accidentalString = String(noteString[index])
            accidental = Accidental.fromString(accidentalString)
        }
        return Note.from(letter: letter, accidental: accidental, octave: 3)
    }
    
    static func closestTo(frequency: Double) -> Note {
        // Find the octave
        var found = false
        var octave = 0
        while !found {
            octave += 1
            let freq = Note.from(letter: .C, accidental: .natural, octave: octave).frequency
            if (freq > frequency) {
                octave -= 1
                found = true
            }
        }
        
        var note = Note.from(letter: .C, accidental: .natural, octave: octave)
        var lastNote = Note.from(letter: .C, accidental: .natural, octave: octave)
        var distance = note.frequency - frequency
        var lastDistance: Double = 0
        while distance < 0 {
            lastDistance = distance
            lastNote = note
            note = note.upOneSemiTone()
            distance = note.frequency - frequency
        }
        return (abs(lastDistance) < distance) ? lastNote : note
    }
    
    func upOneSemiTone() -> Note {
        let index = Note.allNotes.firstIndex(of: self) ?? 0 // I really shouldn't do this
        return Note.allNotes[index + 1]
    }
    
    func semitones(to: Note) -> Int {
        return 0
    }
    
    static func == (lhs: Note, rhs: Note) -> Bool {
        return lhs.letter == rhs.letter &&
        lhs.accidental == rhs.accidental &&
        lhs.octave == rhs.octave
    }
}

