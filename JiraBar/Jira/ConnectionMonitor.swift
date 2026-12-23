import Foundation
import Observation

/// What the app knows about its connection, in memory (settings DESIGN §2.6, §6): the gate, the
/// latest refreshes and checks. `AppDelegate` owns one; the refresh writes it and Settings reads it.
/// Nothing here is stored (OD-S1).
@MainActor
@Observable
final class ConnectionMonitor {
    private(set) var gate: ConnectionGate
    private(set) var sync = SyncRecord()
    private(set) var lastCheck: CheckResult?
    private(set) var lastQueryCheck: QueryCheckResult?
    /// While Settings is open, the timer refresh skips an untrusted configuration (§2.6).
    var isSettingsOpen = false

    /// Settings unchanged since an earlier run are trusted at launch (OD-Q14).
    init(launchKey: ConfigurationKey) {
        gate = ConnectionGate(launchKey: launchKey)
    }

    /// A saved change to the configuration; a changed key makes it untrusted until a check or
    /// refresh succeeds with it.
    func configurationSaved(_ key: ConfigurationKey) {
        gate.configurationChanged(to: key)
    }

    // MARK: - Refresh

    func refreshStarted() {
        sync.recordStart()
    }

    func refreshSucceeded(key: ConfigurationKey, query: String, count: Int, isCapped: Bool, limit: Int?) {
        sync.recordSuccess(key: key, query: query, at: Date(), count: count, isCapped: isCapped, limit: limit)
        gate.recordSuccess(with: key)
    }

    func refreshFailed(_ failure: CheckFailure, key: ConfigurationKey, query: String) {
        sync.recordFailure(failure, key: key, query: query, at: Date())
        gate.recordAttempt(with: key)
    }

    // MARK: - Checks

    func checkFinished(_ result: CheckResult) {
        lastCheck = result
        if result.failure == nil {
            gate.recordSuccess(with: result.key)
        } else {
            gate.recordAttempt(with: result.key)
        }
    }

    func queryCheckFinished(_ result: QueryCheckResult) {
        lastQueryCheck = result
    }

    /// The timer refresh may run (§2.6): always while Settings is closed; while it is open, only for a
    /// trusted configuration.
    var allowsTimerRefresh: Bool {
        SettingsRequestPolicy.allowsTimerRefresh(settingsOpen: isSettingsOpen, gate: gate)
    }
}
