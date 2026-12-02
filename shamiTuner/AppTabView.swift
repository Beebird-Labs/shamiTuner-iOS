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
        .tint(.ink)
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

    /// Keeps a screen's content to a phone-sized column, centered on iPad and in landscape.
    func readableColumn(maxWidth: CGFloat = 560) -> some View {
        frame(maxWidth: maxWidth)
            .frame(maxWidth: .infinity)
    }
}

#Preview {
    AppTabView()
}

/// Seigaiha (overlapping wave) pattern, drawn in faint gold.
struct SeigaihaPattern: View {
    var radius: CGFloat = 28
    var rings = 4

    var body: some View {
        Canvas { context, size in
            let stepX = radius * 2
            let stepY = radius / 2
            let rows = Int(size.height / stepY) + 3
            let cols = Int(size.width / stepX) + 2
            for row in 0..<rows {
                let y = CGFloat(row) * stepY
                let xOffset = row.isMultiple(of: 2) ? 0 : radius
                for col in -1..<cols {
                    let center = CGPoint(x: CGFloat(col) * stepX + xOffset, y: y)
                    let outer = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                                                       width: radius * 2, height: radius * 2))
                    context.fill(outer, with: .color(.paper))
                    for ring in 0..<rings {
                        let r = radius * (1 - CGFloat(ring) / CGFloat(rings)) - 1
                        let circle = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r,
                                                            width: r * 2, height: r * 2))
                        context.stroke(circle, with: .color(.gold.opacity(0.35)), lineWidth: 1)
                    }
                }
            }
        }
    }
}

/// Paper background with a seigaiha band fading in at the bottom.
struct PaperBackground: View {
    var body: some View {
        Color.paper
            .overlay(alignment: .bottom) {
                SeigaihaPattern()
                    .frame(height: 160)
                    .mask(LinearGradient(colors: [.clear, .black.opacity(0.6)],
                                         startPoint: .top, endPoint: .bottom))
                    .allowsHitTesting(false)
            }
            .ignoresSafeArea()
    }
}

extension View {
    func paperBackground() -> some View {
        background { PaperBackground() }
    }
}
