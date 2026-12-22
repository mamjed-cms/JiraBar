import Foundation

/// Which row is selected when the list changes (§2.7.2, A11, F7). Rows are issue keys in list order.
enum SelectionPolicy {
    /// On open and after find is cleared: the first "Needs you" issue, else nothing (the all-clear).
    static func defaultSelection(needsYou: [String]) -> String? {
        needsYou.first
    }

    /// After a refresh.
    ///
    /// - The selected key stays selected while it is still listed.
    /// - If it left, the row that now sits in its place in list order: the next surviving row after it
    ///   (across section boundaries), else the previous surviving row, else the row at its old position.
    /// - It falls to none only when no rows remain; then the default applies.
    /// - With nothing selected (the all-clear default), the default applies, so a new "Needs you" issue
    ///   replaces an all-clear that would otherwise be untrue.
    static func afterRefresh(
        previous: String?,
        oldRows: [String],
        newRows: [String],
        defaultSelection: String?
    ) -> String? {
        guard let previous else { return defaultSelection }
        if newRows.contains(previous) { return previous }
        guard !newRows.isEmpty else { return defaultSelection }

        let surviving = Set(newRows)
        if let index = oldRows.firstIndex(of: previous) {
            if let next = oldRows[oldRows.index(after: index)...].first(where: surviving.contains) {
                return next
            }
            if let earlier = oldRows[..<index].last(where: surviving.contains) {
                return earlier
            }
            return newRows[min(index, newRows.count - 1)]
        }
        return defaultSelection ?? newRows.first
    }

    /// After one row leaves (a move that took the issue out of the list, or an issue gone between refreshes).
    static func afterRemoval(of removed: String, rows: [String]) -> String? {
        afterRefresh(previous: removed, oldRows: rows, newRows: rows.filter { $0 != removed }, defaultSelection: nil)
    }
}
