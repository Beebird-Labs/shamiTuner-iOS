//
//  ContentView.swift
//  shamiTuner
//
//  Created by Chris Stoffel on 3/9/24.
//

import SwiftUI
import StoreKit

struct PositionsView: View, TunerDelegate {
    let stringNames = ["ichi no ito", "ni no ito", "san no ito"]
    let japanseStringNames = ["一の糸", "二の糸", "三の糸"]
    let maxDiff = 60.0
    
    @Environment(\.scenePhase) var scenePhase
    
    @State private var positionIndex = 0
    @State private var percentFromPerfect: Double = -1.0
    @State private var centsOff: Double = -80
    @State private var lastCents = 0.0
    @State private var showTips = true

    private var tuner: Tuner = Tuner()
    var fingerPositions: [FingerPosition]!
    
    @StateObject private var prefsManager = UserPreferencesManager.manager
    
    init() {
        let path = Bundle.main.path(forResource: "finger_position_data", ofType: "json")!
        let url = URL(fileURLWithPath: path)
        let json = try? Data(contentsOf: url)
        let positions = try? JSONDecoder().decode([FingerPosition].self, from: json!)
        fingerPositions = positions!
    }
        
    var body: some View {
        ZStack {
            VStack {
                Image("logo")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .padding(40)
                    .foregroundStyle(Color.primary)
                Spacer()
                Text("Position Name: \"\(fingerPositions[positionIndex].position)\" \nNote: \(fingerPositions[positionIndex].noteString)\(fingerPositions[positionIndex].accidental ?? "")")
                    .font(.custom("Galvji", size: 30))
                    .padding(20)
                    .multilineTextAlignment(.center)
                TunerView(noteName: "", percentFromPerfect: $percentFromPerfect, centsOff: $centsOff)
                Spacer()
                Button {
                    if  positionIndex + 1 >= fingerPositions.count {
                        positionIndex = 0
                    } else {
                        positionIndex += 1
                    }
                } label: {
                    Text(positionIndex + 1 >= fingerPositions.count ? "start over" : "next")
                        .font(.custom("Galvji", size: 20))
                        .padding(20)
                }
                Spacer()
            }
        }
        .onChange(of: scenePhase) { oldPhase, newPhase in
            switch newPhase {
            case .active,.inactive:
                startTuner()
                break
            case .background:
                stopTuner()
            @unknown default:
                fatalError()
            }
        }.overlay {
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
    }
    
    func startTuner() {
        UIApplication.shared.isIdleTimerDisabled = true
        tuner.delegate = self
        tuner.start()
    }
    
    func stopTuner() {
        UIApplication.shared.isIdleTimerDisabled = false
        tuner.delegate = nil
        tuner.stop()
    }
    
    func tunerUpdated(frequency: Double, note: Note, distance: Double, amplitude: Double) {
        if frequency == 0 && amplitude == 0 {
            centsOff = 80
            percentFromPerfect = -1.0
            return
        }
        
        let note = fingerPositions[positionIndex].note
        
        let cents = 1200.0 * log2(note.frequency / frequency)
        if abs(cents - lastCents) <= 3 {
            return
        }
        lastCents = cents

        centsOff = cents * -1
        percentFromPerfect = clamp(centsOff / 60, minValue: -1.0, maxValue: 1.0)
    }
    
    public func clamp<T>(_ value: T, minValue: T, maxValue: T) -> T where T : Comparable {
        return min(max(value, minValue), maxValue)
    }
}

#Preview {
    PositionsView()
}

private extension PositionsView {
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
            
            Text("Finger Position Mode")
                .font(.system(.title2, design: .rounded).bold())
                .multilineTextAlignment(.center)
            Text("""

This mode will allow you to find the correct location for each finger \
position on the neck of your shamisen. We'll start by tuning the ichi-no-ito (top string). \
Pluck the open string and tune until you get a match. This is position 0.

When you are done with position 0, hit the "next" button. Then press down on the \
ichi-no-ito (top string) with your index finger and slowly slide it down the neck \
(or up, if needed). DO NOT turn the tuning peg while doing this! Just slide your finger, \
plucking the string until you get a match. This will be position 1. Mark this position \
and continue on, marking each position as indicated.
""")
                .multilineTextAlignment(.leading)
                .padding(.bottom, 16)

            
        }
        .padding(16)
        .background(Color("card-background"), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .padding(8)
        .overlay(alignment: .top) {
            Image("three_fingers")
                .renderingMode(.template)
                .resizable()
                .cornerRadius(15)
                .frame(width: 60, height: 60)
                .padding(6)
                .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .offset(y: -30)
                .foregroundColor(.white)
        }
        
    }
}


