import Foundation

/// SF Symbol names from §2.3, as strings so the presentation layer stays Foundation-only.
/// Names must be checked in the SF Symbols app (DESIGN §14, fix during build 7).
enum PopoverSymbols {
    // Stage symbols (the signature move).
    static let stageToDo = "circle"
    static let stageInProgress = "circle.lefthalf.filled"
    static let stageDone = "checkmark.circle.fill"
    static let stageUnknown = "circle.dashed"

    // Reason symbols.
    static let overdue = "calendar.badge.exclamationmark"
    static let due = "calendar"
    static let topPriority = "chevron.up.2"

    // Marker symbols.
    static let markerNew = "plus.circle"
    static let markerChanged = "circle.fill"

    // Rail symbols (attention variant only).
    static let stale = "clock"
    static let offline = "wifi.slash"
    static let warning = "exclamationmark.triangle"
    static let signInRejected = "person.crop.circle.badge.exclamationmark"
    static let accountNotConfirmed = "person.crop.circle.badge.questionmark"
    static let unconfigured = "gearshape"

    // Chrome.
    static let refresh = "arrow.clockwise"
    static let settings = "gearshape"
    static let more = "ellipsis.circle"
    static let find = "magnifyingglass"
    static let needsAction = "exclamationmark.circle"

    static func stage(_ stage: WorkflowStage) -> String {
        switch stage {
        case .toDo: stageToDo
        case .inProgress: stageInProgress
        case .done: stageDone
        case .unknown: stageUnknown
        }
    }

    static func reason(_ reason: NeedsYouReason) -> String {
        switch reason {
        case .overdue: overdue
        case .dueToday, .dueTomorrow, .dueInTwoDays: due
        case .topPriority: topPriority
        }
    }

    static func marker(_ marker: ChangeMarker) -> String {
        switch marker {
        case .new: markerNew
        case .changed: markerChanged
        }
    }
}
