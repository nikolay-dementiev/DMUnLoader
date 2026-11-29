//
//  DMUnLoader
//
//  Created by Mykola Dementiev
//

/// Records the scenes that a HUD joins and leaves.
package protocol HUDSceneRecorder: Sendable {
    /// A scene connected.
    func sceneDidConnect()

    /// The connected scene disconnected.
    func sceneDidDisconnect()
}
