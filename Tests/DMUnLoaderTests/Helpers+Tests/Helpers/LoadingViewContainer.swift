//
//  DMUnLoader
//
//  Created by Mykola Dementiev
//

import SwiftUI
import DMUnLoader

/// The card of the standard look over the dim of the HUD, for pictures of the library's views in
/// that look: the content reads it from the environment.
struct LoadingViewContainer<Content: View>: View {
    @ViewBuilder var overlayView: Content
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.2)
                .ignoresSafeArea()
            
            overlayView
                .padding(15)
                .background(Color.gray.opacity(0.8))
                .cornerRadius(10)
                .scaleEffect(1)
                .padding(15)
        }
        .environment(\.hudAppearance, .standard)
    }
}
