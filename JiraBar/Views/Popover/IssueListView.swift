import SwiftUI

/// List row insets: every row inset 12 pt, no separators (§2.2 order 3 and 5).
enum PopoverListInsets {
    static let row = EdgeInsets(top: 0, leading: DesignTokens.Space.m, bottom: 0, trailing: DesignTokens.Space.m)
}

/// One item of the flat list: SwiftUI's `List` takes a selection tag only on the rows that carry one,
/// so the statement block, plain section titles, the expansion and the notices are never selected.
private enum ListItem: Identifiable {
    case statement(StatementContent)
    case title(ListSection, isFirst: Bool)
    case row(ListRow)
    case expansion(Expansion)
    case capped(CappedNotice)

    var id: String {
        switch self {
        case .statement: "statement"
        case .title(let section, _): "title:\(section.id)"
        case .row(let row): "row:\(row.id)"
        case .expansion(let expansion): "expansion:\(expansion.key)"
        case .capped: "capped"
        }
    }

    static func items(for summary: PopoverSummary) -> [ListItem] {
        var items: [ListItem] = []
        if let statement = summary.statement { items.append(.statement(statement)) }
        for (index, section) in summary.sections.enumerated() {
            if section.title != nil { items.append(.title(section, isFirst: index == 0 && summary.statement == nil)) }
            for row in section.rows {
                items.append(.row(row))
                if row.id == summary.selection, let expansion = summary.expansion {
                    items.append(.expansion(expansion))
                }
            }
        }
        if let notice = summary.cappedNotice { items.append(.capped(notice)) }
        return items
    }
}

/// E4, E1 and E9: the statement block, "Needs you" first, then one section per Jira status by stage
/// (done-stage sections collapsed), with the selected row expanded in place and the capped notice
/// last. A single click selects and expands (OD3, OD-V1); double-click, Return or "Open in Jira" opens.
/// The header sits in a top safe-area bar so the system scroll edge effect applies.
struct IssueListView<Model: PopoverModel>: View {
    @Bindable var model: Model
    @Namespace private var rotorNamespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var summary: PopoverSummary { model.summary }

    var body: some View {
        ScrollViewReader { proxy in
            List(selection: $model.selection) {
                ForEach(ListItem.items(for: summary)) { item in
                    itemView(item)
                        .listRowSeparator(.hidden)
                        .listRowInsets(PopoverListInsets.row)
                }
                PlaceholderRows(count: summary.placeholderRowCount)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .environment(\.defaultMinListRowHeight, 0)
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
            .animation(reduceMotion ? nil : .default, value: summary.selection)
            .animation(reduceMotion ? nil : .default, value: summary.sections)
            .onChange(of: summary.selection) { _, selection in
                // Scroll only as far as needed to show the whole expansion (§2.7.9).
                guard let selection else { return }
                if let key = summary.expansion?.key, selection.issueKey == key {
                    proxy.scrollTo("expansion:\(key)")
                } else {
                    proxy.scrollTo("row:\(selection)")
                }
            }
            .safeAreaBar(edge: .top, spacing: 0) {
                PopoverHeader(model: model)
            }
        }
    }

    @ViewBuilder
    private func itemView(_ item: ListItem) -> some View {
        switch item {
        case .statement(let statement):
            StatementBlock(statement: statement, perform: model.perform)
                .padding(.vertical, DesignTokens.Space.xs)
                .selectionDisabled()
        case .title(let section, let isFirst):
            if section.isDoneStage {
                SectionTitle(section: section, isFirst: isFirst) { toggle(section.id) }
                    .tag(RowID.section(section.id))
            } else {
                SectionTitle(section: section, isFirst: isFirst) {}
                    .selectionDisabled()
            }
        case .row(let row):
            IssueRow(row: row, isSelected: row.id == summary.selection)
                .tag(row.id)
                .accessibilityRotorEntry(id: row.id, in: rotorNamespace)
                .accessibilityAction(named: PopoverCopy.openInJira) { model.open(row.id) }
                .accessibilityActions {
                    if !row.isMovePending {
                        ForEach(row.transitions) { transition in
                            Button(PopoverCopy.moveTo(transition)) {
                                if let key = row.issueKey { model.chooseTransition(transition, forIssue: key) }
                            }
                        }
                    }
                }
        case .expansion(let expansion):
            ExpandedIssueLines(model: model, expansion: expansion)
                .selectionDisabled()
        case .capped(let notice):
            CappedNoticeRow(notice: notice, perform: model.perform)
                .selectionDisabled()
        }
    }

    private func toggle(_ id: String) {
        model.selection = .section(id)
        model.perform(.toggleSection(id))
    }
}

/// E9: the last row when the set is capped, with "Open search results".
private struct CappedNoticeRow: View {
    let notice: CappedNotice
    let perform: (PopoverCommand) -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Space.s) {
            Text(notice.text)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button(notice.linkTitle, action: openSearchResults)
                .buttonStyle(.link)
        }
        .font(DesignTokens.TypeRole.notice)
        .padding(.vertical, DesignTokens.Space.s)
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
        return model.summary.row(id)
    }

    var body: some View {
        if let row, let key = row.issueKey {
            Button(PopoverCopy.openInJira) { model.open(row.id) }
            if !row.transitions.isEmpty, !row.isMovePending {
                Menu(PopoverCopy.moveSubmenu) {
                    ForEach(row.transitions) { transition in
                        Button(transition.name) { model.chooseTransition(transition, forIssue: key) }
                    }
                }
            }
        }
    }
}
