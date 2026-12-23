import Foundation

/// Every Settings string (settings DESIGN §3, §4). Sentence case; shared terms per §2.7.
enum SettingsCopy {
    // MARK: - Window and sections

    static let windowTitle = "JiraBar Settings"
    static let siteSection = "Jira site"
    static let signInSection = "Sign-in"
    static let issuesSection = "Issues"
    static let refreshSection = "Refresh"

    // MARK: - Field labels

    static let cloud = "Jira Cloud"
    static let server = "Self-Hosted / Server"
    static let instanceType = "Instance type"
    static let site = "Site"
    static let jiraURL = "Jira URL"
    static let email = "Email"
    static let apiToken = "API token"
    static let signInWith = "Sign in with"
    static let personalAccessToken = "Personal Access Token"
    static let usernameAndPassword = "Username & Password"
    static let username = "Username"
    static let token = "Token"
    static let password = "Password"
    static let startFrom = "Start from"
    static let assignedTo = "Assigned to"
    static let status = "Status"
    static let projects = "Projects"
    static let issueTypes = "Issue types"
    static let priority = "Priority"
    static let due = "Due"
    static let watching = "Watching"
    static let reportedByMe = "Reported by me"
    static let updatedInLast7Days = "Updated in the last 7 days"
    static let savedFilter = "Saved filter"
    static let alsoInYourQuery = "Also in your query"
    static let fromJira = "From a Jira link or query"
    static let jql = "JQL"
    static let issueLimit = "Issue limit"
    static let issuesSuffix = "issues"
    static let refreshEvery = "Refresh every"

    // MARK: - Choices

    static let savedFilters = "Saved filters"
    static let custom = "Custom"
    static let me = "Me"
    static let unassigned = "Unassigned"
    static let anyone = "Anyone"
    static let unresolved = "Unresolved"
    static let toDo = "To do"
    static let inProgress = "In progress"
    static let done = "Done"
    static let anyStatus = "Any status"
    static let anyDue = "Any"
    static let overdue = "Overdue"
    static let next7Days = "Next 7 days"

    static func minutes(_ value: Int) -> String { value == 1 ? "1 minute" : "\(value) minutes" }

    // MARK: - Buttons and links

    static let checkConnection = "Check connection"
    static let checking = "Checking…"
    static let getAPIToken = "Get API token"
    static let paste = "Paste"
    static let editInJira = "Edit in Jira"
    static let advanced = "Advanced"
    static let removeSavedFilter = "Remove saved filter"
    static let putBackQuery = "Put back query"
    static let putBackQueryLabel = "Put back previous query"
    static let putBackQueryHint = "Restores the query shown above."
    static let tryAgain = "Try again"
    static let useMyOpenIssues = "Use My open issues"
    static let useMyOpenIssuesHint = "Replaces your query. Put back query restores it."
    static func andMore(_ count: Int) -> String { "and \(count) more" }
    static let editSite = "Edit site"
    static let editSignIn = "Edit sign-in"
    static let editQuery = "Edit query"
    static let addUsername = "Add username"

    // MARK: - Footnotes

    static let includesOverdue = "Includes overdue issues."
    static let watchingWithMe = "Only issues assigned to you. For every issue you watch, choose “Watching” in Start from."
    static let reportedWithMe = "Only issues assigned to you. For every issue you reported, choose “Reported by me” in Start from."
    static let builderFootnote = "Newest updated first."
    static let limitFootnote = "“Needs you” looks only at the issues shown."
    static let pasteFootnote = "Copy a search or saved filter link from Jira, or a JQL query, then click Paste."
    static let editInJiraFootnote = "JiraBar doesn't see changes you make there. To use them, copy the link and click Paste."
    static let serverUsernameOptional = "Optional. JiraBar uses it to mark which issues are yours when your server doesn't say who is signed in."
    static let advancedFootnote = "This is the query JiraBar sends to Jira. You don't need to edit it: the filters write it for you. Clear it to use “My open issues”."
    /// While the Advanced field has focus (owner override 2026-12-22, OD-Q15: leaving the field saves).
    static let advancedEditing = "Press Return or leave the field to save. Option-Return starts a new line."
    /// Under a site, Jira URL or Advanced field while its typed text differs from the saved value (OD-Q15).
    static let notSavedYet = "Not saved yet. Press Return or leave the field to save it."
    static let cloudTokenHelp = "Generate an [API Token](https://id.atlassian.com/manage/api-tokens) in your Atlassian account settings."
    static let serverTokenHelp = "Generate a Personal Access Token in your Jira profile settings. Available on Jira Server 8.14+ and Data Center."
    static let serverPasswordHelp = "Basic authentication using your Jira username and password. For older Jira Server instances."
    static func keychainNote(site: String?) -> String {
        guard let site, !site.isEmpty else { return "Saved in your Keychain." }
        return "Saved in your Keychain. Sent only to \(site)."
    }

