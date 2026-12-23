import Foundation

/// SF Symbol names from §2.3, as strings so the presentation layer stays Foundation-only.
/// Names must be checked in the SF Symbols app (DESIGN §14, fix during build 7).
enum PopoverSymbols {
    // Stage symbols (the signature move).
    static let stageToDo = "circle"
    static let stageInProgress = "circle.lefthalf.filled"
    static let stageDone = "checkmark.circle.fill"
    static let stageUnknown = "circle.dashed"

    /// The top-priority mark on a row (§2.5).
    static let priorityMark = "chevron.up.2"
    /// One dot for both "New" and "Changed", drawn at 6 pt.
    static let markerDot = "circle.fill"

    // Attention-line symbols.
    static let stale = "clock"
    static let offline = "wifi.slash"
    static let warning = "exclamationmark.triangle"
    static let signInRejected = "person.crop.circle.badge.exclamationmark"
    static let accountNotConfirmed = "person.crop.circle.badge.questionmark"

    // Chrome.
    static let gear = "gearshape"
    /// The done-stage disclosure indicator, rotated a quarter turn when expanded.
    static let disclosure = "chevron.right"
    static let needsAction = "exclamationmark.circle"

    static func stage(_ stage: WorkflowStage) -> String {
        switch stage {
        case .toDo: stageToDo
        case .inProgress: stageInProgress
        case .done: stageDone
        case .unknown: stageUnknown
        }
    }

    /// The attention-line symbol for a failure past its budget: offline `wifi.slash`, rate limited
    /// `clock` (the settings surface's symbol for it), every other cause the triangle.
    static func failure(_ failure: SyncFailure) -> String {
        switch failure {
        case .offline: offline
        case .rateLimited: stale
        default: warning
        }
    }
}
