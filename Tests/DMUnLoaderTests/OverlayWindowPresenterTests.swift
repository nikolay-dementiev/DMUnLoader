//
//  DMUnLoader
//
//  Created by Mykola Dementiev
//

import SwiftUI
import UIKit
import ViewInspector
import XCTest
import DMCore
import DMUnLoader

/// The real presenter over a real window scene, with a loading manager of the host's own. The package tests
/// run with no connected scene; a window made by `UIWindow(frame:)` belongs to a scene of its own, which
/// the presenter uses as it uses the scene of an app. No accessibility automation is on: the tests read
/// what the manager is asked and what the announcer is told, not the accessibility tree.
@MainActor
final class OverlayWindowPresenterTests: XCTestCase {

    // MARK: - Who hides

    func test_hostManagerInASuccess_withATinyAutoHideDelay_isNeverHiddenByThePresenter() {
        let announcer = AccessibilitySpy()
        // This manager clears its state when it is asked to hide, so a hide by the presenter would show in the
        // state as well as in the count.
        guard let sut = makeSUT(
            state: Self.success,
            settings: DMLoadingManagerDefaultSettings(autoHideDelay: .milliseconds(10)),
            hideClearsState: true,
            announcer: announcer
        ) else { return }
        XCTAssertTrue(
            turnRunLoop(until: announcer.events.contains(.screenChanged(focusing: nil)), timeout: TestTiming.callbackAllowance),
            "the view of the HUD reported the success to the window"
        )

        // The one wait of fixed length in these tests, and it is bounded on purpose: the presenter has no
        // scheduler to give it, and a presenter that behaves hides nothing, so there is no event to wait
        // for. A presenter that hid on a clock would do it within the 10 ms of the delay. A machine that
        // stalls for more than this wait would miss such a presenter; it can never fail a correct one.
        turnRunLoop(for: 0.3)

        XCTAssertEqual(sut.manager.hideCount, 0, "a manager of the host's own is hidden by the host, never by the presenter")
        XCTAssertEqual(sut.manager.loadableState.phase, .success, "the success is still shown, as a hide would have cleared it")
        // The control: the manager is attached, and the one way the window hides a HUD reaches it.
        _ = sut.window?.accessibilityPerformEscape()
        XCTAssertEqual(sut.manager.hideCount, 1, "the escape of the HUD window asks the manager to hide, once")
    }

    // MARK: - The escape of the HUD window

    func test_escape_onARefusingManager_asksItToHideExactlyOnce() {
        guard let sut = makeSUT(state: Self.success, settings: Self.settings(), announcer: AccessibilitySpy()) else { return }

        let handled = sut.window?.accessibilityPerformEscape()

        XCTAssertEqual(sut.manager.hideCount, 1, "the escape asks the manager once to hide the success")
        XCTAssertEqual(handled, false, "the success is still shown after the call, so the escape reports that it did not go")
    }

    func test_escape_whenTheBackdropRuleRefuses_asksForNoHideAndReportsThatTheHUDStayed() {
        let rules = DMHUDDismissalRules(success: DMHUDDismissal(backdropTapHides: false))
        guard let sut = makeSUT(
            state: Self.success,
            settings: Self.settings(hudDismissal: rules),
            announcer: AccessibilitySpy()
        ) else { return }

        // That the window has an escape handler at all is shown by the two tests above, which see the manager
        // asked to hide; without a handler this test would see no hide either.
        let handled = sut.window?.accessibilityPerformEscape()
        let tapOutsideTheCard = DefaultHUDViewModel(model: LoadingManagerHUDModel(sut.manager)).backdropTapped()

        XCTAssertEqual(sut.manager.hideCount, 0, "the escape does what a tap outside the card does: the rule says no hide")
        XCTAssertEqual(handled, false, "the escape reports that the HUD stayed")
        XCTAssertEqual(tapOutsideTheCard, handled, "a tap outside the card gives the same answer as the escape")
    }

    // MARK: - The lifetime of a replaced manager

