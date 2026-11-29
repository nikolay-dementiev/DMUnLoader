//
//  DMUnLoader
//
//  Created by Mykola Dementiev
//

package import DMCore

/// Tells the accessibility coordinator of one HUD window what the window shows, as a phase and a
/// content token, so the coordinator never receives or keeps a loading state, and records the phase
/// as a signpost.
///
/// The reporter compares each state with the one it was given before, whichever manager gave it, and
/// moves the revision of the token when they differ. It lives as long as the coordinator it feeds, so
/// a manager that takes over the window and shows a state equal to the last one changes nothing.
@MainActor
package final class HUDStateReporter {
    private let coordinator: HUDAccessibilityCoordinator
    private let tracing: any Tracing
    private var lastState: DMLoadableType?
    private var revision = 0

    package init(coordinator: HUDAccessibilityCoordinator, tracing: any Tracing) {
        self.coordinator = coordinator
        self.tracing = tracing
    }

    /// The HUD shows `state` now.
    package func report(_ state: DMLoadableType) {
        // No state before this one counts as a change, as the first state of a HUD is.
        if state != lastState {
            revision += 1
        }
        lastState = state
        tracing.emitEvent("state", .label(state.phase.traceLabel))
        coordinator.stateDidChange(to: state.phase, content: HUDContentToken(revision: revision))
    }

    /// The presenter removed the HUD, whatever it showed. The coordinator forgets the token it kept,
    /// so the next state enters the screen again, whether or not it equals the last one.
    package func hudDidGo() {
        coordinator.hudDidGo()
    }

    /// The presenter gave the HUD window another level. The state does not change, so the revision of
    /// the token stays; the coordinator only works out again which windows the window covers.
    package func hudWindowLevelDidChange() {
        coordinator.hudWindowLevelDidChange()
    }
}
