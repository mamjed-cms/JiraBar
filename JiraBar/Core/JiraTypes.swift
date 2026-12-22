import Foundation

// Pure value types shared by the app and the unit-test bundle.
// `Defaults.Serializable` conformance lives in DefaultsExtensions.swift so this file stays Foundation-only.

enum JiraInstanceType: String {
    case cloud
    case server
}

enum JiraServerAuthType: String {
    /// Basic auth: username + password. For older Jira Server (pre-8.14).
    case basic
    /// Bearer token (PAT). For Jira Server 8.14+ and Data Center.
    case pat
}
