import Foundation

/// Every string of DESIGN §4, in one place, with the shared terms of the settings surface's
/// cross-surface notes: "Updated {age}", "Refreshing…", "Refresh", "Jira had a problem ({code})",
/// the rate-limited cause, and no "check" as an instruction. Sentence case; `{age}` uses the system's
/// relative wording.
///
/// Strings are plain English; moving them to a String Catalog with plural variants (§4) is mechanical
/// because nothing else in the window builds user-facing text.
enum PopoverCopy {
    // MARK: - Shared formatting

    /// `{age}`: numeric, abbreviated units, system wording; under one minute reads "just now".
    static func age(since date: Date, now: Date, locale: Locale, calendar: Calendar) -> String {
        relative(date, now: now, locale: locale, calendar: calendar, units: .abbreviated)
    }

    /// The spoken form for accessibility labels and announcements ("3 minutes ago").
    static func spokenAge(since date: Date, now: Date, locale: Locale, calendar: Calendar) -> String {
        relative(date, now: now, locale: locale, calendar: calendar, units: .wide)
    }

    private static func relative(
        _ date: Date, now: Date, locale: Locale, calendar: Calendar,
        units: Date.AnchoredRelativeFormatStyle.UnitsStyle
    ) -> String {
        guard now.timeIntervalSince(date) >= 60 else { return "just now" }
        return Date.AnchoredRelativeFormatStyle(
            anchor: date, presentation: .numeric, unitsStyle: units, locale: locale, calendar: calendar
        ).format(now)
    }

