//
//  ContentView.swift
//  shamiTuner
//
//  Created by Chris Stoffel on 3/9/24.
//

import SwiftUI

struct ContentView: View {
    @State private var selectedStringIndex = 0
    @State private var meter = TuningMeter.silent
    @State private var autoSelector = AutoStringSelector()
    private let tuner = Tuner.shared
    @Bindable private var prefsManager = UserPreferencesManager.manager
    
    
    func tuningNoteForString(string: Int) -> Note {
        Tuning.current[min(max(string, 0), 2)]
    }
    
    var body: some View {
        GeometryReader { geo in
            if isLandscapeLayout(geo.size) {
                landscapeLayout
            } else {
                portraitLayout
                    .readableColumn()
            }
        }
        .paperBackground()
        .onChange(of: tuner.reading) { _, reading in
            tunerUpdated(reading)
        }
        .onChange(of: selectedStringIndex) { _, _ in
            tunerUpdated(tuner.reading)
        }
        .onChange(of: prefsManager.automaticModeOn) { _, _ in
            autoSelector.reset()
        }
    }
    
    private var portraitLayout: some View {
        VStack(spacing: 0) {
            Image("logo")
                .renderingMode(.template)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .padding(.horizontal, 60)
                .padding(.top, 8)
                .foregroundStyle(Color.ink)
            Spacer(minLength: 12)
            stringPicker
                .padding(.horizontal, 24)
            saoView
                .padding(.top, 20)
                .padding(.horizontal, 16)
            autoModeToggle
                .padding(.horizontal, 24)
                .padding(.top, 12)
            Spacer(minLength: 8)
            tunerView
            Spacer(minLength: 24)
        }
    }

    /// A wide iPad: the logo on top, string controls on the left and the meter on the right.
    private var landscapeLayout: some View {
        LandscapeSplit {
            VStack(spacing: 0) {
                stringPicker
                saoView.padding(.top, 16)
                autoModeToggle.padding(.top, 8)
            }
        } end: { scale in
            TunerView(noteName: noteName,
                      frequency: tuningNoteForString(string: selectedStringIndex).frequency,
                      meter: meter,
                      status: tuner.status,
                      showsReadout: true,
                      scale: scale)
        }
    }

    private var stringPicker: some View {
        StringSegmentedControl(titles: ShamisenString.japaneseNames,
                               subtitles: AppLocale.showRomaji ? ShamisenString.romanizedNames : [],
                               selection: $selectedStringIndex)
    }

    private var autoModeToggle: some View {
        HStack {
            Spacer()
            Text("Auto Mode")
                .foregroundStyle(Color.ink)
            Toggle("Auto Mode", isOn: $prefsManager.automaticModeOn)
                .labelsHidden()
                .tint(.ink)
        }
    }

    private var tunerView: some View {
        TunerView(noteName: noteName,
                  frequency: tuningNoteForString(string: selectedStringIndex).frequency,
                  meter: meter,
                  status: tuner.status,
                  showsReadout: true)
    }

