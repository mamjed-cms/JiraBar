import Foundation

/// Wake and network-return recovery (§2.7.3, OD8, A22), on top of `NetworkMonitor`'s `NWPathMonitor`.
/// A wake waits for a satisfied path for at most 60 s; a change to a satisfied path calls `onReturn`
/// 2 s later, repeats inside 2 s coalescing. The timings are starting values (fix during build 5).
@MainActor
final class ConnectivityMonitor {
    static let wakeWait: Duration = .seconds(60)
    static let returnDelay: Duration = .seconds(2)

    /// Runs 2 s after the path becomes satisfied, once per change.
    var onReturn: (() -> Void)?

    private var returnTask: Task<Void, Never>?
    private var waiters: [UUID: (Bool) -> Void] = [:]

    var isSatisfied: Bool { NetworkMonitor.shared.isSatisfied }

    init() {
        NetworkMonitor.shared.observe { [weak self] satisfied in
            self?.pathChanged(satisfied)
        }
    }

    /// Calls `done(true)` as soon as the path is satisfied, or `done(false)` after `wakeWait`.
    func waitForSatisfiedPath(_ done: @escaping (Bool) -> Void) {
        if isSatisfied {
            done(true)
            return
        }
        let id = UUID()
        waiters[id] = done
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: Self.wakeWait)
            guard let self, let waiter = self.waiters.removeValue(forKey: id) else { return }
            waiter(self.isSatisfied)
        }
    }

    private func pathChanged(_ satisfied: Bool) {
        guard satisfied else { return }
        let ready = waiters
        waiters = [:]
        for waiter in ready.values { waiter(true) }
        returnTask?.cancel()
        returnTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: Self.returnDelay)
            guard !Task.isCancelled else { return }
            self?.onReturn?()
        }
    }
}
