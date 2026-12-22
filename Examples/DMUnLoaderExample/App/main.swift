import SwiftUI

// One app target, started in one of the ways the library can be integrated.
// The schemes of this project pass the arguments, and so do the UI tests.
// An argument that cannot be honoured shows a text instead of the demo.
if LaunchOptions.current.rejection != nil {
    ArgumentProblemApp.main()
} else {
    switch (LaunchOptions.current.integration, LaunchOptions.current.usesCustomManager) {
    case (.swiftUI, false) where LaunchOptions.current.injectsManager:
        InjectedManagerExampleApp.main()
    case (.swiftUI, false):
        SwiftUIExampleApp.main()
    case (.swiftUI, true):
        CustomManagerExampleApp.main()
    case (.uiKit, _):
        UIKitExample.run()
    }
}
