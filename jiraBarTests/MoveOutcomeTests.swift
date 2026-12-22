import Foundation
import Testing

struct MoveOutcomeTests {
    private func classify(
        status: Int? = nil,
        urlError: URLError.Code? = nil,
        body: String? = nil,
        instance: JiraInstanceType = .cloud,
        pathSatisfied: Bool = true
    ) -> MoveFailure? {
        MoveOutcome.classify(
            statusCode: status,
            urlErrorCode: urlError?.rawValue,
            body: body.map { Data($0.utf8) },
            instance: instance,
            pathSatisfied: pathSatisfied,
            target: "Done"
        )
    }

    @Test func acceptedIsNil() {
        #expect(classify(status: 204) == nil)
    }

    @Test func badRequestWithFieldErrorsNeedsFields() {
        let body = #"{"errorMessages": [], "errors": {"resolution": "Resolution is required."}}"#
        #expect(classify(status: 400, body: body) == .needsFields(target: "Done"))
    }

    @Test func badRequestWithoutFieldErrorsIsNotAccepted() {
        let body = #"{"errorMessages": ["Transition is not valid for this issue."], "errors": {}}"#
        #expect(classify(status: 400, body: body) == .notAccepted(code: 400, message: "Transition is not valid for this issue."))
        #expect(classify(status: 400) == .notAccepted(code: 400, message: nil))
    }

    @Test func unauthorizedIsARejectedSignIn() {
        #expect(classify(status: 401) == .signInRejected)
    }

    @Test func forbiddenDependsOnTheInstance() {
        #expect(classify(status: 403, instance: .server) == .signInRejected)
        #expect(classify(status: 403, instance: .cloud) == .notAccepted(code: 403, message: nil))
    }

    @Test func notFound() {
        #expect(classify(status: 404) == .notFound)
    }

    @Test func conflict() {
        #expect(classify(status: 409) == .conflict)
    }

    @Test func dataCenterServerErrorIsNotAccepted() {
        #expect(classify(status: 500, instance: .server) == .notAccepted(code: 500, message: nil))
    }

    @Test func offlineWhenTheRequestWasNotSent() {
        #expect(classify(urlError: .notConnectedToInternet) == .offline)
        #expect(classify(status: nil, pathSatisfied: false) == .offline)
    }

    @Test(arguments: [URLError.Code.timedOut, .cannotConnectToHost, .networkConnectionLost])
    func lostContactAfterTheRequestMayHaveReachedJira(code: URLError.Code) {
        #expect(classify(urlError: code) == .lostContact)
    }

    @Test func moveDisabling() {
        #expect(MoveOutcome.pending(target: "Done").disablesMove)
        #expect(MoveOutcome.succeededRefreshFailed.disablesMove)
        #expect(MoveOutcome.failed(.lostContact).disablesMove)
        #expect(MoveOutcome.failed(.offline).disablesMove == false)
        #expect(MoveOutcome.failed(.conflict).disablesMove == false)
        #expect(MoveOutcome.succeeded(reportedStatus: "Done", stillListed: true).disablesMove == false)
    }
}
