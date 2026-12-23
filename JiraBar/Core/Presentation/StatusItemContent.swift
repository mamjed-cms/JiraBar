import Foundation

/// What the status item shows (§2.5a, OD1, OD6, OD7, OD11). One version, no switch.
struct StatusItemContent: Hashable, Sendable {
    enum Variant: Hashable, Sendable {
        /// Mark + N, or "N+" when the count is a lower bound.
        case count
        /// The mark alone: verified current, identity known, nothing needs you, not capped, nothing unranked.
        case markAlone
        /// Mark + "0+".
        case noneFoundLowerBound
        /// `appearsDisabled`, with any kept count.
        case dim
        /// Mark + `exclamationmark.circle` in place of the count, not dimmed.
        case needsAction
    }

    var variant: Variant
    /// "2", "2+", "0+", or `nil`.
    var title: String?
    var showsExclamation: Bool
    var isDimmed: Bool
    var accessibilityLabel: String
    var accessibilityHelp: String = PopoverCopy.statusItemHelp

    /// Precedence when several hold: needs action > dim > count; "+" applies to whichever count shows.
    static func make(
        condition: SyncCondition,
        ranked: RankedIssues?,
        identity: IdentityState,
        authKind: JiraAuthKind,
        site: String,
        now: Date,
        locale: Locale,
        calendar: Calendar
    ) -> StatusItemContent {
        func needsAction(_ reason: String) -> StatusItemContent {
            StatusItemContent(
                variant: .needsAction, title: nil, showsExclamation: true, isDimmed: false,
                accessibilityLabel: "JiraBar, needs attention: \(reason)"
            )
        }
        func dimmedWithoutCount(_ label: String) -> StatusItemContent {
            StatusItemContent(variant: .dim, title: nil, showsExclamation: false, isDimmed: true, accessibilityLabel: label)
        }

        switch condition {
        case .signInRejected(let rejection):
            return needsAction(sentence(PopoverCopy.statusSignInRejected(rejection, kind: authKind)))
        case .queryRejected:
            return needsAction(sentence(PopoverCopy.statusQueryRejected))
        case .invalidSite:
            return needsAction(sentence(PopoverCopy.statusInvalidSite))
        case .accountNotConfirmed:
            return needsAction("couldn't confirm your Jira account")
        case .unconfigured:
            return needsAction("not set up")
        case .loading:
            return dimmedWithoutCount("JiraBar, loading issues")
        case .unavailable(let failure):
            // Never "0" on a first failure (S-4).
            return dimmedWithoutCount("JiraBar, no issues loaded, \(PopoverCopy.spokenCause(failure, site: site))")
        case .failedPastBudget, .stale, .failedWithinBudget, .fresh:
            break
        }

        guard let ranked, identity.isKnown, let fetchedAt = condition.fetchedAt else {
            return dimmedWithoutCount("JiraBar, checking your Jira account, issues not ranked yet")
        }

        let spokenAge = PopoverCopy.spokenAge(since: fetchedAt, now: now, locale: locale, calendar: calendar)
        let count = ranked.needsYou.count
        let title: String?
        let variant: Variant
        if count > 0 {
            title = ranked.isLowerBound ? "\(count)+" : "\(count)"
            variant = .count
        } else if ranked.isLowerBound {
            title = "0+"
            variant = .noneFoundLowerBound
        } else {
            title = nil
            variant = .markAlone
        }

        if condition.isPastBudget {
            var label = "JiraBar, \(PopoverCopy.neededYou(count, lowerBound: ranked.isLowerBound)) as of \(spokenAge)"
            if case .failedPastBudget(let failure, _) = condition {
                label += ", \(PopoverCopy.spokenCause(failure, site: site))"
            }
            label += ", not current"
            return StatusItemContent(variant: .dim, title: title, showsExclamation: false, isDimmed: true, accessibilityLabel: label)
        }

        var cause = ""
        if case .failedWithinBudget(let failure, _) = condition {
            cause = ", \(PopoverCopy.spokenCause(failure, site: site))"
        }
        let sentence: String
        if ranked.issueCount == 0 {
            sentence = "your query returns no issues"
        } else if count > 0 {
            sentence = PopoverCopy.needYou(count, lowerBound: ranked.isLowerBound)
        } else if ranked.isCapped {
            sentence = "none of the \(ranked.issueCount) issues shown need you, more match your query"
        } else if !ranked.unranked.isEmpty {
            sentence = "nothing found that needs you, \(PopoverCopy.unrankedSpoken(ranked.unranked))"
        } else {
            sentence = "nothing needs you"
        }
        return StatusItemContent(
            variant: variant, title: title, showsExclamation: false, isDimmed: false,
            accessibilityLabel: "JiraBar, \(sentence)\(cause), updated \(spokenAge)"
        )
    }

    /// A rail sentence inside a label: no trailing period.
    private static func sentence(_ text: String) -> String {
        text.hasSuffix(".") ? String(text.dropLast()) : text
    }
}
