import SwiftUI

/// One line of the list that can be selected: an issue row's line, the "Open {KEY} in Jira" row or a
/// done-stage section title. It holds the content at the shared inset and the one row height, and draws
/// the soft, Things-like highlight behind it: the accent at the quaternary level when selected, a faint
/// fill under the pointer, inset from the window edges with rounded corners. The text keeps its own
/// colours on both, so nothing is inverted and the overdue form keeps its red symbol.
struct HighlightedLine<Content: View>: View {
    let isSelected: Bool
    /// Only lines that respond to a click show the hover fill.
    var showsHover = true
    var height = DesignTokens.Layout.rowHeight
    @ViewBuilder let content: Content

    @State private var isHovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        content
            .frame(maxWidth: .infinity, minHeight: height, alignment: .leading)
            .padding(.horizontal, DesignTokens.Layout.contentInset - DesignTokens.Layout.highlightInset)
            .background {
                RoundedRectangle(cornerRadius: DesignTokens.Layout.highlightRadius)
                    .fill(isSelected ? DesignTokens.Highlight.selection : DesignTokens.Highlight.hover)
                    .opacity(isSelected || (showsHover && isHovered) ? 1 : 0)
                    .animation(MotionTokens.fade(MotionTokens.press, reduceMotion: reduceMotion), value: isSelected)
                    .animation(MotionTokens.fade(MotionTokens.press, reduceMotion: reduceMotion), value: isHovered)
            }
            .padding(.horizontal, DesignTokens.Layout.highlightInset)
            .contentShape(.rect)
            .onHover(perform: hover)
    }

    private func hover(_ hovering: Bool) {
        isHovered = hovering
    }
}
