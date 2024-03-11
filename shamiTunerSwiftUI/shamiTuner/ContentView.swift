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
    
    @State var timer: Timer?
    @State var targetPitch: Int = 0
    @State var tuningNotes = [Note]()
    @State var isOffScale: Int = 0
    @State var segment: Int = 0
    @State private var selectedStringIndex = 0
    @State private var percentFromPerfect: Double = 0.0
    var centsOff: Double = 0

    @StateObject private var prefsManager = UserPreferencesManager.manager

    var stringName: String {
        return prefsManager.showJapaneseNames ? "\(japanseStringNames[selectedStringIndex])" : "\(stringNames[selectedStringIndex])"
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
                                        print(selectedStringIndex)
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
                                        print(selectedStringIndex)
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
                                        print(selectedStringIndex)
                                    }
                            )
                        }
                    }
                    VStack {
                        Color.black.frame(height: 6).opacity(selectedStringIndex == 0 ? 0.01 : 0.5).gesture(
                            TapGesture()
                                .onEnded { _ in
                                    selectedStringIndex = 0
                                    print(selectedStringIndex)
                                }
                        ).padding(.vertical, 17)
                        Spacer()
                        Color.black.frame(height: 6).opacity(selectedStringIndex == 1 ? 0.01 : 0.5).gesture(
                            TapGesture()
                                .onEnded { _ in
                                    selectedStringIndex = 1
                                    print(selectedStringIndex)
                                }
                        ).padding(.vertical, 17)
                        Spacer()
                        Color.black.frame(height: 6).opacity(selectedStringIndex == 2 ? 0.01 : 0.5).gesture(
                            TapGesture()
                                .onEnded { _ in
                                    selectedStringIndex = 2
                                    print(selectedStringIndex)
                                }
                        ).padding(.vertical, 17)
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
                VStack {
                    Text("C").font(.custom("Galvji", size: 60))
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
                            let half = (geometry.size.width / 2.0) - 15
                            let offset = half * percentFromPerfect
                            let leftOffset = half + offset - 3
                            let rightOffset = half - offset - 3
                            let indicatorColor: Color = abs(centsOff) < 10 ? Color.green :
                            percentFromPerfect < 0.5 ? Color.yellow : Color.red
                            HStack {
                                Rectangle()
                                    .fill(.clear)
                                    .frame(width: leftOffset, height: 100)
                                    .cornerRadius(2)

                                Rectangle()
                                    .fill(indicatorColor)
                                    .frame(width: 6, height: 100)
                                    .cornerRadius(3)
                                Rectangle()
                                    .fill(.clear)
                                    .frame(width: rightOffset, height: 100)
                                    .cornerRadius(2)
                            }
                            .frame(width: geometry.size.width)
                        }
                    }.frame(maxHeight: 100)
                }
//                TunerView(isOffScale: $isOffScale, currentlyLitSegment: $segment)
                
                Spacer()
            }
        }
    }
    
    func reset() {
        timer?.invalidate()
        timer = nil
//        tunerView.showLowAmplitude()
    }
    
    func tunerTimerFired(frequency: Double, note: Note, distance: Double, amplitude: Double) {
        if amplitude < 0.04 {
            return
        }
        
        if timer != nil {
            timer?.invalidate()
            timer = nil
        }
        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: false)  { timer in
            reset()
        }
        
        
        if prefsManager.automaticModeOn {
            setPitchForAutomaticMode(frequency: note.frequency + distance)
        }
        
        let targetDiff = frequency - tuningNotes[targetPitch].frequency


        let cents = abs(1200.0 * log2(tuningNotes[targetPitch].frequency / frequency))

        if cents > maxDiff && targetDiff < 0 {
            isOffScale = -1
            return
        } else if cents > maxDiff && targetDiff > 0 {
            isOffScale = 1
            return
        }
        isOffScale = 0

        
        if cents < 5 {
            segment = 0
        } else if cents < 12 {
            segment = 1 * (targetDiff < 0 ? -1 : 1)
        } else if cents < 21 {
            segment = 2 * (targetDiff < 0 ? -1 : 1)
        } else if cents < 32 {
            segment = 3 * (targetDiff < 0 ? -1 : 1)
        } else if cents < 45 {
            segment = 4 * (targetDiff < 0 ? -1 : 1)
        } else if cents < 60 {
            segment = (targetDiff < 0 ? -1 : 1)
        }
    }
    
    func setTuning() {
        let tuningName = TuningName.init(rawValue: prefsManager.selectedTuningIndex)!
        
        tuningNotes.removeAll()
        tuningNotes.append(Tuning.ichiNoItoNote(for: tuningName))
        tuningNotes.append(Tuning.niNoItoNote(for: tuningName))
        tuningNotes.append(Tuning.sanNoItoNote(for: tuningName))
    }
    
    func setPitchForAutomaticMode(frequency: Double) {
        targetPitch = 2
        if frequency < tuningNotes[0].frequency { // ichi no ito
            targetPitch = 0
            return
        } else if frequency > tuningNotes[2].frequency { // ichi no ito
            targetPitch = 2
            return
        } else {
            let ichiDiff = abs(frequency - tuningNotes[0].frequency)
            let niDiff = abs(frequency - tuningNotes[1].frequency)
            let sanDiff = abs(frequency - tuningNotes[2].frequency)
            if (ichiDiff < niDiff && ichiDiff < sanDiff) {
                targetPitch = 0
            } else if (niDiff < ichiDiff && niDiff < sanDiff) {
                targetPitch = 1
            } else {
                targetPitch = 2
            }
        }
    }
    
}

