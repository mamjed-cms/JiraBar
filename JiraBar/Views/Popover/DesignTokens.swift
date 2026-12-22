import SwiftUI

/// §2.3 tokens. Spacing uses only the four values; type roles are five sizes and two weights.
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
        static let summaryLines = 3
        static let rowSummaryMin = 128.0
        static let rowReasonMax = 76.0
        static let rowKeyMax = 104.0
        static let railHeight = 28.0
        static let commandRailHeight = 32.0
        static let iconHitArea = 24.0
        static let stageSymbol = 14.0
        static let markerSlot = 14.0
        static let markerChangedGlyph = 8.0
        /// The owner-restored `hash` and `project` icons keep their menu size.
        static let metadataIcon = 12.0
        static let panelInset = 8.0
    }

    enum TypeRole {
        static let detailSummary = Font.title3.weight(.semibold)
        static let rowSummary = Font.body
        static let callout = Font.callout
        static let key = Font.callout.monospaced()
        static let reasonLine = Font.subheadline.weight(.semibold)
        static let sectionHeader = Font.subheadline.weight(.semibold)
        static let rail = Font.footnote
    }

    enum Motion {
        /// Detail cross-fade on selection change; Reduce Motion makes it immediate.
        static let detailFade = Animation.easeInOut(duration: 0.15)
    }
}
