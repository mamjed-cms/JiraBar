import Testing

@Suite struct CachedSecretTests {
    private struct Boom: Error {}

    @Test func readFailureReturnsEmptyAndIsNotCached() {
        var attempts = 0
        var failing = true
        let secret = CachedSecret(
            read: { attempts += 1; if failing { throw Boom() }; return "tok" },
            write: { _ in }
        )
        var reported = 0
        #expect(secret.value { _ in reported += 1 } == "")
        #expect(reported == 1)
        failing = false
        #expect(secret.value() == "tok")
        #expect(secret.value() == "tok")
        #expect(attempts == 2) // retried after the failure, then cached
    }

    @Test func missingItemReadsAsEmpty() {
        let secret = CachedSecret(read: { nil }, write: { _ in })
        #expect(secret.value() == "")
    }

    @Test func writeFailureKeepsPreviousValue() {
        var failing = false
        let secret = CachedSecret(read: { "old" }, write: { _ in if failing { throw Boom() } })
        #expect(secret.value() == "old")
        failing = true
        var reported = 0
        #expect(secret.set("new") { _ in reported += 1 } == false)
        #expect(reported == 1)
        #expect(secret.value() == "old")
    }

    @Test func writeSuccessUpdatesCache() {
        var stored: [String] = []
        let secret = CachedSecret(read: { "old" }, write: { stored.append($0) })
        #expect(secret.set("new"))
        #expect(secret.value() == "new")
        #expect(stored == ["new"])
    }
}
