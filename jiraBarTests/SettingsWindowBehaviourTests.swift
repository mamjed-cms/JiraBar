import Foundation
import Testing

/// Settings DESIGN §6.2, AT-01 to AT-06 (stub client, no network): what is saved, and where requests
/// go, while Settings is open and when it closes. The harness drives the same Core types the window's
/// model uses, in the order the window calls them.
@Suite struct SettingsWindowBehaviourTests {
    /// Stands in for the Settings window, Defaults and the Keychain, and records every request's host.
    struct Harness {
        /// What Defaults and the Keychain hold.
        var store: SavedSettings
        var session: SettingsSession
        var gate: ConnectionGate
        var requests: [String] = []
        var isOpen = true
        var focused: SettingsDraft.Field?

        init(saved: SavedSettings, trusted: Bool = true) {
            store = saved
            session = SettingsSession(saved: saved, advancedText: DefaultQuery.myOpenIssues)
            gate = ConnectionGate(launchKey: saved.key)
            if !trusted {
                var other = saved
                other.serverToken += "-old"
                other.cloudToken += "-old"
                gate = ConnectionGate(launchKey: other.key)
                gate.configurationChanged(to: saved.key)
            }
        }

        mutating func type(_ text: String, into field: SettingsDraft.Field) {
            focused = field
            session.edit(field, to: text)
        }

        private mutating func persist() {
            store = session.saved
            gate.configurationChanged(to: store.key)
        }

        mutating func pressReturn() {
            guard let field = focused else { return }
            if session.endEditing(field, trigger: .returnKey) { persist() }
        }

        /// Tab, or a click on another control.
        mutating func leaveField() {
            guard let field = focused else { return }
            focused = nil
            if session.endEditing(field, trigger: .focusLeft) { persist() }
        }

        mutating func changeSetting(_ change: (inout SavedSettings) -> Void) {
            session.update(change)
            persist()
        }

        /// Everything automatic that would go out while Settings is open: the four lists, a saved
        /// filter's name, the save check, and the timer refresh.
        mutating func runAutomaticRequests() {
            if let target = SettingsRequestPolicy.automaticTarget(saved: store, gate: gate), let host = target.host {
                requests.append(contentsOf: Array(repeating: host, count: 5))
            }
            if SettingsRequestPolicy.allowsTimerRefresh(settingsOpen: isOpen, gate: gate), let host = store.endpoints.host {
                requests.append(host)
            }
        }

        /// "Check connection" saves the site drafts, then checks the saved values; the stub answers 200.
        mutating func pressCheckConnection() {
            if session.saveSiteDraftsForCheck() { persist() }
            guard let target = SettingsRequestPolicy.checkTarget(saved: store), let host = target.host else { return }
            requests.append(host)
            gate.recordSuccess(with: store.key)
        }

        /// Esc: no handler closes the window or changes anything (OD-Q14).
        mutating func pressEscape() {}

        /// ⌘W or the close button: `windowShouldClose` marks the window closing, then AppKit ends
        /// editing (which reports focus leaving the field), then the close refresh runs.
        mutating func close() {
            session.beginClosing()
            leaveField()
            isOpen = false
            if let host = SettingsRequestPolicy.closeRefreshTarget(saved: store)?.host { requests.append(host) }
        }

        func reopen() -> SettingsSession {
            SettingsSession(saved: store, advancedText: DefaultQuery.myOpenIssues)
        }
    }

    var checkedServer: SavedSettings {
        SavedSettings(instance: .server, serverAuth: .pat, orgName: "", jiraHost: "https://jira.company.com",
                      cloudUsername: "", serverUsername: "", cloudToken: "", serverToken: "server-secret")
    }

    @Test("AT-01 a saved Jira URL gets no request until Check connection, which sends one")
    func savedURLWaitsForCheck() {
        var app = Harness(saved: checkedServer)
        app.type("https://jira.co", into: .jiraURL)
        app.pressReturn()
        #expect(app.store.jiraHost == "https://jira.co")
        app.runAutomaticRequests()
        #expect(app.requests.isEmpty)
        app.pressCheckConnection()
        #expect(app.requests == ["jira.co"])
    }

    @Test("AT-02 a new Cloud token loads nothing until a check succeeds, then the lists load once")
    func newTokenWaitsForCheck() {
        let cloud = SummaryFixture.cloud
        var app = Harness(saved: cloud)
        app.changeSetting { $0.cloudToken = "pasted-token" }
        app.runAutomaticRequests()
        #expect(app.requests.isEmpty)
        app.pressCheckConnection()
        #expect(app.requests == ["acme.atlassian.net"])
        app.runAutomaticRequests()
        #expect(app.requests.count == 1 + 6)
    }

