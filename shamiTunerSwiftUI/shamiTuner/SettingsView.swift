//
//  SettingsView.swift
//  shamiTuner
//
//  Created by Chris Stoffel on 3/9/24.
//

import SwiftUI
import StoreKit

struct SettingsView: View {
    @StateObject private var prefsManager = UserPreferencesManager.manager
    @State private var showTips = false
    @State private var showThanks = false
    @EnvironmentObject private var store: TipsStore
    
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
            .navigationTitle("Settings")
            .overlay {
                        
                        if showTips {
                            Color.black.opacity(0.8)
                                .ignoresSafeArea()
                                .transition(.opacity)
                                .onTapGesture {
                                    showTips.toggle()
                                    
                                }
                            cardVw
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                    .animation(.spring(), value: showTips)
                    .animation(.spring(), value: showThanks)
                    .onChange(of: store.action) { action in
                                    
                        if action == .successful {
                            
                            showTips = false
                            
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                
                                showThanks.toggle()

                            }
                            
                            store.reset()
                        }
                        
                    }
                    .alert(isPresented: $store.hasError, error: store.error) { }
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(TipsStore())
}

private extension SettingsView {
    
    var cardVw: some View {
        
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
        .background(Color("card-background"), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .padding(8)
        .overlay(alignment: .top) {
            Image("icon-60x60")
                .resizable()
                .cornerRadius(15)
                .frame(width: 60, height: 60)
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
            .buttonStyle(.bordered)
            .font(.callout.bold())
        }
        .padding(16)
        .background(Color("cell-background"),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        
    }
}

struct ProductsListView: View {
    
    @EnvironmentObject private var store: TipsStore
    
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

