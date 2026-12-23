import Foundation

/// The configuration the gate is keyed by (F17): instance type, effective host, account, sign-in type
/// and a SHA-256 digest of the secret, computed in memory. Built from the saved Defaults and Keychain
/// values only, never from a draft. Nothing here is stored.
struct ConfigurationKey: Hashable, Sendable {
    let instance: JiraInstanceType
    /// The base URL JiraBar sends to, lower-cased; empty when the saved site is unusable.
    let host: String
    let account: String
    let signIn: JiraAuthKind
    let secretDigest: String

    init(
        instance: JiraInstanceType,
        serverAuth: JiraServerAuthType,
        orgName: String,
        jiraHost: String,
        cloudUsername: String,
        serverUsername: String,
        cloudToken: String,
        serverToken: String
    ) {
        self.instance = instance
        let endpoints = JiraEndpoints(instanceType: instance, orgName: orgName, jiraHost: jiraHost)
        self.host = endpoints.baseURL?.absoluteString.lowercased() ?? ""
        self.signIn = JiraAuthKind(instance: instance, serverAuth: serverAuth)
        let account = instance == .cloud ? cloudUsername : serverUsername
        self.account = account.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let secret = instance == .cloud ? cloudToken : serverToken
        self.secretDigest = SignedInIdentity.sha256Hex("secret\u{1F}\(secret)")
    }
}

/// Whether JiraBar may send automatic requests to the configured site while Settings is open (§2.6,
/// §6, F4, F17). In memory only.
///
/// Settings unchanged since an earlier run are trusted at launch (OD-Q14). A saved change to any part
/// of the key makes the configuration untrusted until a "Check connection" or a refresh succeeds with
/// it. Lists, saved-filter names, the save check, the identity probe and the timer refresh (while
/// Settings is open) ask the gate first; the close refresh does not (OD-Q14).
struct ConnectionGate: Hashable, Sendable {
    private(set) var currentKey: ConfigurationKey
    private(set) var trustedKey: ConfigurationKey?
    /// The key the latest check or refresh was attempted with.
    private(set) var triedKey: ConfigurationKey?

    init(launchKey: ConfigurationKey) {
        currentKey = launchKey
        trustedKey = launchKey
        triedKey = nil
    }

    /// The current key equals the trusted key.
    var isChecked: Bool { currentKey == trustedKey }

    /// A check or refresh has been attempted with the current key since it last changed (§3.1 state 4).
    var hasBeenTried: Bool { triedKey == currentKey }

    /// Automatic requests (lists, filter names, the save check, the timer refresh) may go out.
    var allowsAutomaticRequests: Bool { isChecked }

    /// Records the saved configuration. Returns `true` when the key changed.
    @discardableResult
    mutating func configurationChanged(to key: ConfigurationKey) -> Bool {
        guard key != currentKey else { return false }
        currentKey = key
        return true
    }

    /// A check or refresh is about to run with `key`.
    mutating func recordAttempt(with key: ConfigurationKey) {
        triedKey = key
    }

    /// A check or refresh succeeded with `key`: it becomes the trusted key.
    mutating func recordSuccess(with key: ConfigurationKey) {
        triedKey = key
        trustedKey = key
    }
}
