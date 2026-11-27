//  Created by Mykola Dementiev
//

import UIKit

/// Supplies the loading manager and the root view controller of a scene to the UIKit
/// integration, `DMSceneDelegateUIKit`. The library calls both on the main actor, once for each
/// scene that connects: first the manager, then the root view controller.
public protocol DMSceneDelegateHelper {
    /// The type of the loading manager of a scene: `DMLoadingManagerMain` unless the helper names
    /// another one.
    associatedtype Manager: DMLoadingManager = DMLoadingManagerMain

    /// Returns the loading manager of a scene. A helper whose `Manager` is `DMLoadingManagerMain`
    /// need not declare it: the default returns a manager with its default settings.
    @MainActor static func makeLoadingManager() -> Manager

    /// Returns the root view controller of the main window of a scene, for the loading manager of
    /// that scene.
    @MainActor static func makeUIKitRootViewHierarchy(loadingManager: Manager) -> UIViewController
}

extension DMSceneDelegateHelper where Manager == DMLoadingManagerMain {
    /// A `DMLoadingManagerMain` with its default settings.
    @MainActor public static func makeLoadingManager() -> DMLoadingManagerMain {
        DMLoadingManagerMain()
    }
}
