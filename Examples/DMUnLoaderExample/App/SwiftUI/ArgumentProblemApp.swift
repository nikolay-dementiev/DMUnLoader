import SwiftUI

/// Shown in place of the demo when a launch argument cannot be honoured, so that a wrong
/// argument is never ignored in silence.
struct ArgumentProblemApp: App {
    var body: some Scene {
        WindowGroup {
            ArgumentProblemView(text: LaunchOptions.current.rejection ?? "A launch argument cannot be honoured.")
        }
    }
}

struct ArgumentProblemView: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("The example did not start")
                .font(.headline)
            Text(text)
                .font(.body)
                .accessibilityIdentifier(DemoIdentifier.argumentProblem)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - Previews

#Preview("Unknown value") {
    ArgumentProblemView(text: "--initial-state does not know the value \"bogus\". Use one of: loading, success, failure.")
}

#Preview("Missing value") {
    ArgumentProblemView(text: "--initial-state needs a value: loading, success, failure.")
}

#Preview("Mode that cannot honour it") {
    ArgumentProblemView(
        text: "--initial-state loading cannot be used with --uikit: "
            + "that launch has no manager of the app to start in a state."
    )
}
