import SwiftUI
import DMUnLoader

/// The SwiftUI integration.
///
/// The app delegate installs `DMSceneDelegateBase`, which owns the HUD window; the app creates
/// its loading manager and hands it to that scene delegate.
struct SwiftUIExampleApp: App {
    @UIApplicationDelegateAdaptor private var appDelegate: SceneDelegateInstallingAppDelegate

    var body: some Scene {
        WindowGroup {
            HostOwnedManagerRoot(
                autoHideDelay: LaunchOptions.current.autoHideDelay,
                startsWithFailure: LaunchOptions.current.startsWithFailure
            )
            .modifier(SceneDelegateRegistration())
        }
    }
}

/// Gives every scene the library's scene delegate. SwiftUI hands that delegate to the views of
/// its scene as an environment object.
final class SceneDelegateInstallingAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = DMSceneDelegateBase<DMLoadingManagerMain>.self
        return configuration
    }
}

/// Creates the manager of the app and gives it to the scene delegate. Without an auto-hide
/// delay the manager has its default settings, and the other launch options do not apply.
struct HostOwnedManagerRoot: View {
    @EnvironmentObject private var sceneDelegate: DMSceneDelegateBase<DMLoadingManagerMain>
    @StateObject private var loadingManager: DMLoadingManagerMain

    init(autoHideDelay: Duration?, startsWithFailure: Bool = false) {
        _loadingManager = StateObject(
            wrappedValue: autoHideDelay.map {
                Self.manager(autoHideDelay: $0, startsWithFailure: startsWithFailure)
            } ?? DMLoadingManagerMain()
        )
    }

    private static func manager(autoHideDelay: Duration, startsWithFailure: Bool) -> DMLoadingManagerMain {
        let initialState: DMLoadableType = startsWithFailure
            ? .failure(
                error: DemoError.serverDidNotAnswer,
                provider: DefaultDMLoadingViewProvider().eraseToAnyViewProvider()
            )
            : .none
        return DMLoadingManagerMain(
            state: initialState,
            settings: ExampleLoadingSettings(
                autoHideDelay: autoHideDelay,
                hudDismissal: LaunchOptions.current.failureWithRetryWaits
                    ? DMHUDDismissalRules(failureWithRetry: DMHUDDismissal(autoHide: .never, cardTapHides: false))
                    : DMHUDDismissalRules(),
                hudWindowLevel: LaunchOptions.current.hudAboveNormal ? .normal + 1 : .normal,
                backdrop: Self.backdrop(named: LaunchOptions.current.backdrop)
            )
        )
    }

    private static func backdrop(named name: String?) -> DMHUDBackdrop {
        switch name {
        case "dim": .dim()
        case "dim-clear": .dim(.clear)
        case "material": .material()
        case "clear": .clear
        default: .variableBlur
        }
    }

    var body: some View {
        DemoScreen(loadingManager: loadingManager)
            .onAppear {
                sceneDelegate.loadingManager = loadingManager
            }
    }
}