    func test_escapeHandler_ofAReplacedManager_keepsNoManagerAlive() {
        var shownFirst: Fixture? = makeSUT(state: Self.success, settings: Self.settings(), announcer: AccessibilitySpy())
        guard let presenter = shownFirst?.presenter, let handlerOfFirst = shownFirst?.window?.escapeHandler else {
            XCTFail("The first HUD has a presenter and a window with an escape handler.")
            return
        }
        // A capture list holds it weakly: `weak let` needs Swift 6.3, and a `weak var` that nothing assigns warns.
        let firstIsReleased = { [weak first = shownFirst?.manager] in first == nil }

        // A second manager takes over the window: its root view replaces that of the first, and its
        // escape handler replaces the first one. The test still holds the handler of the first.
        presenter.present(HUDPresentation(HostLoadingManagerSpy()))
        shownFirst = nil

        // The wait ends on a positive signal, the release itself, so there is no fixed length to outlast:
        // a manager that nothing holds is gone in the first turns of the run loop. A handler that held it
        // would run the wait to its limit and fail the test. Only a machine stalled for the whole limit
        // could fail a correct handler.
        let released = turnRunLoop(until: firstIsReleased(), timeout: TestTiming.callbackAllowance)

        XCTAssertTrue(released, "the escape handler of the window held the manager that the window had replaced")
        XCTAssertFalse(handlerOfFirst(), "the handler of a manager that is gone reports that nothing went")
    }

    // MARK: - The root view of the window

    func test_rootView_appliesTheSystemAccessibilitySettings() throws {
        guard let sut = makeSUT(state: Self.success, settings: Self.settings(), announcer: AccessibilitySpy()),
              let hosting = sut.window?.rootViewController as? UIHostingController<AnyView> else {
            XCTFail("The HUD window has a hosting controller of an AnyView.")
            return
        }

        let sceneView = try hosting.rootView.inspect().anyView().view(DMHudSceneView<HostLoadingManagerSpy>.self)

        XCTAssertNoThrow(
            try sceneView.modifier(SystemAccessibilitySettings.self),
            "the view in the window takes Reduce Motion and Reduce Transparency from the system"
        )
    }

    // MARK: - A HUD that comes after a dismiss

    func test_present_afterADismiss_hidesTheContentUnderTheNewWindow() {
        // The frame does not matter: the HUD takes the size of the scene, not of this window.
        let probe = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        guard let scene = probe.windowScene else {
            XCTFail("A window made by UIWindow(frame:) belongs to no window scene.")
            return
        }
        let appWindow = UIWindow(windowScene: scene)
        appWindow.isHidden = false
        let presenter = OverlayWindowPresenter(windowScene: scene, announcer: AccessibilitySpy(), tracing: NoTracing())
        addTeardownBlock {
            presenter.dismiss()
            appWindow.isHidden = true
            probe.isHidden = true
        }
        presenter.present(HUDPresentation(HostLoadingManagerSpy(loadableState: Self.success, settings: Self.settings())))
        // The view of the HUD delivers its state after the window is made, so the hide comes a turn later.
        XCTAssertTrue(
            turnRunLoop(until: appWindow.accessibilityElementsHidden, timeout: TestTiming.callbackAllowance),
            "the first HUD hid the window under it from assistive technology"
        )
        presenter.dismiss()
        XCTAssertFalse(appWindow.accessibilityElementsHidden, "the window is reachable again once the HUD is gone")

        presenter.present(HUDPresentation(HostLoadingManagerSpy(loadableState: Self.success, settings: Self.settings())))

        // The wait ends on the hide itself. A coordinator that stayed bound to the window that went hides
        // the windows of a scene that window has left, which are none, so the wait would run to its limit.
        XCTAssertTrue(
            turnRunLoop(until: appWindow.accessibilityElementsHidden, timeout: TestTiming.callbackAllowance),
            "the HUD that came after a dismiss hid the window under it from assistive technology"
        )
    }

    // MARK: - A presentation that was made before it was presented

