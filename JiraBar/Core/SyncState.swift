import Foundation

/// The credential kind, which names `{credential}` in copy (§4).
enum JiraAuthKind: Hashable, Sendable {
    /// Cloud: email and API token.
    case cloudToken
    /// Server/Data Center personal access token.
    case serverToken
    /// Server/Data Center username and password.
    case serverPassword

    init(instance: JiraInstanceType, serverAuth: JiraServerAuthType) {
        switch (instance, serverAuth) {
        case (.cloud, _): self = .cloudToken
        case (.server, .pat): self = .serverToken
        case (.server, .basic): self = .serverPassword
        }
    }

    var instance: JiraInstanceType { self == .cloudToken ? .cloud : .server }
}

/// A part of the configuration that is missing (§3 Unconfigured).
enum MissingPart: Hashable, Sendable, CaseIterable {
    case site
    case credential
    case query
}

/// Whether JiraBar has what it needs to search.
enum ConfigurationStatus: Hashable, Sendable {
    case ready
    case missing([MissingPart])

    /// The Server placeholder default, which counts as a missing site (F12).
    static let placeholderHost = "https://jira.example.com"

    static func evaluate(
        instance: JiraInstanceType,
        orgName: String,
        jiraHost: String,
        hasCredential: Bool,
        jql: String
    ) -> ConfigurationStatus {
        var missing: [MissingPart] = []
        switch instance {
        case .cloud:
            if orgName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { missing.append(.site) }
        case .server:
            let host = jiraHost.trimmingCharacters(in: .whitespacesAndNewlines)
                .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
                .lowercased()
            if host.isEmpty || host == placeholderHost { missing.append(.site) }
        }
        if !hasCredential { missing.append(.credential) }
        if jql.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { missing.append(.query) }
        return missing.isEmpty ? .ready : .missing(missing)
    }
}

/// Everything the window knows about syncing (§6.2).
struct SyncState: Hashable, Sendable {
    var snapshot: IssueSnapshot?
    var isRefreshing: Bool
    var lastAttemptAt: Date?
    /// The latest attempt's failure; `nil` when it succeeded or none has run.
    var lastFailure: SyncFailure?
    /// The last action-needed failure (sign-in rejected, query rejected, invalid site). It stands until a
    /// search succeeds or the configuration changes, so a later offline attempt cannot hide it (§3 pairs).
    var standingRejection: SyncFailure?
    var lastAttemptUserInitiated: Bool
    var identity: IdentityState
    var configuration: ConfigurationStatus

    init(
        snapshot: IssueSnapshot? = nil,
        isRefreshing: Bool = false,
        lastAttemptAt: Date? = nil,
        lastFailure: SyncFailure? = nil,
        standingRejection: SyncFailure? = nil,
        lastAttemptUserInitiated: Bool = false,
        identity: IdentityState = .checking(failures: 0),
        configuration: ConfigurationStatus = .ready
    ) {
        self.snapshot = snapshot
        self.isRefreshing = isRefreshing
        self.lastAttemptAt = lastAttemptAt
        self.lastFailure = lastFailure
        self.standingRejection = standingRejection
        self.lastAttemptUserInitiated = lastAttemptUserInitiated
        self.identity = identity
        self.configuration = configuration
    }
}
