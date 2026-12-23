import Foundation

/// Every string of DESIGN §4, in one place. Sentence case; `{age}` uses the system's relative wording.
///
/// Strings are plain English for phase 1; moving them to a String Catalog with plural variants (§4)
/// is mechanical because nothing else in the window builds user-facing text.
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

    // MARK: - Buttons and chrome

    static let openInJira = "Open in Jira"
    static let openSettings = "Open Settings"
    static let tryAgain = "Try again"
    static let refresh = "Refresh"
    static let refreshNow = "Refresh now"
    static let settings = "Settings"
    static let settingsHelp = "Settings (⌘,)"
    static let more = "More"
    static let moreHelp = "More (⇧⌘M)"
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
    static let loadingRowPlaceholder = "Loading issue summary placeholder"

    static func openKeyRow(_ key: String) -> String { "Open \(key) in Jira" }

    #if DEBUG
    static func fixtureLabel(_ name: String) -> String { "Fixture · \(name)" }
    #endif

    // MARK: - Sync rail (§4.2)

    static func railUpdated(age: String, cappedShown: Int?) -> String {
        if let cappedShown { return "Updated \(age) · first \(cappedShown) shown" }
        return "Updated \(age)"
    }

    static let railUpdating = "Updating…"

    static func railLoading(site: String) -> String { "Loading issues from \(site)…" }

    /// The cause at the start of a failure line.
    static func failureCause(_ failure: SyncFailure, site: String) -> String {
        switch failure {
        case .offline: "Offline"
        case .hostUnreachable: "Can't reach \(site)"
        case .server(let code): "Jira returned an error (\(code))"
        case .unreadable: "Jira sent a response JiraBar couldn't read"
        case .rateLimited: "Jira asked JiraBar to slow down"
        case .signInRejected, .queryRejected, .invalidConfiguration: "Jira returned an error"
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

    static func railFailedWithinBudget(_ failure: SyncFailure, site: String, age: String) -> String {
        "\(failureCause(failure, site: site)) · updated \(age)"
    }

    static func railFailedPastBudget(_ failure: SyncFailure, site: String, age: String) -> String {
        "\(failureCause(failure, site: site)) · last updated \(age)"
    }

    static func railStale(age: String) -> String { "Last updated \(age)" }

    static func railSignInRejected(_ rejection: SignInRejection, kind: JiraAuthKind) -> String {
        rejection == .refused ? "Jira refused access." : "Jira didn't accept your \(credential(kind))."
    }

    static let railQueryRejected = "Jira couldn't run your query."
    static let railInvalidSite = "The Jira site address isn't valid."
    static let railAccountNotConfirmed = "JiraBar couldn't confirm your Jira account."

    static func railMovedLeftList(_ key: String) -> String { "Moved \(key). It's no longer in your list." }
    static func railMovedRefreshFailed(_ key: String) -> String { "Moved \(key) · couldn't refresh" }

    // MARK: - Reasons, markers and facts (§4.3, §4.4)

    /// Detail form: "Overdue by 1 day", "Due today", "Highest priority".
    static func reason(_ reason: NeedsYouReason) -> String {
        switch reason {
        case .overdue(let days): days == 1 ? "Overdue by 1 day" : "Overdue by \(days) days"
        case .dueToday: "Due today"
        case .dueTomorrow: "Due tomorrow"
        case .dueInTwoDays: "Due in 2 days"
        case .topPriority(let name): "\(name) priority"
        }
    }

    /// Row form: "Overdue", "Today", "Tomorrow", "In 2 days", the priority name.
    static func rowReason(_ reason: NeedsYouReason) -> String {
        switch reason {
        case .overdue: "Overdue"
        case .dueToday: "Today"
        case .dueTomorrow: "Tomorrow"
        case .dueInTwoDays: "In 2 days"
        case .topPriority(let name): name
        }
    }

    static func marker(_ marker: ChangeMarker) -> String {
        switch marker {
        case .new: "New"
        case .changed: "Changed"
        }
    }

    static func due(_ day: JiraDay?, locale: Locale, calendar: Calendar) -> String {
        guard let day, let date = day.noon(in: calendar) else { return "No due date" }
        let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            .weekday(.abbreviated).day().month(.abbreviated)
        return "Due \(date.formatted(style))"
    }

    static func priority(_ name: String?) -> String {
        guard let name = name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else { return "No priority" }
        return PriorityRank(priorityName: name) == .unranked
            ? "\(name) priority · not ranked by JiraBar"
            : "\(name) priority"
    }

    static func changedInJira(_ updated: Date?, now: Date, locale: Locale, calendar: Calendar) -> String {
        guard let updated else { return "Last change time not available" }
        return "Changed in Jira \(age(since: updated, now: now, locale: locale, calendar: calendar))"
    }

    static func assignedTo(_ assignee: IssueAssignee?) -> String {
        assignee.map { "assigned to \($0.displayName)" } ?? "unassigned"
    }

    // MARK: - Moves (§3, §4.3)

    static func movingTo(target: String?, key: String) -> String {
        target.map { "Moving to \($0)…" } ?? "Moving \(key)…"
    }

    static func movedTo(_ status: String) -> String { "Moved to \(status)" }

    static let movedRefreshToSee = "Moved. Refresh to see its new status."

    /// The inline line under the status for each failure class, and Jira's first message when it sent one.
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
            return ("Jira couldn't find \(key), or you can't view it. Open in Jira to check.", nil)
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
        case .succeeded(_, false): railMovedLeftList(key)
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
    static let selectAnIssue = "Select an issue to see its details."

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
    static let unreachableLine = "Check the site address in Settings, or try again."
    static func serverErrorTitle(code: Int) -> String { "Jira returned an error (\(code))" }
    static let unreadableTitle = "Jira sent a response JiraBar couldn't read"
    static let tryLaterLine = "Try again in a few minutes."
    static func signInRejectedTitle(kind: JiraAuthKind) -> String { "Jira didn't accept your \(credential(kind))" }
    static let refusedTitle = "Jira refused access"
    static let checkSignInLine = "Check your sign-in in Settings."
    static let queryRejectedTitle = "Jira couldn't run your query"
    static let invalidSiteTitle = "The Jira site address isn't valid"
    static let invalidSiteLine = "Check the site address in Settings."

    static let checkingTitle = "Checking which issues are yours"
    static let checkingLine = "JiraBar hasn't confirmed your Jira account yet and tries again with each update. Issues are listed by status until then."
    static let notConfirmedTitle = "Can't tell which issues are yours"
    static let notConfirmedLine = "JiraBar couldn't confirm your Jira account, so no issue is marked “Needs you”. Check your sign-in in Settings."
    static let notConfirmedServerTokenLine = "Your Jira server doesn't say who is signed in with this token. Add your Jira username in Settings so JiraBar can mark your issues."

    static let noMatchTitle = "No match"
    static func noMatchLine(_ text: String) -> String { "No issue here matches “\(text)”. Press Esc to clear." }
    static let stillLoadingTitle = "Issues are still loading"
    static let stillLoadingLine = "Type an issue key, such as ABC-123, to open it now."
    static let unlistedKeyLine = "This issue isn't among the issues shown here."

    // MARK: - List (§4.4)

    static func needsYouCount(_ count: Int, cappedShown: Int?, total: Int?) -> String {
        guard let cappedShown else { return "\(count)" }
        if let total { return "\(count) of \(cappedShown) shown, \(total) match" }
        return "\(count) of the first \(cappedShown)"
    }

    static func cappedNotice(shown: Int, total: Int?) -> String {
        if let total { return "Showing \(shown) of \(total) issues. “Needs you” checks only these." }
        return "Showing the first \(shown) issues. More match your query."
    }

    static func rowAccessibilityLabel(key: String, summary: String, status: String, marker: ChangeMarker?) -> String {
        var label = "\(key), \(summary), \(status)"
        if let marker { label += ", \(PopoverCopy.marker(marker).lowercased())" }
        return label
    }

    static func openKeyRowAccessibilityLabel(_ key: String) -> String { "Open \(key) in Jira, not in your list" }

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
    static func staleAnnouncement(spokenAge: String) -> String { "Issues last updated \(spokenAge)" }
    static func offlinePastBudgetAnnouncement(spokenAge: String) -> String { "You're offline. Showing issues from \(spokenAge)." }
}
