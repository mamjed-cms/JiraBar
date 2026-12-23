import SwiftUI

/// Group 4 of "Issues" (settings DESIGN §2.2 E7.5, §3.2): one row per exception, only while it applies.
/// Plain lines inside the group; conditions are monospaced, selectable and never truncated (F13).
struct ExceptionRows: View {
    @Bindable var model: SettingsModel

    static func applies(_ model: SettingsModel) -> Bool {
        let workspace = model.workspace
        if workspace.needsFilter != nil { return true }
        guard let filter = workspace.filter else { return true }
        return filter.savedFilterID != nil || filter.hasKeptParts
    }

    var body: some View {
        let workspace = model.workspace
        if workspace.needsFilter != nil {
            needsFilterRow
        }
        if let filter = workspace.filter {
            if let id = filter.savedFilterID {
                savedFilterRow(id)
            }
            if filter.hasKeptParts {
                keptRow(filter)
            }
        } else if workspace.needsFilter == nil, case .asWritten(let reason) = workspace.reading {
            asWrittenRow(reason)
        }
    }

    // MARK: - Rows

    /// OD-Q12: the state restricts nothing, so nothing was saved. Announced when it appears (F1).
    private var needsFilterRow: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: PopoverSymbols.warning)
                .foregroundStyle(.red)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(SettingsCopy.needsFilter).font(.callout)
                Text(SettingsCopy.needsFilterNotSaved)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private func savedFilterRow(_ id: Int) -> some View {
        let name = model.catalog.savedFilterNames[id]
        let lookup = model.catalog.filterLookup
        let line = lookupLine(lookup, id: id)
        return LabeledContent {
            HStack(spacing: 8) {
                if case .failed(_, let failure)? = lookup, canRetry(failure) {
                    Button(SettingsCopy.tryAgain) { model.catalog.retryFilterLookup() }
                        .controlSize(.small)
                        .frame(minHeight: 24)
                        .contentShape(.rect)
                }
                Button(SettingsCopy.removeSavedFilter) { model.removeSavedFilter() }
                    .buttonStyle(.borderless)
                    .frame(minWidth: 24, minHeight: 24)
                    .contentShape(.rect)
            }
        } label: {
            Text(SettingsCopy.savedFilter)
            Text(name ?? SettingsCopy.savedFilterFallback(id))
                .foregroundStyle(.primary)
            if let line { Text(line) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(SettingsCopy.savedFilter), \(name ?? SettingsCopy.savedFilterFallback(id))")
    }

    private func lookupLine(_ lookup: FilterLookup?, id: Int) -> String? {
        let site = model.saved.endpoints.host ?? "your Jira site"
        switch lookup {
        case .loaded?: return SettingsCopy.notStarred
        case .failed(_, let failure)?:
            switch failure {
            case .queryRejected where model.saved.instance == .cloud: return SettingsCopy.filterNotFound
            case .signInRejected, .serverError(403): return SettingsCopy.filterNeedsSignIn
            case .offline: return SettingsCopy.filterOffline
            case .unreachable: return SettingsCopy.filterUnreachable(site)
            case .rateLimited(let retryAt): return SettingsCopy.slowDown(until: model.format.time(retryAt))
            case .serverError(let code) where code >= 500: return SettingsCopy.filterServerError(id: id, site: site, code: code)
            default: return SettingsCopy.filterOther(id: id, site: site)
            }
        default:
            return nil
        }
    }

    private func canRetry(_ failure: CheckFailure) -> Bool {
        switch failure {
        case .unreachable, .serverError, .unreadable: failure != .serverError(403)
        case .queryRejected: model.saved.instance == .server
        default: false
        }
    }

    /// "Also in your query": each kept condition as written, one per line, and a kept sort.
    private func keptRow(_ filter: IssueFilter) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(SettingsCopy.alsoInYourQuery).font(.callout)
            ForEach(Array(filter.keptConditions.enumerated()), id: \.offset) { _, condition in
                Text(verbatim: condition)
                    .font(.callout.monospaced())
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(SettingsCopy.alsoInYourQuery)
                    .accessibilityValue(condition)
            }
            if let sort = filter.keptSort {
                Text(verbatim: SettingsCopy.sortedBy(sort))
                    .font(.callout.monospaced())
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(SettingsCopy.keptFootnote)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The query can't be shown as filters (A9): the facets are replaced by this statement.
    private func asWrittenRow(_ reason: AsWrittenReason) -> some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(SettingsCopy.cantShowAsFilters).font(.callout)
                Text(SettingsCopy.asWrittenReason(reason))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            Spacer()
            Button(SettingsCopy.useMyOpenIssues) { model.useMyOpenIssues() }
                .buttonStyle(.borderless)
                .frame(minWidth: 24, minHeight: 24)
                .contentShape(.rect)
                .accessibilityHint(SettingsCopy.useMyOpenIssuesHint)
        }
    }
}
