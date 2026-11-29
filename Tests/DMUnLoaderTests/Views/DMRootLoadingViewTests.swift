//
//  DMUnLoader
//
//  Created by Mykola Dementiev
//

import SwiftUI
import ViewInspector
import XCTest
import DMUnLoader

/// The SwiftUI entry point shows the HUD of the manager the host gives it. The view reads no
/// environment object: the tests host it without one, and a read would stop the run.
@MainActor
final class DMRootLoadingViewTests: XCTestCase {

    func test_injectedInit_withoutASceneDelegateInTheEnvironment_givesTheContentTheInjectedManager() {
        let injected = DMLoadingManagerMain()
        let evaluations = Managers()
        let sut = DMRootLoadingView(manager: injected) { (manager: DMLoadingManagerMain) -> Color in
            evaluations.record(manager)
            return Color.clear
        }
        ViewHosting.host(view: sut)
        defer { ViewHosting.expel() }

        let shown = waitUntil { !evaluations.values.isEmpty }

        XCTAssertTrue(shown, "the content is shown with no scene delegate in the environment")
        XCTAssertTrue(
            evaluations.values.allSatisfy { $0 === injected },
            "the content gets the injected manager, not one the view creates"
        )
    }

    func test_injectedInit_managerChange_evaluatesTheContentAgain() {
        let injected = DMLoadingManagerMain()
        let evaluations = Managers()
        let sut = DMRootLoadingView(manager: injected) { (manager: DMLoadingManagerMain) -> Color in
            evaluations.record(manager)
            return Color.clear
        }
        ViewHosting.host(view: sut)
        defer { ViewHosting.expel() }
        XCTAssertTrue(
            waitUntil { !evaluations.values.isEmpty },
            "the content is evaluated once the view is hosted"
        )

        injected.showLoading(provider: DefaultDMLoadingViewProvider())

        XCTAssertTrue(
            waitUntil { evaluations.lastSawLoading },
            "the last evaluation of the content saw the loading state of the injected manager"
        )
    }

    // MARK: - Helpers

    @MainActor
    private final class Managers {
        var values: [DMLoadingManagerMain] = []
        /// Whether the last evaluation of the content found its manager in a loading state.
        private(set) var lastSawLoading = false

        /// Called by the content on every evaluation, with the manager it was given.
        func record(_ manager: DMLoadingManagerMain) {
            values.append(manager)
            if case .loading = manager.loadableState {
                lastSawLoading = true
            } else {
                lastSawLoading = false
            }
        }
    }

    /// Turns the run loop until `condition` holds or the callback allowance passed.
    private func waitUntil(_ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(TestTiming.callbackAllowance)
        while !condition(), Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.02))
        }
        return condition()
    }
}
