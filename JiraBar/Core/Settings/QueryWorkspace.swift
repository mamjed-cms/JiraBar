import Foundation

/// Why a paste changed nothing (§3.5).
enum PasteRejection: Hashable, Sendable {
    case otherSite(host: String, isSavedFilter: Bool)
    case noSearch
    case noText
    case notJiraText
}

/// The lead line of the query receipt (E7.6) for the latest replacement or paste (§3.3, §3.5).
enum ReceiptLead: Hashable, Sendable {
    /// "Start from" a preset, or "Use My open issues".
    case nowShowing(String)
    /// "Start from" a saved filter, or a pasted saved filter link.
    case nowShowingSavedFilter(id: Int, fromPaste: Bool)
    case filled(fromLink: Bool)
    case filledPartly(fromLink: Bool, kept: Int)
    case usedAsWritten(fromLink: Bool)
    case usedAdvanced
    /// "Put back query": the text it put back, exactly as stored.
    case putBack(String)
    case pasteRejected(PasteRejection)
}

/// Why the builder shows the "needs a filter" row (§3.2, OD-Q12).
enum NeedsFilterSource: Hashable, Sendable {
    /// The facets restrict nothing.
    case builder
    /// Text saved under Advanced has no condition.
    case advanced
    /// A pasted query has no condition.
    case paste
}

/// The §2.6 storage rules for the query, as a pure value: what is stored in `jql`, what the facets
/// show, the replacement history and the receipt's lead line. The view writes `stored` to Defaults
/// whenever it changes; nothing else is stored (OD-S1).
struct QueryWorkspace: Hashable, Sendable {
    /// The `jql` value: `""` for the defaults.
    private(set) var stored: String
    /// How `stored` reads.
    private(set) var reading: IssueFilterReading
    /// What the facets show. Equal to `reading.filter` except while the chosen state restricts nothing
    /// (then it holds the chosen values, which are not stored). `nil` when shown as written.
    private(set) var filter: IssueFilter?
    private(set) var needsFilter: NeedsFilterSource?
    private(set) var history = ReplacementHistory()
    private(set) var lead: ReceiptLead?
    /// Names of saved filters known to this window, for "Start from" and receipts.
    var savedFilterNames: [Int: String] = [:]

    init(stored: String) {
        self.stored = stored
        let reading = IssueFilterJQL.read(stored)
        self.reading = reading
        self.filter = reading.filter
    }

    /// What "Start from" shows. While a "needs a filter" state is chosen it reads "Custom".
    var selection: StartFromSelection {
        needsFilter == nil ? StartFromSelection(reading.filter) : .custom
    }

    /// The query JiraBar sends (the Advanced field's value at open).
    var effectiveText: String { DefaultQuery.effective(stored) }

    // MARK: - Facets

    /// A facet changed: write the generated text at once, or nothing when the state restricts nothing.
    mutating func setFacets(_ newFilter: IssueFilter) {
        guard reading.filter != nil || needsFilter != nil else { return }
        lead = nil
        filter = newFilter
        guard let text = IssueFilterJQL.write(newFilter) else {
            needsFilter = .builder
            return
        }
        needsFilter = nil
        store(text)
    }

    mutating func removeSavedFilter() {
        guard var current = filter else { return }
        current.savedFilterID = nil
        setFacets(current)
    }

    // MARK: - Replacements

    /// "Start from": replace the whole state with a preset or a saved filter alone.
    mutating func start(from selection: StartFromSelection) {
        switch selection {
        case .preset(let preset):
            replace(with: preset.filter, lead: .nowShowing(preset.name))
        case .savedFilter(let id):
            replace(with: .savedFilter(id), lead: .nowShowingSavedFilter(id: id, fromPaste: false))
        case .custom:
            break
        }
    }

    /// "Use My open issues" (A9).
    mutating func useMyOpenIssues() {
        replace(with: .defaults, lead: .nowShowing(QueryPreset.myOpenIssues.name), force: true)
    }

