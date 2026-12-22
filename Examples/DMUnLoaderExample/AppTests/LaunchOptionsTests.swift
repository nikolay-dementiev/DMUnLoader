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

    // MARK: - Helpers

    private func makeSUT(_ arguments: [String]) -> LaunchOptions {
        LaunchOptions(arguments: arguments)
    }
}