    func test_present_aPresentationMadeBeforeTheManagerShowedAnything_showsTheStateAndTheLevelOfTheMomentOfPresenting() {
        let manager = HostLoadingManagerSpy(loadableState: .none, settings: Self.settings())
        let presentation = HUDPresentation(manager)
        // The manager changes after the presentation is made, as one does that is set before it has a HUD to show.
        manager.set(Self.success)
        manager.replaceSettings(with: DMLoadingManagerDefaultSettings(autoHideDelay: .seconds(600), hudWindowLevel: .alert))

        guard let sut = makeSUT(presenting: manager, presentation: presentation, announcer: AccessibilitySpy()) else { return }

        XCTAssertEqual(sut.window?.interceptsTouches, true, "the window shows the success of the moment of presenting")
        XCTAssertEqual(sut.window?.windowLevel, .alert, "the window takes the level that the settings had when it was presented")
    }

    // MARK: - What the HUD announces for a state that changes

    func test_anotherFailureInTheSamePhase_postsScreenChangedAgain() {
        let announcer = AccessibilitySpy()
        let provider = DefaultDMLoadingViewProvider().eraseToAnyViewProvider()
        guard let sut = makeSUT(
            state: .failure(error: PresenterTestFailure.first, provider: provider, onRetry: nil),
            settings: Self.settings(),
            announcer: announcer
        ) else { return }
        XCTAssertTrue(
            turnRunLoop(until: Self.screenChangedCount(of: announcer) == 1, timeout: TestTiming.callbackAllowance),
            "the first failure was announced"
        )

        sut.manager.set(.failure(error: PresenterTestFailure.second, provider: provider, onRetry: nil))

        // Another error under one provider is another content in the same phase, and the screen changed.
        XCTAssertTrue(
            turnRunLoop(until: Self.screenChangedCount(of: announcer) == 2, timeout: TestTiming.callbackAllowance),
            "another failure in the same phase was announced again"
        )
    }

    func test_managerOfAnotherType_withAnEqualState_announcesNothingMore() {
        let announcer = AccessibilitySpy()
        let state = Self.success
        guard let sut = makeSUT(state: state, settings: Self.settings(), announcer: announcer),
              let window = sut.window else { return }
        XCTAssertTrue(
            turnRunLoop(until: Self.screenChangedCount(of: announcer) == 1, timeout: TestTiming.callbackAllowance),
            "the first HUD was announced"
        )
        let eventsOfTheFirst = announcer.events

        // A manager of another type is another view in the window, so the view delivers its state once as
        // it appears, equal or not. A manager of the same type is the same view and delivers nothing for an
        // equal state, so there is nothing to wait for and it is not tried here.
        sut.presenter.present(HUDPresentation(DMLoadingManagerMain(state: state, settings: Self.settings())))
        // The closure of the presenter that the view calls sets this flag and then tells the coordinator, in
        // one call on the main thread. The flag is set to false here, so it is true again only when the view
        // delivered its state, and the coordinator has been told by then. The wait ends on that delivery:
        // there is no fixed length to outlast, and no delivery that arrives later than the check.
        window.interceptsTouches = false
        let delivered = turnRunLoop(until: window.interceptsTouches, timeout: TestTiming.callbackAllowance)

        XCTAssertTrue(delivered, "the view of the manager of the other type delivered its state to the window")
        XCTAssertEqual(announcer.events, eventsOfTheFirst, "a state equal to the one shown is no change of content")
    }

    // MARK: - A manager that takes over a shown HUD at another window level

