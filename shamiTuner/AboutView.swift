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
                    .padding(.bottom, 40)
                    .padding(.horizontal, 20)
                    .foregroundStyle(Color.ink)
                Text("© 2024 bee bird studio")
                    .padding(.bottom, 20)
                NavigationLink("Acknowledgements") {
                    AcknowledgementsView()
                }
                Spacer()
            }
            .frame(maxWidth: .infinity)
            .paperBackground()
    }
}

#Preview {
    AboutView()
}
