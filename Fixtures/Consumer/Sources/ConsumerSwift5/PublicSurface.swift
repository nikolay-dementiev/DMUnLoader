import SwiftUI
import DMUnLoader

// Symbols a consumer can reach today without importing anything else. Each line pins one
// part of the public contract that lives on a type the package does not own.
@MainActor
func publicSurfaceInUse() {
    _ = DMButtonAction { }
}
