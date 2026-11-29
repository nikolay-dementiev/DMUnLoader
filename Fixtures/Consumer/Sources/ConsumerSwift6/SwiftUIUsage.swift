import SwiftUI
import DMUnLoader

/// An app that installs the scene delegate of the library from its own app delegate and gives it
/// the loading manager.
struct ExampleApp: App {
    @UIApplicationDelegateAdaptor private var delegate: ExampleAppDelegate

    var body: some Scene {
        WindowGroup {
            ExampleRoot()
        }
    }
}

final class ExampleAppDelegate: NSObject, UIApplicationDelegate {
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

struct ExampleRoot: View {
    @EnvironmentObject private var sceneDelegate: DMSceneDelegateBase<DMLoadingManagerMain>
    @StateObject private var loadingManager = DMLoadingManagerMain()

    var body: some View {
        ContentView(loadingManager: loadingManager, provider: DefaultDMLoadingViewProvider())
            .onAppear {
                sceneDelegate.loadingManager = loadingManager
            }
    }
}

struct ContentView<
    LM: DMLoadingManager,
    Provider: DMLoadingViewProvider
>: View {
    let loadingManager: LM
    let provider: Provider

    var body: some View {
        VStack {
            Button("Show loading") {
                loadingManager.showLoading(provider: provider)
            }

            Button("Show success") {
                loadingManager.showSuccess("Data successfully loaded!", provider: provider)
            }
        }
    }
}
