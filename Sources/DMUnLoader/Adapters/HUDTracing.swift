//
//  DMUnLoader
//
//  Created by Mykola Dementiev
//

package import DMCore

/// What the HUD records for a performance tool such as Instruments: signposts of the subsystem
/// "DMUnLoader", category "hud".
package enum HUDTracing {
    /// The tracing that the library records through. A test gives a type one of its own instead.
    package static let system: any Tracing = SystemTracing(subsystem: "DMUnLoader", category: "hud")

    /// The scenes of the HUD, recorded through ``system``.
    package static let sceneRecorder: any HUDSceneRecorder = SignpostHUDSceneRecorder(tracing: system)
}

/// Records the scenes of the HUD as signposts.
package struct SignpostHUDSceneRecorder: HUDSceneRecorder {
    private let tracing: any Tracing

    package init(tracing: any Tracing) {
        self.tracing = tracing
    }

    package func sceneDidConnect() {
        tracing.emitEvent("sceneConnect")
    }

    package func sceneDidDisconnect() {
        tracing.emitEvent("sceneDisconnect")
    }
}

extension HUDPhase {
    /// The name of the phase in a signpost.
    var traceLabel: StaticString {
        switch self {
        case .none: "none"
        case .loading: "loading"
        case .success: "success"
        case .failure: "failure"
        case .failureWithRetry: "failureWithRetry"
        }
    }
}

extension DMHUDBackdropFailure {
    /// The name of the reason in a signpost.
    var traceLabel: StaticString {
        switch self {
        case .effectUnavailable: "effectUnavailable"
        case .maskCreationFailed: "maskCreationFailed"
        case .invalidConfiguration: "invalidConfiguration"
        }
    }
}

extension Duration {
    /// The whole milliseconds of the duration, for a signpost. A duration beyond the range of the
    /// number gives its largest or smallest value: a host may set a delay that is never reached.
    var wholeMilliseconds: Int64 {
        let (seconds, attoseconds) = components
        let (scaled, scalingOverflowed) = seconds.multipliedReportingOverflow(by: 1000)
        let (total, addingOverflowed) = scaled.addingReportingOverflow(attoseconds / 1_000_000_000_000_000)
        guard !scalingOverflowed, !addingOverflowed else {
            return seconds > 0 ? .max : .min
        }
        return total
    }
}
