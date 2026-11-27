//
//  DMUnLoader
//
//  Created by Mykola Dementiev
//

package import DMCore
import DMVariableBlurView

/// Turns the handler of the host into the handler of DMVariableBlurView.
package enum HUDBackdropFailureForwarder {
    /// The handler for a blur view that reports to `host`, or `nil` when the host has none, so that
    /// the blur view keeps writing its own line to the log. The handler records a signpost for each
    /// failure it hands to the host.
    @MainActor
    package static func leafHandler(
        for host: (@MainActor @Sendable (DMHUDBackdropFailure) -> Void)?,
        tracing: any Tracing = HUDTracing.system
    ) -> (@MainActor (DMVariableBlurError) -> Void)? {
        guard let host else {
            return nil
        }
        return { error in
            let failure = DMHUDBackdropFailure(error)
            tracing.emitEvent("backdropFailure", .label(failure.traceLabel))
            host(failure)
        }
    }
}
