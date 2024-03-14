//
//  ContentView.swift
//  shamiTuner
//
//  Created by Chris Stoffel on 3/9/24.
//

import SwiftUI
import StoreKit

struct CustomToggleStyle: ToggleStyle {
    
    var onColor: Color
    var offColor: Color
    var thumbColor: Color
    
    func makeBody(configuration: Self.Configuration) -> some View {
        HStack {
            configuration.label
                .font(.body)
            RoundedRectangle(cornerRadius: 16, style: .circular)
                .fill(configuration.isOn ? onColor : offColor)
                .frame(width: 50, height: 30)
                .overlay(
                    Circle()
                        .fill(thumbColor)
                        .padding(2)
                        .offset(x: configuration.isOn ? 10 : -10)
                )
                .onTapGesture {
                    withAnimation(.smooth(duration: 0.2)) {
                        configuration.isOn.toggle()
                    }
                }
        }
    }
}

struct ContentView: View, TunerDelegate {
    let stringNames = ["ichi no ito", "ni no ito", "san no ito"]
    let japanseStringNames = ["一の糸", "二の糸", "三の糸"]
    let maxDiff = 60.0
    
    @Environment(\.scenePhase) var scenePhase
    
    @State private var selectedStringIndex = 0
    @State private var percentFromPerfect: Double = -1.0
    @State private var centsOff: Double = -80
    @State private var lastCents = 0.0
    private var tuner: Tuner = Tuner()
    
    @StateObject private var prefsManager = UserPreferencesManager.manager
    
    
    var stringName: String {
        return prefsManager.showJapaneseNames ? "\(japanseStringNames[selectedStringIndex])" : "\(stringNames[selectedStringIndex])"
    }
    
    var tuningName: TuningName {
        return TuningName.init(rawValue: prefsManager.selectedTuningIndex)!
    }
    
    func tuningNoteForString(string: Int) -> Note {
        switch string {
        case 1:
            return Tuning.niNoItoNote(for: tuningName)
        case 2:
            return Tuning.sanNoItoNote(for: tuningName)
        default:
            return Tuning.ichiNoItoNote(for: tuningName)
        }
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
                Text(stringName)
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(Color.primary)
                ZStack {
                    Image("sao")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                    VStack {
                        ZStack {
                            Image("ichi-no-ito")
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                            Color.black.frame(height: 40).opacity(0.01).gesture(
                                TapGesture()
                                    .onEnded { _ in
                                        selectedStringIndex = 0
                                    }
                            )
                        }
                        Spacer()
                        ZStack {
                            Image("ni-no-ito")
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                            Color.black.frame(height: 40).opacity(0.01).gesture(
                                TapGesture()
                                    .onEnded { _ in
                                        selectedStringIndex = 1
                                    }
                            )
                        }
                        Spacer()
                        ZStack {
                            Image("san-no-ito")
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                            Color.black.frame(height: 40).opacity(0.01).gesture(
                                TapGesture()
                                    .onEnded { _ in
                                        selectedStringIndex = 2
                                    }
                            )
                        }
                    }
                    VStack {
                        Color.black.frame(height: 6).opacity(selectedStringIndex == 0 ? 0.01 : 0.5)
                            .padding(.vertical, 17)
                        Spacer()
                        Color.black.frame(height: 6).opacity(selectedStringIndex == 1 ? 0.01 : 0.5)
                            .padding(.vertical, 17)
                        Spacer()
                        Color.black.frame(height: 6).opacity(selectedStringIndex == 2 ? 0.01 : 0.5)
                            .padding(.vertical, 17)
                    }
                    
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxHeight: 160)
                HStack() {
                    Spacer()
                    Text("Automatic Mode").foregroundStyle(Color.primary)
                    Toggle("", isOn: $prefsManager.automaticModeOn)
                        .labelsHidden()
                        .padding(.trailing, 10)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                Spacer()
                TunerView(noteName: noteName, percentFromPerfect: $percentFromPerfect, centsOff: $centsOff)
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
        }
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
        let cents = 1200.0 * log2(tuningNoteForString(string: selectedStringIndex).frequency / frequency)
        if abs(cents - lastCents) <= 3 {
            return
        }
        lastCents = cents

        if prefsManager.automaticModeOn {
            setPitchForAutomaticMode(frequency: note.frequency + distance)
        }
        
        
        centsOff = cents * -1
        percentFromPerfect = clamp(centsOff / 60, minValue: -1.0, maxValue: 1.0)
    }
    
