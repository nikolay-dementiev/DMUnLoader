import XCTest

/// What assistive technology reaches while a HUD is shown: the HUD, and nothing of the app
/// under it.
@MainActor
final class HUDAccessibilityUITests: XCTestCase {
    nonisolated override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func test_hud_whileShown_hidesUnderlyingElements() {
        let app = launchExample(Launch.swiftUI)
        let content = app.buttons[DemoIdentifier.content]
        XCTAssertTrue(content.appears(within: Wait.launch), "the demo screen is shown")
        app.buttons[DemoIdentifier.showFailure].tap()
        XCTAssertTrue(app.buttons["Close"].appears(within: Wait.screenChange), "the failure HUD is shown")

        let contentReachable = content.exists
        let counterReachable = app.staticTexts[DemoIdentifier.contentTaps].exists
        app.buttons["Close"].tap()

        XCTAssertFalse(contentReachable, "the control under the HUD is out of reach while the HUD is shown")
        XCTAssertFalse(counterReachable, "the counters under the HUD are out of reach while the HUD is shown")
        XCTAssertTrue(content.appears(within: Wait.screenChange), "after Close the control is back")
    }

    // MARK: - Audits

    func test_failureHUD_accessibilityAudit_hasNoIssues() throws {
        let app = launchWithoutCountersWindow()
        app.buttons[DemoIdentifier.showFailure].tap()
        XCTAssertTrue(app.buttons["Retry"].appears(within: Wait.screenChange), "the failure HUD is shown")

        try performAccessibilityAuditRetryingTimeouts {
            try app.performAccessibilityAudit(for: Self.auditTypes)
        }
    }

    func test_loadingHUD_accessibilityAudit_hasNoIssuesButTheLoadingText() throws {
        let app = launchWithoutCountersWindow()
        app.buttons[DemoIdentifier.showLoading].tap()
        XCTAssertTrue(app.staticTexts["Loading..."].appears(within: Wait.screenChange), "the loading HUD is shown")

        // Text clipped: the default progress card clips "Loading..." at large text sizes; AccessibilitySnapshotTests records it.
        try performAccessibilityAuditRetryingTimeouts {
            try app.performAccessibilityAudit(for: Self.auditTypes.subtracting(.textClipped)) { issue in
                // "Label not human-readable" on the default "Loading...": no documented criteria; VoiceOver reads it as shown.
                issue.compactDescription == "Label not human-readable" && issue.element?.label == "Loading..."
            }
        }
    }

    // MARK: - The loading HUD

    func test_loadingHUD_isOneElementNamedByItsTextAndWithoutAValue() {
        let elements = accessibilityElementsOfTheHUD(after: DemoIdentifier.showLoading, showing: "Loading...")

        XCTAssertEqual(
            elements,
            ["Loading..."],
            "the loading HUD is one element named by its text; the value of the progress indicator does not reach it"
        )
    }

    // MARK: - Images

    func test_successHUD_defaultImage_isNotRead() {
        let elements = accessibilityElementsOfTheHUD(after: DemoIdentifier.showSuccess, showing: "Loaded")

        XCTAssertFalse(
            elements.contains { $0.hasSuffix(DemoText.imageMark) },
            "assistive technology does not reach the default checkmark: \(elements)"
        )
    }

    func test_failureHUD_defaultImage_isNotRead() {
        let elements = accessibilityElementsOfTheHUD(after: DemoIdentifier.showFailure, showing: "Retry")

        XCTAssertFalse(
            elements.contains { $0.hasSuffix(DemoText.imageMark) },
            "assistive technology does not reach the default warning sign: \(elements)"
        )
    }

    func test_failureHUD_hostImage_isReadWithItsOwnLabel() {
        let elements = accessibilityElementsOfTheHUD(
            after: DemoIdentifier.showFailure,
            showing: "Retry",
            arguments: ["--host-image"]
        )

        let image = elements.first { $0.hasSuffix(DemoText.imageMark) }
        XCTAssertNotNil(image, "assistive technology reaches the host's image: \(elements)")
        XCTAssertNotEqual(image, DemoText.imageMark, "the host's image keeps a label of its own: \(elements)")
    }

    // MARK: - Helpers

    /// The elements that assistive technology reaches in the HUD window, in order, once the HUD
    /// that `button` shows contains `text`. XCUITest also lists the elements that SwiftUI hides
    /// from assistive technology, so the app reports the tree itself, in the counters window.
    private func accessibilityElementsOfTheHUD(
        after button: String,
        showing text: String,
        arguments: [String] = []
    ) -> [String] {
        let app = launchExample(Launch.swiftUI + ["--accessibility-tree"] + arguments)
        XCTAssertTrue(app.buttons[button].appears(within: Wait.launch), "the demo screen is shown")
        app.buttons[button].tap()
        // Two waits, so that a failure names the fact that was missing.
        let shown = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", text)).firstMatch
        XCTAssertTrue(shown.appears(within: Wait.screenChange), "the HUD is shown")
        let tree = app.staticTexts[DemoIdentifier.hudAccessibilityTree]
        XCTAssertTrue(
            wait(for: NSPredicate(format: "label CONTAINS %@", text), on: tree, timeout: Wait.screenChange),
            "the counters window reports the HUD"
        )
        return tree.label.components(separatedBy: DemoText.treeSeparator)
    }

    /// Every audit type but contrast, which the standard look fails.
    private static let auditTypes = XCUIAccessibilityAuditType.all
        // Contrast: white text on the standard gray card at opacity 0.8 is below 4.5:1, a known issue in the README.
        .subtracting(.contrast)

    /// The demo screen in the standard look with nothing above the HUD's level, so an audit sees the
    /// HUD and what the HUD leaves of the app. `HUDAccessibleAppearanceUITests` audits the default look.
    private func launchWithoutCountersWindow(_ arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = Launch.swiftUI
            + ["--appearance", "standard", "--loading-duration", "600"]
            + arguments
        app.launch()
        XCTAssertTrue(app.buttons[DemoIdentifier.content].appears(within: Wait.launch), "the demo screen is shown")
        return app
    }
}
