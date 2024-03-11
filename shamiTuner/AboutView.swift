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
                    .padding(40)
                    .foregroundColor(.primary)
                Text("© 2024 bee bird studio")
                    .padding(.bottom, 20)
                NavigationLink(destination: AcknowledgementsView()) {
                    Text("Acknowledgements")
                }
                Spacer()
            }
            Spacer()
    }
}

#Preview {
    AboutView()
}
