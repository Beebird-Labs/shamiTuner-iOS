//
//  LandscapeSplit.swift
//  shamiTuner
//

import SwiftUI

/// Whether a window is wide enough, and wider than tall, for `LandscapeSplit`.
/// False on iPhone (locked to portrait) and in narrow iPad split-screen windows.
func isLandscapeLayout(_ size: CGSize) -> Bool {
    size.width > size.height && size.width >= 700
}

/// A wide iPad: the logo centered across the top, then two equal columns side by side,
/// filling the space below it. `end` is given a scale (1 is the phone size) to enlarge the meter.
struct LandscapeSplit<Start: View, End: View>: View {
    var columnMaxWidth: CGFloat = 600
    var gap: CGFloat = 56
    @ViewBuilder var start: () -> Start
    @ViewBuilder var end: (CGFloat) -> End

    var body: some View {
        GeometryReader { geo in
            let columnWidth = min(columnMaxWidth, (geo.size.width - gap - 48) / 2)
            // The meter is 420pt wide at scale 1; grow it with the column, but not past what fits in height.
            let scale = min(columnWidth / 420, max(1, (geo.size.height - 330) / 400))
            VStack(spacing: 0) {
                Image("logo")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: 520)
                    .padding(.top, 8)
                    .foregroundStyle(Color.ink)
                Spacer(minLength: 8).frame(maxHeight: 40)
                HStack(spacing: gap) {
                    start().frame(width: columnWidth)
                    end(scale).frame(width: columnWidth)
                }
                Spacer(minLength: 24)
            }
            .frame(maxWidth: .infinity)
        }
    }
}
