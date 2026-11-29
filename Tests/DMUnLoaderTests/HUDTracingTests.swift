//
//  DMUnLoader
//
//  Created by Mykola Dementiev
//

import XCTest
import DMCore
import DMCoreTesting
import DMUnLoader
import DMVariableBlurView

/// The signposts of the HUD: what it records for a performance tool, seen through a spy of the
/// tracing port.
@MainActor
final class HUDTracingTests: XCTestCase {

    // MARK: - The states the HUD shows

    func test_report_eachPhase_emitsAStateEventNamingThePhase() {
        let (sut, tracing) = makeReporter()
        let error = DMAppError.custom("Lost")

        sut.report(.loading(provider: provider))
        sut.report(.success("Saved", provider: provider))
        sut.report(.failure(error: error, provider: provider, onRetry: nil))
        sut.report(.failure(error: error, provider: provider, onRetry: DMButtonAction {}))
        sut.report(.none)

        XCTAssertEqual(
            tracing.calls,
            [
                .event("state", .label("loading")),
                .event("state", .label("success")),
                .event("state", .label("failure")),
                .event("state", .label("failureWithRetry")),
                .event("state", .label("none"))
            ],
            "one event for each state, with the phase as a constant label and nothing of the host"
        )
    }

    // MARK: - The HUD window

    func test_present_andDismiss_recordOneWindowInterval() {
        guard let (sut, tracing) = makePresenter() else { return }

        sut.present(HUDPresentation(HostLoadingManagerSpy()))
        sut.present(HUDPresentation(HostLoadingManagerSpy()))
        sut.dismiss()
        sut.dismiss()

        XCTAssertEqual(
            windowCalls(of: tracing),
            [.begin("window", .none, interval: 0), .end("window", .none, interval: 0)],
            "one interval from the first present to the dismiss, whichever manager has the window"
        )
    }

    func test_present_afterADismiss_beginsANewWindowInterval() {
        guard let (sut, tracing) = makePresenter() else { return }
        let presentation = HUDPresentation(HostLoadingManagerSpy())

        sut.present(presentation)
        sut.dismiss()
        sut.present(presentation)
        sut.dismiss()

        XCTAssertEqual(
            windowCalls(of: tracing),
            [
                .begin("window", .none, interval: 0), .end("window", .none, interval: 0),
                .begin("window", .none, interval: 1), .end("window", .none, interval: 1)
            ],
            "each window has an interval of its own, ended by its dismiss"
        )
    }

    func test_dismiss_withoutAHUD_recordsNothing() {
        guard let (sut, tracing) = makePresenter() else { return }

        sut.dismiss()

        XCTAssertEqual(tracing.calls, [], "there is no window whose interval could end")
    }

    func test_present_aShownState_isRecordedByTheTracingOfThePresenter() {
        guard let (sut, tracing) = makePresenter() else { return }
        let manager = HostLoadingManagerSpy(loadableState: .success("Saved", provider: provider))

        sut.present(HUDPresentation(manager))

        XCTAssertTrue(
            turnRunLoop(until: tracing.calls.contains(.event("state", .label("success")))),
            "the reporter that the presenter makes records through the same tracing"
        )
    }

    // MARK: - Scene connect and disconnect

    func test_sceneConnect_thenDisconnect_emitsBothEvents() {
        let sut = HUDOverlayLifecycle<HUDComposition>(sceneRecorder: SignpostHUDSceneRecorder(tracing: tracing))

        sut.sceneDidConnect(presenter: HUDOverlayPresenterSpy())
        sut.sceneDidDisconnect()

        XCTAssertEqual(
            tracing.calls,
            [.event("sceneConnect", .none), .event("sceneDisconnect", .none)],
            "an event for the connect and one for the disconnect"
        )
    }

    func test_sceneConnect_againWithoutADisconnect_recordsTheEarlierSceneAsLeft() {
        let sut = HUDOverlayLifecycle<HUDComposition>(sceneRecorder: SignpostHUDSceneRecorder(tracing: tracing))

        sut.sceneDidConnect(presenter: HUDOverlayPresenterSpy())
        sut.sceneDidConnect(presenter: HUDOverlayPresenterSpy())
        sut.sceneDidDisconnect()

        XCTAssertEqual(
            tracing.calls,
            [
                .event("sceneConnect", .none), .event("sceneDisconnect", .none),
                .event("sceneConnect", .none), .event("sceneDisconnect", .none)
            ],
            "every connect has its disconnect, a second connect on the same lifecycle included"
        )
    }

    func test_sceneDisconnect_withoutAConnectedScene_emitsNothing() {
        let sut = HUDOverlayLifecycle<HUDComposition>(sceneRecorder: SignpostHUDSceneRecorder(tracing: tracing))

        sut.sceneDidDisconnect()

        XCTAssertEqual(tracing.calls, [], "no scene was connected, so none disconnected")
    }

    func test_rootViewMovingBetweenScenes_emitsTheEventsOfEachScene() {
        let sut = RootViewHUDAttachment<HUDComposition>(sceneRecorder: SignpostHUDSceneRecorder(tracing: tracing))
        let first = HUDSceneSpy()
        let second = HUDSceneSpy()

        sut.viewDidMove(to: first)
        sut.viewDidMove(to: second)
        sut.viewDidMove(to: nil)

        XCTAssertEqual(
            tracing.calls,
            [
                .event("sceneConnect", .none), .event("sceneDisconnect", .none),
                .event("sceneConnect", .none), .event("sceneDisconnect", .none)
            ],
            "the attachment gives its tracing to the lifecycle, which records each scene it joins and leaves"
        )
    }

    // MARK: - The auto-hide

