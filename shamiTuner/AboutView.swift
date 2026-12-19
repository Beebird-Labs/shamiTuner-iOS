//
//  AboutView.swift
//  shamiTuner
//
//  Created by Chris Stoffel on 3/9/24.
//

import SwiftUI

struct AboutView: View {
    var body: some View {
            VStack {
                Image("logo")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .padding(.top, 10)
                    .padding(.bottom, 80)
                    .padding(.horizontal, 20)
                    .foregroundStyle(Color.ink)
                Spacer()
                Text("Created by")
                    .font(.title2)
                    .padding(.bottom, -20)
                Image("beebird")
                    .renderingMode(.template)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .padding(.bottom, -20)
                    .padding(.horizontal, 20)
                    .foregroundStyle(Color.ink)
                Text("© 2026")
                    .padding(.bottom, 4)
                Text(Bundle.main.versionDescription)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                    .accessibilityIdentifier("appVersion")
                    .padding(.bottom, 10)
            }
            .paperBackground()
            .safeAreaPadding(.bottom)
            
    }
}

extension Bundle {
    /// "Version 1.2.3 (45)" from CFBundleShortVersionString / CFBundleVersion,
    /// which Xcode fills in from MARKETING_VERSION / CURRENT_PROJECT_VERSION.
    var versionDescription: String {
        let version = infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let build = infoDictionary?["CFBundleVersion"] as? String ?? "?"
        return String(localized: "Version \(version) (\(build))")
    }
}

#Preview {
    AboutView()
}
