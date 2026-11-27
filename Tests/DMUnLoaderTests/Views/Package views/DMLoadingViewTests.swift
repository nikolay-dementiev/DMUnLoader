//
//  DMUnLoader
//
//  Created by Mykola Dementiev
//

import XCTest
@testable import DMUnLoader
import SwiftUI
import SnapshotTesting
import ViewInspector

@MainActor
final class DMLoadingViewTests: XCTestCase {

    override func invokeTest() {
        withSnapshotTesting(diffTool: .ksdiff) {
            super.invokeTest()
        }
    }
    
    // MARK: - Scenario 1: Verify Empty State (`.none`)
    
    func testLoadingView_ShowsEmptyStateWith_NoOverlayOrBackground_WhenLoadingStateIsNone() {
        // Given
        let loadingManager = StubDMLoadingManager(loadableState: .none)
        
        // When
        let sut = makeSUT(manager: loadingManager)
        
        // Then
        assertImageSnapshot(
            of: sut,
            style: .light,
            named: "View-EmptyState-No-Overlay-or-Background-iPhone13Pro-light"
        )
    }
    
    func test_noState_hasNeitherBackdropNorCard() {
        // Given
        let loadingManager = StubDMLoadingManager(loadableState: .none)

        // When
        let sut = makeSUT(manager: loadingManager)

        // Then
        XCTAssertThrowsError(
            try sut.inspect().find(ViewType.Color.self),
            "without a state the view draws no backdrop and no card"
        )
    }
    
    // MARK: - Scenario 2: Verify Loading State (`.loading`)
    
    func testLoadingView_ShowsLoadingView_WhenLoadingStateIsLoading() {
        // Given
        let provider = StubDMLoadingViewProvider()
        let loadingManager = StubDMLoadingManager(
            loadableState: .loading(
                provider: provider.eraseToAnyViewProvider()
            )
        )

        // When
        let sut = makeSUT(manager: loadingManager)

        // Then
        assertImageSnapshot(
            of: fadedIn(sut),
            style: .light,
            named: "View-LoadingState-iPhone13Pro-light"
        )
    }
    
    func test_loading_showsTheLoadingViewOfTheProvider() {
        // Given
        let provider = StubDMLoadingViewProvider()
        let loadingManager = StubDMLoadingManager(
            loadableState: .loading(
                provider: provider.eraseToAnyViewProvider()
            )
        )

        // When
        let sut = makeSUT(manager: loadingManager)

        // Then
        XCTAssertNoThrow(
            try sut.inspect().find(text: "Stub Loading View"),
            "while loading the view shows the loading view of the provider"
        )
    }
    
    func testLoadingView_BeforeAndAfterTheFadeIn_forState_Loading() {
        assertHUDBeforeAndAfterFadeIn(state:
                .loading(
                    provider: StubDMLoadingViewProvider()
                        .eraseToAnyViewProvider()
        ))
    }
    
    // MARK: - Scenario 3: Verify Failure State (`.failure`)
    
    func testLoadingView_ShowsFailureView_WhenLoadingStateIsFailure() {
        // Given
        let provider = StubDMLoadingViewProvider()
        let loadingManager = StubDMLoadingManager(
            loadableState: .failure(
                error: DMUnLoader.DMAppError.custom("Test Error"),
                provider: provider.eraseToAnyViewProvider(),
                onRetry: DMButtonAction {}
            )
        )

        // When
        let sut = makeSUT(manager: loadingManager)

        // Then
        assertImageSnapshot(
            of: fadedIn(sut),
            style: .light,
            named: "View-FailureState-iPhone13Pro-light"
        )
    }
    
    func test_failure_showsTheErrorViewOfTheProvider() {
        // Given
        let provider = StubDMLoadingViewProvider()
        let loadingManager = StubDMLoadingManager(
            loadableState: .failure(
                error: DMUnLoader.DMAppError.custom("Test Error"),
                provider: provider.eraseToAnyViewProvider()
            )
        )

        // When
        let sut = makeSUT(manager: loadingManager)

        // Then
        XCTAssertNoThrow(
            try sut.inspect().find(text: "Stub Error View"),
            "a failure shows the error view of the provider"
        )
    }
    
    func testLoadingView_BeforeAndAfterTheFadeIn_forState_Failure() {
        let provider = StubDMLoadingViewProvider()
        assertHUDBeforeAndAfterFadeIn(
            state:
                    .failure(
                        error: DMUnLoader.DMAppError.custom("Test Error"),
                        provider: provider.eraseToAnyViewProvider()
                    )
        )
    }
    
