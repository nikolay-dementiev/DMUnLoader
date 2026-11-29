//
//  DMUnLoader
//
//  Created by Mykola Dementiev
//

import SwiftUI

struct PreviewRenderOwner<Content: View>: View {
    private let appearance: DMHUDAppearance
    @ViewBuilder let content: Content

    init(appearance: DMHUDAppearance = .accessible, _ content: () -> Content) {
        self.appearance = appearance
        self.content = content()
    }

    var body: some View {
        Group {
            content
        }
        .padding(15)
        .background(appearance.cardBackground(isShown: true, reducesTransparency: false))
        .cornerRadius(10)
        .padding(15)
        .environment(\.hudAppearance, appearance)
    }
}
