import Foundation

/// Why the account could not be confirmed (§2.5, state 3).
enum NotConfirmedReason: Hashable, Sendable {
    /// Three consecutive counted probe failures.
    case probeFailures
    /// A Server answered `GET /rest/api/2/myself` with 401 while its search succeeded.
    case serverDoesNotReport
}

/// The three identity states of §2.5 (OD7).
enum IdentityState: Hashable, Sendable {
    /// Normal ranking. Holds only the digest (A9).
    case known(digest: String)
    /// No source has answered; fewer than `IdentityPolicy.maxProbeFailures` counted failures.
    case checking(failures: Int)
    case notConfirmed(NotConfirmedReason)

    var digest: String? {
        if case .known(let digest) = self { digest } else { nil }
    }

    var isKnown: Bool { digest != nil }
}

/// The outcome of this refresh's identity source (§2.5 source table).
enum IdentityProbeResult: Hashable, Sendable {
    /// Cloud `/myself`, the Server `X-AUSERNAME` header, or Server `/myself` named the user.
    case answered(SignedInIdentity)
    /// Server search carried no `X-AUSERNAME` and no `/myself` probe has run.
    case headerAbsent
    /// The probe request failed or answered without a usable identity.
    case failed
    /// Server `GET /rest/api/2/myself` answered 401.
    case unauthorized
    /// No probe was needed this refresh (the identity is already known).
    case notRun
}

/// The identity source order and retry rule of §2.5 (OD7). Pure.
enum IdentityPolicy {
    static let maxProbeFailures = 3

    /// At launch: a cached digest for the same account signature makes the identity known at once,
    /// so "Needs you" never flashes off while the network comes up.
    static func atLaunch(cachedDigest: String?) -> IdentityState {
        if let cachedDigest { .known(digest: cachedDigest) } else { .checking(failures: 0) }
    }

    /// A site or credential change resets the count and discards the cached digest.
    static func afterConfigurationChange() -> IdentityState { .checking(failures: 0) }

    /// Whether a probe runs before this refresh. Cloud probes `/myself` while the identity is not known;
    /// after a Server 401 the probe re-runs only on Try again (or a configuration change).
    static func shouldProbe(_ state: IdentityState, isTryAgain: Bool) -> Bool {
        switch state {
        case .known: false
        case .checking, .notConfirmed(.probeFailures): true
        case .notConfirmed(.serverDoesNotReport): isTryAgain
        }
    }

    /// The state after one refresh.
    ///
    /// - A probe failure counts only when the search in the same refresh succeeded; otherwise the
    ///   sync state governs and the count stays where it was.
    /// - Any success resets the count; a failed probe never forgets a known identity.
    /// - On Server, an absent header falls back to the configured username (A23).
    static func next(
        state: IdentityState,
        probe: IdentityProbeResult,
        searchSucceeded: Bool,
        configuredUsername: String?,
        instance: JiraInstanceType
    ) -> IdentityState {
        switch probe {
        case .answered(let identity):
            return .known(digest: identity.digest)

        case .notRun:
            return state

        case .headerAbsent:
            if instance == .server,
               let username = configuredUsername?.trimmingCharacters(in: .whitespacesAndNewlines),
               !username.isEmpty {
                return .known(digest: SignedInIdentity.digest(serverUsername: username))
            }
            return counted(failureOn: state, searchSucceeded: searchSucceeded)

        case .unauthorized:
            if instance == .server, searchSucceeded {
                return .notConfirmed(.serverDoesNotReport)
            }
            return counted(failureOn: state, searchSucceeded: searchSucceeded)

        case .failed:
            return counted(failureOn: state, searchSucceeded: searchSucceeded)
        }
    }

    /// True when a source answered with a different identity than the cached one, which clears the cache (§6.4).
    static func identityChanged(from old: IdentityState, to new: IdentityState) -> Bool {
        guard let oldDigest = old.digest, let newDigest = new.digest else { return false }
        return oldDigest != newDigest
    }

    private static func counted(failureOn state: IdentityState, searchSucceeded: Bool) -> IdentityState {
        guard searchSucceeded else { return state }
        switch state {
        case .known, .notConfirmed:
            return state
        case .checking(let failures):
            let total = failures + 1
            return total >= maxProbeFailures ? .notConfirmed(.probeFailures) : .checking(failures: total)
        }
    }
}
