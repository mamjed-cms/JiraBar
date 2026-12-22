import Foundation
import Testing

struct SyncFailureTests {
    private func classify(
        status: Int? = nil,
        urlError: URLError.Code? = nil,
        body: String? = nil,
        header: String? = nil,
        pathSatisfied: Bool = true,
        instance: JiraInstanceType = .cloud
    ) -> SyncFailure? {
        SyncFailure.classify(
            statusCode: status,
            urlErrorCode: urlError?.rawValue,
            body: body.map { Data($0.utf8) },
            usernameHeader: header,
            pathSatisfied: pathSatisfied,
            instance: instance
        )
    }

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
}
