import Foundation

/// How a sign-in was rejected (§3 Sign-in rejected).
enum SignInRejection: Hashable, Sendable {
    /// HTTP 401.
    case unauthorized
    /// HTTP 403 on Server/Data Center: "Jira refused access."
    case refused
    /// A Server response whose `X-AUSERNAME` is `anonymous` (P11, P19).
    case anonymous
}

/// Why the latest search failed (§3, §6.2).
enum SyncFailure: Hashable, Sendable {
    case offline
    case hostUnreachable
    case signInRejected(SignInRejection)
    case queryRejected(message: String?)
    /// `JiraEndpoints` could not build a URL from the configuration.
    case invalidConfiguration
    case server(code: Int)
    case unreadable
    /// HTTP 429: Jira asked JiraBar to slow down until `retryAt` (`Retry-After`, P28, A41). A failure
    /// cause beside offline, unreachable, server error and unreadable (settings cross-surface note 5).
    case rateLimited(retryAt: Date)

    /// The wait when a 429 carries no usable `Retry-After` (A41).
    static let defaultRetryDelay: TimeInterval = 60

    /// Sign-in rejected, query rejected or invalid site: precedence level 1, "!" (§3).
    var needsAction: Bool {
        switch self {
        case .signInRejected, .queryRejected, .invalidConfiguration: true
        case .offline, .hostUnreachable, .server, .unreadable, .rateLimited: false
        }
    }

    /// Order inside precedence level 1: sign-in rejected, then query rejected, then invalid site.
    var actionOrder: Int {
        switch self {
        case .signInRejected: 0
        case .queryRejected: 1
        case .invalidConfiguration: 2
        case .offline, .hostUnreachable, .server, .unreadable, .rateLimited: 3
        }
    }

    /// Offline or unreachable: the causes a wake or network-return refresh retries once (§2.7.3).
    var isConnectivity: Bool {
        switch self {
        case .offline, .hostUnreachable: true
        default: false
        }
    }

    /// Classifies one search attempt. Returns `nil` when the search succeeded.
    ///
    /// - An unsatisfied network path makes any network error offline (§2.7.3).
    /// - 401 is a rejected sign-in; on Server, 403 is too (P16). 400 is a rejected query (P16).
    /// - 429 is rate limited until its `Retry-After` time, 60 s when it is missing or unusable (A41).
    /// - 5xx and any other non-2xx status are a server error carrying its code.
    /// - A 2xx body that did not decode (`decodes == false`) is unreadable.
    static func classify(
        statusCode: Int?,
        urlErrorCode: Int?,
        body: Data?,
        usernameHeader: String?,
        pathSatisfied: Bool,
        instance: JiraInstanceType,
        retryAfter: String? = nil,
        decodes: Bool = true,
        now: Date = Date()
    ) -> SyncFailure? {
        if let urlErrorCode {
            return pathSatisfied ? classify(urlErrorCode: urlErrorCode) : .offline
        }
        guard let statusCode else {
            return pathSatisfied ? .hostUnreachable : .offline
        }
        switch statusCode {
        case 200..<300:
            if instance == .server,
               case .anonymous = SignedInIdentity.reading(serverUsernameHeader: usernameHeader) {
                return .signInRejected(.anonymous)
            }
            return decodes ? nil : .unreadable
        case 401:
            return .signInRejected(.unauthorized)
        case 403 where instance == .server:
            return .signInRejected(.refused)
        case 400:
            return .queryRejected(message: JiraErrorBody.decode(body)?.firstMessage)
        case 429:
            return .rateLimited(retryAt: retryAt(header: retryAfter, now: now))
        default:
            return .server(code: statusCode)
        }
    }

    /// `Retry-After` read as whole seconds; 60 s when it is missing or unusable (A41).
    static func retryAt(header: String?, now: Date) -> Date {
        let trimmed = header?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if let seconds = Int(trimmed), seconds >= 0 {
            return now.addingTimeInterval(TimeInterval(seconds))
        }
        return now.addingTimeInterval(defaultRetryDelay)
    }

    private static func classify(urlErrorCode: Int) -> SyncFailure {
        switch URLError.Code(rawValue: urlErrorCode) {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed,
             .internationalRoamingOff, .callIsActive:
            return .offline
        case .cannotParseResponse, .badServerResponse, .cannotDecodeRawData,
             .cannotDecodeContentData, .zeroByteResource:
            return .unreadable
        default:
            return .hostUnreachable
        }
    }
}
