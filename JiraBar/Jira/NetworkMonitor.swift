import Foundation
import Network
import Observation

/// Whether the Mac has a network path (settings DESIGN §3.1 Offline, §3.4). A failed request while the
/// path is unsatisfied is offline; Settings reloads its lists and runs a waiting save check when the
/// path returns.
@MainActor
@Observable
final class NetworkMonitor {
    static let shared = NetworkMonitor()

    private(set) var isSatisfied = true

    @ObservationIgnored private let monitor = NWPathMonitor()
    @ObservationIgnored private var handlers: [@MainActor (Bool) -> Void] = []

    private init() {
        monitor.pathUpdateHandler = { path in
            let satisfied = path.status == .satisfied
            Task { @MainActor in
                NetworkMonitor.shared.update(satisfied)
            }
        }
        monitor.start(queue: DispatchQueue(label: "JiraBar.NetworkMonitor", qos: .utility))
    }

    /// Calls `handler` on every change of the path's satisfied state (the issue window's recovery, §2.7.3).
    func observe(_ handler: @escaping @MainActor (Bool) -> Void) {
        handlers.append(handler)
    }

    private func update(_ satisfied: Bool) {
        guard isSatisfied != satisfied else { return }
        isSatisfied = satisfied
        for handler in handlers { handler(satisfied) }
    }
}