    func test_present_managerAtAHigherLevelTakesOver_hidesTheWindowThatIsNowUnderTheHUD() {
        let state = Self.success
        guard let rig = makeSceneWithACover() else { return }
        rig.presenter.present(
            HUDPresentation(HostLoadingManagerSpy(loadableState: state, settings: Self.settings(atLevel: .normal)))
        )
        XCTAssertTrue(
            turnRunLoop(until: rig.appWindow.accessibilityElementsHidden, timeout: TestTiming.callbackAllowance),
            "precondition: the first HUD hides the app window, which is under it"
        )
        XCTAssertFalse(rig.cover.accessibilityElementsHidden, "precondition: the cover is above the first HUD and reachable")

        // The same state: the level is the only thing that tells the HUD that the cover is under it now.
        rig.presenter.present(
            HUDPresentation(HostLoadingManagerSpy(loadableState: state, settings: Self.settings(atLevel: .normal + 2)))
        )

        XCTAssertTrue(
            turnRunLoop(until: rig.cover.accessibilityElementsHidden, timeout: TestTiming.callbackAllowance),
            "the cover is under the HUD of the new manager, so the HUD hides it"
        )
    }

    func test_present_managerAtALowerLevelTakesOver_givesBackTheWindowThatIsNowAboveTheHUD() {
        let state = Self.success
        guard let rig = makeSceneWithACover() else { return }
        rig.presenter.present(
            HUDPresentation(HostLoadingManagerSpy(loadableState: state, settings: Self.settings(atLevel: .normal + 2)))
        )
        XCTAssertTrue(
            turnRunLoop(until: rig.cover.accessibilityElementsHidden, timeout: TestTiming.callbackAllowance),
            "precondition: the first HUD hides the cover, which is under it"
        )
        XCTAssertTrue(rig.appWindow.accessibilityElementsHidden, "precondition: the first HUD hides the app window as well")

        rig.presenter.present(
            HUDPresentation(HostLoadingManagerSpy(loadableState: state, settings: Self.settings(atLevel: .normal)))
        )

        XCTAssertTrue(
            turnRunLoop(until: !rig.cover.accessibilityElementsHidden, timeout: TestTiming.callbackAllowance),
            "the cover is above the HUD of the new manager, so the HUD gives it back"
        )
        XCTAssertTrue(rig.appWindow.accessibilityElementsHidden, "the app window stays under the HUD and stays hidden")
    }

    func test_present_managerAtTheSameLevelTakesOver_hidesNoWindowThatCameAfterTheHUD() {
        let state = Self.success
        guard let rig = makeSceneWithACover() else { return }
        rig.presenter.present(
            HUDPresentation(HostLoadingManagerSpy(loadableState: state, settings: Self.settings(atLevel: .normal)))
        )
        XCTAssertTrue(
            turnRunLoop(until: rig.appWindow.accessibilityElementsHidden, timeout: TestTiming.callbackAllowance),
            "precondition: the first HUD hides the app window, which is under it"
        )
        // A window that comes after the HUD is not part of what the HUD hid when it appeared.
        let lateWindow = UIWindow(windowScene: rig.windowScene)
        lateWindow.isHidden = false
        addTeardownBlock { lateWindow.isHidden = true }

        rig.presenter.present(
            HUDPresentation(HostLoadingManagerSpy(loadableState: state, settings: Self.settings(atLevel: .normal)))
        )

        // The level did not change, so nothing is worked out again. The work would be done within the call
        // of `present`, so the check needs no wait.
        XCTAssertFalse(
            lateWindow.accessibilityElementsHidden,
            "a manager at the same level is no reason to hide a window that came after the HUD"
        )
    }

    // MARK: - Helpers

    private static func screenChangedCount(of announcer: AccessibilitySpy) -> Int {
        announcer.events.filter { $0 == .screenChanged(focusing: nil) }.count
    }

    private static var success: DMLoadableType {
        .success("Saved", provider: DefaultDMLoadingViewProvider().eraseToAnyViewProvider())
    }

    private static func settings(hudDismissal: DMHUDDismissalRules = DMHUDDismissalRules()) -> DMLoadingManagerDefaultSettings {
        DMLoadingManagerDefaultSettings(autoHideDelay: .seconds(600), hudDismissal: hudDismissal)
    }

    private static func settings(atLevel level: UIWindow.Level) -> DMLoadingManagerDefaultSettings {
        DMLoadingManagerDefaultSettings(autoHideDelay: .seconds(600), hudWindowLevel: level)
    }

