//
//  SettingsView.swift
//  shamiTuner
//
//  Created by Chris Stoffel on 3/9/24.
//

import SwiftUI

struct SettingsView: View {
    @StateObject private var prefsManager = UserPreferencesManager.manager
    
    var tuningOptions = ["niagari", "honchoushi", "sansagari"]
    var japaneseTuningOptions = ["二上り", "本調子", "三上り"]
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Spacer()) {
                    HStack{
                        Picker(selection: $prefsManager.selectedTuningIndex, label: Text("Tuning")) {
                            ForEach(0 ..< 3) {
                                Text(prefsManager.showJapaneseNames ? self.japaneseTuningOptions[$0] : self.tuningOptions[$0])
                            }
                        }
                    }
                    HStack{
                        Toggle(isOn: $prefsManager.showJapaneseNames) {
                            Text("Japanese names")
                        }
                    }
                }
                
                Section{
                    HStack{
                        NavigationLink(destination: AboutView()) {
                            Text("About")
                        }
                    }
                    
                }
                
                
            }
            .navigationTitle("Settings")
            
        }
    }
}

#Preview {
    SettingsView()
}
