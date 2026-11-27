//
//  DMUnLoader
//
//  Created by Mykola Dementiev
//

import SwiftUI
import UIKit

/// How the HUD looks: the card it draws and the colours and layout of the library's own views.
///
/// A provider chooses it with `DMLoadingViewProvider.hudAppearance`, and the HUD draws the state
/// of that provider with it. ``accessible`` is the default everywhere; ``standard``, the look of
/// the 1.x releases, is an opt-in.
public struct DMHUDAppearance: Hashable, Sendable {
    package enum Kind: Hashable, Sendable {
        case standard
        case accessible
    }

    package let kind: Kind

    private init(kind: Kind) {
        self.kind = kind
    }

    /// The look of the 1.x releases, an opt-in: white text on a gray card of opacity 0.8, which is
    /// opaque under Reduce Transparency, and a loading view that takes at most half of its
    /// `frameGeometrySize`.
    ///
    /// That look does not reach a contrast of 4.5:1 and cuts the loading text at large
    /// accessibility text sizes; choose it only where the look of an app has to stay as it was.
    /// The settings types default to the colours of ``accessible``, so settings of your own that
    /// are shown in this look need the colours you want them to have.
    public static let standard = DMHUDAppearance(kind: .standard)

    /// The default look. The library's own views reach the contrast of the Web Content
    /// Accessibility Guidelines in it and keep their text visible at the largest text sizes:
    /// - every text against its background at 4.5:1 or more, in light and in dark mode;
    /// - the colour of every icon, progress indicator and button outline against its background at
    ///   3:1 or more, and that of the two default images, the failure sign and the success mark, at
    ///   4.5:1;
    /// - an opaque card in the secondary background colour of the system, which follows light and
    ///   dark mode;
    /// - no cap on the size of the loading view: its text wraps at the width of the screen and
    ///   shows in full at every text size, and a card taller than the screen scrolls;
    /// - the Close and Retry buttons stack at accessibility text sizes.
    ///
    /// These guarantees cover the library's own views. A provider that returns this look from
    /// `hudAppearance` and leaves the views to the library gets them, because the default settings of
    /// the library's views follow the look. Views of your own get the card and keep the colours they
    /// have, so keeping them legible on it is up to you. A card that grows past the screen, or
    /// shrinks back, switches between a plain card and a scrolling one, which builds the views inside
    /// it again.
    public static let accessible = DMHUDAppearance(kind: .accessible)
}

extension DMHUDAppearance {
    /// The settings of the library's loading view in this look.
    package var loadingViewSettings: any DMProgressViewSettings {
        switch kind {
        case .standard:
            return DMProgressViewDefaultSettings(
                loadingTextProperties: ProgressTextProperties(foregroundColor: .white),
                progressIndicatorProperties: ProgressIndicatorProperties(tintColor: .white)
            )
        case .accessible:
            return DMProgressViewDefaultSettings(
                loadingTextProperties: ProgressTextProperties(lineLimit: nil),
                progressIndicatorProperties: ProgressIndicatorProperties(size: .large)
            )
        }
    }

    /// The settings of the library's error view in this look.
    package var errorViewSettings: any DMErrorViewSettings {
        switch kind {
        case .standard:
            return DMErrorDefaultViewSettings(
                actionButtonCloseSettings: buttonSettings(text: HUDDefaultText.failureClose.english),
                actionButtonRetrySettings: buttonSettings(text: HUDDefaultText.failureRetry.english),
                errorTextSettings: ErrorTextSettings(foregroundColor: .white),
                errorImageSettings: ErrorImageSettings(
                    image: Image(systemName: "exclamationmark.triangle"),
                    foregroundColor: .red
                )
            )
        case .accessible:
            return DMErrorDefaultViewSettings()
        }
    }

    /// The colour of the label and of the outline of the Close and Retry buttons.
    package var buttonColor: Color {
        switch kind {
        case .standard:
            return .white
        case .accessible:
            return HUDPalette.ink
        }
    }

    private func buttonSettings(text: String) -> ActionButtonSettings {
        let color = buttonColor
        return ActionButtonSettings(text: text) { @MainActor in
            AnyButtonStyle(DMHudButtonStyle(color: color))
        }
    }

    /// The settings of the library's success view in this look.
    package var successViewSettings: any DMSuccessViewSettings {
        switch kind {
        case .standard:
            return DMSuccessDefaultViewSettings(
                successImageProperties: SuccessImageProperties(foregroundColor: .green),
                successTextProperties: SuccessTextProperties(foregroundColor: .white)
            )
        case .accessible:
            return DMSuccessDefaultViewSettings()
        }
    }

    /// The fill of the card. The standard look keeps the gray of the 1.x releases, decided by
    /// `HUDCardStyle`. The accessible look is opaque whether the card is shown or fading in.
    package func cardBackground(isShown: Bool, reducesTransparency: Bool) -> Color {
        switch kind {
        case .standard:
            return Color.gray.opacity(
                HUDCardStyle.backgroundOpacity(isShown: isShown, reducesTransparency: reducesTransparency)
            )
        case .accessible:
            return HUDPalette.card
        }
    }
}

/// The colours of the accessible look, all of the system or dynamic in light and in dark mode. Their
/// ratios are measured by the tests, not argued here: every text reaches 4.5 to 1 against the card
/// and every icon, indicator and outline 3 to 1. The settings types use them as their defaults,
/// which is why they are usable from inlinable code, and why each is one shared value: settings
/// compare their colours.
@usableFromInline
enum HUDPalette {
    /// Text, indicator and button: the label colour, black on white or white on black.
    @usableFromInline static let ink = Color(UIColor.label)

    /// The card: the secondary background of the system, opaque.
    static let card = Color(UIColor.secondarySystemBackground)

    /// A red darker than the system red where the card is light, so that it reaches 4.5 to 1 on it, which
    /// the accessibility audit of Xcode asks of the default image.
    @usableFromInline static let errorIcon = dynamic(
        light: UIColor(red: 215.0 / 255, green: 0, blue: 21.0 / 255, alpha: 1),
        dark: UIColor(red: 1, green: 69.0 / 255, blue: 58.0 / 255, alpha: 1)
    )

    /// A green darker than the system green where the card is light, for the same reason.
    @usableFromInline static let successIcon = dynamic(
        light: UIColor(red: 28.0 / 255, green: 120.0 / 255, blue: 50.0 / 255, alpha: 1),
        dark: UIColor(red: 48.0 / 255, green: 209.0 / 255, blue: 88.0 / 255, alpha: 1)
    )

    private static func dynamic(light: UIColor, dark: UIColor) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}