    @Test("AT-03 typing in the site field, then Tab, saves it and sends nothing (OD-Q15)")
    func tabSavesButSendsNothing() {
        var app = Harness(saved: SummaryFixture.cloud)
        app.type("acme-eu", into: .site)
        #expect(app.session.draft.isDirty(.site))
        #expect(app.store.orgName == "acme")
        app.leaveField()
        #expect(app.store.orgName == "acme-eu")
        #expect(!app.session.draft.isDirty(.site))
        app.runAutomaticRequests()
        #expect(app.requests.isEmpty)
        #expect(!app.gate.isChecked && !app.gate.hasBeenTried)
    }

    @Test("AT-04 a half-typed host is never saved by a close", arguments: [CloseGesture.escape, .commandW, .closeButton])
    func halfTypedHostIsNeverSaved(gesture: CloseGesture) {
        var app = Harness(saved: checkedServer)
        app.type("https://jira.co", into: .jiraURL)
        switch gesture {
        case .escape:
            app.pressEscape()
            #expect(app.isOpen)
            #expect(app.session.draft.text(.jiraURL) == "https://jira.co")
            #expect(app.store.jiraHost == "https://jira.company.com")
            #expect(app.requests.isEmpty)
        case .commandW, .closeButton:
            app.close()
            #expect(!app.isOpen)
            #expect(app.store.jiraHost == "https://jira.company.com")
            #expect(app.requests == ["jira.company.com"])
            #expect(!app.requests.contains("jira.co"))
            #expect(app.reopen().draft.text(.jiraURL) == "https://jira.company.com")
        }
    }

    enum CloseGesture: CaseIterable, Sendable { case escape, commandW, closeButton }

    @Test("AT-05 switching to Server, or its sign-in type, changes the key and waits for a check")
    func switchingTypeChangesTheKey() {
        var both = SummaryFixture.cloud
        both.jiraHost = "https://jira.company.com"
        both.serverToken = "server-secret-from-earlier"
        var app = Harness(saved: both)
        app.changeSetting { $0.instance = .server }
        #expect(!app.gate.isChecked)
        app.runAutomaticRequests()
        #expect(app.requests.isEmpty)
        app.close()
        #expect(app.requests == ["jira.company.com"])

        var server = Harness(saved: checkedServer)
        server.changeSetting { $0.serverAuth = .basic }
        #expect(!server.gate.isChecked)
        server.runAutomaticRequests()
        #expect(server.requests.isEmpty)
    }

    @Test("AT-06 leaving a field saves it; a close after that keeps the saved value", arguments: SettingsDraft.Field.allCases)
    func saveOnLeave(field: SettingsDraft.Field) {
        var draft = SettingsDraft(site: "acme", jiraURL: "https://jira.company.com", advanced: DefaultQuery.myOpenIssues)
        let typed = switch field {
        case .site: "  acme-eu "
        case .jiraURL: "https://jira.company.com/jira"
        case .advanced: "project = ABC"
        }
        draft.edit(field, to: typed)
        let saved = draft.commit(field, trigger: .focusLeft)
        #expect(saved == (field == .advanced ? typed : typed.trimmingCharacters(in: .whitespaces)))
        if let saved { draft.markSaved(field, value: saved) }
        draft.beginClosing()
        #expect(draft.commit(field, trigger: .focusLeft) == nil)
        #expect(draft.text(field) == saved)
    }

    @Test("AT-06 Return also saves; Check connection saves the site drafts but not Advanced")
    func otherTriggers() {
        var draft = SettingsDraft(site: "acme", jiraURL: "", advanced: "")
        draft.edit(.site, to: "acme2")
        #expect(draft.commit(.site, trigger: .returnKey) == "acme2")
        draft.edit(.advanced, to: "project = ABC")
        #expect(draft.commit(.advanced, trigger: .checkConnection) == nil)
        #expect(draft.commit(.advanced, trigger: .returnKey) == "project = ABC")
    }

    @Test("AT-06 an Advanced query with no condition is not saved by leaving the field")
    func advancedWithoutConditionOnLeave() {
        var session = SettingsSession(saved: SummaryFixture.cloud, advancedText: DefaultQuery.myOpenIssues)
        var workspace = QueryWorkspace(stored: "")
        session.edit(.advanced, to: "ORDER BY created DESC")
        let typed = session.commitAdvanced(trigger: .focusLeft)
        #expect(typed == "ORDER BY created DESC")
        #expect(workspace.saveAdvanced(typed ?? "") == .needsFilter)
        #expect(workspace.stored == "")
        #expect(session.draft.isDirty(.advanced))
    }
}
