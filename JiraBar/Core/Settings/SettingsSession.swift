import Foundation

/// The saved settings plus the site drafts for one Settings window (§2.6, owner override OD-Q15).
/// The window's model owns one and writes `saved` back to Defaults and the Keychain; the app's
/// `ConnectionGate` is told about every change to `saved.key`.
struct SettingsSession: Hashable, Sendable {
    private(set) var saved: SavedSettings
    private(set) var draft: SettingsDraft

    init(saved: SavedSettings, advancedText: String) {
        self.saved = saved
        self.draft = SettingsDraft(site: saved.orgName, jiraURL: saved.jiraHost, advanced: advancedText)
    }

    var isClosing: Bool { draft.isClosing }

    mutating func edit(_ field: SettingsDraft.Field, to text: String) {
        draft.edit(field, to: text)
    }

    /// Ends editing the Cloud site or the Jira URL: Return, leaving the field, or "Check connection"
    /// save the draft; a close that already began saves nothing. Returns `true` when `saved` changed.
    @discardableResult
    mutating func endEditing(_ field: SettingsDraft.Field, trigger: SettingsDraft.Trigger) -> Bool {
        guard field != .advanced, let value = draft.commit(field, trigger: trigger) else { return false }
        switch field {
        case .site: saved.orgName = value
        case .jiraURL: saved.jiraHost = value
        case .advanced: return false
        }
        draft.markSaved(field, value: value)
        return true
    }

    /// "Check connection": saves both site drafts first, then the check reads `saved` (§2.6).
    @discardableResult
    mutating func saveSiteDraftsForCheck() -> Bool {
        let site = endEditing(.site, trigger: .checkConnection)
        let url = endEditing(.jiraURL, trigger: .checkConnection)
        return site || url
    }

    /// Any other setting, saved as it changes (picker, email, username, secrets). The email and
    /// username keep their debounced field, which flushes a pending edit when the window closes, as
    /// before; only the three drafts are discarded on close.
    mutating func update(_ change: (inout SavedSettings) -> Void) {
        change(&saved)
    }

    /// The Advanced field's draft, saved through `QueryWorkspace.saveAdvanced` by the caller.
    mutating func commitAdvanced(trigger: SettingsDraft.Trigger) -> String? {
        draft.commit(.advanced, trigger: trigger)
    }

    mutating func markAdvancedSaved(_ text: String) {
        draft.markSaved(.advanced, value: text)
    }

    mutating func reloadAdvanced(_ text: String) {
        draft.reload(.advanced, saved: text)
    }

    /// `windowShouldClose`: from here on nothing saves, and every draft is dropped (AT-04).
    mutating func beginClosing() {
        draft.beginClosing()
    }
}
