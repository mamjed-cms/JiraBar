import SwiftUI

/// E4 and E9: "Needs you" first, then one section per Jira status name by stage, then the capped
/// notice. A single click selects (OD3); double-click, Return or "Open in Jira" opens. The command
/// rail sits in a bottom safe-area bar so the scroll edge effect applies.
struct IssueListView<Model: PopoverModel>: View {
    @Bindable var model: Model
    @Namespace private var rotorNamespace

    private var summary: PopoverSummary { model.summary }

    var body: some View {
        ScrollViewReader { proxy in
            List(selection: $model.selection) {
                ForEach(summary.sections) { section in
                    Section {
                        ForEach(section.rows) { row in
                            IssueRow(row: row)
                                .listRowInsets(EdgeInsets(top: 2, leading: DesignTokens.Space.m, bottom: 2, trailing: DesignTokens.Space.m))
                                .accessibilityRotorEntry(id: row.id, in: rotorNamespace)
                                .accessibilityAction(named: PopoverCopy.openInJira) { model.open(row.id) }
                        }
                    } header: {
                        SectionHeader(section: section)
                    }
                }
                PlaceholderRows(count: summary.placeholderRowCount)
                if let notice = summary.cappedNotice {
                    CappedNoticeRow(notice: notice, perform: model.perform)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .contextMenu(forSelectionType: RowID.self) { ids in
                RowContextMenu(model: model, ids: ids)
            } primaryAction: { ids in
                if let id = ids.first { model.open(id) }
            }
            .accessibilityRotor(PopoverCopy.needsYou) {
                ForEach(summary.sections.filter(\.isNeedsYou).flatMap(\.rows)) { row in
                    AccessibilityRotorEntry(Text(row.title), id: row.id, in: rotorNamespace)
                }
            }
            .onChange(of: model.selection) { _, selection in
                if let selection { proxy.scrollTo(selection) }
            }
            .safeAreaBar(edge: .bottom) {
                CommandRail(model: model)
            }
        }
    }
}

/// Stage symbol (none for "Needs you"), title and count; a heading for VoiceOver.
private struct SectionHeader: View {
    let section: ListSection

    var body: some View {
        if let header = section.headerText {
            HStack(spacing: DesignTokens.Space.xs) {
                if let stage = section.stage {
                    Image(systemName: PopoverSymbols.stage(stage))
                        .accessibilityHidden(true)
                }
                Text(header)
                    .monospacedDigit()
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .font(DesignTokens.TypeRole.sectionHeader)
            .foregroundStyle(.secondary)
            .accessibilityAddTraits(.isHeader)
            .accessibilityHeading(.h2)
        }
    }
}

/// E9: the last row when the set is capped, with "Open search results".
private struct CappedNoticeRow: View {
    let notice: CappedNotice
    let perform: (PopoverCommand) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Space.xs) {
            Text(notice.text)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button(notice.linkTitle, action: openSearchResults)
                .buttonStyle(.link)
        }
        .font(.footnote)
        .selectionDisabled()
        .listRowInsets(EdgeInsets(top: DesignTokens.Space.s, leading: DesignTokens.Space.m, bottom: DesignTokens.Space.s, trailing: DesignTokens.Space.m))
    }

    private func openSearchResults() {
        perform(.route(notice.route))
    }
}

/// Control-click or right-click a row: Open in Jira · Move to ▸ (Jira's transitions).
private struct RowContextMenu<Model: PopoverModel>: View {
    let model: Model
    let ids: Set<RowID>

    private var row: ListRow? {
        guard ids.count == 1, let id = ids.first else { return nil }
        return model.summary.sections.lazy.flatMap(\.rows).first { $0.id == id }
    }

    var body: some View {
        if let row {
            Button(PopoverCopy.openInJira) { model.open(row.id) }
            if !row.transitions.isEmpty, !row.isMovePending {
                Menu(PopoverCopy.moveSubmenu) {
                    ForEach(row.transitions) { transition in
                        Button(transition.name) { model.chooseTransition(transition, forIssue: row.key) }
                    }
                }
            }
        }
    }
}
