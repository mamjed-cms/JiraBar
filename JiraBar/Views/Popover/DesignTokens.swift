import SwiftUI

/// §2.3 tokens. Spacing uses only the four values; type roles are four sizes and two weights.
enum DesignTokens {
    enum Space {
        static let xs = 4.0
        static let s = 8.0
        static let m = 12.0
        static let l = 16.0
    }

    enum Layout {
        static let width = 380.0
        static let maxHeight = 620.0
        /// Kept clear of the visible screen height (A7).
        static let screenMargin = 80.0
        static let rowMin = 24.0
        /// The leading marker gutter on every row.
        static let gutter = 12.0
        static let markerDot = 6.0
        static let stageSymbol = 14.0
        static let expandedSummaryLines = 2
        static let expansionLines = 4
        static let rowSummaryMin = 160.0
        static let rowDueMax = 64.0
        /// The Q13 badge form needs room for its symbol beside the label (§8 Q13).
        static let rowDueBadgeMax = 80.0
        static let rowKeyMax = 104.0
        static let statusNameMax = 140.0
        /// The expanded lines start at the summary's leading edge: gutter, stage symbol and its gap.
        static let expansionIndent = gutter + stageSymbol + Space.s
        static let iconHitArea = 24.0
        /// The owner-restored `hash` and `project` icons keep their menu size.
        static let metadataIcon = 12.0
        static let panelInset = 8.0
    }

    enum TypeRole {
        static let anchor = Font.title2.weight(.semibold)
        static let sectionTitle = Font.body.weight(.semibold)
        static let sectionCount = Font.body
        static let rowSummary = Font.body
        static let expandedSummary = Font.body.weight(.semibold)
        static let callout = Font.callout
        static let key = Font.callout.monospaced()
        static let statusLine = Font.footnote
        static let notice = Font.footnote
    }

    enum Motion {
        /// The anchor and find field swap (§2.3); Reduce Motion makes it immediate.
        static let findSwap = Animation.easeInOut(duration: 0.15)
    }
}