    // MARK: - Scenario 4: Verify Success State (`.success`)
    
    func testLoadingView_ShowsSuccessView_WhenLoadingStateIsSuccess() {
        // Given
        let provider = StubDMLoadingViewProvider()
        let loadingManager = StubDMLoadingManager(
            loadableState: .success(
                "Test Success",
                provider: provider.eraseToAnyViewProvider()
            )
        )

        // When
        let sut = makeSUT(manager: loadingManager)

        // Then
        assertImageSnapshot(
            of: fadedIn(sut),
            style: .light,
            named: "View-SuccessState-iPhone13Pro-light"
        )
    }
    
    func test_success_showsTheSuccessViewOfTheProvider() {
        // Given
        let provider = StubDMLoadingViewProvider()
        let loadingManager = StubDMLoadingManager(
            loadableState: .success(
                "Test Success",
                provider: provider.eraseToAnyViewProvider()
            )
        )

        // When
        let sut = makeSUT(manager: loadingManager)

        // Then
        XCTAssertNoThrow(
            try sut.inspect().find(text: "Stub Success View"),
            "a success shows the success view of the provider"
        )
    }
    
    func testLoadingView_BeforeAndAfterTheFadeIn_forState_Success() {
        let provider = StubDMLoadingViewProvider()
        assertHUDBeforeAndAfterFadeIn(
            state:
                    .success(
                        "Test Success",
                        provider: provider.eraseToAnyViewProvider()
                    )
        )
    }
    
    // MARK: - Scenario 5: Verify Tap Gesture Behavior
    
    func testLoadingView_DoesRespondToTapGestures_WhenInSuccessState() throws {
        // Given & When
        let provider = StubDMLoadingViewProvider()
            .eraseToAnyViewProvider()
        let currentStateConditions: [(DMLoadableType, DMLoadableType)] = [
            (.success(
                "Test Success",
                provider: provider
            ), .none),
            (.loading(provider: provider), .loading(provider: provider)),
            (.failure(
                error: DMUnLoader.DMAppError.custom("Test Error"),
                provider: provider.eraseToAnyViewProvider(),
                onRetry: DMButtonAction {}
            ), .none)
        ]
        
        // Then
        try checktLoadingView_RespondToTapGestures_ForStates(currentStateConditions)
    }
    
    func test_card_takesTheLookOfTheProviderOfTheState() throws {
        let accessibleProvider = DefaultDMLoadingViewProvider(appearance: .accessible).eraseToAnyViewProvider()
        let standardProvider = DefaultDMLoadingViewProvider(appearance: .standard).eraseToAnyViewProvider()
        let viewModel = HUDViewModelSpy(showsHUD: true)
        let accessible = DMLoadingView(
            loadingManager: StubDMLoadingManager(loadableState: .success("Done", provider: accessibleProvider)),
            viewModel: viewModel,
            makeCloseCommand: { DMButtonAction(viewModel.closeTapped) }
        )
        let standard = DMLoadingView(
            loadingManager: StubDMLoadingManager(loadableState: .success("Done", provider: standardProvider)),
            viewModel: viewModel,
            makeCloseCommand: { DMButtonAction(viewModel.closeTapped) }
        )

        // Only the accessible card lays its content out in a `ViewThatFits`.
        XCTAssertNoThrow(
            try cardOf(accessible).find(ViewType.ViewThatFits.self),
            "a state of a provider of the accessible look gets the accessible card"
        )
        // The card is found before the search inside it, so that a card that is not found cannot pass as a card without one.
        let standardCard = try cardOf(standard)
        XCTAssertThrowsError(
            try standardCard.find(ViewType.ViewThatFits.self),
            "a state of a provider of the standard look keeps the card of the 1.x releases"
        )
    }

    func test_tapOnTheCard_isReportedToItsViewModel() throws {
        let viewModel = HUDViewModelSpy(showsHUD: true)
        let success = DMLoadableType.success("Done", provider: DefaultDMLoadingViewProvider().eraseToAnyViewProvider())
        let sut = DMLoadingView(
            loadingManager: StubDMLoadingManager(loadableState: success),
            viewModel: viewModel,
            makeCloseCommand: { DMButtonAction(viewModel.closeTapped) }
        )
        
        try cardOf(sut).callOnTapGesture()
        
        XCTAssertEqual(viewModel.calls, [.cardTapped], "a tap on the card goes to the view model as a tap on the card")
    }
    