    static func checked(at time: String) -> String { "Checked \(time)" }

    // MARK: - Hints

    static let watchingHint = "Only issues you're watching."
    static let reportedHint = "Only issues you reported."
    static let updatedHint = "Only issues updated in the last 7 days."
    static func listHint(_ noun: String) -> String { "Opens a list of \(noun) to choose from." }

    // MARK: - Credentials

    static func credential(_ kind: JiraAuthKind) -> String { PopoverCopy.credential(kind) }

    // MARK: - Status block (§3.1)

    static func checkingSite(_ site: String) -> String { "Checking \(site)…" }
    static func signInRejected(_ kind: JiraAuthKind) -> String { "Jira didn't accept this \(credential(kind))" }
    static let accessRefused = "Jira refused access"
    static let queryRejected = "Jira couldn't run your query"
    static let cloudSiteInvalid = "The site name isn't valid"
    static let serverSiteInvalid = "The Jira URL isn't valid"
    static let accountNotConfirmed = "Connected, but JiraBar can't tell which issues are yours"
    static let notConnectedYet = "Not connected yet"
    static let notCheckedYet = "Not checked yet"
    static let offline = "You're offline"
    static func cantReach(_ site: String) -> String { "Can't reach \(site)" }
    static func jiraHadAProblem(_ code: Int) -> String { "Jira had a problem (\(code))" }
    static let unreadable = "Jira sent a response JiraBar couldn't read"
    static let rateLimited = "Jira asked JiraBar to slow down"
    static let stale = "JiraBar hasn't updated recently"
    static func connected(_ site: String) -> String { "Connected to \(site)" }
    /// Trusted settings whose first refresh has not finished yet (spec gap, reported).
    static func loading(_ site: String) -> String { "Loading issues from \(site)…" }

    static func addMissing(_ missing: [MissingPart], kind: JiraAuthKind) -> String {
        let parts = missing.map { part -> String in
            switch part {
            case .site: "your Jira site"
            case .credential: "your \(credential(kind))"
            }
        }
        return "Add \(parts.joined(separator: " and ")) below."
    }

    static let checkToUse = "Check the connection to use these settings"
    static let refreshesWhenOnline = "JiraBar refreshes when you're back online"
    static let triesAgain = "JiraBar tries again at the next refresh"
    static let nothingToChange = "Nothing to change here. JiraBar tries again at the next refresh"
    static func tryingAgain(at time: String) -> String { "Trying again at \(time)" }
    static let refreshing = "Refreshing…"
    static let changesApplyLater = "Your changes apply at the next refresh"
    static func noIssuesMatch(_ name: String) -> String { "No issues match “\(name)”" }
    static let noIssuesMatchFilters = "No issues match these filters"
    static func showingFirst(_ count: Int) -> String { "Showing the first \(count) issues" }
    static func issueCount(_ count: Int) -> String { PopoverCopy.issues(count) }

    /// E2: an optional lead, then the shared freshness term (§2.7).
    static func detail(lead: String?, age: String?) -> String {
        switch (lead, age) {
        case (let lead?, let age?): "\(lead) · updated \(age)"
        case (let lead?, nil): "\(lead) · not updated yet"
        case (nil, let age?): "Updated \(age)"
        case (nil, nil): "Not updated yet"
        }
    }

    // MARK: - Inline (§3.1)

