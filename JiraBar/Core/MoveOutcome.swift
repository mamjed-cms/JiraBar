import Foundation

/// Why a transition POST failed, one class per remedy (§3 "Move failed" rows, F1).
enum MoveFailure: Hashable, Sendable {
    /// 400 with field `errors` (P15).
    case needsFields(target: String?)
    /// 401; on Server also 403.
    case signInRejected
    /// 409 (Cloud).
    case conflict
    /// 400 without field errors, Data Center 500, a Cloud 403, or any other non-2xx.
    case notAccepted(code: Int, message: String?)
    /// 404.
    case notFound
    /// No network: the request was not sent.
    case offline
    /// Host unreachable or timed out after the request may have reached Jira.
    case lostContact
}

/// The state of a move for one issue key, kept apart from the snapshot (§2.7.4).
enum MoveOutcome: Hashable, Sendable {
    case pending(target: String?)
    /// 2xx and the refresh succeeded. `reportedStatus` is the status the refreshed issue reports (F14).
    case succeeded(reportedStatus: String, stillListed: Bool)
    /// 2xx, then the refresh failed.
    case succeededRefreshFailed
    case failed(MoveFailure)

    /// Move stays disabled while pending, after a move whose refresh failed, and after lost contact.
    var disablesMove: Bool {
        switch self {
        case .pending, .succeededRefreshFailed, .failed(.lostContact): true
        case .succeeded, .failed: false
        }
    }

    var isPending: Bool {
        if case .pending = self { true } else { false }
    }

    /// Classifies a transition POST (P15, P17). Returns `nil` when Jira accepted it (2xx).
    static func classify(
        statusCode: Int?,
        urlErrorCode: Int?,
        body: Data?,
        instance: JiraInstanceType,
        pathSatisfied: Bool,
        target: String?
    ) -> MoveFailure? {
        guard pathSatisfied else { return .offline }
        if let urlErrorCode {
            switch URLError.Code(rawValue: urlErrorCode) {
            case .notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff, .callIsActive:
                return .offline
            default:
                return .lostContact
            }
        }
        guard let statusCode else { return .lostContact }
        let errorBody = JiraErrorBody.decode(body)
        switch statusCode {
        case 200..<300:
            return nil
        case 400 where errorBody?.hasFieldErrors == true:
            return .needsFields(target: target)
        case 401:
            return .signInRejected
        case 403 where instance == .server:
            return .signInRejected
        case 404:
            return .notFound
        case 409:
            return .conflict
        default:
            return .notAccepted(code: statusCode, message: errorBody?.firstMessage)
        }
    }
}
