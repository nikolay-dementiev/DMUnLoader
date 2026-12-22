import DMUnLoaderExample
import XCTest

/// How the example reads its launch arguments. The parsing is a pure function of the argument
/// list, so these tests start no app.
final class LaunchOptionsTests: XCTestCase {

    // MARK: - --initial-state

    func test_initialState_loading_isRead() {
        let sut = makeSUT(["--initial-state", "loading"])

        XCTAssertEqual(sut.initialState, .loading, "loading names the loading state")
    }

    func test_initialState_success_isRead() {
        let sut = makeSUT(["--initial-state", "success"])

        XCTAssertEqual(sut.initialState, .success, "success names the success state")
    }

    func test_initialState_failure_isRead() {
        let sut = makeSUT(["--initial-state", "failure"])

        XCTAssertEqual(sut.initialState, .failure, "failure names the failure state")
    }

    func test_initialState_notGiven_isNil() {
        let sut = makeSUT(["--auto-hide", "600"])

        XCTAssertNil(sut.initialState, "without the argument the demo starts with no HUD")
    }

    func test_initialState_readsTheValueAfterTheArgumentWhereverItStands() {
        let sut = makeSUT(["--auto-hide", "600", "--initial-state", "success", "--host-texts"])

        XCTAssertEqual(sut.initialState, .success, "the value is the word after the argument")
        XCTAssertTrue(sut.usesHostTexts, "the other arguments around it are still read")
    }

    // MARK: - A value that is missing or unknown

    func test_initialState_noValueAtTheEnd_isRejectedNamingTheArgument() {
        let sut = makeSUT(["--initial-state"])

        XCTAssertNil(sut.initialState, "there is no state to start in")
        XCTAssertTrue(
            sut.rejection?.contains("--initial-state") == true,
            "the text names the argument, got: \(sut.rejection ?? "nil")"
        )
    }

    func test_initialState_anotherArgumentInPlaceOfTheValue_isRejectedAsMissing() {
        let sut = makeSUT(["--initial-state", "--auto-hide", "600"])

        XCTAssertNil(sut.initialState, "an argument is not a state")
        XCTAssertTrue(
            sut.rejection?.contains("--initial-state") == true,
            "the text names the argument, got: \(sut.rejection ?? "nil")"
        )
        XCTAssertFalse(
            sut.rejection?.contains("--auto-hide") == true,
            "the next argument is not named as the value, got: \(sut.rejection ?? "nil")"
        )
    }

    func test_initialState_unknownValue_isRejectedNamingTheArgumentAndTheValue() {
        let sut = makeSUT(["--initial-state", "bogus"])

        XCTAssertNil(sut.initialState, "an unknown value falls back to nothing")
        XCTAssertTrue(
            sut.rejection?.contains("--initial-state") == true,
            "the text names the argument, got: \(sut.rejection ?? "nil")"
        )
        XCTAssertTrue(
            sut.rejection?.contains("bogus") == true,
            "the text names the value, got: \(sut.rejection ?? "nil")"
        )
    }

    func test_initialState_capitalisedValue_isRejected() {
        let sut = makeSUT(["--initial-state", "Loading"])

        XCTAssertNil(sut.initialState, "only the lower-case words name a state")
        XCTAssertNotNil(sut.rejection, "Loading is not accepted in silence")
    }

    // MARK: - A mode that cannot honour it

    func test_initialState_withUIKit_isRejectedNamingBothArguments() {
        let sut = makeSUT(["--uikit", "--initial-state", "loading"])

        XCTAssertTrue(
            sut.rejection?.contains("--initial-state") == true,
            "the text names the argument, got: \(sut.rejection ?? "nil")"
        )
        XCTAssertTrue(
            sut.rejection?.contains("--uikit") == true,
            "the text names the mode, got: \(sut.rejection ?? "nil")"
        )
    }

    func test_initialState_withCustomManager_isRejectedNamingBothArguments() {
        let sut = makeSUT(["--custom-manager", "--initial-state", "failure"])

        XCTAssertTrue(
            sut.rejection?.contains("--initial-state") == true,
            "the text names the argument, got: \(sut.rejection ?? "nil")"
        )
        XCTAssertTrue(
            sut.rejection?.contains("--custom-manager") == true,
            "the text names the mode, got: \(sut.rejection ?? "nil")"
        )
    }

    func test_initialState_withInjected_isAccepted() {
        let sut = makeSUT(["--injected", "--initial-state", "success"])

        XCTAssertEqual(sut.initialState, .success, "the manager that the app owns can start in a state")
        XCTAssertNil(sut.rejection, "the injected mode honours the argument")
    }

    func test_modeArguments_withoutInitialState_areNotRejected() {
        XCTAssertNil(makeSUT(["--uikit"]).rejection, "UIKit alone is a valid launch")
        XCTAssertNil(makeSUT(["--custom-manager"]).rejection, "a custom manager alone is a valid launch")
    }

    // MARK: - Helpers

    private func makeSUT(_ arguments: [String]) -> LaunchOptions {
        LaunchOptions(arguments: arguments)
    }
}
