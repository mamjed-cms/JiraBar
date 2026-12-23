import SwiftUI

/// "Issues" (settings DESIGN §2.2, OD-Q9): six consecutive grouped sections under one header, all
/// nine facets visible. (1) Start from, Assigned to, Status; (2) the lists loaded from Jira; (3) Due
/// and the switches; (4) the exception rows, only when they apply, with the receipt; (5) the ways in
/// from Jira; (6) the issue limit.
struct IssuesSection: View {
    @Bindable var model: SettingsModel
    var focus: FocusState<SettingsField?>.Binding

    private var isAsWritten: Bool { model.workspace.filter == nil && model.workspace.needsFilter == nil }

    var body: some View {
        let receipt = model.receipt
        let showsExceptions = ExceptionRows.applies(model)
        Section {
            startFromRow
            if !isAsWritten {
                Picker(SettingsCopy.assignedTo, selection: $model.assignee) {
                    Text(SettingsCopy.me).tag(IssueFilter.Assignee.me)
                    Text(SettingsCopy.unassigned).tag(IssueFilter.Assignee.unassigned)
                    Text(SettingsCopy.anyone).tag(IssueFilter.Assignee.anyone)
                }
                .pickerStyle(.segmented)
                Picker(SettingsCopy.status, selection: $model.status) {
                    Text(SettingsCopy.unresolved).tag(IssueFilter.Status.unresolved)
                    Divider()
                    Text(SettingsCopy.toDo).tag(IssueFilter.Status.toDo)
                    Text(SettingsCopy.inProgress).tag(IssueFilter.Status.inProgress)
                    Text(SettingsCopy.done).tag(IssueFilter.Status.done)
                    Divider()
                    Text(SettingsCopy.anyStatus).tag(IssueFilter.Status.any)
                }
            }
        } header: {
            Text(SettingsCopy.issuesSection).accessibilityHeading(.h2)
        }

        if !isAsWritten {
            Section {
                FacetButton(model: model, kind: .projects)
                FacetButton(model: model, kind: .issueTypes)
                FacetButton(model: model, kind: .priorities)
            }
            Section {
                dueRow
                switchRow(SettingsCopy.watching, isOn: $model.watching, hint: SettingsCopy.watchingHint,
                          withMe: SettingsCopy.watchingWithMe)
                switchRow(SettingsCopy.reportedByMe, isOn: $model.reportedByMe, hint: SettingsCopy.reportedHint,
                          withMe: SettingsCopy.reportedWithMe)
                Toggle(SettingsCopy.updatedInLast7Days, isOn: $model.updatedInLast7Days)
                    .toggleStyle(.switch)
                    .accessibilityHint(SettingsCopy.updatedHint)
            } footer: {
                VStack(alignment: .leading, spacing: 8) {
                    footnote(SettingsCopy.builderFootnote)
                    if !showsExceptions, !receipt.isEmpty {
                        QueryReceiptView(model: model, receipt: receipt)
                    }
                }
            }
        }

        if showsExceptions {
            Section {
                ExceptionRows(model: model)
            } footer: {
                if !receipt.isEmpty {
                    QueryReceiptView(model: model, receipt: receipt)
                }
            }
        } else if isAsWritten, !receipt.isEmpty {
            Section {} footer: {
                QueryReceiptView(model: model, receipt: receipt)
            }
        }

        JiraSearchRows(model: model, focus: focus)

        Section {
            limitRow
        }
    }

    // MARK: - Rows

    private var startFromRow: some View {
        let favourites = model.catalog.favourites
        let current = model.startFrom
        let starredIDs = Set(favourites.compactMap { Int($0.id) })
        let line = model.savedFiltersLine
        return Group {
            Picker(SettingsCopy.startFrom, selection: $model.startFrom) {
                ForEach(QueryPreset.allCases) { preset in
                    Text(preset.name).tag(StartFromSelection.preset(preset))
                }
                if !favourites.isEmpty || isUnstarredFilter(current, starred: starredIDs) {
                    Divider()
                    Section(SettingsCopy.savedFilters) {
                        ForEach(favourites, id: \.id) { filter in
                            if let id = Int(filter.id) {
                                Text(filter.name).tag(StartFromSelection.savedFilter(id))
                            }
                        }
                        if case .savedFilter(let id) = current, !starredIDs.contains(id) {
                            Text(model.catalog.savedFilterNames[id] ?? SettingsCopy.savedFilterFallback(id))
                                .tag(StartFromSelection.savedFilter(id))
                        }
                    }
                }
                if current == .custom {
                    Text(SettingsCopy.custom).tag(StartFromSelection.custom).disabled(true)
                }
            }
            .focused(focus, equals: .issues)
            if let line {
                HStack(alignment: .firstTextBaseline) {
                    footnote(line)
                    Spacer()
                    if model.catalog.state(.savedFilters).canTryAgain {
                        Button(SettingsCopy.tryAgain) { model.tryAgain(.savedFilters) }
                            .controlSize(.small)
                            .frame(minHeight: 24)
                            .contentShape(.rect)
                    }
                }
            }
        }
    }

    private func isUnstarredFilter(_ selection: StartFromSelection, starred: Set<Int>) -> Bool {
        if case .savedFilter(let id) = selection { return !starred.contains(id) }
        return false
    }

    private var dueRow: some View {
        Picker(selection: $model.due) {
            Text(SettingsCopy.anyDue).tag(IssueFilter.Due.any)
            Divider()
            Text(SettingsCopy.overdue).tag(IssueFilter.Due.overdue)
            Text(SettingsCopy.next7Days).tag(IssueFilter.Due.next7Days)
        } label: {
            Text(SettingsCopy.due)
            if model.due == .next7Days {
                Text(SettingsCopy.includesOverdue)
            }
        }
        .accessibilityHint(model.due == .next7Days ? SettingsCopy.includesOverdue : "")
    }

    /// A switch whose meaning narrows while Assigned to is "Me" (F7).
    private func switchRow(_ title: String, isOn: Binding<Bool>, hint: String, withMe: String) -> some View {
        let narrowed = isOn.wrappedValue && model.assignee == .me
        return Toggle(isOn: isOn) {
            Text(title)
            if narrowed { Text(withMe) }
        }
        .toggleStyle(.switch)
        .accessibilityHint(narrowed ? withMe : hint)
    }

    private var limitRow: some View {
        let summary = model.summary(now: .now)
        return LabeledContent {
            HStack(spacing: 6) {
                TextField(SettingsCopy.issueLimit, text: $model.limitText)
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .frame(width: 60)
                    .focused(focus, equals: .limit)
                    .accessibilityHint(model.limitInvalid ? SettingsCopy.limitInvalid : "")
                Text(SettingsCopy.issuesSuffix)
            }
        } label: {
            Text(SettingsCopy.issueLimit)
            if model.limitInvalid {
                Text(SettingsCopy.limitInvalid).foregroundStyle(.red)
            }
            if let capped = summary.cappedInline {
                Text(capped.text)
            }
            Text(SettingsCopy.limitFootnote)
        }
    }

    private func footnote(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
