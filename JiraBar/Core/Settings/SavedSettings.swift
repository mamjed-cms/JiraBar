import Foundation

/// The configuration as Defaults and the Keychain hold it: what every refresh, check and list reads
/// (§2.6). A draft is never part of it.
struct SavedSettings: Hashable, Sendable {
    var instance: JiraInstanceType
    var serverAuth: JiraServerAuthType
    var orgName: String
    var jiraHost: String
    var cloudUsername: String
    var serverUsername: String
    var cloudToken: String
    var serverToken: String

    var endpoints: JiraEndpoints {
        JiraEndpoints(instanceType: instance, orgName: orgName, jiraHost: jiraHost)
    }

    var authKind: JiraAuthKind { JiraAuthKind(instance: instance, serverAuth: serverAuth) }

    var key: ConfigurationKey {
        ConfigurationKey(
            instance: instance, serverAuth: serverAuth, orgName: orgName, jiraHost: jiraHost,
            cloudUsername: cloudUsername, serverUsername: serverUsername,
            cloudToken: cloudToken, serverToken: serverToken
        )
    }

    /// The credential is complete: Cloud needs the email and token; Server basic needs the username
    /// and password; a Server token needs only the token.
    var hasCredential: Bool {
        func filled(_ value: String) -> Bool { !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        switch authKind {
        case .cloudToken: return filled(cloudUsername) && filled(cloudToken)
        case .serverToken: return filled(serverToken)
        case .serverPassword: return filled(serverUsername) && filled(serverToken)
        }
    }

    var configuration: ConfigurationStatus {
        ConfigurationStatus.evaluate(instance: instance, orgName: orgName, jiraHost: jiraHost, hasCredential: hasCredential)
    }

    /// The site is present and usable.
    var siteIsValid: Bool { endpoints.baseURL != nil }

    /// The full saved site URL, for tooltips and accessibility values (F10).
    var siteURL: String? { endpoints.baseURL?.absoluteString }
}
