//
//  AppTabView.swift
//  shamiTuner
//
//  Created by Chris Stoffel on 3/9/24.
//

import SwiftUI
import StoreKit

struct AppTabView: View {
    @StateObject private var store = TipsStore()

    var body: some View {
        TabView(content:  {
            ContentView()
                .tabItem {
                    Label("Tuning", image: "tuningfork_tab")
                }
            PositionsView()
                .tabItem {
                    Label("Finger Positions", image: "three_fingers")
                }
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
                .environmentObject(store)
        }
        )
    }
    
}

#Preview {
    AppTabView()
}

