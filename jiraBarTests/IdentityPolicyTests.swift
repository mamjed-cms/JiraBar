import Foundation
import Testing

struct IdentityPolicyTests {
    private func next(
        _ state: IdentityState,
        _ probe: IdentityProbeResult,
        searchSucceeded: Bool = true,
        username: String? = nil,
        instance: JiraInstanceType = .cloud
    ) -> IdentityState {
        IdentityPolicy.next(
            state: state, probe: probe, searchSucceeded: searchSucceeded,
            configuredUsername: username, instance: instance
        )
    }

    // MARK: - SignedInIdentity

    @Test func serverNamesMatchCaseInsensitively() {
        let identity = SignedInIdentity.server(username: "AQuinn")
        let assignee = IssueAssignee(displayName: "Avery Quinn", identityDigest: SignedInIdentity.digest(serverUsername: "aquinn"))
        #expect(identity.matches(assignee: assignee))
    }

    @Test func nilAssigneeNeverMatches() {
        #expect(SignedInIdentity.cloud(accountId: "abc").matches(assignee: nil) == false)
        let noDigest = IssueAssignee(displayName: "Someone", identityDigest: nil)
        #expect(SignedInIdentity.cloud(accountId: "abc").matches(assignee: noDigest) == false)
    }

    @Test func cloudAccountIdsAreCaseSensitive() {
        #expect(SignedInIdentity.digest(cloudAccountId: "Abc") != SignedInIdentity.digest(cloudAccountId: "abc"))
    }

    @Test func digestIsSHA256Hex() {
        // SHA-256("abc")
        #expect(SignedInIdentity.sha256Hex("abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        #expect(SignedInIdentity.cloud(accountId: "abc").digest == SignedInIdentity.sha256Hex("abc"))
    }

    @Test func digestRoundTripsThroughTheCacheShape() throws {
        let state = IdentityPolicy.atLaunch(cachedDigest: SignedInIdentity.cloud(accountId: "557058:abc").digest)
        let digest = try #require(state.digest)
        let assignee = IssueAssignee(displayName: "Avery Quinn", identityDigest: SignedInIdentity.digest(cloudAccountId: "557058:abc"))
        #expect(assignee.identityDigest == digest)
        #expect(digest.contains("557058") == false)
    }

    @Test(arguments: [
        ("anonymous", ServerHeaderReading.anonymous),
        ("Anonymous", ServerHeaderReading.anonymous),
        ("", ServerHeaderReading.absent),
        ("aquinn", ServerHeaderReading.identity(.server(username: "aquinn"))),
    ])
    func serverHeaderReading(header: String, reading: ServerHeaderReading) {
        #expect(SignedInIdentity.reading(serverUsernameHeader: header) == reading)
    }

    @Test func missingHeaderIsAbsent() {
        #expect(SignedInIdentity.reading(serverUsernameHeader: nil) == .absent)
    }

    // MARK: - Launch and reset

    @Test func cachedDigestAtLaunchIsKnown() {
        #expect(IdentityPolicy.atLaunch(cachedDigest: "d") == .known(digest: "d"))
        #expect(IdentityPolicy.atLaunch(cachedDigest: nil) == .checking(failures: 0))
    }

    @Test func failedMyselfAtLaunchKeepsTheCachedIdentity() {
        let launched = IdentityPolicy.atLaunch(cachedDigest: "d")
        #expect(next(launched, .failed) == .known(digest: "d"))
        #expect(next(launched, .failed, searchSucceeded: false) == .known(digest: "d"))
    }

    @Test func configurationChangeResets() {
        #expect(IdentityPolicy.afterConfigurationChange() == .checking(failures: 0))
    }

    // MARK: - Escalation

    @Test func threeCountedFailuresEscalate() {
        var state = IdentityPolicy.atLaunch(cachedDigest: nil)
        state = next(state, .failed)
        #expect(state == .checking(failures: 1))
        state = next(state, .failed)
        #expect(state == .checking(failures: 2))
        state = next(state, .failed)
        #expect(state == .notConfirmed(.probeFailures))
    }

    @Test func failuresBesideAFailedSearchAreNotCounted() {
        var state = IdentityState.checking(failures: 2)
        state = next(state, .failed, searchSucceeded: false)
        state = next(state, .failed, searchSucceeded: false)
        #expect(state == .checking(failures: 2))
    }

    @Test func successResetsTheCount() {
        let identity = SignedInIdentity.cloud(accountId: "abc")
        #expect(next(.checking(failures: 2), .answered(identity)) == .known(digest: identity.digest))
        #expect(next(.notConfirmed(.probeFailures), .answered(identity)) == .known(digest: identity.digest))
    }

    @Test func serverUnauthorizedEscalatesAtOnce() {
        #expect(next(.checking(failures: 0), .unauthorized, instance: .server) == .notConfirmed(.serverDoesNotReport))
    }

    @Test func serverUnauthorizedBesideAFailedSearchIsNotCounted() {
        #expect(next(.checking(failures: 0), .unauthorized, searchSucceeded: false, instance: .server) == .checking(failures: 0))
    }

    @Test func headerAbsentFallsBackToTheConfiguredUsername() {
        let state = next(.checking(failures: 0), .headerAbsent, username: " AQuinn ", instance: .server)
        #expect(state == .known(digest: SignedInIdentity.digest(serverUsername: "aquinn")))
    }

    @Test func headerAbsentWithoutUsernameCountsAsAFailure() {
        #expect(next(.checking(failures: 0), .headerAbsent, username: "", instance: .server) == .checking(failures: 1))
    }

    @Test func notRunKeepsTheState() {
        #expect(next(.known(digest: "d"), .notRun) == .known(digest: "d"))
    }

    // MARK: - Probe scheduling and identity change

    @Test func probeSchedule() {
        #expect(IdentityPolicy.shouldProbe(.known(digest: "d"), isTryAgain: true) == false)
        #expect(IdentityPolicy.shouldProbe(.checking(failures: 1), isTryAgain: false))
        #expect(IdentityPolicy.shouldProbe(.notConfirmed(.probeFailures), isTryAgain: false))
        #expect(IdentityPolicy.shouldProbe(.notConfirmed(.serverDoesNotReport), isTryAgain: false) == false)
        #expect(IdentityPolicy.shouldProbe(.notConfirmed(.serverDoesNotReport), isTryAgain: true))
    }

    @Test func differentAnswerIsAnIdentityChange() {
        #expect(IdentityPolicy.identityChanged(from: .known(digest: "a"), to: .known(digest: "b")))
        #expect(IdentityPolicy.identityChanged(from: .known(digest: "a"), to: .known(digest: "a")) == false)
        #expect(IdentityPolicy.identityChanged(from: .checking(failures: 0), to: .known(digest: "b")) == false)
    }
}
