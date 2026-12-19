//
//  FingerPositionTutorial.swift
//  shamiTuner
//
//  Short animated walkthrough of finger position mode: pluck the open
//  ichi no ito (position 0), then slide down the neck and mark positions 1–3.
//

import SwiftUI

struct FingerPositionTutorial: View {
    /// Called when the person skips or finishes the tutorial.
    var onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var sizeClass

    /// Larger type on iPad (regular width), where the card has room for it.
    private var isLarge: Bool { sizeClass == .regular }

    @State private var step = 0
    /// Position the finger marker sits on; nil while plucking the open string.
    @State private var fingerY: CGFloat?
    @State private var markerVisible = false
    /// Positions already found and marked on the neck.
    @State private var marked: [Int] = []
    @State private var matched = false
    @State private var pluckDate: Date?
    @State private var showContinue = false

    private let labels = FingerPosition.all.map(\.position)
    /// Open string, positions 1–3, then "continue down the neck".
    private static let stepCount = 5
    private var isLastStep: Bool { step == Self.stepCount - 1 }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Finger Position Mode")
                    .font(.system(isLarge ? .largeTitle : .title2, design: .rounded).bold())
                Spacer()
                Button("Skip", action: onDone)
                    .font(.system(isLarge ? .title3 : .body, design: .rounded).weight(.semibold))
                    .modernButtonStyle()
                    .tint(.ink)
                    .accessibilityHint("Closes the tutorial")
            }

            NeckIllustration(fingerY: fingerY,
                             markerVisible: markerVisible,
                             marked: marked,
                             matched: matched,
                             pluckDate: reduceMotion ? nil : pluckDate,
                             showContinue: showContinue,
                             labels: labels)
                .frame(height: NeckIllustration.height)
                .accessibilityHidden(true)

            Text(caption)
                .font(.system(isLarge ? .title2 : .body, design: .serif))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: isLarge ? 120 : 72, alignment: .top)
                .contentTransition(.opacity)
                .animation(.easeInOut, value: step)

            HStack(spacing: 6) {
                ForEach(0..<Self.stepCount, id: \.self) { index in
                    Circle()
                        .fill(Color.ink.opacity(index == step ? 0.9 : 0.25))
                        .frame(width: 7, height: 7)
                }
            }
            .animation(.easeInOut, value: step)
            .accessibilityElement()
            .accessibilityLabel("Step \(step + 1) of \(Self.stepCount)")

            HStack(spacing: 12) {
                // No Previous on the first step.
                if step > 0 {
                    Button {
                        step = max(step - 1, 0)
                    } label: {
                        Label("Previous", systemImage: "chevron.left")
                            .font(isLarge ? .title3 : .body)
                            .padding(.horizontal, 4)
                    }
                    .modernButtonStyle()
                    .tint(.ink)
                    .transition(.opacity)
                }

                Button {
                    if isLastStep { onDone() } else { step += 1 }
                } label: {
                    Text(isLastStep ? "Let's go" : "Next")
                        .font(.system(isLarge ? .title3 : .body).weight(.medium))
                        .padding(.horizontal, 12)
                        .foregroundStyle(Color.paper)
                }
                .modernButtonStyle(prominent: true)
                .tint(.ink)
            }
            .animation(.spring(duration: 0.3), value: step == 0)
        }
        .foregroundStyle(Color.ink)
        .padding(16)
        .cardBackground()
        .padding(8)
        .frame(maxWidth: isLarge ? 760 : 600)
        .task(id: step) { await play(step) }
    }

    private var caption: String {
        switch step {
        case 0:
            return String(localized: "For position \(labels[0]), the open string, pluck the ichi-no-ito (thickest string) and adjust the itomaki until it is in tune. Then tap Next to continue finding the other positions. This is the last time you will turn the itomaki! Once you are in tune, don't turn it again during this process.")
        case 1:
            return String(localized: "Press the ichi-no-ito with your index finger and slide down the neck, plucking as you go, until the string is in tune again. Mark this as position \(labels[1]) and tap Next.")
        case 2, 3:
            return String(localized: "Keep sliding and plucking until the string is in tune again. Mark this as position \(labels[step]) and tap Next.")
        default:
            return String(localized: "Continue down the neck, marking each position. Remember, don't turn the itomaki after position \(labels[0])!")
        }
    }

    // MARK: - Steps

    /// Sets the neck to where the previous step left it, then animates this step.
    private func play(_ step: Int) async {
        // Starting state for this step, set without animation.
        marked = Array(0..<min(step, 4))
        matched = false
        pluckDate = nil
        showContinue = false
        switch step {
        case 0:
            fingerY = nil
            markerVisible = false
        case 1:
            fingerY = NeckIllustration.y(for: 0) + 10
            markerVisible = true
        default:
            fingerY = NeckIllustration.y(for: step - 1)
            markerVisible = true
        }

        if step == 0 {
            // Pluck the open string.
            guard await pause(0.5) else { return }
            pluckDate = .now
            guard await pause(1.2) else { return }
            withAnimation(.spring(duration: 0.4)) {
                matched = true
                marked = [0]
            }
        } else if step <= 3 {
            // Slide down, pluck, match, mark.
            guard await pause(0.4) else { return }
            let target = NeckIllustration.y(for: step)
            if reduceMotion {
                fingerY = target
            } else {
                // Slide a little past the spot, then settle back onto it.
                withAnimation(.easeInOut(duration: 1.1)) { fingerY = target + 9 }
                guard await pause(1.1) else { return }
                withAnimation(.easeInOut(duration: 0.5)) { fingerY = target }
                guard await pause(0.5) else { return }
            }
            pluckDate = .now
            guard await pause(1.0) else { return }
            withAnimation(.spring(duration: 0.4)) {
                matched = true
                marked.append(step)
            }
        } else {
            // Continue down the neck.
            withAnimation(.easeInOut(duration: 0.6)) { showContinue = true }
            if !reduceMotion {
                withAnimation(.easeInOut(duration: 2.2)) { fingerY = NeckIllustration.y(for: 8) }
            }
            guard await pause(1.6) else { return }
            withAnimation(.easeOut(duration: 0.6)) { markerVisible = false }
        }
    }

    /// Sleeps for `seconds`; returns false if the step changed or the tutorial closed.
    private func pause(_ seconds: Double) async -> Bool {
        try? await Task.sleep(for: .seconds(seconds))
        return !Task.isCancelled
    }
}

