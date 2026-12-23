import Foundation
import Observation

/// The save check (settings DESIGN §2.6, A36): one second after the last write, one search with the
/// saved query and `maxResults=1`, only while the configuration is trusted. A newer write cancels a
/// pending check; a 429 waits until its `Retry-After` time (A41); offline waits for the network.
@MainActor
@Observable
final class QueryCheck {
    private(set) var state: SaveCheckState = .none

    @ObservationIgnored private let client: JiraClient
    @ObservationIgnored private let connection: ConnectionMonitor
    @ObservationIgnored private var task: Task<Void, Never>?
    /// The query of the latest write; an answer for an older query is dropped.
    @ObservationIgnored private var query: String?
    @ObservationIgnored private var retryAt: Date?
    /// The check waits for the network or for a trusted configuration, and runs when it comes.
    @ObservationIgnored private var isWaiting = false

    static let delay: Duration = .seconds(1)

    init(client: JiraClient, connection: ConnectionMonitor) {
        self.client = client
        self.connection = connection
    }

    /// A write happened: say what will happen now, and check one second after the last write.
    func queryWritten(_ effectiveQuery: String, saved: SavedSettings, isOnline: Bool) {
        query = effectiveQuery
        task?.cancel()
        if let reason = blocker(saved: saved, isOnline: isOnline) {
            state = .notChecked(reason)
            isWaiting = true
            if case .rateLimited(let until) = reason { schedule(at: until, saved: saved) }
            return
        }
        state = .checking
        isWaiting = false
        task = Task { [weak self] in
            try? await Task.sleep(for: Self.delay)
            guard !Task.isCancelled else { return }
            self?.run(saved: saved, isOnline: true)
        }
    }

    /// The network returned or the configuration became trusted: run a check that was waiting.
    func resumeIfWaiting(saved: SavedSettings, isOnline: Bool) {
        guard isWaiting, query != nil else { return }
        if let reason = blocker(saved: saved, isOnline: isOnline) {
            state = .notChecked(reason)
            return
        }
        isWaiting = false
        state = .checking
        run(saved: saved, isOnline: isOnline)
    }

    func cancel() {
        task?.cancel()
        task = nil
    }

    private func blocker(saved: SavedSettings, isOnline: Bool) -> NotCheckedReason? {
        guard case .ready = saved.configuration, saved.siteIsValid else { return .notConnected }
        guard SettingsRequestPolicy.automaticTarget(saved: saved, gate: connection.gate) != nil else {
            return .connectionNotChecked
        }
        if let retryAt, retryAt > Date() { return .rateLimited(retryAt: retryAt) }
        if !isOnline { return .offline }
        return nil
    }

    private func schedule(at date: Date, saved: SavedSettings) {
        task?.cancel()
        task = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(0, date.timeIntervalSinceNow)))
            guard !Task.isCancelled, let self else { return }
            self.retryAt = nil
            self.resumeIfWaiting(saved: SavedSettings.load(), isOnline: NetworkMonitor.shared.isSatisfied)
        }
    }

    private func run(saved: SavedSettings, isOnline: Bool) {
        if let reason = blocker(saved: saved, isOnline: isOnline) {
            state = .notChecked(reason)
            isWaiting = true
            return
        }
        guard let checked = query else { return }
        let key = saved.key
        client.checkQuery(jql: checked) { [weak self] result in
            guard let self, self.query == checked else { return }
            let failure: CheckFailure?
            switch result {
            case .success:
                failure = nil
                self.state = .accepted
            case .failure(.queryRejected(let messages)):
                failure = .queryRejected(messages)
                self.state = .rejected(messages)
            case .failure(.rateLimited(let until)):
                failure = .rateLimited(retryAt: until)
                self.retryAt = until
                self.isWaiting = true
                self.state = .notChecked(.rateLimited(retryAt: until))
                self.schedule(at: until, saved: saved)
            case .failure(let other):
                failure = other
                self.isWaiting = other == .offline
                self.state = .notChecked(NotCheckedReason(other) ?? .unreadable)
            }
            self.connection.queryCheckFinished(QueryCheckResult(key: key, query: checked, at: Date(), failure: failure))
        }
    }
}
