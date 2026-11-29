//
//  DMUnLoader
//
//  Created by Mykola Dementiev
//

import Combine
import DMUnLoader
import UIKit
import XCTest

/// The scene delegate of the UIKit integration takes the manager of a scene from its helper.
/// `UIScene.ConnectionOptions` cannot be made in a test, so the tests call the step of
/// `scene(_:willConnectTo:options:)` that makes the manager and the root view controller.
@MainActor
final class DMSceneDelegateUIKitTests: XCTestCase {

    func test_makeRootViewController_helperWithItsOwnManager_usesTheHelpersManager() {
        let sut = makeSUT(OwnManagerHelper.self)
        let witness = HelperWitness { [weak sut] in sut?.loadingManager }
        OwnManagerHelper.witness = witness
        defer { OwnManagerHelper.witness = nil }

        let rootViewController = sut.makeRootViewController()

        XCTAssertEqual(witness.made.count, 1, "the helper makes one manager for the scene")
        XCTAssertTrue(sut.loadingManager === witness.made.first, "the delegate keeps the manager the helper made")
        XCTAssertTrue(witness.received === witness.made.first, "the root view controller receives that manager")
        XCTAssertTrue(witness.delegateHeldTheManager, "the delegate holds the manager while the root is built")
        XCTAssertTrue(rootViewController === witness.rootViewController, "the root is the one the helper built")
    }

    func test_makeRootViewController_helperWithoutAManagerOfItsOwn_getsADefaultManager() {
        let sut: DMSceneDelegateTypeUIKit<DefaultManagerHelper> = makeSUT(DefaultManagerHelper.self)

        _ = sut.makeRootViewController()
        let first = sut.loadingManager
        _ = sut.makeRootViewController()

        XCTAssertNotNil(first, "the default implementation of the helper makes a DMLoadingManagerMain")
        XCTAssertFalse(sut.loadingManager === first, "each call makes a manager of its own")
    }

    // MARK: - Helpers

    private func makeSUT<Helper: DMSceneDelegateHelper>(
        _ helper: Helper.Type,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> DMSceneDelegateUIKit<Helper> {
        let sut = DMSceneDelegateUIKit<Helper>()
        trackForMemoryLeaks(sut, file: file, line: line)
        return sut
    }
}

/// What a helper saw of one connection of a scene.
@MainActor
private final class HelperWitness {
    var made: [NamedManager] = []
    var received: NamedManager?
    var rootViewController: UIViewController?
    var delegateHeldTheManager = false
    let managerOfTheDelegate: () -> NamedManager?

    init(managerOfTheDelegate: @escaping () -> NamedManager?) {
        self.managerOfTheDelegate = managerOfTheDelegate
    }
}

@MainActor
private enum OwnManagerHelper: DMSceneDelegateHelper {
    static var witness: HelperWitness?

    static func makeLoadingManager() -> NamedManager {
        let manager = NamedManager(name: "of the helper")
        witness?.made.append(manager)
        return manager
    }

    static func makeUIKitRootViewHierarchy(loadingManager: NamedManager) -> UIViewController {
        let rootViewController = UIViewController()
        witness?.received = loadingManager
        witness?.delegateHeldTheManager = witness?.managerOfTheDelegate() === loadingManager
        witness?.rootViewController = rootViewController
        return rootViewController
    }
}

@MainActor
private enum DefaultManagerHelper: DMSceneDelegateHelper {
    static func makeUIKitRootViewHierarchy(loadingManager: DMLoadingManagerMain) -> UIViewController {
        UIViewController()
    }
}

/// A loading manager of a host, which has no initializer without arguments.
@MainActor
private final class NamedManager: DMLoadingManager {
    @Published private(set) var loadableState: DMLoadableType = .none
    let settings: any DMLoadingManagerSettings = DMLoadingManagerDefaultSettings()
    let name: String

    init(name: String) {
        self.name = name
    }

    func showLoading<PR: DMLoadingViewProvider>(provider: PR) {
        loadableState = .loading(provider: provider.eraseToAnyViewProvider())
    }

    func showSuccess<PR: DMLoadingViewProvider>(_ message: any DMLoadableTypeSuccess, provider: PR) {
        loadableState = .success(message, provider: provider.eraseToAnyViewProvider())
    }

    func showFailure<PR: DMLoadingViewProvider>(_ error: any Error, provider: PR, onRetry: (any DMAction)?) {
        loadableState = .failure(error: error, provider: provider.eraseToAnyViewProvider(), onRetry: onRetry)
    }

    func hide() {
        loadableState = .none
    }
}
