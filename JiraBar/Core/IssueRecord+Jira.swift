import Foundation

extension IssueRecord {
    /// Maps one issue of the search (§6.1) into the shape the window and the ranking rule use.
    ///
    /// The assignee keeps only a digest of its identifier (A9): the Cloud `accountId`, or the
    /// lowercased Server `name`, hashed the way `SignedInIdentity` hashes the signed-in user.
    init(issue: Issue, instance: JiraInstanceType) {
        let fields = issue.fields
        self.init(
            key: issue.key,
            summary: fields.summary,
            statusName: fields.status.name,
            stage: WorkflowStage(statusCategoryKey: fields.status.statusCategory?.key),
            typeName: fields.issuetype.name,
            projectName: fields.project.name,
            assignee: fields.assignee.map { IssueAssignee(user: $0, instance: instance) },
            priorityName: fields.priority?.name.flatMap { $0.isEmpty ? nil : $0 },
            due: JiraDate.day(from: fields.duedate),
            updated: JiraDate.timestamp(from: fields.updated),
            transitions: (issue.transitions ?? []).map(TransitionOption.init(transition:))
        )
    }
}

extension IssueAssignee {
    init(user: User, instance: JiraInstanceType) {
        let digest: String? = switch instance {
        case .cloud: user.accountId.flatMap { $0.isEmpty ? nil : SignedInIdentity.digest(cloudAccountId: $0) }
        case .server: user.name.flatMap { $0.isEmpty ? nil : SignedInIdentity.digest(serverUsername: $0) }
        }
        self.init(displayName: user.displayName, identityDigest: digest)
    }
}

extension TransitionOption {
    init(transition: Transition) {
        let target = transition.to?.name?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.init(id: transition.id, name: transition.name, targetStatus: target?.isEmpty == false ? target : nil)
    }
}

extension SignedInIdentity {
    /// What `/myself` says: the Cloud `accountId`, or the Server `name`. `nil` when it names nobody.
    static func reading(myself: JiraMyself, instance: JiraInstanceType) -> SignedInIdentity? {
        switch instance {
        case .cloud:
            guard let id = myself.accountId?.trimmingCharacters(in: .whitespacesAndNewlines), !id.isEmpty else { return nil }
            return .cloud(accountId: id)
        case .server:
            guard let name = myself.name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty,
                  name.lowercased() != "anonymous" else { return nil }
            return .server(username: name)
        }
    }
}
