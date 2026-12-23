import Foundation

/// Which requests may go out, and to where (§2.6, X3, P14).
enum SettingsRequestPolicy {
    /// Lists, saved-filter names and the save check: only for a trusted, usable configuration.
    static func automaticTarget(saved: SavedSettings, gate: ConnectionGate) -> JiraEndpoints? {
        guard gate.allowsAutomaticRequests, gate.currentKey == saved.key,
              case .ready = saved.configuration, saved.siteIsValid else { return nil }
        return saved.endpoints
    }

    /// "Check connection" goes to the saved site, trusted or not; never to a draft.
    static func checkTarget(saved: SavedSettings) -> JiraEndpoints? {
        guard case .ready = saved.configuration, saved.siteIsValid else { return nil }
        return saved.endpoints
    }

    /// The timer refresh skips an untrusted configuration while Settings is open; the close refresh and
    /// a refresh the person asks for do not ask (OD-Q14).
    static func allowsTimerRefresh(settingsOpen: Bool, gate: ConnectionGate) -> Bool {
        !settingsOpen || gate.allowsAutomaticRequests
    }

    /// The close refresh reads the saved values only (OD-Q14, AT-04).
    static func closeRefreshTarget(saved: SavedSettings) -> JiraEndpoints? {
        saved.siteIsValid ? saved.endpoints : nil
    }
}
