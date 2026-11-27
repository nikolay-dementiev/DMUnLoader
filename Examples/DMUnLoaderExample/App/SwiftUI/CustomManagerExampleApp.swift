import SwiftUI
import DMUnLoader

/// The SwiftUI integration with a loading manager written by the host.
///
/// The app owns the manager and gives it to the root view, whose generic argument is the manager
/// type.
struct CustomManagerExampleApp: App {
    @StateObject private var loadingManager = StickyLoadingManager()

    var body: some Scene {
        WindowGroup {
            DMRootLoadingView(manager: loadingManager) { loadingManager in
                DemoScreen(loadingManager: loadingManager)
            }
        }
    }
}
