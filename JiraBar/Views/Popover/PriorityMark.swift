import SwiftUI

/// E6: `chevron.up.2` in `.secondary`, at the row text's scale, for a not-done issue at a top priority
/// (§2.5). Never coloured; the words are in the row's accessibility label and E1 line 2.
struct PriorityMark: View {
    var body: some View {
        Image(systemName: PopoverSymbols.priorityMark)
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
    }
}
