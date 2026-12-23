import AppKit
import SwiftUI

/// One block of the list: the statement block, a section title, an issue row with its expanded lines
/// when it is the selection, or the capped notice. The selected row and its expansion are one block,
/// so they move, measure and scroll together.
private enum ListItem: Identifiable {
    case statement(StatementContent)
    case title(ListSection, isFirst: Bool)
    case row(ListRow, expansion: Expansion?)
    case capped(CappedNotice)

    var id: String {
        switch self {
        case .statement: "statement"
        case .title(let section, _): "title:\(section.id)"
        case .row(let row, _): Self.rowID(row.id)
        case .capped: "capped"
        }
    }

    /// The block id of a selectable stop.
    static func rowID(_ id: RowID) -> String {
        switch id {
        case .issue(let key): "row:issue:\(key)"
        case .openKey(let key): "row:key:\(key)"
        case .section(let section): "title:\(section)"
        }
    }

    static func items(for summary: PopoverSummary) -> [ListItem] {
        var items: [ListItem] = []
        if let statement = summary.statement { items.append(.statement(statement)) }
        for (index, section) in summary.sections.enumerated() {
            if section.title != nil { items.append(.title(section, isFirst: index == 0 && summary.statement == nil)) }
            for row in section.rows {
                let expansion = row.id == summary.selection ? summary.expansion : nil
                items.append(.row(row, expansion: expansion))
            }
        }
        if let notice = summary.cappedNotice { items.append(.capped(notice)) }
        return items
    }
}

/// E4, E1 and E9: the statement block, "Needs you" first, then one section per Jira status by stage
/// (done-stage sections collapsed), with the selected row expanded in place and the capped notice
/// last. A single click selects and expands (OD3, OD-V1); double-click, Return or "Open in Jira" opens.
/// Rows are a lazy stack in a scroll view, so their rhythm, the soft highlight, hover and the expand
/// and collapse motion follow the design tokens exactly; the window's key monitor routes every key
/// (§2.6). The header sits in a top safe-area bar so the system scroll edge effect applies.
struct IssueListView<Model: PopoverModel>: View {
    @Bindable var model: Model
    @Namespace private var rotorNamespace
    @AccessibilityFocusState private var accessibilityFocus: RowID?

    private var summary: PopoverSummary { model.summary }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(ListItem.items(for: summary)) { item in
                        ListItemView(model: model, item: item, selection: summary.selection, accessibilityFocus: $accessibilityFocus)
                            .accessibilityRotorEntry(id: item.id, in: rotorNamespace)
                            .id(item.id)
                    }
                    PlaceholderRows(count: summary.placeholderRowCount)
                }
                .padding(.bottom, DesignTokens.Space.s)
            }
            .scrollIndicators(.automatic)
            .accessibilityRotor(PopoverCopy.needsYou) {
                ForEach(summary.sections.filter(\.isNeedsYou).flatMap(\.rows)) { row in
                    AccessibilityRotorEntry(Text(row.title), id: ListItem.rowID(row.id), in: rotorNamespace)
                }
            }
            .onChange(of: summary.selection) { _, selection in
                // Scroll only as far as needed to show the whole block (§2.7.9).
                guard let selection else { return }
                proxy.scrollTo(ListItem.rowID(selection))
            }
            .onAppear(perform: focusSelectionForVoiceOver)
            .safeAreaBar(edge: .top, spacing: 0) {
                PopoverHeader(model: model)
            }
        }
    }

    /// VoiceOver starts on the pre-expanded row, as focus did when the list was a table (§2.6).
    private func focusSelectionForVoiceOver() {
        accessibilityFocus = summary.selection
    }
}

/// One block, by kind. A single view type per element keeps the lazy stack's identity cheap.
private struct ListItemView<Model: PopoverModel>: View {
    let model: Model
    let item: ListItem
    let selection: RowID?
    var accessibilityFocus: AccessibilityFocusState<RowID?>.Binding

    var body: some View {
        switch item {
        case .statement(let statement):
            StatementBlock(statement: statement, perform: model.perform)
                .padding(.leading, DesignTokens.Layout.textLeading)
                .padding(.trailing, DesignTokens.Layout.contentInset)
                .padding(.vertical, DesignTokens.Space.xs)
        case .title(let section, let isFirst):
            SectionTitle(section: section, isFirst: isFirst, isSelected: selection == .section(section.id), click: clickTitle(section.id))
                .accessibilityFocused(accessibilityFocus, equals: .section(section.id))
        case .row(let row, let expansion):
            IssueBlock(model: model, row: row, expansion: expansion, isSelected: row.id == selection)
                .accessibilityFocused(accessibilityFocus, equals: row.id)
        case .capped(let notice):
            CappedNoticeRow(notice: notice, perform: model.perform)
                .padding(.leading, DesignTokens.Layout.textLeading)
                .padding(.trailing, DesignTokens.Layout.contentInset)
        }
    }

    private func clickTitle(_ id: String) -> () -> Void {
        { [model] in model.click(.section(id), count: NSApp.currentEvent?.clickCount ?? 1) }
    }
}

/// An issue row (or the "Open {KEY} in Jira" row) with its expanded lines when selected. The line takes
/// the highlight, hover, clicks and the context menu; the expansion fades in a beat after the space
/// opens and leaves faster than it came (`MotionTokens.expandingContent`).
private struct IssueBlock<Model: PopoverModel>: View {
    let model: Model
    let row: ListRow
    let expansion: Expansion?
    let isSelected: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HighlightedLine(isSelected: isSelected) {
                IssueRow(row: row, isSelected: isSelected)
            }
            .onTapGesture(perform: click)
            .contextMenu {
                RowContextMenu(model: model, row: row)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(row.accessibilityLabel)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityAction(.default, select)
            .accessibilityAction(named: PopoverCopy.openInJira, open)
            .accessibilityActions {
                if !row.isMovePending, let key = row.issueKey {
                    ForEach(row.transitions) { transition in
                        Button(PopoverCopy.moveTo(transition)) { model.chooseTransition(transition, forIssue: key) }
                    }
                }
            }
            if let expansion {
                ExpandedIssueLines(model: model, expansion: expansion)
                    .transition(MotionTokens.expandingContent(reduceMotion: reduceMotion))
            }
        }
    }

    /// A second click of a double-click opens the row the first click selected, even if the expansion
    /// above it has since moved another row under the pointer.
    private func click() {
        model.click(row.id, count: NSApp.currentEvent?.clickCount ?? 1)
    }

    private func select() {
        model.click(row.id, count: 1)
    }

    private func open() {
        model.open(row.id)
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
        .padding(.top, DesignTokens.Space.l)
        .padding(.bottom, DesignTokens.Space.s)
    }

    private func openSearchResults() {
        perform(.route(notice.route))
    }
}

/// Control-click or right-click a row: Open in Jira · Move to ▸ (Jira's transitions).
private struct RowContextMenu<Model: PopoverModel>: View {
    let model: Model
    let row: ListRow

    var body: some View {
        if let key = row.issueKey {
            Button(PopoverCopy.openInJira, action: open)
            if !row.transitions.isEmpty, !row.isMovePending, case .issue = row.id {
                Menu(PopoverCopy.moveSubmenu) {
                    ForEach(row.transitions) { transition in
                        Button(transition.name) { model.chooseTransition(transition, forIssue: key) }
                    }
                }
            }
        }
    }

    private func open() {
        model.open(row.id)
    }
}
