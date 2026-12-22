import Foundation

/// How this run of the example was asked to start.
///
/// It is public only so that the tests of the example can read the parsing without launching
/// the app. The example is not a library.
public struct LaunchOptions: Sendable {
    /// The state `--initial-state` names.
    public enum InitialState: String, Sendable, CaseIterable {
        /// The loading HUD, which never ends by itself.
        case loading
        /// The success HUD with the message "Loaded".
        case success
        /// The failure HUD of the demo.
        case failure
    }

    enum Integration: Sendable {
        /// The SwiftUI app.
        case swiftUI
        /// `DMSceneDelegateUIKit` in a UIKit app.
        case uiKit
    }

    static let current = LaunchOptions(arguments: ProcessInfo.processInfo.arguments)

    /// `--uikit` selects the UIKit integration.
    let integration: Integration
    /// `--custom-manager` replaces `DMLoadingManagerMain` with `StickyLoadingManager`.
    let usesCustomManager: Bool
    /// `--injected` starts the SwiftUI app without a scene delegate of the library: the app
    /// owns its `DMLoadingManagerMain` and gives it to `DMRootLoadingView(manager:content:)`.
    let injectsManager: Bool
    /// `--host-texts` gives the HUD the host's title, button and loading texts
    /// (`DemoText.Host`) in place of the library's defaults.
    public let usesHostTexts: Bool
    /// `--host-image` gives the failure HUD an image of the host (`DemoText.Host.image`) in
    /// place of the library's default image.
    let usesHostImage: Bool
    /// `--counters-window` shows the counters again in a window above the HUD that takes no
    /// touch, so they stay readable while the HUD hides the screen from assistive technology.
    let showsCountersWindow: Bool
    /// `--accessibility-tree`, with `--counters-window`, also shows there the elements of the
    /// HUD window that assistive technology reaches.
    let showsAccessibilityTree: Bool
    /// `--auto-hide <seconds>` changes how long a success or a failure stays on screen.
    /// Only the SwiftUI launch with `DMLoadingManagerMain` reads it: the UIKit scene delegate
    /// creates its own manager, and `StickyLoadingManager` has no timer.
    let autoHideDelay: Duration?
    /// `--loading-duration <seconds>` changes how long the simulated work takes.
    let loadingDuration: Duration
    /// `--initial-state loading|success|failure` starts with that state, which the manager holds
    /// before the HUD window exists. It needs no `--auto-hide`: without it the manager has its
    /// default settings, so a success or a failure leaves after the default delay.
    public let initialState: InitialState?
    /// A text that names a launch argument the example cannot honour (`--initial-state` without
    /// a value, with an unknown value, or in a mode that has no manager of the app to start in a
    /// state). The app shows it in place of the demo screen, so a wrong argument is never ignored.
    public let rejection: String?
    /// `--retry-counts-only` makes Retry count the retry and leave the failure on screen,
    /// instead of starting the work again, so a test sees what Retry does to the HUD itself.
    let retryCountsOnly: Bool
    /// `--failure-with-retry-waits`, with `--auto-hide`, gives a failure with Retry the rule
    /// "never hides by itself, and a tap on its card keeps it".
    let failureWithRetryWaits: Bool
    /// `--cover-after-hud` shows a window of the host, a cover at the normal level, on the turn
    /// after a failure HUD is requested.
    let coverAfterHUD: Bool
    /// `--hud-above-normal`, with `--auto-hide`, puts the HUD window at `.normal + 1`.
    let hudAboveNormal: Bool
    /// `--backdrop dim|dim-clear|material|clear`, with `--auto-hide`, chooses the backdrop of the
    /// HUD, `dim-clear` being a dim of a clear colour; without it the HUD keeps the variable blur.
    let backdrop: String?
    /// `--appearance standard` gives the HUD of the demo `DMHUDAppearance.standard`, the look of
    /// the 1.x releases; without it the HUD keeps the default, `.accessible`. With `--host-texts`
    /// or `--host-image`, the settings that the demo builds keep the default colours of 2.0.0.
    let usesStandardAppearance: Bool
    /// `--long-messages` gives the failure HUD an error message far taller than the screen at large
    /// text sizes, so that its card has to scroll.
    let usesLongMessages: Bool

    /// Reads the arguments of one launch, `ProcessInfo.processInfo.arguments` in the app.
    public init(arguments: [String]) {
        integration = arguments.contains("--uikit") ? .uiKit : .swiftUI
        usesCustomManager = arguments.contains("--custom-manager")
        injectsManager = arguments.contains("--injected")
        usesHostTexts = arguments.contains("--host-texts")
        usesHostImage = arguments.contains("--host-image")
        showsCountersWindow = arguments.contains("--counters-window")
        showsAccessibilityTree = arguments.contains("--accessibility-tree")
        autoHideDelay = Self.seconds(after: "--auto-hide", in: arguments)
        loadingDuration = Self.seconds(after: "--loading-duration", in: arguments) ?? .seconds(3)
        let initialStateWord = Self.word(after: "--initial-state", in: arguments)
        initialState = initialStateWord.flatMap(InitialState.init(rawValue:))
        rejection = Self.rejection(
            ofInitialState: initialStateWord,
            given: arguments.contains("--initial-state"),
            mode: arguments.contains("--uikit") ? "--uikit" : (arguments.contains("--custom-manager") ? "--custom-manager" : nil)
        )
        retryCountsOnly = arguments.contains("--retry-counts-only")
        failureWithRetryWaits = arguments.contains("--failure-with-retry-waits")
        coverAfterHUD = arguments.contains("--cover-after-hud")
        hudAboveNormal = arguments.contains("--hud-above-normal")
        backdrop = Self.word(after: "--backdrop", in: arguments)
        usesStandardAppearance = Self.word(after: "--appearance", in: arguments) == "standard"
        usesLongMessages = arguments.contains("--long-messages")
    }

    /// The word that stands after `flag`, or `nil` when the flag is absent, last, or followed by
    /// another argument (a word that starts with `--` is never the value of a flag).
    private static func word(after flag: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: flag),
              arguments.indices.contains(index + 1),
              !arguments[index + 1].hasPrefix("--") else {
            return nil
        }
        return arguments[index + 1]
    }

    /// Why `--initial-state` cannot be honoured, naming the argument and the value, or `nil`.
    /// `mode` is the argument of a launch mode that has no manager of the app to start in a state.
    private static func rejection(ofInitialState word: String?, given: Bool, mode: String?) -> String? {
        guard given else {
            return nil
        }
        let accepted = InitialState.allCases.map(\.rawValue).joined(separator: ", ")
        guard let word else {
            return "--initial-state needs a value: \(accepted)."
        }
        guard InitialState(rawValue: word) != nil else {
            return "--initial-state does not know the value \"\(word)\". Use one of: \(accepted)."
        }
        if let mode {
            return "--initial-state \(word) cannot be used with \(mode): "
                + "that launch has no manager of the app to start in a state."
        }
        return nil
    }

    private static func seconds(after flag: String, in arguments: [String]) -> Duration? {
        guard let value = word(after: flag, in: arguments).flatMap(Double.init) else {
            return nil
        }
        return .seconds(value)
    }
}
