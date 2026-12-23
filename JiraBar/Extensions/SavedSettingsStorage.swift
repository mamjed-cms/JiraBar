import Foundation
import Defaults

extension SavedSettings {
    /// The saved configuration from Defaults and the Keychain (never a draft).
    @MainActor
    static func load() -> SavedSettings {
        SavedSettings(
            instance: Defaults[.instanceType],
            serverAuth: Defaults[.serverAuthType],
            orgName: Defaults[.orgName],
            jiraHost: Defaults[.jiraHost],
            cloudUsername: Defaults[.jiraUsername],
            serverUsername: Defaults[.jiraServerUsername],
            cloudToken: FromKeychain(.jiraToken).wrappedValue,
            serverToken: FromKeychain(.jiraServerToken).wrappedValue
        )
    }
}
