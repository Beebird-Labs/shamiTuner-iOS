//
//  SettingsView.swift
//  shamiTuner
//
//  Created by Chris Stoffel on 3/9/24.
//

import SwiftUI
import StoreKit

struct SettingsView: View {
    @Bindable private var prefsManager = UserPreferencesManager.manager
    @State private var showTips = false
    @State private var showThanks = false
    @State private var showCustomTunings = false
    @Environment(TipsStore.self) private var store

    private enum TuningChoice: Hashable {
        case preset(TuningName)
        case custom(UUID)
        case editCustom
    }

    /// Presets and saved custom tunings select a tuning; "Custom tunings" opens the list instead.
    private var tuningSelection: Binding<TuningChoice> {
        Binding {
            if let custom = prefsManager.selectedCustomTuning { return .custom(custom.id) }
            return .preset(prefsManager.selectedTuning)
        } set: { choice in
            switch choice {
            case .preset(let tuning): prefsManager.selectPreset(tuning)
            case .custom(let id): prefsManager.selectCustomTuning(id: id)
            case .editCustom: showCustomTunings = true
            }
        }
    }

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            Form {
                Section(header: Spacer()) {
                    Picker("Tuning", selection: tuningSelection) {
                        ForEach(TuningName.allCases, id: \.rawValue) { tuning in
                            Text(tuning.displayName)
                                .tag(TuningChoice.preset(tuning))
                        }
                        if !prefsManager.customTunings.isEmpty {
                            Section {
                                ForEach(prefsManager.customTunings) { tuning in
                                    Text(tuning.displayName).tag(TuningChoice.custom(tuning.id))
                                }
                            }
                        }
                        Section {
                            Text("Custom tunings…")
                                .tag(TuningChoice.editCustom)
                        }
                    }
                }
                Section {
                    Picker("Key", selection: $prefsManager.selectedBaseNoteIndex) {
                        ForEach(0..<ShamisenKey.count, id: \.self) { index in
                            Text(ShamisenKey.pickerName(forIndex: index))
                                .tag(index)
                        }
                    }
                    .disabled(prefsManager.isCustomTuningSelected)
                    Stepper(value: $prefsManager.tuningBaseFrequency,
                            in: UserPreferencesManager.referenceRange, step: 1) {
                        Text("A4 = \(Int(prefsManager.tuningBaseFrequency)) Hz")
                            .monospacedDigit()
                    }
                } header: {
                    Text("Pitch")
                } footer: {
                    Text(prefsManager.isCustomTuningSelected
                         ? "The custom tuning sets its own notes, so the key does not apply."
                         : "The key sets the pitch of ichi no ito.")
                }
                Section{
                    HStack{
                        NavigationLink("About") {
                            AboutView()
                        }
                    }
                }
                Section{
                    HStack{
                        Button {
                            showTips = true
                        } label: {
                            Text("Tip the developer")
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .paperBackground()
            .navigationTitle("Settings")
            .overlay {
                
                if showTips {
                    Color.black.opacity(0.8)
                        .ignoresSafeArea()
                        .transition(.opacity)
                        .onTapGesture {
                            showTips.toggle()
                            
                        }
                    cardView
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.spring(), value: showTips)
            .animation(.spring(), value: showThanks)
            .onChange(of: store.action) { _, action in
                guard action == .successful else { return }
                showTips = false
                store.reset()
                Task {
                    try? await Task.sleep(for: .seconds(0.5))
                    showThanks.toggle()
                }
            }
            .alert(isPresented: $store.hasError, error: store.error) { }
            .sheet(isPresented: $showCustomTunings) {
                CustomTuningsView()
            }
        }
    }
}

#Preview {
    SettingsView()
        .environment(TipsStore())
}

private extension SettingsView {
    
    var cardView: some View {
        
        VStack(spacing: 8) {
            
            HStack {
                Spacer()
                Button {
                    showTips.toggle()
                } label: {
                    
                    Image(systemName: "xmark")
                        .symbolVariant(.circle.fill)
                        .font(.system(.largeTitle, design: .rounded).bold())
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.gray, .gray.opacity(0.2))
                }
            }
            
            Text("Enjoying the app so far?")
                .font(.system(.title2, design: .rounded).bold())
                .multilineTextAlignment(.center)
            
            Text("If you find this app useful and you would like to support the continued development of shamiTuner, help me out by sending me a tip.")
                .font(.system(.body, design: .rounded))
                .multilineTextAlignment(.center)
                .padding(.bottom, 16)
            
            ForEach(store.items) { item in
                configureProductView(item)
            }
            
        }
        .padding(16)
        .cardBackground()
        .padding(8)
        .overlay(alignment: .top) {
            Image("AppIcon-60")
                .resizable()
                .frame(width: 60, height: 60)
                .clipShape(.rect(cornerRadius: 15))
                .offset(y: -25)
        }
    }
    
    func configureProductView(_ item: Product) -> some View {
        HStack {
            
            VStack(alignment: .leading,
                   spacing: 3) {
                Text(item.displayName)
                    .font(.system(.title3, design: .rounded).bold())
                Text(item.description)
                    .font(.system(.callout, design: .rounded).weight(.regular))
            }
            
            Spacer()
            
            Button(item.displayPrice) {
                Task {
                    await store.purchase(item)
                }
            }
            .tint(.blue)
            .modernButtonStyle()
            .font(.callout.bold())
        }
        .padding(16)
        .background(Color("cell-background"),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        
    }
}

struct ProductsListView: View {
    
    @Environment(TipsStore.self) private var store
    
    var body: some View {
        
        ForEach(store.items) { item in
            ProductView(item: item)
        }
    }
}

struct ProductView: View {
    
    let item: Product
    var body: some View {
        HStack {
            
            VStack(alignment: .leading,
                   spacing: 3) {
                Text(item.displayName)
                    .font(.system(.title3, design: .rounded).bold())
                Text(item.description)
                    .font(.system(.callout, design: .rounded).weight(.regular))
            }
            
            Spacer()
            
            Button(item.displayPrice) {
                // TODO: Handle purchase
            }
            .tint(.blue)
            .buttonStyle(.bordered)
            .font(.callout.bold())
        }
    }
}

