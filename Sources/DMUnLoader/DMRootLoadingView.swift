//  Created by Mykola Dementiev
//

import SwiftUI

/// The root view of a scene that shows the HUD of a loading manager over that scene. The
/// content of the scene receives the manager, to show its states.
public struct DMRootLoadingView<
    LM: DMLoadingManager,
    Content: View
>: View {
    private let manager: LM
    private let content: (LM) -> Content

    /// Shows `content` with a loading manager that the host owns, and shows the HUD of that
    /// manager over the scene of this view, in a window of its own.
    ///
    /// It needs no app delegate and no scene delegate of this library: the view finds its scene
    /// from the window it is shown in.
    ///
    /// - The HUD appears once the view is in a window of a scene. Until then the manager is kept,
    ///   and a view that is not in a window yet is waiting, not failing.
    /// - When the view leaves its window, or its scene disconnects, the HUD window leaves the
    ///   scene. The manager is kept, and the HUD comes back when the view is in a window again.
    /// - Another manager given in a later update takes over the HUD window. The HUD keeps no
    ///   replaced manager alive.
    /// - `content` is evaluated again whenever the manager changes.
    /// - Use one such view per scene. A scene delegate of this library that is also given a
    ///   manager shows a second HUD window in the same scene.
    ///
    /// Keep the manager alive outside this view, for example in a `@StateObject` of the app. A
    /// manager created inside a `body` is a new manager at every update.
    ///
    /// - Parameters:
    ///   - manager: The loading manager whose HUD is shown. The view holds it strongly.
    ///   - content: The content of the scene. It receives `manager`.
    public init(
        manager: LM,
        @ViewBuilder content: @escaping (LM) -> Content
    ) {
        self.manager = manager
        self.content = content
    }

    /// The content of the scene; the HUD of the manager is shown over the scene.
    public var body: some View {
        ObservedManagerRoot(manager: manager, content: content)
    }
}

/// Shows `content` with the host's manager, and the HUD of that manager over the scene of the
/// window this view is in.
private struct ObservedManagerRoot<LM: DMLoadingManager, Content: View>: View {
    @ObservedObject var manager: LM

    let content: (LM) -> Content

    var body: some View {
        content(manager)
            .background(
                SceneHUDAnchor(manager: manager)
                    .frame(width: 0, height: 0)
                    .accessibilityHidden(true)
            )
    }
}

// MARK: - Previews

@MainActor
private func rootLoadingViewPreview(_ state: (AnyDMLoadingViewProvider) -> DMLoadableType) -> some View {
    let state = state(DefaultDMLoadingViewProvider().eraseToAnyViewProvider())
    let manager = DMLoadingManagerMain(state: state, settings: DMLoadingManagerDefaultSettings(autoHideDelay: .seconds(600)))
    return DMRootLoadingView(manager: manager) { _ in
        Text(verbatim: "The content of the scene")
    }
}

#Preview("Idle") {
    rootLoadingViewPreview { _ in .none }
}

#Preview("Loading") {
    rootLoadingViewPreview { .loading(provider: $0) }
}

#Preview("Success") {
    rootLoadingViewPreview { .success("Saved", provider: $0) }
}

#Preview("Failure without Retry") {
    rootLoadingViewPreview { .failure(error: DMAppError.custom("Failed"), provider: $0) }
}

#Preview("Failure with Retry") {
    rootLoadingViewPreview { .failure(error: DMAppError.custom("Failed"), provider: $0, onRetry: DMButtonAction {}) }
}
