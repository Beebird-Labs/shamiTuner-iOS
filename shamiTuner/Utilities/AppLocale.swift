//
//  AppLocale.swift
//  shamiTuner
//

import Foundation

enum AppLocale {
    /// False where romanized Japanese terms such as "ichi no ito" would be redundant (Japanese).
    static var showRomaji: Bool {
        Bundle.main.preferredLocalizations.first != "ja"
    }
}
