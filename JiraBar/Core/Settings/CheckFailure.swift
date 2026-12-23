import Foundation

/// Why a check, a list, the save check or a refresh failed, one class per cause (settings DESIGN §6
/// `SyncFailure`, SF-01 to SF-04). §3.1, §3.3 and §3.4 copy all key off it.
///
/// The refresh classifies with the shared `SyncFailure` (which carries the rate-limited cause,
/// cross-surface note 5) and Settings maps it into this type with `init(_:body:)`.
enum CheckFailure: Error, Hashable, Sendable {
    case offline
    /// DNS failure, connection failure or timeout: one class, retryable.
    case unreachable
    /// 5xx, or another unexpected HTTP status.
    case serverError(Int)
    /// A response JiraBar cannot decode, such as a login page.
    case unreadable
    /// 429 with its `Retry-After` time (P28, A41).
    case rateLimited(retryAt: Date)
    case signInRejected(SignInRejection)
    /// 400 with every message Jira sent (P16).
    case queryRejected([String])
    /// `JiraEndpoints` could not build a URL from the saved site.
    case invalidSite

    /// The 60 s wait when a 429 carries no usable `Retry-After` (A41).
    static let defaultRetryDelay: TimeInterval = SyncFailure.defaultRetryDelay

    /// Offline, unreachable, server error, unreadable and rate limited: the failure causes of failed
    /// past budget (6) and failed within budget (8).
    var isTransient: Bool {
        switch self {
        case .offline, .unreachable, .serverError, .unreadable, .rateLimited: true
        case .signInRejected, .queryRejected, .invalidSite: false
        }
    }

    /// Classifies one response. Returns `nil` for a 2xx that decoded.
    ///
    /// - Parameters:
    ///   - statusCode: the HTTP status, `nil` when no response arrived.
    ///   - urlErrorCode: the `URLError` code when the request failed below HTTP.
    ///   - decodes: whether a 2xx body decoded as the expected shape.
    ///   - pathSatisfied: `false` when the Mac has no network, which makes any failure offline.
    static func classify(
        statusCode: Int?,
        urlErrorCode: Int?,
        body: Data?,
        retryAfter: String?,
        usernameHeader: String?,
        decodes: Bool,
        pathSatisfied: Bool,
        instance: JiraInstanceType,
        now: Date
    ) -> CheckFailure? {
        if let urlErrorCode {
            guard pathSatisfied else { return .offline }
            return classify(urlErrorCode: urlErrorCode)
        }
        guard let statusCode else { return pathSatisfied ? .unreachable : .offline }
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
            return .queryRejected(messages(from: body))
        case 429:
            return .rateLimited(retryAt: retryAt(header: retryAfter, now: now))
        default:
            return .serverError(statusCode)
        }
    }

    /// `Retry-After` read as whole seconds; 60 s when it is missing or unusable (A41).
    static func retryAt(header: String?, now: Date) -> Date {
        SyncFailure.retryAt(header: header, now: now)
    }

    /// Every message in Jira's error body: `errorMessages`, then each field error, in order.
    static func messages(from body: Data?) -> [String] {
        guard let decoded = JiraErrorBody.decode(body) else { return [] }
        let general = (decoded.errorMessages ?? [])
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let fields = (decoded.errors ?? [:])
            .sorted { $0.key < $1.key }
            .map { $0.value.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return general + fields
    }

    static func classify(urlErrorCode: Int) -> CheckFailure {
        switch URLError.Code(rawValue: urlErrorCode) {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed,
             .internationalRoamingOff, .callIsActive:
            return .offline
        case .cannotParseResponse, .badServerResponse, .cannotDecodeRawData,
             .cannotDecodeContentData, .zeroByteResource:
            return .unreadable
        default:
            return .unreachable
        }
    }

    /// The shared refresh failure in this class. `body`, when given, supplies every message of a
    /// rejected query (P16); without it the one message `SyncFailure` keeps is used.
    init(_ failure: SyncFailure, body: Data? = nil) {
        switch failure {
        case .offline: self = .offline
        case .hostUnreachable: self = .unreachable
        case .signInRejected(let rejection): self = .signInRejected(rejection)
        case .queryRejected(let message):
            let all = Self.messages(from: body)
            self = .queryRejected(all.isEmpty ? (message.map { [$0] } ?? []) : all)
        case .invalidConfiguration: self = .invalidSite
        case .server(let code): self = .serverError(code)
        case .unreadable: self = .unreadable
        case .rateLimited(let retryAt): self = .rateLimited(retryAt: retryAt)
        }
    }
}