    func test_tapOutsideTheCard_isReportedToItsViewModel() throws {
        let viewModel = HUDViewModelSpy(showsHUD: true)
        let success = DMLoadableType.success("Done", provider: DefaultDMLoadingViewProvider().eraseToAnyViewProvider())
        let sut = DMLoadingView(
            loadingManager: StubDMLoadingManager(loadableState: success),
            viewModel: viewModel,
            makeCloseCommand: { DMButtonAction(viewModel.closeTapped) }
        )
        
        try backdropOf(sut).callOnTapGesture()
        
        XCTAssertEqual(viewModel.calls, [.backdropTapped], "a tap outside the card goes to the view model as a backdrop tap")
    }
    
    func test_closeOnAFailure_runsTheCommandOfTheFactory() throws {
        let viewModel = HUDViewModelSpy(showsHUD: true)
        let failure = DMLoadableType.failure(
            error: DMAppError.custom("failed"),
            provider: DefaultDMLoadingViewProvider().eraseToAnyViewProvider()
        )
        let sut = DMLoadingView(
            loadingManager: StubDMLoadingManager(loadableState: failure),
            viewModel: viewModel,
            makeCloseCommand: { DMButtonAction(viewModel.closeTapped) }
        )
        
        try sut.inspect().find(button: "Close").tap()
        
        XCTAssertEqual(
            viewModel.calls,
            [.closeTapped],
            "Close on a failure runs the command that the factory made, which here reports to the view model"
        )
    }
    
    // MARK: - Close command
    
    func test_errorView_evaluatedAgain_callsTheFactoryOncePerEvaluationAndHandsOnWhatItMade() {
        let provider = ErrorViewProviderSpy()
        let erased = provider.eraseToAnyViewProvider()
        let factory = CloseCommandFactorySpy()
        let error = DMAppError.custom("failed")
        let manager = StubDMLoadingManager(loadableState: .failure(error: error, provider: erased))
        // Hosted, so that the view keeps what SwiftUI keeps of a view between its evaluations.
        ViewHosting.host(
            view: DMLoadingView(
                loadingManager: manager,
                viewModel: HUDViewModelSpy(showsHUD: true),
                makeCloseCommand: { factory.make() }
            )
        )
        defer { ViewHosting.expel() }
        XCTAssertTrue(
            turnRunLoop(until: !provider.closeIDs.isEmpty, timeout: TestTiming.callbackAllowance),
            "the view asked the provider for the error view within the callback allowance"
        )
        let evaluationsSoFar = provider.closeIDs.count
        
        // How often SwiftUI evaluates the view is its own business, so the count is not asserted: the
        // test waits until the view has asked the provider once more, whatever asked for it, and then
        // compares what the factory made with what the provider was handed.
        manager.showFailure(error, provider: erased, onRetry: nil)
        XCTAssertTrue(
            turnRunLoop(until: provider.closeIDs.count > evaluationsSoFar, timeout: TestTiming.callbackAllowance),
            "the view asked the provider again"
        )
        
        XCTAssertEqual(
            provider.closeIDs,
            factory.made.map(\.id),
            "each evaluation called the factory once and was handed the command that call made, in order"
        )
    }
    
    func test_stateOtherThanAFailure_evaluated_doesNotCallTheFactory() throws {
        let factory = CloseCommandFactorySpy()
        let provider = DefaultDMLoadingViewProvider().eraseToAnyViewProvider()
        let states: [DMLoadableType] = [.none, .loading(provider: provider), .success("Done", provider: provider)]
        
        for state in states {
            let sut = DMLoadingView(
                loadingManager: StubDMLoadingManager(loadableState: state),
                viewModel: HUDViewModelSpy(showsHUD: true),
                makeCloseCommand: { factory.make() }
            )
            _ = try cardOf(sut)
        }
        
        XCTAssertTrue(
            factory.made.isEmpty,
            "only the error view of a failure takes a Close command, so no other state asks for one"
        )
    }
    
    // MARK: - Helpers
    
    private func makeSUT<LM: DMLoadingManager>(manager loadingManager: LM) -> DMLoadingView<LM> {
        
        let viewModel = DefaultHUDViewModel(model: LoadingManagerHUDModel(loadingManager))
        let sut = DMLoadingView(
            loadingManager: loadingManager,
            viewModel: viewModel,
            makeCloseCommand: { DMButtonAction(viewModel.closeTapped) }
        )
        
        trackForMemoryLeaks(loadingManager)
        
        return sut
    }
    
    /// How long a view is hosted before its fade-in can have ended. The fade is a spring of
    /// 0.2 seconds.
    private static let fadeInTime: Double = 0.6