#Preview {
    ContentView()
}

struct TunerView: View {
    var redColor = Color(hex: 0xEF0013)
    var darkRedColor = Color(hex: 0xC5000D)
    var yellowColor = Color(hex: 0xF2EE00)
    var darkYellowColor = Color(hex: 0xB0B900)
    var orangeColor = Color(hex: 0xF5CD00)
    var darkOrangeColor = Color(hex: 0xB19400)
    var greenColor = Color(hex: 0x00E600)
    var darkGreenColor = Color(hex: 0x009e00)
    
    @Binding var isOffScale: Int
    @Binding var currentlyLitSegment: Int

    @State private var leftSegment0Color = Color.primary
    @State private var leftSegment1Color = Color.primary
    @State private var leftSegment2Color = Color.primary
    @State private var leftSegment3Color = Color.primary
    @State private var leftSegment4Color = Color.primary
    @State private var rightSegment0Color = Color.primary
    @State private var rightSegment1Color = Color.primary
    @State private var rightSegment2Color = Color.primary
    @State private var rightSegment3Color = Color.primary
    @State private var rightSegment4Color = Color.primary
    @State private var centerSegmentColor = Color.primary

    let backgroundGray = 0.5
    var body: some View {
        ZStack {
            Image("tuner-bg-wood")
                .renderingMode(.template)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .padding(.horizontal, 10)
                .padding(.bottom, 40)
                .foregroundColor(Color(hex: 0x444444))
            HStack(alignment: .center, content: {
                Image("bar_left")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(0.35, contentMode: .fit)
                    .foregroundColor(getColorForSegment(segment: -5))
                Image("bar_left")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(0.35, contentMode: .fit)
                    .foregroundColor(getColorForSegment(segment: -4))
                Image("bar_left")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(0.35, contentMode: .fit)
                    .foregroundColor(getColorForSegment(segment: -3))
                Image("bar_left")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(0.35, contentMode: .fit)
                    .foregroundColor(getColorForSegment(segment: -2))
                Image("bar_left")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(0.35, contentMode: .fit)
                    .foregroundColor(getColorForSegment(segment: -1))
                Image("bar_center")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(1.0, contentMode: ContentMode.fit)
                    .containerRelativeFrame(.horizontal) { size, axis in
                        size * 0.2
                    }
                    .foregroundColor(getColorForSegment(segment: 0))
                Image("bar_right")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(0.35, contentMode: .fit)
                    .foregroundColor(getColorForSegment(segment: 1))
                Image("bar_right")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(0.35, contentMode: .fit)
                    .foregroundColor(getColorForSegment(segment: 2))
                Image("bar_right")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(0.35, contentMode: .fit)
                    .foregroundColor(getColorForSegment(segment: 3))
                Image("bar_right")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(0.35, contentMode: .fit)
                    .foregroundColor(getColorForSegment(segment: 4))
                Image("bar_right")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(0.35, contentMode: .fit)
                    .foregroundColor(getColorForSegment(segment: 5))
            })
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
            .containerRelativeFrame(.horizontal) { size, axis in
                size
        }
        }
    }
    
    func getColorForSegment(segment: Int) -> Color {
        let numberOfLitIndicators = 5 - abs(currentlyLitSegment)
        print("numberOfLitIndicators = \(numberOfLitIndicators)")

        if numberOfLitIndicators == 5 {
            return greenColor
        } else if numberOfLitIndicators == 0 {
            if (segment == 0) {
                return darkYellowColor
            }
            if (segment > 0 && currentlyLitSegment > 0 || segment < 0 && currentlyLitSegment < 0) {
                switch abs(segment) {
                case 1, 2, 3, 4:
                    return darkYellowColor
                default:
                    return yellowColor
                }
            }
        } else if numberOfLitIndicators == 1 {
            if (segment == 0) {
                return darkYellowColor
            }
            if (segment > 0 && currentlyLitSegment > 0 || segment < 0 && currentlyLitSegment < 0) {
                switch abs(segment) {
                case 1, 2, 3:
                    return darkYellowColor
                default:
                    return yellowColor
                }
            }
        } else if numberOfLitIndicators == 2 {
            if (segment == 0) {
                return darkYellowColor
            }
            if (segment > 0 && currentlyLitSegment > 0 || segment < 0 && currentlyLitSegment < 0) {
                switch abs(segment) {
                case 1, 2:
                    return darkYellowColor
                default:
                    return orangeColor
                }
            }
        } else if numberOfLitIndicators == 3 {
            if (segment == 0) {
                return darkOrangeColor
            }
            if (segment > 0 && currentlyLitSegment > 0 || segment < 0 && currentlyLitSegment < 0) {
                switch abs(segment) {
                case 1:
                    return darkOrangeColor
                default:
                    return orangeColor
                }
            }
        } else if numberOfLitIndicators == 4 {
            if (segment == 0) {
                return darkOrangeColor
            }
            if (segment > 0 && currentlyLitSegment > 0 || segment < 0 && currentlyLitSegment < 0) {
                return orangeColor
            }
        }
        return darkRedColor
    }
}