    static func signInRejectedInline(_ kind: JiraAuthKind) -> String {
        let lead = "Jira didn't accept this \(credential(kind))."
        return kind == .cloudToken
            ? "\(lead) Make sure the email is right, or paste a new token."
            : "\(lead) Paste a new one."
    }
    static let accessRefusedInline = "Jira refused access. Make sure this account can use Jira."
    static let cloudSiteInvalidInline = "Site names use letters, numbers and hyphens only."
    static let serverSiteInvalidInline = "Enter the full address, starting with https:// or http://."
    static let serverNoUsernameInline = "Your Jira server doesn't say who is signed in with this token. Add your Jira username so JiraBar can mark your issues."
    static func accountNotConfirmedInline(_ kind: JiraAuthKind) -> String {
        "Jira didn't say which account this \(credential(kind)) belongs to. Make sure it's yours, or paste a new one."
    }
    static let unreachableInline = "JiraBar couldn't reach this address. Make sure it's right, and that your Mac can reach it."
    static let cappedLead = "More issues match than JiraBar shows."
    static let raiseLimit = "Raise the limit to see more."
    static func jiraSentOnly(_ count: Int) -> String { "Jira sent only \(count). Narrow the filters to see the rest." }
    static let limitInvalid = "Enter a whole number of 1 or more."
    static func keychainWriteFailed(_ kind: JiraAuthKind) -> String {
        "Couldn't save the \(credential(kind)) to your Keychain. Try again."
    }
    static func missingField(_ missing: [MissingPart], kind: JiraAuthKind) -> String {
        addMissing(missing, kind: kind)
    }

    // MARK: - Query readings (§3.2)

    static let cantShowAsFilters = "Your query can't be shown as filters."
    static func asWrittenReason(_ reason: AsWrittenReason) -> String {
        let cause = switch reason {
        case .orOrNot: "It uses OR or NOT between conditions."
        case .noFilterMatches: "None of its conditions match a filter."
        case .unreadable: "JiraBar can't read it."
        }
        return "\(cause) It runs exactly as written; edit it under Advanced, below."
    }
    static let keptFootnote = "The filters can't show these. JiraBar keeps them and sends them to Jira. Change them under Advanced, below."
    static func sortedBy(_ sort: String) -> String { "Sorted by: \(sort)" }
    static let needsFilter = "Choose at least one filter. JiraBar doesn't search every issue at once."
    static let needsFilterNotSaved = "Not saved. JiraBar keeps showing the issues from before this change."
    static let needsFilterAnnouncement = "Choose at least one filter. Not saved."
    static let notStarred = "Not in your starred filters."
    static func savedFilterFallback(_ id: Int) -> String { "Saved filter \(id)" }

    // MARK: - Saved filter that can't load (§3.2)

    static let filterNotFound = "Jira can't find this filter. It may have been deleted, or it's no longer shared with you."
    static let filterNeedsSignIn = "Jira didn't accept your sign-in, so this filter's name can't load. Fix it under Sign-in."
    static let filterOffline = "You're offline. The name loads when you're back online."
    static func filterUnreachable(_ site: String) -> String { "Can't reach \(site), so this filter's name can't load." }
    static func filterServerError(id: Int, site: String, code: Int) -> String { "Couldn't load saved filter \(id) from \(site) (\(code))." }
    static func filterOther(id: Int, site: String) -> String { "Couldn't load saved filter \(id) from \(site)." }
    static func slowDown(until time: String) -> String { "Jira asked JiraBar to slow down. Trying again at \(time)." }

    // MARK: - Receipts (§3.3, §3.5)

    static let savingAndChecking = "Saved · checking with Jira…"
    static let accepted = "Jira accepts this query."
    static let rejectedLead = "Jira didn't accept this query:"
    static let checkOffline = "Saved. JiraBar checks it with Jira when you're back online."
    static func checkUnreachable(_ site: String) -> String {
        "Saved. JiraBar couldn't reach \(site), so Jira hasn't checked it. JiraBar checks it again after your next change, or when you press Check connection."
    }
    static func checkRateLimited(_ time: String) -> String { "Saved. Jira asked JiraBar to slow down. JiraBar checks it at \(time)." }
    static let checkNotConnected = "Saved. Jira checks it once JiraBar is connected."
    static let checkWaitsForConnection = "Saved. Jira checks it after you check the connection."
    static let checkSignIn = "Saved. Jira can check it once your sign-in works."
    static func checkServerError(_ code: Int) -> String {
        "Saved. Jira had a problem and couldn't check it (\(code)). JiraBar checks it again after your next change, or when you press Check connection."
    }
    static let checkUnreadable = "Saved. Jira sent a response JiraBar couldn't read, so it hasn't checked it. JiraBar checks it again after your next change, or when you press Check connection."

