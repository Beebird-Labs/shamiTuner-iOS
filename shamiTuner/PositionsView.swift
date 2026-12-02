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
        ZStack {
            VStack {
                Image("logo")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .padding(.horizontal, 60)
                    .padding(.top, 8)
                    .foregroundStyle(Color.ink)
                Spacer()
                Text("Position Name: \"\(fingerPositions[positionIndex].position)\" \nNote: \(targetNote.description)")
                    .font(.system(size: 28, design: .serif))
                    .foregroundStyle(Color.ink)
                    .padding(20)
                    .multilineTextAlignment(.center)
                TunerView(noteName: "", meter: meter, status: tuner.status)
                Spacer()
                Button {
                    if  positionIndex + 1 >= fingerPositions.count {
                        positionIndex = 0
                    } else {
                        positionIndex += 1
                    }
                } label: {
                    Text(positionIndex + 1 >= fingerPositions.count ? "start over" : "next")
                        .font(.system(size: 20, weight: .medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .foregroundStyle(Color.paper)
                }
                .modernButtonStyle(prominent: true)
                .tint(.ink)
                .padding(20)
                Spacer()
            }
            .readableColumn()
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
                cardView
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(), value: showTips)
    }
    
    func tunerUpdated(_ reading: TunerReading) {
        meter = TuningMeter(reading: reading, target: targetNote)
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
position on the neck of your shamisen. You can then mark the finger positions with tape or make your own homemade fujaku strip. We'll use the ichi-no-ito (thickest string) for this exercise. \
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
        .cardBackground()
        .padding(8)
        .frame(maxWidth: 600)
        .overlay(alignment: .top) {
            Image("three_fingers")
                .renderingMode(.template)
                .resizable()
                .frame(width: 60, height: 60)
                .clipShape(.rect(cornerRadius: 15))
                .padding(6)
                .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .offset(y: -30)
                .foregroundStyle(Color(uiColor: .systemBackground))
        }
        
    }
}


