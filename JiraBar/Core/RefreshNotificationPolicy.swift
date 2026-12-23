import Foundation

/// What started a refresh (§6.4 `IssueStore.refresh(trigger:)`).
enum RefreshTrigger: Hashable, Sendable {
    case launch
    case timer
    case wake
    case networkReturn
    case windowOpen
    /// The refresh after a move (§2.7.4).
    case afterMove
    /// Settings closed: a refresh with the saved values (OD-Q14).
    case settingsClosed
    /// Refresh in the header, ⌘R, or Refresh in the gear or secondary-click menu.
    case userInitiated
    /// "Try again": also re-runs the identity probe after a Server 401 (§2.5).
    case tryAgain

    /// A click or a key the developer pressed (§2.7.5).
    var isUserInitiated: Bool { self == .userInitiated || self == .tryAgain }

    /// Wake and network-return failures that are offline or unreachable retry once, 15 s later (§2.7.3).
    var retriesConnectivityFailure: Bool { self == .wake || self == .networkReturn }
}

/// Whether a failed refresh posts the existing notification (§2.7.5, OD8).
enum RefreshNotificationPolicy {
    enum Decision: Hashable, Sendable {
        /// Post it: a user-clicked Refresh always notifies, offline included (`708b3ef`, OD8).
        case notify
        /// Post it only if `NotificationGate` allows (background, window closed).
        case gated
        /// Never: background offline, or the window is open and shows it in place.
        case silent
    }

    static func decision(for failure: SyncFailure, trigger: RefreshTrigger, windowOpen: Bool) -> Decision {
        if trigger.isUserInitiated { return .notify }
        if failure == .offline { return .silent }
        return windowOpen ? .silent : .gated
    }
}
