//
//  Color+Extras.swift
//  shamiTuner
//
//  Created by Chris Stoffel on 3/9/24.
//

import Foundation
import SwiftUI

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xff) / 255,
            green: Double((hex >> 08) & 0xff) / 255,
            blue: Double((hex >> 00) & 0xff) / 255,
            opacity: alpha
        )
    }
}

// App palette (`Color.paper`, `.ink`, `.gold`, `.matcha`) comes from generated asset-catalog symbols.
