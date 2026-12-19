//
//  PositionsView.swift
//  shamiTuner
//
//  Created by Chris Stoffel on 3/9/24.
//

import SwiftUI

struct PositionsView: View {
    @State private var positionIndex = 0
    @State private var meter = TuningMeter.silent
    @State private var showTips = true

    private let tuner = Tuner.shared
    private let fingerPositions = FingerPosition.all

    /// Target for the current position, transposed to the current pitch of ichi no ito.
    private var targetNote: Note {
        fingerPositions[positionIndex].note(base: Tuning.currentBaseNote)
    }
        
    var body: some View {
        GeometryReader { geo in
            if isLandscapeLayout(geo.size) {
                LandscapeSplit {
                    VStack(spacing: 0) {
                        positionLabel
                        nextButton
                    }
                } end: { scale in
                    TunerView(noteName: "", meter: meter, status: tuner.status, scale: scale)
                }
            } else {
                VStack {
                    Image("logo")
                        .renderingMode(.template)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .padding(.horizontal, 60)
                        .padding(.top, 8)
                        .foregroundStyle(Color.ink)
                    Spacer()
                    positionLabel
                    TunerView(noteName: "", meter: meter, status: tuner.status)
                    Spacer()
                    nextButton
                    Spacer()
                }
                .readableColumn()
            }
        }
        .overlay(alignment: .topTrailing) {
            Button {
                showTips = true
            } label: {
                Image(systemName: "questionmark.circle")
                    .font(.title2)
                    .foregroundStyle(Color.ink)
            }
            .padding(16)
            .accessibilityLabel("Show finger position tutorial")
        }
        .paperBackground()
        .onChange(of: tuner.reading) { _, reading in
            tunerUpdated(reading)
        }
        .onChange(of: positionIndex) { _, _ in
            tunerUpdated(tuner.reading)
        }
        .overlay {
            if showTips {
                Color.black.opacity(0.8)
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .onTapGesture {
                        showTips.toggle()
                        
                    }
                FingerPositionTutorial { showTips = false }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(), value: showTips)
        // Hide the tab bar while the tutorial is up.
        .toolbarVisibility(showTips ? .hidden : .visible, for: .tabBar)
    }
    
    private var positionLabel: some View {
        Text("Position Name: \"\(fingerPositions[positionIndex].position)\"\nNote: \(targetNote.description)")
            .font(.system(size: 28, design: .serif))
            .foregroundStyle(Color.ink)
            .padding(20)
            .multilineTextAlignment(.center)
    }

    private var nextButton: some View {
        Button {
            if positionIndex + 1 >= fingerPositions.count {
                positionIndex = 0
            } else {
                positionIndex += 1
            }
        } label: {
            Text(positionIndex + 1 >= fingerPositions.count ? "Start over" : "Next")
                .font(.system(size: 20, weight: .medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .foregroundStyle(Color.paper)
        }
        .modernButtonStyle(prominent: true)
        .tint(.ink)
        .padding(20)
    }

    func tunerUpdated(_ reading: TunerReading) {
        meter = TuningMeter(reading: reading, target: targetNote)
    }
}

#Preview {
    PositionsView()
}