    mutating func paste(_ pasted: PastedSearch) {
        switch pasted {
        case .jql(let text, let fromLink):
            let pastedReading = IssueFilterJQL.read(text)
            let lead: ReceiptLead
            switch pastedReading {
            case .filters(let pastedFilter):
                if pastedFilter.isUnrestricted {
                    self.lead = nil
                    needsFilter = .paste
                    return
                }
                lead = .filled(fromLink: fromLink)
            case .partly(let pastedFilter):
                if pastedFilter.isUnrestricted {
                    self.lead = nil
                    needsFilter = .paste
                    return
                }
                lead = pastedFilter.keptConditions.isEmpty
                    ? .filled(fromLink: fromLink)
                    : .filledPartly(fromLink: fromLink, kept: pastedFilter.keptConditions.count)
            case .asWritten:
                lead = .usedAsWritten(fromLink: fromLink)
            }
            let text = pastedReading == .filters(.defaults) ? "" : text
            replace(storing: text, lead: lead)
        case .savedFilter(let id):
            replace(with: .savedFilter(id), lead: .nowShowingSavedFilter(id: id, fromPaste: true), force: true)
        case .otherSite(let host, let isSavedFilter):
            lead = .pasteRejected(.otherSite(host: host, isSavedFilter: isSavedFilter))
        case .noSearch:
            lead = .pasteRejected(.noSearch)
        case .noText:
            lead = .pasteRejected(.noText)
        case .notJiraText:
            lead = .pasteRejected(.notJiraText)
        }
    }

    enum AdvancedResult: Hashable, Sendable {
        /// Stored as a replacement.
        case saved
        /// Equal to the stored text: nothing changes and no receipt shows.
        case unchanged
        /// No condition: not stored (OD-Q12).
        case needsFilter
    }

    /// Text saved under Advanced (§2.5, §2.6, F8).
    @discardableResult
    mutating func saveAdvanced(_ typed: String) -> AdvancedResult {
        let isBlank = typed.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let typedReading = IssueFilterJQL.read(typed)
        if !isBlank, let typedFilter = typedReading.filter, typedFilter.isUnrestricted {
            lead = nil
            needsFilter = .advanced
            return .needsFilter
        }
        let text = isBlank || typedReading == .filters(.defaults) ? "" : typed
        if typed == stored || typed == effectiveText || text == stored {
            if needsFilter == .advanced { needsFilter = nil }
            return .unchanged
        }
        replace(storing: text, lead: .usedAdvanced)
        return .saved
    }

    /// "Put back query": restore the most recent replaced text exactly, and read it again.
    mutating func putBack() {
        guard let entry = history.pop() else { return }
        needsFilter = nil
        store(entry.text)
        filter = reading.filter
        lead = .putBack(entry.text)
    }

    // MARK: - Internals

    private mutating func replace(with newFilter: IssueFilter, lead: ReceiptLead, force: Bool = false) {
        guard let text = IssueFilterJQL.write(newFilter) else { return }
        replace(storing: text, lead: lead, force: force)
    }

    /// Pushes the stored text, stores `text` and shows `lead`. Choosing what is already stored changes
    /// nothing, unless `force` (a paste or "Use My open issues" still says what it did).
    private mutating func replace(storing text: String, lead: ReceiptLead, force: Bool = false) {
        let unchanged = text == stored
        if unchanged && !force && needsFilter == nil { return }
        if !unchanged {
            history.push(ReplacementHistory.Entry(text: stored, name: currentName))
        }
        needsFilter = nil
        store(text)
        filter = reading.filter
        self.lead = lead
    }

    /// The name of what is stored now, for the "Replaced …" line.
    private var currentName: String? {
        StartFromSelection(IssueFilterJQL.read(stored).filter).name(savedFilterNames: savedFilterNames)
    }

    private mutating func store(_ text: String) {
        stored = text
        reading = IssueFilterJQL.read(text)
    }
}
