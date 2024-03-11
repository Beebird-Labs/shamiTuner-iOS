//
//  AppTabView.swift
//  shamiTuner
//
//  Created by Chris Stoffel on 3/9/24.
//

import SwiftUI

struct AppTabView: View {
//    init() {
//        UITabBar.appearance().isTranslucent = false
//    }
    var body: some View {
        TabView(content:  {
            ContentView()
                .tabItem {
                    Label("Tuning", systemImage: "tuningfork")
                }
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
        }
        )
    }
    
}

#Preview {
    AppTabView()
}
