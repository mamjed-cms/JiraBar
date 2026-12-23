import Foundation
import Testing

struct SyncFailureTests {
    private func classify(
        status: Int? = nil,
        urlError: URLError.Code? = nil,
        body: String? = nil,
        header: String? = nil,
        pathSatisfied: Bool = true,
        instance: JiraInstanceType = .cloud,
        retryAfter: String? = nil,
        decodes: Bool = true
    ) -> SyncFailure? {
        SyncFailure.classify(
            statusCode: status,
            urlErrorCode: urlError?.rawValue,
            body: body.map { Data($0.utf8) },
            usernameHeader: header,
            pathSatisfied: pathSatisfied,
            instance: instance,
            retryAfter: retryAfter,
            decodes: decodes,
            now: Self.now
        )
    }

    private static let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func successIsNil() {
        #expect(classify(status: 200) == nil)
        #expect(classify(status: 200, header: "aquinn", instance: .server) == nil)
    }

    @Test func serverAnonymousIsARejectedSignIn() {
        #expect(classify(status: 200, header: "anonymous", instance: .server) == .signInRejected(.anonymous))
        #expect(classify(status: 200, header: "anonymous", instance: .cloud) == nil)
    }

    @Test func unauthorized() {
        #expect(classify(status: 401) == .signInRejected(.unauthorized))
        #expect(classify(status: 401, instance: .server) == .signInRejected(.unauthorized))
    }

    @Test func forbiddenIsRefusedOnServerOnly() {
        #expect(classify(status: 403, instance: .server) == .signInRejected(.refused))
        #expect(classify(status: 403, instance: .cloud) == .server(code: 403))
    }

    @Test func rejectedQueryCarriesJirasFirstMessage() {
        let body = #"{"errorMessages": ["", "The value 'ACME' does not exist for the field 'project'."], "errors": {}}"#
        #expect(classify(status: 400, body: body) == .queryRejected(message: "The value 'ACME' does not exist for the field 'project'."))
        #expect(classify(status: 400, body: "not json") == .queryRejected(message: nil))
    }

    @Test(arguments: [500, 502, 503, 418])
    func otherStatusesAreServerErrors(code: Int) {
        #expect(classify(status: code) == .server(code: code))
    }

    @Test(arguments: [URLError.Code.notConnectedToInternet, .networkConnectionLost, .dataNotAllowed])
    func offlineErrors(code: URLError.Code) {
        #expect(classify(urlError: code) == .offline)
    }

    @Test(arguments: [URLError.Code.cannotFindHost, .cannotConnectToHost, .timedOut, .dnsLookupFailed, .secureConnectionFailed])
    func unreachableErrors(code: URLError.Code) {
        #expect(classify(urlError: code) == .hostUnreachable)
    }

    @Test(arguments: [URLError.Code.cannotParseResponse, .badServerResponse, .cannotDecodeContentData])
    func unreadableErrors(code: URLError.Code) {
        #expect(classify(urlError: code) == .unreadable)
    }

    @Test func dnsErrorWithThePathDownIsOffline() {
        #expect(classify(urlError: .cannotFindHost, pathSatisfied: false) == .offline)
        #expect(classify(urlError: .timedOut, pathSatisfied: false) == .offline)
    }

    @Test func noResponseIsUnreachableOrOffline() {
        #expect(classify() == .hostUnreachable)
        #expect(classify(pathSatisfied: false) == .offline)
    }

    @Test func actionNeededOrder() {
        let failures: [SyncFailure] = [.invalidConfiguration, .queryRejected(message: nil), .signInRejected(.unauthorized)]
        let allNeedAction = failures.allSatisfy(\.needsAction)
        #expect(allNeedAction)
        #expect(failures.sorted { $0.actionOrder < $1.actionOrder }.first == .signInRejected(.unauthorized))
        #expect(SyncFailure.offline.needsAction == false)
        #expect(SyncFailure.server(code: 500).needsAction == false)
    }

    @Test("429 waits for Retry-After, or 60 s when it is missing or unusable (A41)")
    func rateLimited() {
        #expect(classify(status: 429, retryAfter: "30") == .rateLimited(retryAt: Self.now.addingTimeInterval(30)))
        #expect(classify(status: 429) == .rateLimited(retryAt: Self.now.addingTimeInterval(60)))
        #expect(classify(status: 429, retryAfter: "soon") == .rateLimited(retryAt: Self.now.addingTimeInterval(60)))
        let limited = SyncFailure.rateLimited(retryAt: Self.now)
        #expect(limited.needsAction == false)
        #expect(limited.isConnectivity == false)
    }

    @Test func undecodableSuccessIsUnreadable() {
        #expect(classify(status: 200, decodes: false) == .unreadable)
    }

    @Test("Settings reads the shared failure, rate limited and every query message included")
    func checkFailureConversion() {
        let retryAt = Self.now.addingTimeInterval(30)
        #expect(CheckFailure(.rateLimited(retryAt: retryAt)) == .rateLimited(retryAt: retryAt))
        #expect(CheckFailure(.server(code: 503)) == .serverError(503))
        #expect(CheckFailure(.hostUnreachable) == .unreachable)
        let body = Data(#"{"errorMessages":["First.","Second."],"errors":{"project":"Third."}}"#.utf8)
        #expect(CheckFailure(.queryRejected(message: "First."), body: body) == .queryRejected(["First.", "Second.", "Third."]))
        #expect(CheckFailure(.queryRejected(message: "First.")) == .queryRejected(["First."]))
    }
}
