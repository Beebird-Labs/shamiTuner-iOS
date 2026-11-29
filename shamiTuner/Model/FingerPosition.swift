//
//  FingerPosition.swift
//  ShamiTuner
//
//  Created by Chris Stoffel on 2/20/19.
//  Copyright © 2019 Chris Stoffel. All rights reserved.
//

import Foundation

struct FingerPosition: Codable {
    var position: String
    var noteString: String
    var octave: Int
    var accidental: String?
    
    enum CodingKeys: String, CodingKey {
        case position
        case noteString = "note"
        case accidental
        case octave
    }
    
    /// All positions, loaded once from the bundled JSON.
    static let all: [FingerPosition] = {
        guard let url = Bundle.main.url(forResource: "finger_position_data", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let positions = try? JSONDecoder().decode([FingerPosition].self, from: data),
              !positions.isEmpty else {
            fatalError("finger_position_data.json is missing or invalid")
        }
        return positions
    }()

    var note: Note {
        return Note.from(letter: Letter.fromString(noteString), accidental: Accidental.fromString(accidental ?? ""), octave: octave)
    }
    
}