// MARK: - Neck drawing

/// A shamisen neck seen from the front, nut at the top, with the three strings.
private struct NeckIllustration: View {
    var fingerY: CGFloat?
    var markerVisible: Bool
    var marked: [Int]
    var matched: Bool
    var pluckDate: Date?
    var showContinue: Bool
    var labels: [String]

    static let height: CGFloat = 240
    static let neckWidth: CGFloat = 76
    static let nutY: CGFloat = 20
    /// Drawing scale length, chosen so positions 0–8 fit in the frame.
    static let scaleLength: CGFloat = 560

    /// Distance from the nut for an equal-tempered semitone step, like a real neck.
    static func y(for position: Int) -> CGFloat {
        nutY + scaleLength * (1 - pow(2, -CGFloat(position) / 12))
    }

    /// String x offsets from the neck's left edge: ichi, ni, san.
    private static let stringX: [CGFloat] = [19, 38, 57]
    private static let stringWidth: [CGFloat] = [3, 2, 1.3]

    private let wood = Color(red: 0.42, green: 0.22, blue: 0.14)
    private let woodLight = Color(red: 0.56, green: 0.32, blue: 0.20)
    private let silk = Color(red: 0.98, green: 0.92, blue: 0.70)

    var body: some View {
        GeometryReader { geo in
            let left = (geo.size.width - Self.neckWidth) / 2
            let ichiX = left + Self.stringX[0]

            ZStack(alignment: .topLeading) {
                TimelineView(.animation(paused: !isVibrating)) { timeline in
                    Canvas { context, size in
                        drawNeck(in: &context, size: size, left: left, now: timeline.date)
                    }
                }

                // Tape marks and position numbers for found positions.
                ForEach(marked, id: \.self) { position in
                    let y = Self.y(for: position)
                    if position > 0 {
                        Capsule()
                            .fill(Color.gold)
                            .frame(width: Self.neckWidth + 8, height: 4)
                            .position(x: left + Self.neckWidth / 2, y: y)
                            .transition(.scale(scale: 0.2).combined(with: .opacity))
                    }
                    positionLabel(position)
                        .position(x: left + Self.neckWidth + 34, y: y)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }

                // Faint marks further down the neck for "continue".
                if showContinue {
                    ForEach(4...8, id: \.self) { position in
                        let y = Self.y(for: position)
                        Capsule()
                            .fill(Color.gold.opacity(0.35))
                            .frame(width: Self.neckWidth + 8, height: 3)
                            .position(x: left + Self.neckWidth / 2, y: y)
                        Text(labels[position])
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundStyle(Color.ink.opacity(0.4))
                            .frame(width: 60, alignment: .leading)
                            .offset(x: 14)
                            .position(x: left + Self.neckWidth + 34, y: y)
                    }
                    Image(systemName: "arrow.down")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(Color.matcha)
                        .position(x: left - 30, y: Self.y(for: 6))
                        .symbolEffect(.bounce.down, options: .repeating)
                        .transition(.opacity)
                }

                // Finger marker on the ichi no ito.
                if let fingerY {
                    Circle()
                        .fill(Color.matcha)
                        .overlay(Circle().stroke(Color.paper, lineWidth: 2))
                        .frame(width: 22, height: 22)
                        .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
                        .position(x: ichiX, y: fingerY)
                        .opacity(markerVisible ? 1 : 0)
                }

                // "Open string" callout for position 0.
                if marked.isEmpty || (marked == [0] && fingerY == nil) {
                    Text("open")
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(Color.ink.opacity(0.6))
                        .position(x: left - 28, y: Self.nutY)
                }
            }
            .mask(
                LinearGradient(stops: [.init(color: .black, location: 0.8),
                                       .init(color: .clear, location: 1)],
                               startPoint: .top, endPoint: .bottom)
            )
        }
    }

