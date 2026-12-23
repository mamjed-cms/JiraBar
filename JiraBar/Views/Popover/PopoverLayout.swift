import Foundation

/// The window height (§2.1 Size, A7): the header, the list with every row collapsed and done-stage
/// sections collapsed, plus one expansion's height reserved whenever any issue row is listed, plus the
/// footnote and update rows, up to `min(620 pt, visible screen height − 80 pt)`. Computed when the
/// window opens and held while it is open. Heights are estimates from the type roles (§14).
enum PopoverLayout {
    private typealias Space = DesignTokens.Space
    private typealias Layout = DesignTokens.Layout
    /// Top padding, the status line's row (the gear's hit area), the gap, the anchor's line, the bottom.
    private static let headerBase = Space.s + Layout.iconHitArea + Space.xs + Layout.anchorLine + Space.m
    private static let statusLineExtraLine = 16.0
    private static let rowHeight = Layout.rowHeight
    private static let titleHeight = Space.m + Layout.titleHeight
    private static let firstTitleHeight = Layout.titleHeight
    /// The expanded lines (4 pt above; the controls' line, three text lines with 4 pt between them;
    /// 12 pt below) and the summary's second line.
    private static let expansionReserve = Space.xs + 22 + 3 * (Space.xs + 15) + Space.m + 12
    private static let statementLine = 18.0
    private static let statementButtons = 32.0
    private static let cappedNotice = Space.l + 16 + Space.s
    private static let listBottom = Space.s
    private static let footnoteRow = 24.0
    private static let updateRow = 28.0

    static func height(for summary: PopoverSummary, visibleScreenHeight: Double) -> Double {
        let cap = min(DesignTokens.Layout.maxHeight, visibleScreenHeight - DesignTokens.Layout.screenMargin)
        var height = headerBase
        if let line = summary.statusLine, line.emphasis == .attention {
            height += statusLineExtraLine * Double(estimatedLines(line.text, perLine: 52) - 1)
            if line.detailText != nil { height += statusLineExtraLine }
        }
        if summary.anchor.text.count > 30 { height += 28 }
        if let statement = summary.statement {
            let lines = statement.lines.reduce(0) { $0 + estimatedLines($1, perLine: 56) }
            height += Double(lines) * statementLine + 8
            if !statement.buttons.isEmpty { height += statementButtons }
        }
        var listsIssue = false
        for (index, section) in summary.sections.enumerated() {
            if section.title != nil { height += index == 0 ? firstTitleHeight : titleHeight }
            height += Double(section.rows.count) * rowHeight
            listsIssue = listsIssue || !section.rows.isEmpty || section.isDoneStage
        }
        if listsIssue { height += expansionReserve }
        height += Double(summary.placeholderRowCount) * rowHeight
        if summary.cappedNotice != nil { height += cappedNotice }
        height += listBottom
        if summary.fixtureLabel != nil { height += footnoteRow }
        if summary.hasUpdate { height += updateRow }
        return max(0, min(cap, height))
    }

    private static func estimatedLines(_ text: String, perLine: Int) -> Int {
        max(1, Int((Double(text.count) / Double(perLine)).rounded(.up)))
    }
}
