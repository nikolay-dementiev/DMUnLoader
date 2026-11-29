//
//  DMUnLoader
//
//  Created by Mykola Dementiev
//

import SwiftUI

extension View {
    /// Sets the foreground style to `style`, or leaves the view as it is when `style` is `nil`.
    /// `style ?? .primary` is not the same: it sets a style where this leaves the one that the
    /// view inherits.
    @ViewBuilder
    func foregroundStyleIfPresent<S>(_ style: S?) -> some View where S: ShapeStyle {
        if let style {
            self.foregroundStyle(style)
        } else {
            self
        }
    }
}
