import Combine
import UIKit
import DMUnLoader

final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(
            name: "Default Configuration",
            sessionRole: connectingSceneSession.role
        )
        configuration.delegateClass = DMSceneDelegateTypeUIKit<AppDelegateHelper>.self
        return configuration
    }
}

struct AppDelegateHelper: DMSceneDelegateHelper {
    static func makeUIKitRootViewHierarchy(loadingManager: DMLoadingManagerMain) -> UIViewController {
        LoadingViewController(loadingManager: loadingManager)
    }
}

/// A helper whose loading manager is a type of the app, made with its own initializer.
struct NamedManagerHelper: DMSceneDelegateHelper {
    static func makeLoadingManager() -> NamedLoadingManager {
        NamedLoadingManager(name: "of the app")
    }

    static func makeUIKitRootViewHierarchy(loadingManager: NamedLoadingManager) -> UIViewController {
        LoadingViewController(loadingManager: loadingManager)
    }
}

@MainActor
func namedManagerSceneDelegateClass() -> AnyClass {
    DMSceneDelegateUIKit<NamedManagerHelper>.self
}

/// A loading manager of the app that has no initializer without arguments.
@MainActor
final class NamedLoadingManager: DMLoadingManager {
    @Published private(set) var loadableState: DMLoadableType = .none
    let settings: any DMLoadingManagerSettings = DMLoadingManagerDefaultSettings()
    let name: String

    init(name: String) {
        self.name = name
    }

    func showLoading<PR: DMLoadingViewProvider>(provider: PR) {
        loadableState = .loading(provider: provider.eraseToAnyViewProvider())
    }

    func showSuccess<PR: DMLoadingViewProvider>(_ message: any DMLoadableTypeSuccess, provider: PR) {
        loadableState = .success(message, provider: provider.eraseToAnyViewProvider())
    }

    func showFailure<PR: DMLoadingViewProvider>(_ error: any Error, provider: PR, onRetry: (any DMAction)?) {
        loadableState = .failure(error: error, provider: provider.eraseToAnyViewProvider(), onRetry: onRetry)
    }

    func hide() {
        loadableState = .none
    }
}

final class LoadingViewController<LM: DMLoadingManager>: UIViewController {
    private let loadingManager: LM
    private let provider = DefaultDMLoadingViewProvider()

    init(loadingManager: LM) {
        self.loadingManager = loadingManager
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        return nil
    }

    override func loadView() {
        let button = UIButton(type: .system)
        button.setTitle("Show success", for: .normal)
        button.addTarget(self, action: #selector(showSuccess), for: .touchUpInside)
        view = button
    }

    @objc
    private func showSuccess() {
        loadingManager.showSuccess("Data successfully loaded!", provider: provider)
    }
}
