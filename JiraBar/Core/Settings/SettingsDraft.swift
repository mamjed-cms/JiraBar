import Foundation

/// The typed text of the three fields that save from a draft: the Cloud site, the Jira URL and the
/// Advanced JQL (§2.2 E4, E10.3, §2.6, owner override 2026-12-22, `FRAME.md` OD-Q15).
///
/// A draft saves when the person presses Return or leaves the field (Tab or a click elsewhere); the
/// site fields also save when "Check connection" is pressed. Closing the window discards every draft:
/// the window marks itself closing (`beginClosing`) before AppKit ends editing, so the end of editing
/// that a close causes never saves (AT-04). Every refresh reads the saved values only.
struct SettingsDraft: Hashable, Sendable {
    enum Field: Hashable, Sendable, CaseIterable {
        case site
        case jiraURL
        case advanced
    }

    /// What ended the edit.
    enum Trigger: Hashable, Sendable {
        /// Return (`.onSubmit`).
        case returnKey
        /// Focus moved to another control (Tab or a click away).
        case focusLeft
        /// "Check connection" saves the site drafts first, then checks them.
        case checkConnection
    }

    private var saved: [Field: String]
    private var typed: [Field: String]
    /// Set by the window's `windowShouldClose` before AppKit ends editing.
    private(set) var isClosing = false

    init(site: String, jiraURL: String, advanced: String) {
        saved = [.site: site, .jiraURL: jiraURL, .advanced: advanced]
        typed = saved
    }

    func text(_ field: Field) -> String { typed[field] ?? "" }

    func savedText(_ field: Field) -> String { saved[field] ?? "" }

    /// True while the typed text differs from the saved value.
    func isDirty(_ field: Field) -> Bool {
        normalized(text(field), for: field) != normalized(savedText(field), for: field)
    }

    mutating func edit(_ field: Field, to text: String) {
        guard !isClosing else { return }
        typed[field] = text
    }

    /// The text to save, or `nil` when nothing is to be saved: unchanged, the window is closing, or
    /// "Check connection" for the Advanced field (it checks the connection, not the query).
    mutating func commit(_ field: Field, trigger: Trigger) -> String? {
        guard !isClosing, isDirty(field) else { return nil }
        if trigger == .checkConnection, field == .advanced { return nil }
        return normalized(text(field), for: field)
    }

    /// The caller stored `value`; the field now shows it.
    mutating func markSaved(_ field: Field, value: String) {
        saved[field] = value
        typed[field] = value
    }

    /// The saved value changed elsewhere (a facet wrote a new query). A field being edited keeps its
    /// typed text; an untouched field follows the new value.
    mutating func reload(_ field: Field, saved value: String) {
        let wasDirty = isDirty(field)
        saved[field] = value
        if !wasDirty { typed[field] = value }
    }

    /// Discards every draft. From now on nothing saves, whatever ends editing.
    mutating func beginClosing() {
        isClosing = true
        typed = saved
    }

    /// Site fields drop surrounding white space, as the old fields did; JQL is kept as typed.
    private func normalized(_ text: String, for field: Field) -> String {
        field == .advanced ? text : text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
