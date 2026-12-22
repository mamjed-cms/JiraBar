import Testing

@Suite struct NotificationGateTests {
    @Test func firstErrorNotifies() {
        var gate = NotificationGate()
        let r1 = gate.shouldNotify(message: "boom", generation: 1)
        #expect(r1)
    }

    @Test func secondErrorSameGenerationSuppressed() {
        var gate = NotificationGate()
        let r2 = gate.shouldNotify(message: "a", generation: 1)
        #expect(r2)
        let r3 = gate.shouldNotify(message: "b", generation: 1)
        #expect(!r3)
    }

    @Test func identicalMessageSuppressedAcrossGenerations() {
        var gate = NotificationGate()
        let r4 = gate.shouldNotify(message: "a", generation: 1)
        #expect(r4)
        let r5 = gate.shouldNotify(message: "a", generation: 2)
        #expect(!r5)
        let r6 = gate.shouldNotify(message: "a", generation: 3)
        #expect(!r6)
    }

    @Test func differentMessageNextGenerationNotifies() {
        var gate = NotificationGate()
        let r7 = gate.shouldNotify(message: "a", generation: 1)
        #expect(r7)
        let r8 = gate.shouldNotify(message: "b", generation: 2)
        #expect(r8)
    }

    @Test func successResetsGate() {
        var gate = NotificationGate()
        let r9 = gate.shouldNotify(message: "a", generation: 1)
        #expect(r9)
        gate.recordSuccess()
        let r10 = gate.shouldNotify(message: "a", generation: 2)
        #expect(r10)
    }
}
