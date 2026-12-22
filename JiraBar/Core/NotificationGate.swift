import Foundation

/// Throttles error notifications raised by background refreshes.
///
/// - At most one notification per refresh generation.
/// - An identical message is not re-sent until a successful refresh resets the gate
///   or a different message arrives.
///
/// User-initiated actions and the launch update check bypass this type.
struct NotificationGate {
    private var lastMessage: String?
    private var lastGeneration: Int?

    /// Returns `true` when `message` for refresh `generation` should be shown, and records it.
    mutating func shouldNotify(message: String, generation: Int) -> Bool {
        if lastGeneration == generation { return false }
        if lastMessage == message { return false }
        lastGeneration = generation
        lastMessage = message
        return true
    }

    /// Call after a successful refresh so the next failure is reported again.
    mutating func recordSuccess() {
        lastMessage = nil
    }
}
