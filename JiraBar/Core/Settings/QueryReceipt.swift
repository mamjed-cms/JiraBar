import Foundation

/// The save check's state for the receipt (§3.3).
enum SaveCheckState: Hashable, Sendable {
    case none
    /// A write happened; the check is pending or in flight.
    case checking
    case accepted
    case rejected([String])
    case notChecked(NotCheckedReason)
}

/// Why the save check did not run or did not answer (§3.3).
enum NotCheckedReason: Hashable, Sendable {
    case offline
    case unreachable
    case rateLimited(retryAt: Date)
    case notConnected
    case connectionNotChecked
    case signIn
    case serverError(Int)
    case unreadable

    init?(_ failure: CheckFailure) {
        switch failure {
        case .offline: self = .offline
        case .unreachable: self = .unreachable
        case .rateLimited(let retryAt): self = .rateLimited(retryAt: retryAt)
        case .signInRejected: self = .signIn
        case .serverError(let code): self = .serverError(code)
        case .unreadable: self = .unreadable
        case .invalidSite: self = .notConnected
        case .queryRejected: return nil
        }
    }
}

/// E7.6, the query receipt (§2.2, §3.3, §3.5): the replacement lines, then the check result.
struct QueryReceipt: Hashable, Sendable {
    struct CheckLine: Hashable, Sendable {
        var symbol: String?
        var showsProgress = false
        var text: String
        var isError = false
        /// Jira's messages, one per line, never truncated.
        var messages: [String] = []
    }

    /// The lead line ("Now showing “Watching”.").
    var lead: String?
    /// Query text that belongs to the lead ("Put back your previous query:" and its text).
    var leadQuery: String?
    /// "Replaced “Recently updated”." or "Replaced your query:".
    var replacedLine: String?
    /// The full replaced query text when it had no name.
    var replacedQuery: String?
    /// "Put back query" trails the "Replaced …" line while the history is not empty.
    var showsPutBack: Bool
    var check: CheckLine?

    var isEmpty: Bool { lead == nil && replacedLine == nil && check == nil }

    /// The announced lead (§5).
    var announcement: String? {
        guard let lead else { return nil }
        return leadQuery == nil ? lead : SettingsCopy.putBackAnnouncement
    }

    static func make(
        workspace: QueryWorkspace,
        saveCheck: SaveCheckState,
        siteHost: String?,
        format: SettingsFormat
    ) -> QueryReceipt {
        var receipt = QueryReceipt(showsPutBack: !workspace.history.isEmpty)
        let site = siteHost ?? "your Jira site"

        switch workspace.lead {
        case .nowShowing(let name)?:
            receipt.lead = SettingsCopy.nowShowing(name)
        case .nowShowingSavedFilter(let id, _)?:
            receipt.lead = SettingsCopy.nowShowingSavedFilter(workspace.savedFilterNames[id], id: id)
        case .filled(let fromLink)?:
            receipt.lead = SettingsCopy.filled(fromLink: fromLink)
        case .filledPartly(let fromLink, let kept)?:
            receipt.lead = SettingsCopy.filledPartly(fromLink: fromLink, kept: kept)
        case .usedAsWritten(let fromLink)?:
            receipt.lead = SettingsCopy.usedAsWritten(fromLink: fromLink)
        case .usedAdvanced?:
            receipt.lead = SettingsCopy.usedAdvanced
        case .putBack(let text)?:
            receipt.lead = SettingsCopy.putBackLead
            receipt.leadQuery = DefaultQuery.effective(text)
        case .pasteRejected(let rejection)?:
            receipt.lead = switch rejection {
            case .otherSite(let host, let isSavedFilter):
                SettingsCopy.otherSite(host: host, site: siteHost, isSavedFilter: isSavedFilter)
            case .noSearch: SettingsCopy.noSearch
            case .noText: SettingsCopy.noText
            case .notJiraText: SettingsCopy.notJiraText
            }
        case nil:
            break
        }

        if let top = workspace.history.top {
            if let name = top.name {
                receipt.replacedLine = SettingsCopy.replacedName(name)
            } else {
                receipt.replacedLine = SettingsCopy.replacedQuery
                receipt.replacedQuery = DefaultQuery.effective(top.text)
            }
        }

        switch saveCheck {
        case .none:
            break
        case .checking:
            receipt.check = CheckLine(showsProgress: true, text: SettingsCopy.savingAndChecking)
        case .accepted:
            receipt.check = CheckLine(symbol: "checkmark.circle", text: SettingsCopy.accepted)
        case .rejected(let messages):
            receipt.check = CheckLine(symbol: PopoverSymbols.warning, text: SettingsCopy.rejectedLead, isError: true, messages: messages)
        case .notChecked(let reason):
            receipt.check = switch reason {
            case .offline: CheckLine(symbol: PopoverSymbols.offline, text: SettingsCopy.checkOffline)
            case .unreachable: CheckLine(text: SettingsCopy.checkUnreachable(site))
            case .rateLimited(let retryAt): CheckLine(symbol: PopoverSymbols.stale, text: SettingsCopy.checkRateLimited(format.time(retryAt)))
            case .notConnected: CheckLine(text: SettingsCopy.checkNotConnected)
            case .connectionNotChecked: CheckLine(text: SettingsCopy.checkWaitsForConnection)
            case .signIn: CheckLine(text: SettingsCopy.checkSignIn)
            case .serverError(let code): CheckLine(text: SettingsCopy.checkServerError(code))
            case .unreadable: CheckLine(text: SettingsCopy.checkUnreadable)
            }
        }
        return receipt
    }

    /// The save check's announcement (§5): the outcome only.
    static func checkAnnouncement(_ state: SaveCheckState) -> String? {
        switch state {
        case .accepted: SettingsCopy.accepted
        case .rejected(let messages): SettingsCopy.rejectedAnnouncement(messages)
        case .notChecked(.rateLimited): nil
        default: nil
        }
    }
}
