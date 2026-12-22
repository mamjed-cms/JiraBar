import Testing

@Suite struct JiraAuthTests {
    @Test func cloudUsesBasic() {
        let headers = JiraAuth.headers(instanceType: .cloud, serverAuthType: .pat, username: "me@x.com", token: "abc")
        #expect(headers == ["Accept": "application/json", "Authorization": "Basic bWVAeC5jb206YWJj"])
    }

    @Test func serverBasic() {
        let headers = JiraAuth.headers(instanceType: .server, serverAuthType: .basic, username: "jdoe", token: "pw")
        #expect(headers == ["Accept": "application/json", "Authorization": "Basic amRvZTpwdw=="])
    }

    @Test func serverPatUsesBearer() {
        let headers = JiraAuth.headers(instanceType: .server, serverAuthType: .pat, username: "ignored", token: "pat123")
        #expect(headers == ["Accept": "application/json", "Authorization": "Bearer pat123"])
    }

    @Test(arguments: [
        (JiraInstanceType.cloud, JiraServerAuthType.basic),
        (.server, .basic),
        (.server, .pat),
    ])
    func emptyTokenSendsNoAuthorization(instance: JiraInstanceType, auth: JiraServerAuthType) {
        let headers = JiraAuth.headers(instanceType: instance, serverAuthType: auth, username: "u", token: "")
        #expect(headers == ["Accept": "application/json"])
    }
}
