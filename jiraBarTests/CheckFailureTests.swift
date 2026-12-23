import Foundation
import Testing

/// Settings DESIGN §6.2, SF-01 to SF-04: one failure class per cause.
@Suite struct CheckFailureTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func classify(
        status: Int? = nil,
        urlError: URLError.Code? = nil,
        body: String? = nil,
        retryAfter: String? = nil,
        decodes: Bool = true,
        instance: JiraInstanceType = .cloud
    ) -> CheckFailure? {
        CheckFailure.classify(
            statusCode: status, urlErrorCode: urlError?.rawValue, body: body.map { Data($0.utf8) },
            retryAfter: retryAfter, usernameHeader: nil, decodes: decodes, pathSatisfied: true,
            instance: instance, now: now
        )
    }

    @Test("SF-01 timeouts and connection failures are unreachable", arguments: [
        URLError.Code.timedOut, .cannotFindHost, .cannotConnectToHost,
    ])
    func unreachable(code: URLError.Code) {
        #expect(classify(urlError: code) == .unreachable)
        let summary = SummaryFixture.summary { $0.sync.recordFailure(.unreachable, key: $0.gate.currentKey, query: DefaultQuery.myOpenIssues, at: SummaryFixture.now) }
        #expect(summary.block.headline.text == "Can't reach acme.atlassian.net")
        #expect(!summary.block.detail.contains("("))
    }

    @Test("SF-02 a 429 waits for Retry-After, or 60 seconds")
    func rateLimited() {
        #expect(classify(status: 429, retryAfter: "30") == .rateLimited(retryAt: now.addingTimeInterval(30)))
        #expect(classify(status: 429) == .rateLimited(retryAt: now.addingTimeInterval(60)))
        #expect(classify(status: 429, retryAfter: "soon") == .rateLimited(retryAt: now.addingTimeInterval(60)))
    }

    @Test("SF-03 a 5xx is a server error with its code")
    func serverError() {
        #expect(classify(status: 503) == .serverError(503))
        let summary = SummaryFixture.summary { $0.sync.recordFailure(.serverError(503), key: $0.gate.currentKey, query: DefaultQuery.myOpenIssues, at: SummaryFixture.now) }
        #expect(summary.block.headline.text == "Jira had a problem (503)")
        #expect(summary.block.detail.hasPrefix("Nothing to change here. JiraBar tries again at the next refresh · updated"))
    }

    @Test("SF-04 a 200 that doesn't decode is unreadable, with no code")
    func unreadable() {
        #expect(classify(status: 200, body: "<html>Log in</html>", decodes: false) == .unreadable)
        let summary = SummaryFixture.summary { $0.sync.recordFailure(.unreadable, key: $0.gate.currentKey, query: DefaultQuery.myOpenIssues, at: SummaryFixture.now) }
        #expect(summary.block.headline.text == "Jira sent a response JiraBar couldn't read")
    }

    @Test("Offline wins when the Mac has no network")
    func offline() {
        let failure = CheckFailure.classify(
            statusCode: nil, urlErrorCode: URLError.Code.timedOut.rawValue, body: nil, retryAfter: nil,
            usernameHeader: nil, decodes: true, pathSatisfied: false, instance: .cloud, now: now
        )
        #expect(failure == .offline)
        #expect(classify(urlError: .notConnectedToInternet) == .offline)
    }

    @Test("A 400 keeps every message Jira sent")
    func queryRejected() {
        let body = #"{"errorMessages":["Field 'sprnt' does not exist.","  "],"errors":{"jql":"The value 'x' is not valid."}}"#
        #expect(classify(status: 400, body: body) == .queryRejected(["Field 'sprnt' does not exist.", "The value 'x' is not valid."]))
    }

    @Test("Sign-in: 401 everywhere, 403 on Server, anonymous on Server")
    func signIn() {
        #expect(classify(status: 401) == .signInRejected(.unauthorized))
        #expect(classify(status: 403, instance: .server) == .signInRejected(.refused))
        #expect(classify(status: 403, instance: .cloud) == .serverError(403))
        let anonymous = CheckFailure.classify(
            statusCode: 200, urlErrorCode: nil, body: nil, retryAfter: nil, usernameHeader: "anonymous",
            decodes: true, pathSatisfied: true, instance: .server, now: now
        )
        #expect(anonymous == .signInRejected(.anonymous))
    }
}
