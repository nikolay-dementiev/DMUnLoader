import UIKit
import DMUnLoader

/// The UIKit integration.
///
/// The app delegate names `DMSceneDelegateUIKit` as the scene delegate. That scene delegate
/// asks the helper for the loading manager and the root view controller and puts the HUD
/// window above it.
enum UIKitExample {
    @MainActor
    static func run() {
        _ = UIApplicationMain(
            CommandLine.argc,
            CommandLine.unsafeArgv,
            nil,
            NSStringFromClass(UIKitAppDelegate.self)
        )
    }
}

final class UIKitAppDelegate: UIResponder, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = LaunchOptions.current.usesCustomManager
            ? DMSceneDelegateUIKit<UIKitStickySceneHelper>.self
            : DMSceneDelegateTypeUIKit<UIKitSceneHelper>.self
        return configuration
    }
}

/// Supplies the root view controller; the manager is the library's `DMLoadingManagerMain`,
/// which the default implementation of the helper makes.
@MainActor
enum UIKitSceneHelper: DMSceneDelegateHelper {
    static func makeUIKitRootViewHierarchy(loadingManager: DMLoadingManagerMain) -> UIViewController {
        ConstructionWitness.record(loadingManager: loadingManager)
        return DemoViewController(model: DemoModel(loadingManager: loadingManager))
    }
}

/// Supplies a loading manager written by the host, and the root view controller for it.
@MainActor
enum UIKitStickySceneHelper: DMSceneDelegateHelper {
    static func makeLoadingManager() -> StickyLoadingManager {
        StickyLoadingManager()
    }

    static func makeUIKitRootViewHierarchy(loadingManager: StickyLoadingManager) -> UIViewController {
        ConstructionWitness.record(loadingManager: loadingManager)
        return DemoViewController(model: DemoModel(loadingManager: loadingManager))
    }
}
