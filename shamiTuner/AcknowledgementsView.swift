//
//  AcknowledgementsView.swift
//  shamiTuner
//
//  Created by Chris Stoffel on 3/9/24.
//

import SwiftUI

struct AcknowledgementsView: View {
    var body: some View {
        VStack(alignment: .leading) {
            HStack{
                Text("Special Thanks")
                    .font(.title2)
                    .bold()
                    .padding(.bottom, 5)
                Spacer()
            }
            Text("Many thanks to the bachido community for support and encouragement in all things shamisen.")
                .padding(.bottom, 20)
            Text("Startup screen image and icon created by Alessandro Zecca.")
                .padding(.bottom, 20)
            
            HStack{
                Text("AudioKit")
                    .font(.title2)
                    .bold()
                    .padding(.bottom, 5)
                Spacer()
            }
            Text("shamiTuner uses AudioKit for audio processing")
                .padding(.bottom, 20)
            
            Spacer()
        }
        .padding()
    }
}

#Preview {
    AcknowledgementsView()
}