    /// The view hosted in a window of the snapshot device's size until its fade-in has ended, then taken
    /// out of the window, so a snapshot shows the HUD as a person sees it once it has appeared. The fade-in
    /// has ended when the view has run for the fade's duration and its rendering has stopped changing; on a
    /// busy machine the spring can still be moving after `fadeInTime`, so the stability is required too.
    private func fadedIn(_ view: some View) -> UIViewController {
        let controller = UIHostingController(rootView: view)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = controller
        window.isHidden = false
        let settled = controller.view.waitForSettledRendering(after: Self.fadeInTime)
        XCTAssertTrue(settled, "the HUD settles within the callback allowance, so the snapshot shows it faded in")
        window.isHidden = true
        window.rootViewController = nil
        return controller
    }

    private func assertHUDBeforeAndAfterFadeIn(
        state: DMLoadableType,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        // Given
        let loadingManager = StubDMLoadingManager(
            loadableState: state
        )

        // When
        let sut = makeSUT(manager: loadingManager)

        // Then
        assertImageSnapshot(
            of: sut,
            style: .light,
            named: "BeforeAnimation-\(state.diagnosticDescription)-iPhone13Pro-light",
            file: file,
            line: line
        )
        assertImageSnapshot(
            of: fadedIn(sut),
            style: .light,
            named: "AfterAnimation-\(state.diagnosticDescription)-iPhone13Pro-light",
            file: file,
            line: line
        )
    }
    
    /// The card of the shown HUD: the one `HUDCard` of the view, which carries the card's tap.
    private func cardOf<LM: DMLoadingManager>(
        _ sut: DMLoadingView<LM>
    ) throws -> InspectableView<ViewType.View<HUDCard<EmptyView>>> {
        // The search ignores the card's content type: only the card itself is used.
        try sut.inspect().find(HUDCard<EmptyView>.self)
    }
    
    /// The layer outside the card that takes the backdrop's tap: the one clear colour of the view.
    private func backdropOf<LM: DMLoadingManager>(_ sut: DMLoadingView<LM>) throws -> InspectableView<ViewType.Color> {
        try sut.inspect().find(ViewType.Color.self, where: { try $0.value() == Color.clear })
    }
    
    func checktLoadingView_RespondToTapGestures_ForStates(
        _ statesCondition: [(given: DMLoadableType, expected: DMLoadableType)],
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        for currentStateCondition in statesCondition {
            for target in ["card", "backdrop"] {
                // Given
                let loadingManager = StubDMLoadingManager(
                    loadableState: currentStateCondition.given
                )
                
                // When
                let sut = makeSUT(manager: loadingManager)
                
                // Then
                XCTAssertEqual(sut.loadingManager.loadableState,
                               currentStateCondition.given,
                               "The loading state should be `\(currentStateCondition.given)` before the user taps the \(target)",
                               file: file,
                               line: line)
                
                if target == "card" {
                    try cardOf(sut).callOnTapGesture()
                } else {
                    try backdropOf(sut).callOnTapGesture()
                }
                
                XCTAssertEqual(sut.loadingManager.loadableState,
                               currentStateCondition.expected,
                               "The state should be `\(currentStateCondition.expected)` after the user taps the \(target)",
                               file: file,
                               line: line)
            }
        }
    }
}

/// Records what the view reports to its view model.
@MainActor
private final class HUDViewModelSpy: HUDViewModel {
    enum Call: Equatable {
        case cardTapped
        case backdropTapped
        case closeTapped
    }
    
    let showsHUD: Bool
    private(set) var calls: [Call] = []
    
    init(showsHUD: Bool) {
        self.showsHUD = showsHUD
    }
    
    func cardTapped() {
        calls.append(.cardTapped)
    }
    
    func backdropTapped() -> Bool {
        calls.append(.backdropTapped)
        return false
    }
    
    func closeTapped() {
        calls.append(.closeTapped)
    }
}

/// Makes Close commands for a view and records each one it made, in the order it made them.
@MainActor
private final class CloseCommandFactorySpy {
    private(set) var made: [DMButtonAction] = []
    
    func make() -> DMButtonAction {
        let command = DMButtonAction {}
        made.append(command)
        return command
    }
}

/// Records the Close command of every error view it is asked for.
@MainActor
private final class ErrorViewProviderSpy: @MainActor DMLoadingViewProvider {
    private(set) var closeIDs: [UUID] = []
    
    func getErrorView(error: any Error, onRetry: (any DMAction)?, onClose: any DMAction) -> Color {
        closeIDs.append(onClose.id)
        return Color.clear
    }
}