    static func nowShowing(_ name: String) -> String { "Now showing “\(name)”." }
    static func nowShowingSavedFilter(_ name: String?, id: Int) -> String {
        if let name { return "Now showing saved filter “\(name)”." }
        return "Now showing saved filter \(id)."
    }
    static func replacedName(_ name: String) -> String { "Replaced “\(name)”." }
    static let replacedQuery = "Replaced your query:"
    static let usedAdvanced = "Using the query you typed under Advanced."
    static let putBackLead = "Put back your previous query:"
    static let putBackAnnouncement = "Put back your previous query."
    static func filled(fromLink: Bool) -> String {
        fromLink ? "Filled the filters from your link." : "Filled the filters from your query."
    }
    static func filledPartly(fromLink: Bool, kept: Int) -> String {
        let kept = kept == 1
            ? "1 condition the filters can't show is kept and listed above."
            : "\(kept) conditions the filters can't show are kept and listed above."
        return "\(filled(fromLink: fromLink)) \(kept)"
    }
    static func usedAsWritten(fromLink: Bool) -> String {
        fromLink
            ? "Used the query from your link as written. It can't be shown as filters, so it's open under Advanced, below."
            : "Used your query as written. It can't be shown as filters, so it's open under Advanced, below."
    }
    static func otherSite(host: String, site: String?, isSavedFilter: Bool) -> String {
        let site = site ?? "your Jira site"
        return isSavedFilter
            ? "This saved filter is on \(host), not \(site). Nothing changed."
            : "This link is for \(host), not \(site). Nothing changed."
    }
    static let noSearch = "That link doesn't contain a search. Copy the link from Jira's search results or a saved filter. Nothing changed."
    static let notJiraText = "That doesn't look like a Jira link or a JQL query. Nothing changed."
    static let noText = "There's no text on the clipboard. Copy a link or query from Jira, then click Paste. Nothing changed."

    static func rejectedAnnouncement(_ messages: [String]) -> String {
        guard let first = messages.first else { return rejectedLead }
        let more = messages.count - 1
        switch more {
        case 0: return "\(rejectedLead) \(first)"
        case 1: return "\(rejectedLead) \(first) 1 more message."
        default: return "\(rejectedLead) \(first) \(more) more messages."
        }
    }

    // MARK: - Lists (§3.4)

    static func addSiteToChoose(_ noun: String) -> String { "Add your Jira site and sign in to choose \(noun)." }
    static func loadOnceConnected(_ capitalNoun: String) -> String { "\(capitalNoun) load once the connection works." }
    static func loadingList(_ noun: String) -> String { "Loading \(noun)…" }
    static let typeToSearchProjects = "Type to search all projects."
    static let searching = "Searching…"
    static func noMatch(_ noun: String, text: String) -> String { "No \(noun) match “\(text)”." }
    static func listFailed(_ noun: String, site: String, code: Int) -> String { "Couldn't load \(noun) from \(site) (\(code))." }
    static func listUnreachable(_ noun: String, site: String) -> String { "Can't reach \(site), so \(noun) can't load." }
    static let listOffline = "You're offline. The list loads when you're back online."
    static func listNeedsSignIn(_ noun: String) -> String { "Jira didn't accept your sign-in, so \(noun) can't load. Fix it under Sign-in." }
    static func listUnreadable(_ noun: String, site: String) -> String { "Couldn't read \(noun) from \(site)." }
    static func noProjects(_ site: String) -> String { "This account can't see any projects on \(site)." }
    static let noIssueTypes = "Jira returned no issue types for this account."
    static let noPriorities = "Jira returned no priorities."
    static func notFound(on site: String) -> String { "not found on \(site)" }
    static func searchList(_ noun: String) -> String { "Search \(noun)" }

    // MARK: - Helpers

    /// `{site}` in E1 and E2: the host only, middle-truncated past `limit` characters (F10).
    static func middleTruncated(_ text: String, limit: Int = 40) -> String {
        guard text.count > limit, limit >= 5 else { return text }
        let keep = limit - 1
        let head = keep / 2 + keep % 2
        let tail = keep / 2
        return String(text.prefix(head)) + "…" + String(text.suffix(tail))
    }
}