    /// A clock time such as "9:31 AM", for the rate-limited retry.
    static func clockTime(_ date: Date, locale: Locale, calendar: Calendar) -> String {
        date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: locale, calendar: calendar, timeZone: calendar.timeZone))
    }

    static func issues(_ count: Int) -> String {
        count == 1 ? "1 issue" : "\(count) issues"
    }

    static func credential(_ kind: JiraAuthKind) -> String {
        switch kind {
        case .cloudToken: "email and API token"
        case .serverToken: "personal access token"
        case .serverPassword: "username and password"
        }
    }

    /// `{topPriorities}` (§2.5).
    static func topPriorities(_ scheme: PriorityScheme) -> String {
        switch scheme {
        case .cloudDefault: "Highest or High priority"
        case .serverDefault: "Blocker or Critical priority"
        case .mixedOrCustom: "Highest, High, Blocker or Critical priority"
        }
    }

    // MARK: - Buttons, menus and chrome

    static let openInJira = "Open in Jira"
    static let openSettings = "Open Settings"
    static let tryAgain = "Try again"
    static let refresh = "Refresh"
    /// The progress in C1's slot (shared term, cross-surface note 2).
    static let refreshing = "Refreshing…"
    static let gear = "Settings and more"
    static let gearHelp = "Settings and more (⇧⌘M)"
    static let find = "Find"
    static let moveButton = "Move to…"
    static let moveHelp = "Move to… (→)"
    static let moveSubmenu = "Move to"
    static let findPrompt = "Find by key or title"
    static let updateAvailable = "New version available"
    static let openSearchResults = "Open search results"
    static let createIssue = "Create issue"
    static let help = "JiraBar Help"
    static let about = "About JiraBar"
    static let quit = "Quit JiraBar"
    static let settingsMenuItem = "Settings…"
    static let windowTitle = "JiraBar"
    static let needsYou = "Needs you"
    static let unassigned = "Unassigned"
    static let collapsed = "collapsed"
    static let expanded = "expanded"
    static let loadingRowPlaceholder = "Loading issue summary placeholder"
    static let anchorPlaceholder = "Loading what needs you"

    static func openKeyRow(_ key: String) -> String { "Open \(key) in Jira" }

    static func moveTo(_ transition: TransitionOption) -> String {
        "Move to \(transition.targetStatus ?? transition.name)"
    }

    #if DEBUG
    static func fixtureLabel(_ name: String) -> String { "Fixture · \(name)" }
    #endif

    // MARK: - Status line (§4.2)

    static func statusUpdated(age: String, cappedShown: Int?) -> String {
        if let cappedShown { return "Updated \(age) · first \(cappedShown) shown" }
        return "Updated \(age)"
    }

    static func statusLoading(site: String) -> String { "Loading issues from \(site)…" }

    /// The cause at the start of a failure line.
    static func failureCause(_ failure: SyncFailure, site: String) -> String {
        switch failure {
        case .offline: "Offline"
        case .hostUnreachable: "Can't reach \(site)"
        case .server(let code): "Jira had a problem (\(code))"
        case .unreadable: "Jira sent a response JiraBar couldn't read"
        case .rateLimited: "Jira asked JiraBar to slow down"
        case .signInRejected, .queryRejected, .invalidConfiguration: "Jira had a problem"
        }
    }

    /// The cause as spoken inside a status item label ("offline", "can't reach acme.atlassian.net").
    static func spokenCause(_ failure: SyncFailure, site: String) -> String {
        switch failure {
        case .offline: "offline"
        case .hostUnreachable: "can't reach \(site)"
        default: failureCause(failure, site: site)
        }
    }

    /// The same words inside and past the budget; the attention variant's symbol, weight and Refresh
    /// button mark data past its budget (cross-surface note 1).
    static func statusFailed(_ failure: SyncFailure, site: String, age: String) -> String {
        "\(failureCause(failure, site: site)) · updated \(age)"
    }

    static func statusStale(age: String) -> String { "Updated \(age)" }

    static func retryAt(_ date: Date, locale: Locale, calendar: Calendar) -> String {
        "Trying again at \(clockTime(date, locale: locale, calendar: calendar))."
    }

    static func statusSignInRejected(_ rejection: SignInRejection, kind: JiraAuthKind) -> String {
        rejection == .refused ? "Jira refused access." : "Jira didn't accept your \(credential(kind))."
    }

    static let statusQueryRejected = "Jira couldn't run your query."
    static let statusInvalidSite = "The Jira site address isn't valid."
    static let statusAccountNotConfirmed = "JiraBar couldn't confirm your Jira account."

    static func statusMovedLeftList(_ key: String) -> String { "Moved \(key). It's no longer in your list." }
    static func statusMovedRefreshFailed(_ key: String) -> String { "Moved \(key) · couldn't refresh" }

    // MARK: - Anchor (E10, §4.3)

    /// "1 needs you", "2 need you", "At least 2 need you", "2 needed you when last updated".
    static func needYouAnchor(_ count: Int, lowerBound: Bool, pastTense: Bool) -> String {
        let prefix = lowerBound ? "At least " : ""
        if pastTense { return "\(prefix)\(count) needed you when last updated" }
        return count == 1 ? "\(prefix)1 needs you" : "\(prefix)\(count) need you"
    }

    // MARK: - Reasons, markers and the expanded row (§4.3, §4.4)

    /// "Overdue by 1 day", "Due today", "Highest priority".
    static func reason(_ reason: NeedsYouReason) -> String {
        switch reason {
        case .overdue(let days): days == 1 ? "Overdue by 1 day" : "Overdue by \(days) days"
        case .dueToday: "Due today"
        case .dueTomorrow: "Due tomorrow"
        case .dueInTwoDays: "Due in 2 days"
        case .topPriority(let name): "\(name) priority"
        }
    }

    static func marker(_ marker: ChangeMarker) -> String {
        switch marker {
        case .new: "New"
        case .changed: "Changed"
        }
    }

    /// Line 2's priority phrase: "Highest priority", "{name} priority, not ranked by JiraBar", "No priority".
    static func priority(_ name: String?) -> String {
        guard let name = name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else { return "No priority" }
        return PriorityRank(priorityName: name) == .unranked
            ? "\(name) priority, not ranked by JiraBar"
            : "\(name) priority"
    }

    static func changedInJira(_ updated: Date?, now: Date, locale: Locale, calendar: Calendar) -> String {
        guard let updated else { return "Last change time not available" }
        return "Changed in Jira \(age(since: updated, now: now, locale: locale, calendar: calendar))"
    }

    /// A row's label (§5 A11Y-05): summary, key, the reason in words (or the due phrase), priority,
    /// status name, then the marker. A done row: summary, key, status.
    static func rowAccessibilityLabel(
        summary: String, key: String, duePhrase: String?, priority: String?, status: String, marker: ChangeMarker?
    ) -> String {
        var parts = [summary, key]
        if let duePhrase { parts.append(lowercasedFirst(duePhrase)) }
        if let priority { parts.append(priority) }
        parts.append(status)
        if let marker { parts.append(PopoverCopy.marker(marker).lowercased()) }
        return parts.joined(separator: ", ")
    }

    static func openKeyRowAccessibilityLabel(_ key: String) -> String { "Open \(key) in Jira, not in your list" }

    private static func lowercasedFirst(_ text: String) -> String {
        guard let first = text.first else { return text }
        return first.lowercased() + text.dropFirst()
    }

    // MARK: - Moves (§3, §4.3)

    static func movingTo(target: String?, key: String) -> String {
        target.map { "Moving to \($0)…" } ?? "Moving \(key)…"
    }

    static func movedTo(_ status: String) -> String { "Moved to \(status)" }

    static let movedRefreshToSee = "Moved. Refresh to see its new status."

    /// The lines that replace lines 2 and 3 for each failure class, and Jira's first message when it sent one.
    static func moveFailure(
        _ failure: MoveFailure, key: String, site: String, kind: JiraAuthKind
    ) -> (text: String, detail: String?) {
        switch failure {
        case .needsFields(let target):
            if let target { return ("Jira needs more details to move \(key) to \(target). Open in Jira to finish.", nil) }
            return ("Jira needs more details to move \(key). Open in Jira to finish.", nil)
        case .signInRejected:
            return ("Couldn't move \(key). Jira didn't accept your \(credential(kind)).", nil)
        case .conflict:
            return ("Jira reported a conflicting change to \(key). Try the move again.", nil)
        case .notAccepted(let code, let message):
            return ("Jira didn't accept this move (\(code)). Open in Jira to move it there.", message)
        case .notFound:
            return ("Jira couldn't find \(key), or you can't view it. Open in Jira to see it.", nil)
        case .offline:
            return ("Couldn't move \(key): you're offline. Move it again when you're connected.", nil)
        case .lostContact:
            return ("JiraBar lost contact with \(site) while moving \(key). Refresh to see its status.", nil)
        }
    }

    static func moveAnnouncement(_ outcome: MoveOutcome, key: String, site: String, kind: JiraAuthKind) -> String {
        switch outcome {
        case .pending(let target): target.map { "Moving \(key) to \($0)" } ?? "Moving \(key)"
        case .succeeded(let status, true): "Moved \(key) to \(status)"
        case .succeeded(_, false): statusMovedLeftList(key)
        case .succeededRefreshFailed: "Moved \(key). Couldn't refresh."
        case .failed(let failure): moveFailure(failure, key: key, site: site, kind: kind).text
        }
    }

    // MARK: - Statements (§4.3)

    static func allClearScope(count: Int, scheme: PriorityScheme, pastTense: Bool) -> String {
        let verb = pastTense ? "was" : "is"
        let criteria = "assigned to you and overdue, due within 2 days, or at \(topPriorities(scheme))."
        if count == 1 { return "The one issue from your query \(pastTense ? "wasn't" : "isn't") \(criteria)" }
        return "None of the \(count) issues from your query \(verb) \(criteria)"
    }

    static func cappedScope(shown: Int, scheme: PriorityScheme, pastTense: Bool) -> String {
        let verb = pastTense ? "was" : "is"
        return "None of the \(shown) issues shown \(verb) assigned to you and overdue, due within 2 days, or at \(topPriorities(scheme)). More match your query in Jira."
    }

    static func unrankedLine(_ unranked: [UnrankedPriority]) -> String {
        let total = unranked.reduce(0) { $0 + $1.count }
        let names = unranked.map { "“\($0.name)”" }
        if names.count == 1 {
            return "JiraBar doesn't rank the priority \(names[0]), used by \(total) of your issues."
        }
        return "JiraBar doesn't rank the priorities \(names.formatted(.list(type: .and).locale(Locale(identifier: "en_US")))), used by \(total) of your issues."
    }

    static let allClearTitle = "Nothing needs you"
    static let allClearCappedTitle = "Nothing needs you in the issues shown"
    static let allClearUnrankedTitle = "Nothing found that needs you"
    static let allClearStaleTitle = "Nothing needed you when last updated"

    static let emptyTitle = "Your query returns no issues"
    static let emptyLine = "Change the query in Settings to see issues here."

    static let unconfiguredTitle = "Connect JiraBar to Jira"
    static func unconfiguredLine(_ missing: [MissingPart], kind: JiraAuthKind) -> String {
        let parts = missing.map { part -> String in
            switch part {
            case .site: "your Jira site"
            case .credential:
                switch kind {
                case .cloudToken: "your email and API token"
                case .serverToken: "a personal access token"
                case .serverPassword: "your username and password"
                }
            }
        }
        return "Add \(parts.formatted(.list(type: .and).locale(Locale(identifier: "en_US")))) in Settings."
    }

    static let offlineTitle = "You're offline"
    static let offlineLine = "JiraBar loads your issues when you're connected."
    static func unreachableTitle(site: String) -> String { "Can't reach \(site)" }
    static let unreachableLine = "Make sure the site address in Settings is right, or try again."
    static func serverErrorTitle(code: Int) -> String { "Jira had a problem (\(code))" }
    static let unreadableTitle = "Jira sent a response JiraBar couldn't read"
    static let rateLimitedTitle = "Jira asked JiraBar to slow down"
    static let tryLaterLine = "Try again in a few minutes."
    static func signInRejectedTitle(kind: JiraAuthKind) -> String { "Jira didn't accept your \(credential(kind))" }
    static let refusedTitle = "Jira refused access"
    static let fixSignInLine = "Fix your sign-in in Settings."
    static let queryRejectedTitle = "Jira couldn't run your query"
    static let invalidSiteTitle = "The Jira site address isn't valid"
    static let invalidSiteLine = "Fix the site address in Settings."

    static let checkingTitle = "Checking which issues are yours"
    static let checkingLine = "JiraBar hasn't confirmed your Jira account yet and tries again with each update. Issues are listed by status until then."
    static let notConfirmedTitle = "Can't tell which issues are yours"
    static let notConfirmedLine = "JiraBar couldn't confirm your Jira account, so no issue is marked “Needs you”. Fix your sign-in in Settings."
    static let notConfirmedServerTokenLine = "Your Jira server doesn't say who is signed in with this token. Add your Jira username in Settings so JiraBar can mark your issues."

    static func noMatchLine(_ text: String) -> String { "No issue here matches “\(text)”. Press Esc to clear." }
    static let stillLoadingLine = "Issues are still loading. Type an issue key, such as ABC-123, to open it now."
    static let unlistedKeyLine = "This issue isn't among the issues shown here."

    // MARK: - List (§4.4)

    static func cappedNotice(shown: Int, total: Int?) -> String {
        if let total { return "Showing \(shown) of \(total) issues. “Needs you” checks only these." }
        return "Showing the first \(shown) issues. More match your query."
    }

    // MARK: - Status item labels (§4.1)

    static let statusItemHelp = "Click to show issues. Control-click for commands."

    static func needYou(_ count: Int, lowerBound: Bool) -> String {
        let prefix = lowerBound ? "at least " : ""
        return count == 1 ? "\(prefix)1 issue needs you" : "\(prefix)\(count) issues need you"
    }

    static func neededYou(_ count: Int, lowerBound: Bool) -> String {
        let prefix = lowerBound ? "at least " : ""
        if count == 0 { return "nothing needed you" }
        return count == 1 ? "\(prefix)1 issue needed you" : "\(prefix)\(count) issues needed you"
    }

    static func unrankedSpoken(_ unranked: [UnrankedPriority]) -> String {
        let total = unranked.reduce(0) { $0 + $1.count }
        return total == 1
            ? "1 of your issues uses a priority JiraBar doesn't rank"
            : "\(total) of your issues use a priority JiraBar doesn't rank"
    }

    // MARK: - Announcements (§3, A11Y-08)

    static func countAnnouncement(_ count: Int) -> String {
        count == 1 ? "1 issue needs you" : "\(count) issues need you"
    }

    static func cappedNoneAnnouncement(shown: Int) -> String { "None of the \(shown) issues shown need you" }
    static let loadingAnnouncement = "Loading issues"
    static let checkingAnnouncement = "JiraBar is checking your Jira account"
    static let noMatchesAnnouncement = "No matches"
    static func staleAnnouncement(spokenAge: String) -> String { "Issues updated \(spokenAge)" }
    static func offlinePastBudgetAnnouncement(spokenAge: String) -> String { "You're offline. Showing issues from \(spokenAge)." }
}