    func test_showSuccess_emitsTheScheduledAutoHideWithItsDelayInMilliseconds() {
        let (sut, _) = makeManager(autoHideDelay: .milliseconds(1500))

        sut.showSuccess("Saved", provider: DefaultDMLoadingViewProvider())

        XCTAssertEqual(tracing.calls, [.event("autoHideScheduled", .number(1500))], "the delay, in milliseconds")
    }

    func test_autoHideThatFires_emitsFiredAndNoCancel() throws {
        let (sut, scheduler) = makeManager()
        sut.showSuccess("Saved", provider: DefaultDMLoadingViewProvider())
        let pending = try XCTUnwrap(scheduler.scheduled.first, "a success schedules a hide")

        pending.runHide()

        XCTAssertEqual(
            tracing.calls,
            [.event("autoHideScheduled", .number(2000)), .event("autoHideFired", .none)],
            "the hide that fired was not cancelled, although it hides the state"
        )
    }

    func test_newStateWhileAnAutoHideIsPending_emitsCancelled() {
        let (sut, _) = makeManager()
        sut.showSuccess("Saved", provider: DefaultDMLoadingViewProvider())

        sut.showLoading(provider: DefaultDMLoadingViewProvider())

        XCTAssertEqual(
            tracing.calls,
            [.event("autoHideScheduled", .number(2000)), .event("autoHideCancelled", .none)],
            "the loading state stops the pending hide"
        )
    }

    func test_hideWithoutAPendingAutoHide_emitsNothing() {
        let (sut, _) = makeManager()
        sut.showLoading(provider: DefaultDMLoadingViewProvider())

        sut.hide()

        XCTAssertEqual(tracing.calls, [], "no hide was pending")
    }

    func test_lateCallbackOfACancelledAutoHide_emitsNoFired() throws {
        let (sut, scheduler) = makeManager()
        sut.showSuccess("Saved", provider: DefaultDMLoadingViewProvider())
        let cancelled = try XCTUnwrap(scheduler.scheduled.first, "a success schedules a hide")
        sut.showLoading(provider: DefaultDMLoadingViewProvider())

        cancelled.runHide()

        XCTAssertEqual(
            tracing.calls,
            [.event("autoHideScheduled", .number(2000)), .event("autoHideCancelled", .none)],
            "a callback that is ignored is not recorded as a hide that fired"
        )
    }

    func test_autoHideDelayBeyondTheRangeOfMilliseconds_isRecordedAsTheLargestNumber() {
        let (sut, _) = makeManager(autoHideDelay: .seconds(Int64.max))

        sut.showSuccess("Saved", provider: DefaultDMLoadingViewProvider())

        XCTAssertEqual(tracing.calls, [.event("autoHideScheduled", .number(.max))], "the number saturates")
    }

    // MARK: - A backdrop that could not be drawn

    func test_backdropFailureHandedToTheHost_emitsItsReasonAndReachesTheHost() throws {
        let tracing = TracingSpy()
        let host = BackdropFailureSpy()
        let sut = try XCTUnwrap(
            HUDBackdropFailureForwarder.leafHandler(for: { host.record($0) }, tracing: tracing),
            "a host that has a handler gives the blur view one"
        )

        sut(.effectUnavailable)
        sut(.maskCreationFailed)
        sut(.invalidMaxBlurRadius(-1))

        XCTAssertEqual(
            tracing.calls,
            [
                .event("backdropFailure", .label("effectUnavailable")),
                .event("backdropFailure", .label("maskCreationFailed")),
                .event("backdropFailure", .label("invalidConfiguration"))
            ],
            "one event for each failure, with the reason as a constant label"
        )
        XCTAssertEqual(
            host.received,
            [.effectUnavailable, .maskCreationFailed, .invalidConfiguration],
            "the host still receives each failure"
        )
    }

    // MARK: - Helpers

    private let provider = DefaultDMLoadingViewProvider().eraseToAnyViewProvider()
    /// The spy of the tests of the scenes and of the auto-hide; XCTest makes a test case per test.
    private let tracing = TracingSpy()

    private func windowCalls(of tracing: TracingSpy) -> [TracingSpy.Call] {
        tracing.calls.filter { call in
            switch call {
            case let .begin(name, _, _), let .end(name, _, _):
                name == "window"
            case .event:
                false
            }
        }
    }

    private func makeReporter() -> (sut: HUDStateReporter, tracing: TracingSpy) {
        let announcer = AccessibilitySpy()
        let coordinator = HUDAccessibilityCoordinator(announcer: announcer, contentHider: announcer)
        let tracing = TracingSpy()
        return (HUDStateReporter(coordinator: coordinator, tracing: tracing), tracing)
    }

    private func makePresenter(
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (sut: OverlayWindowPresenter, tracing: TracingSpy)? {
        // The frame does not matter: the HUD takes the size of the scene, not of this window.
        let probe = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        guard let scene = probe.windowScene else {
            XCTFail("A window made by UIWindow(frame:) belongs to no window scene.", file: file, line: line)
            return nil
        }
        let tracing = TracingSpy()
        let sut = OverlayWindowPresenter(windowScene: scene, announcer: AccessibilitySpy(), tracing: tracing)
        addTeardownBlock {
            sut.dismiss()
            probe.isHidden = true
        }
        return (sut, tracing)
    }

    private func makeManager(
        autoHideDelay: Duration = .seconds(2),
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> (sut: DMLoadingManagerMain, scheduler: AutoHideSchedulerSpy) {
        let scheduler = AutoHideSchedulerSpy()
        let sut = DMLoadingManagerMain(
            state: .none,
            settings: DMLoadingManagerDefaultSettings(autoHideDelay: autoHideDelay),
            autoHideScheduler: scheduler,
            tracing: tracing
        )
        trackForMemoryLeaks(sut, file: file, line: line)
        return (sut, scheduler)
    }
}