    private var saoView: some View {
        ZStack {
            Image("sao")
                .resizable()
                .aspectRatio(contentMode: .fit)
            VStack {
                ForEach(0..<3) { index in
                    if index > 0 { Spacer() }
                    ZStack {
                        Image(["ichi-no-ito", "ni-no-ito", "san-no-ito"][index])
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                        Color.black.frame(height: 40).opacity(0.01)
                            .onTapGesture {
                                withAnimation(.snappy) { selectedStringIndex = index }
                            }
                    }
                }
            }
            VStack {
                ForEach(0..<3) { index in
                    if index > 0 { Spacer() }
                    Color.black.frame(height: 6)
                        .opacity(selectedStringIndex == index ? 0.01 : 0.5)
                        .padding(.vertical, 17)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .clipShape(.rect(cornerRadius: 4))
        .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
    }

    func tunerUpdated(_ reading: TunerReading) {
        guard !reading.isSilence else {
            meter = .silent
            autoSelector.reset()
            return
        }
        // Pick the string first so the meter is measured against the right target.
        if prefsManager.automaticModeOn {
            let targets = Tuning.current.map(\.frequency)
            if let index = autoSelector.update(frequency: reading.frequency,
                                               targets: targets,
                                               current: selectedStringIndex) {
                withAnimation(.snappy) { selectedStringIndex = index }
            }
        }
        meter = TuningMeter(reading: reading, target: tuningNoteForString(string: selectedStringIndex))
    }

    var noteName: String {
        tuningNoteForString(string: selectedStringIndex).description
    }
}

struct TunerView : View {
    var noteName: String
    var frequency: Double? = nil
    var meter: TuningMeter
    var status: Tuner.Status = .listening
    /// True on the tuner tab, which shows the note and frequency on one line below the meter.
    var showsReadout = false
    /// 1 on iPhone; larger when a wide iPad gives the meter more room.
    var scale: CGFloat = 1
    @Bindable private var prefsManager = UserPreferencesManager.manager
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        VStack(spacing: 4) {
            hint
                .font(.callout)
                .foregroundStyle(Color.ink.opacity(0.75))
                .multilineTextAlignment(.center)
                .frame(minHeight: 44 * scale)
            meterView
                .padding(.horizontal, 16)
                .padding(.top, 8)
            if showsReadout { readout.padding(.top, 15) }
        }
    }

    @ViewBuilder private var meterView: some View {
        let meter = ArcMeter(percent: meter.percent, isInTune: meter.isInTune)
        if scale > 1 {
            // Drawn at phone size, then enlarged to the room a wide iPad has.
            meter
                .frame(width: 420, height: 170)
                .scaleEffect(scale)
                .frame(width: 420 * scale, height: 170 * scale)
        } else {
            // The arc's radius grows with width, so cap the width to keep it inside its height.
            meter
                .frame(maxWidth: 420)
                .frame(height: 170)
        }
    }

    /// The target note and, if turned on in Settings, its frequency, on one line.
    private var readout: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if !noteName.isEmpty {
                // Larger where there is room, as on iPad.
                Text(noteName)
                    .font(.system(size: (sizeClass == .regular ? 115 : 96) * scale, weight: .regular, design: .serif))
                    .foregroundStyle(Color.ink)
                    .contentTransition(.numericText())
            }
            if let frequency, prefsManager.showFrequency {
                Text(String(format: "(%.2f Hz)", frequency))
                    .font(scale > 1 ? .title2 : .title3)
                    .monospacedDigit()
                    .foregroundStyle(Color.ink)
            }
        }
    }

    /// One line under the note: mic problems, or the heard note when it is beyond the meter's range.
    @ViewBuilder private var hint: some View {
        switch status {
        case .permissionDenied:
            Text("Microphone access is off. Turn it on in Settings.")
        case .unavailable(let message):
            Text(message)
        case .idle, .listening:
            if meter.isFarOff, let cents = meter.cents, let heard = meter.heardNote {
                VStack(spacing: 2) {
                    Label("Hearing \(heard.nameWithOctave)",
                          systemImage: cents < 0 ? "arrow.up" : "arrow.down")
                    Text(cents < 0 ? LocalizedStringKey("Tune up (tighten the itomaki)")
                                   : LocalizedStringKey("Tune down (loosen the itomaki)"))
                }
            } else {
                Text(" ")
            }
        }
    }
}

/// Segmented picker for the three strings: outlined in ink, with the selection filled in ink.
struct StringSegmentedControl: View {
    let titles: [String]
    var subtitles: [String] = []
    @Binding var selection: Int
    @Namespace private var namespace

