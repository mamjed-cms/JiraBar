import Testing

@Suite struct NotificationGateTests {
    @Test func firstErrorNotifies() {
        var gate = NotificationGate()
        #expect(gate.shouldNotify(message: "boom", generation: 1))
    }

    @Test func secondErrorSameGenerationSuppressed() {
        var gate = NotificationGate()
        #expect(gate.shouldNotify(message: "a", generation: 1))
        #expect(!gate.shouldNotify(message: "b", generation: 1))
    }

    @Test func identicalMessageSuppressedAcrossGenerations() {
        var gate = NotificationGate()
        #expect(gate.shouldNotify(message: "a", generation: 1))
        #expect(!gate.shouldNotify(message: "a", generation: 2))
        #expect(!gate.shouldNotify(message: "a", generation: 3))
    }

    @Test func differentMessageNextGenerationNotifies() {
        var gate = NotificationGate()
        #expect(gate.shouldNotify(message: "a", generation: 1))
        #expect(gate.shouldNotify(message: "b", generation: 2))
    }

    @Test func successResetsGate() {
        var gate = NotificationGate()
        #expect(gate.shouldNotify(message: "a", generation: 1))
        gate.recordSuccess()
        #expect(gate.shouldNotify(message: "a", generation: 2))
    }
}