    func setPitchForAutomaticMode(frequency: Double) {
        selectedStringIndex = 2
        if frequency < tuningNoteForString(string: 0).frequency { // ichi no ito
            selectedStringIndex = 0
            return
        } else if frequency > tuningNoteForString(string: 2).frequency { // ichi no ito
            selectedStringIndex = 2
            return
        } else {
            let ichiDiff = abs(frequency - tuningNoteForString(string: 0).frequency)
            let niDiff = abs(frequency - tuningNoteForString(string: 1).frequency)
            let sanDiff = abs(frequency - tuningNoteForString(string: 2).frequency)
            if (ichiDiff < niDiff && ichiDiff < sanDiff) {
                selectedStringIndex = 0
            } else if (niDiff < ichiDiff && niDiff < sanDiff) {
                selectedStringIndex = 1
            } else {
                selectedStringIndex = 2
            }
        }
    }
    
    public func clamp<T>(_ value: T, minValue: T, maxValue: T) -> T where T : Comparable {
        return min(max(value, minValue), maxValue)
    }
    
    var noteName: String {
        let tuningIndex = UserPreferencesManager.manager.selectedTuningIndex
        let tuningName = TuningName.init(rawValue: tuningIndex)!
        switch selectedStringIndex {
        case 0:
            let note = Tuning.ichiNoItoNote(for: tuningName)
            return note.description
        case 1:
            let note = Tuning.niNoItoNote(for: tuningName)
            return note.description
        case 2:
            let note = Tuning.sanNoItoNote(for: tuningName)
            return note.description
        default:
            return "0"
        }
    }
    
}

struct TunerView : View {
    var noteName: String
    @Binding var percentFromPerfect: Double
    @Binding var centsOff: Double
    
    var body: some View {
        VStack {
            Text(noteName).font(.custom("Galvji", size: 60))
            ZStack {
                HStack {
                    Spacer()
                    Rectangle()
                        .fill(.primary)
                        .frame(width: 3, height: 80)
                    Spacer()
                    Rectangle()
                        .fill(.primary)
                        .frame(width: 3, height: 80)
                    Spacer()
                    Rectangle()
                        .fill(.primary)
                        .frame(width: 3, height: 80)
                    Spacer()
                    Rectangle()
                        .fill(.primary)
                        .frame(width: 3, height: 80)
                    Spacer()
                    Rectangle()
                        .fill(.primary)
                        .frame(width: 3, height: 80)
                    Spacer()
                    Rectangle()
                        .fill(.primary)
                        .frame(width: 3, height: 100)
                    Spacer()
                    Rectangle()
                        .fill(.primary)
                        .frame(width: 3, height: 80)
                    Spacer()
                    Rectangle()
                        .fill(.primary)
                        .frame(width: 3, height: 80)
                    Spacer()
                    Rectangle()
                        .fill(.primary)
                        .frame(width: 3, height: 80)
                    Spacer()
                    Rectangle()
                        .fill(.primary)
                        .frame(width: 3, height: 80)
                    Spacer()
                    Rectangle()
                        .fill(.primary)
                        .frame(width: 3, height: 80)
                    Spacer()
                }
                GeometryReader { geometry in
                    let isPerfect = abs(centsOff) < 3
                    let half = (geometry.size.width / 2.0) - 15
                    let offset = half * percentFromPerfect
                    let leftOffset = isPerfect ? half : max(half + offset - 3, 0)
                    let rightOffset = isPerfect ? half : max(half - offset - 3, 0)
                    let indicatorColor: Color = abs(centsOff) < 3 ? Color.green :
                    abs(percentFromPerfect) < 0.5 ? Color.yellow : Color.red
                    HStack {
                        Rectangle()
                            .fill(.clear)
                            .frame(width: max(leftOffset, 0), height: 100)
                        Rectangle()
                            .fill(indicatorColor)
                            .frame(width: isPerfect ? 12 : 6, height: 100)
                            .cornerRadius(isPerfect ? 6 : 3)
                        Rectangle()
                            .fill(.clear)
                            .frame(width: max(rightOffset, 0), height: 100)
                    }
                    .frame(width: geometry.size.width)
                }
            }.frame(maxHeight: 100)
        }
    }
}

#Preview {
    ContentView()
}



