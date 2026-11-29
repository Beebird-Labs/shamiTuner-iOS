//
//  AppTabView.swift
//  shamiTuner
//
//  Created by Chris Stoffel on 3/9/24.
//

import SwiftUI
import UIKit

struct AppTabView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var store = TipsStore()

    var body: some View {
        TabView {
            Tab("Tuning", image: "tuningfork_tab") {
                ContentView()
            }
            Tab("Finger Positions", image: "three_fingers") {
                PositionsView()
            }
            Tab("Settings", systemImage: "gearshape") {
                SettingsView()
            }
        }
        .environment(store)
        .onChange(of: scenePhase, initial: true) { _, newPhase in
            switch newPhase {
            case .background:
                UIApplication.shared.isIdleTimerDisabled = false
                Tuner.shared.stop()
            default:
                UIApplication.shared.isIdleTimerDisabled = true
                Tuner.shared.start()
            }
        }
    }
}

/// Card background: Liquid Glass on iOS 26+, the asset-catalog color before that.
struct CardBackground: ViewModifier {
    var cornerRadius: CGFloat = 10

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if #available(iOS 26, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background(Color("card-background"), in: shape)
        }
    }
}

extension View {
    /// Glass button on iOS 26+, bordered before that.
    @ViewBuilder
    func modernButtonStyle(prominent: Bool = false) -> some View {
        if #available(iOS 26, *) {
            if prominent { buttonStyle(.glassProminent) } else { buttonStyle(.glass) }
        } else {
            if prominent { buttonStyle(.borderedProminent) } else { buttonStyle(.bordered) }
        }
    }

    func cardBackground(cornerRadius: CGFloat = 10) -> some View {
        modifier(CardBackground(cornerRadius: cornerRadius))
    }
}

#Preview {
    AppTabView()
}
