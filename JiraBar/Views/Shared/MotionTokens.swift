import SwiftUI

/// The shared motion scale (owner decision OD-V4, "Things-like subtle"): quick, soft springs that never
/// stand in the way, exits about 25% faster than entrances, no bounce and no stagger. Under Reduce Motion
/// movement becomes an opacity change of at most 0.15 s and symbols do not animate. The issue window and
/// the Settings window use only these values; no view writes a timing of its own.
enum MotionTokens {
    /// Press, hover and selection feedback; hover in and hover out alike.
    static let press = Animation.snappy(duration: 0.18)
    /// A row or region growing to show more.
    static let expand = Animation.spring(duration: 0.32, bounce: 0)
    /// The content that arrives with an expand fades in this much later, once the space starts opening.
    static let expandContentDelay = 0.05
    /// A row or region shrinking back: exits about 25% faster than `expand` enters.
    static let collapse = Animation.spring(duration: 0.24, bounce: 0)
    /// Two things swapping in one place (the header anchor and the find field, status-line text).
    static let crossfade = Animation.easeInOut(duration: 0.18)
    /// A disclosure chevron turning, with the rows it reveals or hides.
    static let disclosure = Animation.spring(duration: 0.28, bounce: 0)
    /// Count changes, drawn with `numericText` (`countTransition`).
    static let count = press
    /// Reduce Motion: what remains of any movement, an opacity change only.
    static let reducedFade = Animation.easeInOut(duration: 0.15)

    /// The fade of content arriving with an expand.
    static let expandContent = expand.delay(expandContentDelay)

    /// Movement (position, size, rotation): `nil` under Reduce Motion, so the layout changes at once.
    static func movement(_ animation: Animation, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : animation
    }

    /// An opacity change: the token, or the short fade under Reduce Motion.
    static func fade(_ animation: Animation, reduceMotion: Bool) -> Animation {
        reduceMotion ? reducedFade : animation
    }

    /// Content that appears with an expand and leaves with a collapse: it fades in place, its own
    /// animation carried by the transition, so it fades even when Reduce Motion removes the movement.
    static func expandingContent(reduceMotion: Bool) -> AnyTransition {
        .asymmetric(
            insertion: .opacity.animation(fade(expandContent, reduceMotion: reduceMotion)),
            removal: .opacity.animation(fade(collapse, reduceMotion: reduceMotion))
        )
    }

    /// Changing digits roll in place; under Reduce Motion they cross-fade.
    static func countTransition(reduceMotion: Bool) -> ContentTransition {
        reduceMotion ? .opacity : .numericText()
    }

    /// A symbol swapped in place; no symbol effect under Reduce Motion.
    static func symbolTransition(reduceMotion: Bool) -> ContentTransition {
        reduceMotion ? .opacity : .symbolEffect(.replace)
    }
}