    private let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)

    var body: some View {
        HStack(spacing: 0) {
            ForEach(titles.indices, id: \.self) { index in
                if index > 0 {
                    Rectangle()
                        .fill(Color.ink.opacity(0.6))
                        .frame(width: 1, height: 28)
                        .opacity(selection == index || selection == index - 1 ? 0 : 1)
                }
                Button {
                    withAnimation(.snappy(duration: 0.25)) { selection = index }
                } label: {
                    VStack(spacing: 1) {
                        Text(titles[index])
                            .font(.system(size: 17, weight: .medium))
                        if subtitles.indices.contains(index) {
                            Text(subtitles[index])
                                .font(.system(size: 12))
                                .opacity(0.8)
                        }
                    }
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(selection == index ? Color.paper : Color.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, subtitles.isEmpty ? 12 : 8)
                        .background {
                            if selection == index {
                                shape
                                    .fill(Color.ink)
                                    .matchedGeometryEffect(id: "selection", in: namespace)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == index ? .isSelected : [])
            }
        }
        .overlay(shape.stroke(Color.ink, lineWidth: 1.5))
    }
}

/// Arc-shaped cents meter: radial ticks over a thin arc, flat on the left, sharp on the right.
struct ArcMeter: View {
    /// -1 (flat) ... 1 (sharp)
    var percent: Double
    var isInTune: Bool

    private let maxAngle = 48.0          // degrees either side of vertical
    private let ticksPerSide = 6
    private let tickLength: CGFloat = 38
    private let arcGap: CGFloat = 14

    var body: some View {
        GeometryReader { geo in
            let g = geometry(in: geo.size)
            let needleColor: Color = isInTune ? .matcha : .ink
            ZStack {
                Canvas { context, _ in
                    for i in -ticksPerSide...ticksPerSide where i != 0 {
                        let angle = Double(i) / Double(ticksPerSide) * maxAngle
                        var tick = Path()
                        tick.move(to: point(g.center, g.radius, angle))
                        tick.addLine(to: point(g.center, g.radius - tickLength, angle))
                        context.stroke(tick, with: .color(.ink),
                                       style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    }
                    var arc = Path()
                    arc.addArc(center: g.center, radius: g.arcRadius,
                               startAngle: .degrees(-90 - maxAngle - 2),
                               endAngle: .degrees(-90 + maxAngle + 2), clockwise: false)
                    context.stroke(arc, with: .color(.ink), lineWidth: 1.5)
                }

                // Fixed center "in tune" marker
                NeedleShape(angle: 0, center: g.center,
                            outerRadius: g.radius + 14, innerRadius: g.arcRadius - 12)
                    .stroke(needleColor, style: StrokeStyle(lineWidth: isInTune ? 11 : 4.5, lineCap: .round))
                    .shadow(color: needleColor.opacity(isInTune ? 0.6 : 0.3), radius: isInTune ? 14 : 8)
                // Moving needle
                NeedleShape(angle: needleAngle, center: g.center,
                            outerRadius: g.radius, innerRadius: g.arcRadius - 60)
                    .stroke(needleColor, style: StrokeStyle(lineWidth: 2, lineCap: .round))

                Text("♭")
                    .position(point(g.center, g.arcRadius - 4, -maxAngle - 6))
                Text("♯")
                    .position(point(g.center, g.arcRadius - 4, maxAngle + 6))
            }
            .font(.system(size: 34, weight: .regular, design: .serif))
            .foregroundStyle(Color.ink)
            .animation(.interpolatingSpring(stiffness: 120, damping: 16), value: percent)
            .animation(.easeInOut(duration: 0.2), value: isInTune)
        }
        .accessibilityElement()
        .accessibilityLabel("Tuning meter")
        .accessibilityValue(isInTune ? LocalizedStringKey("In tune")
                            : percent < 0 ? LocalizedStringKey("Flat") : LocalizedStringKey("Sharp"))
    }

    private var needleAngle: Double {
        min(max(percent, -1), 1) * maxAngle
    }

    private struct MeterGeometry {
        var center: CGPoint
        var radius: CGFloat
        var arcRadius: CGFloat
    }

    private func geometry(in size: CGSize) -> MeterGeometry {
        let halfSpan = size.width / 2 - 24
        let radius = halfSpan / sin(maxAngle * .pi / 180)
        let top: CGFloat = 16
        return MeterGeometry(center: CGPoint(x: size.width / 2, y: top + radius),
                             radius: radius,
                             arcRadius: radius - tickLength - arcGap)
    }

    /// Point at `radius` from `center`, `angle` degrees clockwise from straight up.
    private func point(_ center: CGPoint, _ radius: CGFloat, _ angle: Double) -> CGPoint {
        let rad = angle * .pi / 180
        return CGPoint(x: center.x + radius * sin(rad), y: center.y - radius * cos(rad))
    }
}

/// A radial line segment that animates by angle.
nonisolated struct NeedleShape: Shape {
    var angle: Double
    var center: CGPoint
    var outerRadius: CGFloat
    var innerRadius: CGFloat

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let rad = angle * .pi / 180
        var path = Path()
        path.move(to: CGPoint(x: center.x + outerRadius * sin(rad), y: center.y - outerRadius * cos(rad)))
        path.addLine(to: CGPoint(x: center.x + innerRadius * sin(rad), y: center.y - innerRadius * cos(rad)))
        return path
    }
}

#Preview {
    ContentView()
}