    @MainActor
    private struct SceneWithACover {
        let windowScene: UIWindowScene
        let presenter: OverlayWindowPresenter
        let appWindow: UIWindow
        let cover: UIWindow
    }

    /// The real presenter over the scene of a bare window, which holds the app's own window at the normal
    /// level and a cover one level above it. The test gets `nil` when it has failed already: the window
    /// belongs to no scene.
    private func makeSceneWithACover(
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> SceneWithACover? {
        // The frame does not matter: the HUD takes the size of the scene, not of this window.
        let probe = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        guard let scene = probe.windowScene else {
            XCTFail("A window made by UIWindow(frame:) belongs to no window scene.", file: file, line: line)
            return nil
        }
        let appWindow = UIWindow(windowScene: scene)
        appWindow.isHidden = false
        let cover = UIWindow(windowScene: scene)
        cover.windowLevel = .normal + 1
        cover.isHidden = false
        let presenter = OverlayWindowPresenter(windowScene: scene, announcer: AccessibilitySpy(), tracing: NoTracing())
        addTeardownBlock {
            presenter.dismiss()
            cover.isHidden = true
            appWindow.isHidden = true
            probe.isHidden = true
            XCTAssertTrue(
                scene.windows.compactMap { $0 as? DMPassThroughWindow }.isEmpty,
                "the HUD window left its scene when the test ended",
                file: file,
                line: line
            )
        }
        return SceneWithACover(windowScene: scene, presenter: presenter, appWindow: appWindow, cover: cover)
    }

    @MainActor
    private struct Fixture {
        let manager: HostLoadingManagerSpy
        let scene: UIWindowScene
        let presenter: OverlayWindowPresenter

        var window: DMPassThroughWindow? {
            scene.windows.compactMap { $0 as? DMPassThroughWindow }.first
        }
    }

    /// The real presenter, showing a manager of the host's own over the scene of a bare window. The test
    /// gets `nil` when it has failed already: the window belongs to no scene.
    ///
    /// The manager is not checked for a leak: on the scene of a bare window the HUD window, its controller
    /// and the manager of the last HUD outlive `dismiss()` for seconds, although the window has left its scene.
    private func makeSUT(
        state: DMLoadableType,
        settings: any DMLoadingManagerSettings,
        hideClearsState: Bool = false,
        announcer: AccessibilitySpy,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> Fixture? {
        let manager = HostLoadingManagerSpy(loadableState: state, settings: settings, hideClearsState: hideClearsState)
        return makeSUT(presenting: manager, announcer: announcer, file: file, line: line)
    }

    /// The same, for a manager that the test made and set up. The presenter shows `presentation`, which must
    /// be one of `manager`, when the test made it before, and a presentation made now when the test did not.
    private func makeSUT(
        presenting manager: HostLoadingManagerSpy,
        presentation: HUDPresentation<HUDComposition>? = nil,
        announcer: AccessibilitySpy,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> Fixture? {
        // The frame does not matter: the HUD takes the size of the scene, not of this window.
        let probe = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        guard let scene = probe.windowScene else {
            XCTFail("A window made by UIWindow(frame:) belongs to no window scene.", file: file, line: line)
            return nil
        }
        let presenter = OverlayWindowPresenter(windowScene: scene, announcer: announcer, tracing: NoTracing())
        presenter.present(presentation ?? HUDPresentation(manager))
        // The presenter is held strongly on purpose: a weak reference would be gone when the test method
        // returns, and the HUD window would stay in its scene.
        addTeardownBlock {
            presenter.dismiss()
            probe.isHidden = true
            XCTAssertTrue(
                scene.windows.compactMap { $0 as? DMPassThroughWindow }.isEmpty,
                "the HUD window left its scene when the test ended",
                file: file,
                line: line
            )
        }
        return Fixture(manager: manager, scene: scene, presenter: presenter)
    }
}

private enum PresenterTestFailure: Error {
    case first
    case second
}