    private func positionLabel(_ position: Int) -> some View {
        let isCurrent = matched && position == marked.last
        return HStack(spacing: 4) {
            Text(labels[position])
                .font(.system(.title3, design: .rounded).weight(.bold))
            if isCurrent {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Color.matcha)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .foregroundStyle(Color.ink)
        .frame(width: 60, alignment: .leading)
        .offset(x: 14)
    }

    private var isVibrating: Bool {
        guard let pluckDate else { return false }
        return Date.now.timeIntervalSince(pluckDate) < 1.6
    }

    private func drawNeck(in context: inout GraphicsContext, size: CGSize, left: CGFloat, now: Date) {
        let w = Self.neckWidth

        // Neck (sao).
        let neck = Path(roundedRect: CGRect(x: left, y: Self.nutY - 10, width: w, height: size.height),
                         cornerRadius: 4)
        context.fill(neck, with: .linearGradient(Gradient(colors: [wood, woodLight, wood]),
                                                 startPoint: CGPoint(x: left, y: 0),
                                                 endPoint: CGPoint(x: left + w, y: 0)))

        // Nut (kamigoma).
        let nut = Path(roundedRect: CGRect(x: left + 2, y: Self.nutY - 3, width: w - 4, height: 6), cornerRadius: 2)
        context.fill(nut, with: .color(silk.opacity(0.9)))

        // Strings. The ichi no ito vibrates from the finger (or nut) down after a pluck.
        let elapsed = pluckDate.map { now.timeIntervalSince($0) } ?? .infinity
        let amplitude = elapsed < 1.6 ? 3.5 * exp(-elapsed * 2.2) : 0
        for (i, offset) in Self.stringX.enumerated() {
            let x = left + offset
            var path = Path()
            if i == 0 && amplitude > 0.05 {
                let top = fingerY ?? Self.nutY
                path.move(to: CGPoint(x: x, y: Self.nutY))
                path.addLine(to: CGPoint(x: x, y: top))
                let length = size.height - top
                let phase = sin(elapsed * 2 * .pi * 14)
                var y = top
                while y <= size.height {
                    let shape = sin(.pi * (y - top) / max(length, 1))
                    path.addLine(to: CGPoint(x: x + amplitude * shape * phase, y: y))
                    y += 3
                }
            } else {
                path.move(to: CGPoint(x: x, y: Self.nutY))
                path.addLine(to: CGPoint(x: x, y: size.height))
            }
            context.stroke(path, with: .color(silk), lineWidth: Self.stringWidth[i])
        }

        // A little note floating up from the string after each pluck.
        if elapsed < 1.2 {
            let progress = elapsed / 1.2
            let note = Text("♪").font(.system(size: 22, weight: .bold)).foregroundColor(.matcha)
            context.opacity = 1 - progress
            context.draw(note, at: CGPoint(x: left - 22, y: size.height * 0.72 - 40 * progress))
            context.opacity = 1
        }
    }
}

#Preview {
    ZStack {
        Color.black.opacity(0.8).ignoresSafeArea()
        FingerPositionTutorial(onDone: {})
    }
}
