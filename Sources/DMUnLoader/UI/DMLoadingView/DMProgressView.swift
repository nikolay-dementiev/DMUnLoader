//
//  DMUnLoader
//
//  Created by Mykola Dementiev
//
// take a look for details: https://stackoverflow.com/a/56496896/6643923

import SwiftUI

/// A custom SwiftUI view that displays a progress indicator with optional text.
/// This view uses a settings provider to configure the appearance of the progress view.
struct DMProgressView: View {
    let settingsProvider: any DMProgressViewSettings

    @Environment(\.hudTexts) private var hudTexts
    @Environment(\.hudAppearance) private var appearanceOfTheCard
    private let appearanceOutsideTheHUD: DMHUDAppearance

    init(settings settingsProvider: any DMProgressViewSettings,
         appearanceOutsideTheHUD: DMHUDAppearance = .accessible) {
        self.settingsProvider = settingsProvider
        self.appearanceOutsideTheHUD = appearanceOutsideTheHUD
    }

    var body: some View {
        switch (appearanceOfTheCard ?? appearanceOutsideTheHUD).kind {
        case .standard:
            standardBody
        case .accessible:
            accessibleBody
        }
    }

    /// The label of the card for assistive technology: the text that is shown, or the default text when
    /// the host's text is empty or only whitespace. Such a text draws nothing, and a card with no name, or
    /// with no element at all, leaves the HUD with nothing to focus while the content under it is hidden.
    /// A text with visible characters is the label as it is, the whitespace around it included.
    private func cardAccessibilityLabel(for shownText: String) -> String {
        shownText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? hudTexts.text(for: .loadingText) : shownText
    }

    /// The accessible look has no cap: the text wraps at the width the card offers and shows in full,
    /// whatever the text size and the language, and the view is as tall as the text needs.
    private var accessibleBody: some View {
        let loadingTextProperties = settingsProvider.loadingTextProperties
        let progressIndicatorProperties = settingsProvider.progressIndicatorProperties
        let shownText = HUDDefaultText.loadingText.displayed(loadingTextProperties.text, using: hudTexts)

        return VStack {
            Text(shownText)
                .multilineTextAlignment(loadingTextProperties.alignment)
                .foregroundColor(loadingTextProperties.foregroundColor)
                .font(loadingTextProperties.font)
                .lineLimit(loadingTextProperties.lineLimit)
                .padding(loadingTextProperties.linePadding)
                .fixedSize(horizontal: false, vertical: true)

            ProgressView()
                .controlSize(progressIndicatorProperties.size)
                .progressViewStyle(.circular)
                .tint(progressIndicatorProperties.tintColor)
                .layoutPriority(1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(cardAccessibilityLabel(for: shownText))
        .accessibilityAddTraits(.updatesFrequently)
        // No flexible frame: one with a minimum size reports the height it is offered when the content
        // is taller, so the card could not tell that the text does not fit and would draw it past
        // itself instead of scrolling it. The content is taller than 30 points anyway.
        .background(settingsProvider.loadingContainerBackgroundColor)
    }

    /// The standard look, that of the 1.x releases: at most half of the frame geometry in each
    /// direction.
    @ViewBuilder
    private var standardBody: some View {
        let geometry = settingsProvider.frameGeometrySize
        let loadingTextProperties = settingsProvider.loadingTextProperties
        let progressIndicatorProperties = settingsProvider.progressIndicatorProperties
        let shownText = HUDDefaultText.loadingText.displayed(loadingTextProperties.text, using: hudTexts)

        let minSize: CGFloat = 30
        ZStack(alignment: .center) {
            Color(settingsProvider.loadingContainerBackgroundColor)
            VStack {
                Text(shownText)
                    .multilineTextAlignment(loadingTextProperties.alignment)
                    .foregroundColor(loadingTextProperties.foregroundColor)
                    .font(loadingTextProperties.font)
                    .lineLimit(loadingTextProperties.lineLimit)
                    .padding(loadingTextProperties.linePadding)
                
                ProgressView()
                    .controlSize(progressIndicatorProperties.size)
                    .progressViewStyle(.circular)
                    .tint(progressIndicatorProperties.tintColor)
                    .layoutPriority(1)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(cardAccessibilityLabel(for: shownText))
            .accessibilityAddTraits(.updatesFrequently)
        }
        .frame(minWidth: minSize,
               maxWidth: geometry.width / 2,
               minHeight: minSize,
               maxHeight: geometry.height / 2)
        .fixedSize()
    }
}

#Preview("DefaultSettings") {
    PreviewRenderOwner {
        DMProgressView(settings: DMProgressViewDefaultSettings())
    }
}

#Preview("EmptyText") {
    PreviewRenderOwner {
        DMProgressView(settings: DMProgressViewDefaultSettings(
            loadingTextProperties: .init(text: "")
        ))
    }
}

#Preview("CustomSettings, standard look") {
    PreviewRenderOwner(appearance: .standard) {
        DMProgressView(settings: DMProgressViewDefaultSettings(
            loadingTextProperties: .init(
                text: "Loading super long text...",
                foregroundColor: .white,
                font: .headline,
                lineLimit: 2,
                linePadding: .init(top: 5, leading: 10, bottom: 5, trailing: 10)
            ),
            progressIndicatorProperties: .init(
                size: .large,
                tintColor: .yellow
            ),
            frameGeometrySize: .init(width: 200, height: 200)
        ))
    }
}
