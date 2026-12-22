import Foundation

/// The window height, computed when the window opens and held while it is open (§2.1, D9):
/// content height up to `min(620 pt, visible screen height − 80 pt)`. Row and chrome heights are
/// estimates from the type roles (§14); the list scrolls or shows space below its last row.
enum PopoverLayout {
    private static let detailEstimate = 236.0
    private static let findEstimate = 44.0
    private static let rowEstimate = 28.0
    private static let headerEstimate = 28.0
    private static let noticeEstimate = 40.0
    private static let updateRowEstimate = 24.0
    private static let dividers = 2.0

    static func height(for summary: PopoverSummary, visibleScreenHeight: Double) -> Double {
        let cap = min(DesignTokens.Layout.maxHeight, visibleScreenHeight - DesignTokens.Layout.screenMargin)
        var height = detailEstimate + DesignTokens.Layout.commandRailHeight + dividers
        if summary.rail != nil {
            height += DesignTokens.Layout.railHeight + (summary.rail?.detailText == nil ? 0 : 28)
        }
        if summary.hasUpdate { height += updateRowEstimate }
        if summary.showsList {
            let rows = summary.sections.reduce(0) { $0 + $1.rows.count } + summary.placeholderRowCount
            let headers = summary.sections.count(where: { $0.title != nil })
            height += findEstimate + Double(rows) * rowEstimate + Double(headers) * headerEstimate
            if summary.cappedNotice != nil { height += noticeEstimate }
            // Keep room for a few rows so find results and moves never need a resize.
            height = max(height, detailEstimate + findEstimate + 6 * rowEstimate)
        }
        return max(0, min(cap, height))
    }
}
