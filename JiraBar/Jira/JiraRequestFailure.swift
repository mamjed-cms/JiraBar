import Foundation
import Alamofire

/// A failed Jira request with what Settings needs to classify it (`CheckFailure`, settings DESIGN §6):
/// the HTTP status, body and headers, or the `URLError` below HTTP. Its description is the underlying
/// Alamofire error's, so notifications read as they always have.
struct JiraRequestFailure: LocalizedError, Sendable {
    let message: String
    let statusCode: Int?
    let urlErrorCode: Int?
    let body: Data?
    let retryAfter: String?
    let usernameHeader: String?
    /// `false` when a 2xx body did not decode as the expected shape.
    let decodes: Bool

    var errorDescription: String? { message }

    init<Value>(response: DataResponse<Value, AFError>, error: AFError) {
        message = error.localizedDescription
        let http = response.response
        statusCode = http?.statusCode
        if let urlError = error.underlyingError as? URLError {
            urlErrorCode = urlError.code.rawValue
        } else if http == nil, case .sessionTaskFailed = error {
            urlErrorCode = URLError.Code.unknown.rawValue
        } else {
            urlErrorCode = nil
        }
        body = response.data
        retryAfter = http?.value(forHTTPHeaderField: "Retry-After")
        usernameHeader = http?.value(forHTTPHeaderField: "X-AUSERNAME")
        decodes = !error.isResponseSerializationError
    }

    /// The failure class; the Mac's network path decides offline.
    @MainActor
    func classify(instance: JiraInstanceType, now: Date = Date()) -> CheckFailure {
        CheckFailure.classify(
            statusCode: urlErrorCode == nil ? statusCode : nil,
            urlErrorCode: urlErrorCode,
            body: body,
            retryAfter: retryAfter,
            usernameHeader: usernameHeader,
            decodes: decodes,
            pathSatisfied: NetworkMonitor.shared.isSatisfied,
            instance: instance,
            now: now
        ) ?? .unreadable
    }

    /// Classifies any error a `JiraClient` call reports.
    @MainActor
    static func classify(_ error: any Error, instance: JiraInstanceType) -> CheckFailure {
        if let failure = error as? JiraRequestFailure { return failure.classify(instance: instance) }
        if error is JiraClientError { return .invalidSite }
        return NetworkMonitor.shared.isSatisfied ? .unreachable : .offline
    }
}
