//
//  FingerPosition.swift
//  ShamiTuner
//
//  Created by Chris Stoffel on 2/20/19.
//  Copyright © 2019 Chris Stoffel. All rights reserved.
//

import UIKit

struct FingerPosition: Codable {
    var position: Int
    var isOptional: Bool?
    var instructions: String
    var noteString: String
    var octave: Int
    var accidental: String?
    
    enum CodingKeys: String, CodingKey {
        case position
        case noteString = "note"
        case accidental
        case octave
        case isOptional = "is_optional"
        case instructions
    }
    
    var note: Note {
        return Note.from(letter: Letter.fromString(noteString), accidental: Accidental.fromString(accidental ?? ""), octave: octave)
    }
    
}
