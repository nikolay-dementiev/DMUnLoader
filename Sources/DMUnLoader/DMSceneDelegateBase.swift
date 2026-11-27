import UIKit

/// The scene delegate of the UIKit integration for a helper whose loading manager is
/// `DMLoadingManagerMain`.
public typealias DMSceneDelegateTypeUIKit<Helper: DMSceneDelegateHelper> = DMSceneDelegateUIKit<Helper>
    where Helper.Manager == DMLoadingManagerMain

/// The scene delegate of the UIKit integration. When its scene connects it asks `Helper` for
/// the loading manager of the scene and for the root view controller of the scene's main
/// window, and shows the HUD of that manager in a window of its own, above the main window.
public final class DMSceneDelegateUIKit<
    Helper: DMSceneDelegateHelper
>: UIResponder, UIWindowSceneDelegate, ObservableObject {

    private let decoratee: DMSceneDelegateBase<Helper.Manager>

    /// The loading manager of the scene, which `Helper` makes when the scene connects. It is set
    /// before `Helper` builds the root view controller, which receives the same manager as its
    /// argument, so the root view controller finds it here. Setting it works as
    /// `DMSceneDelegateBase.loadingManager` describes.
    public var loadingManager: Helper.Manager? {
        get { decoratee.loadingManager }
        set { decoratee.loadingManager = newValue }
    }
    
    var windowScene: UIWindowScene? {
        decoratee.windowScene
    }
    
    var keyWindow: UIWindow?
    
    /// Shows the main window with the loading manager and the root view controller of `Helper`,
    /// and then shows the HUD of the manager above it. A scene that is not a window scene gets
    /// nothing.
    public func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else {
            return
        }

        // The HUD connects after the main window is shown, so its window is above it.
        setupMainWindow(in: windowScene)
        decoratee.scene(windowScene,
                        willConnectTo: session,
                        options: connectionOptions)
    }

    private func setupMainWindow(in scene: UIWindowScene) {
        let window = UIWindow(windowScene: scene)
        window.rootViewController = makeRootViewController()
        self.keyWindow = window
        window.makeKeyAndVisible()
    }

    /// Makes the loading manager of the scene with `Helper`, keeps it, and returns the root view
    /// controller that `Helper` builds for it. The manager is set first, so the root view
    /// controller can read it through this delegate while it is built.
    package func makeRootViewController() -> UIViewController {
        let loadingManager = Helper.makeLoadingManager()
        self.loadingManager = loadingManager
        return Helper.makeUIKitRootViewHierarchy(loadingManager: loadingManager)
    }

    /// Creates the delegate; UIKit does it for the scene, and the loading manager follows when the
    /// scene connects.
    public override init() {
        // Made here and not as the default value of the property: Swift 6.4 warns about a default
        // value that passes the generic manager type to a main-actor initializer. The initializer
        // stays last in the class, where the interface lists the inherited one.
        decoratee = DMSceneDelegateBase<Helper.Manager>()
        super.init()
    }
}

/// The scene delegate that shows the HUD of a loading manager in a window of its own,
/// above the other windows of its scene. A SwiftUI app names it as the delegate class of its
/// scene configuration, reads it from the environment and gives it the loading manager.
public final class DMSceneDelegateBase<
    LM: DMLoadingManager
>: UIResponder, UIWindowSceneDelegate, ObservableObject {
    /// The loading manager whose HUD the scene shows. Setting a manager shows its HUD, or,
    /// before the scene connects, shows it when the scene connects. Setting the same manager
    /// again keeps its HUD, another manager takes over the HUD window, and `nil` removes the
    /// HUD. When the scene disconnects the HUD is removed and the manager is kept. The
    /// delegate holds the manager strongly; the HUD keeps no replaced manager alive.
    public var loadingManager: LM? {
        didSet {
            overlay.loadingManagerDidChange(to: loadingManager)
        }
    }

    private let overlay = HUDOverlayLifecycle<HUDComposition>(sceneRecorder: HUDTracing.sceneRecorder)
    private var disconnectObservation: AnyObject?
    weak var windowScene: UIWindowScene?

    /// Shows the HUD of `loadingManager` over the scene, also when the manager was set before
    /// the scene connected. A scene that is not a window scene gets no HUD.
    public func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else {
            return
        }

        self.windowScene = windowScene
        // The notification rather than sceneDidDisconnect(_:), which this public class would
        // have to declare public.
        disconnectObservation = overlay.connect(to: windowScene)
    }
}
