#if DEBUG
import Foundation

/// Every fixture of §7.1, by its exact `-JiraBarFixture` name.
enum PreviewFixture: String, CaseIterable, Sendable {
    // Setup and loading
    case unconfigured, unconfiguredPlaceholderHost, loading, loadingFindKey, loadingFindWords
    // Fresh
    case normal, exceptions, allClear, unrankedPriority, empty, refreshing
    // Capped
    case capped, cappedCloud, cappedNoneNeedYou
    // Freshness and failures
    case offlineWithinBudget, unreachableWithinBudget, serverErrorWithinBudget, unreadableWithinBudget
    case stale, offlinePastBudget, unreachablePastBudget, serverErrorPastBudget, offlineBudgetCrossing
    case rateLimitedWithinBudget, rateLimitedPastBudget
    // Unavailable without cache
    case unavailableOffline, unavailableUnreachable, unavailableServerError, unavailableRateLimited
    case unavailableSignInRejected, unavailableServer403, unavailableQueryRejected
    // Action needed
    case signInRejected, server403, queryRejected, invalidSite
    // Identity
    case identityChecking, accountNotConfirmed, accountNotConfirmedServerToken
    case identityServerUsernameFallback, identityCachedAtLaunch
    // Find
    case findMatch, findExactKey, findUnlistedKey, findKeyShapedWord, findNoMatch
    // Move
    case movePending, moveSucceededStillListed, moveSucceededLeftList, moveSucceededRefreshFailed
    case moveNeedsFields, moveSignInRejected, moveConflict, moveNotAccepted, moveNotFound
    case moveOffline, moveLostContact, moveFromContextMenuFailed, moveSucceededIntoDone
    // Selection and markers
    case selectionFallback, issueGone, markersSelfTouched, midnightRollover, doneExpanded
    // Extremes
    case longStrings, veryMany, nullFields, detailOneLine, detailSixLine
    // Precedence pairs
    case staleSignInRejected, offlineQueryRejected, cappedStale, cappedOffline
    case identityCheckingStale, accountNotConfirmedCapped

    var scenario: FixtureScenario { FixtureScenario.make(self) }
}

/// The rows of the §3 surface-and-state matrix, so a test can assert every row has a fixture.
enum MatrixState: String, CaseIterable, Sendable {
    case preview, unconfigured, loadingNoCache, freshExceptions, freshAllClear, unrankedPriorityNoneFound
    case cappedNoneNeedYou, emptyQuery, refreshingWithCache, failedWithinBudget, stale, failedPastBudget
    case unavailableNoCache, signInRejected, queryRejected, invalidSite, identityChecking, accountNotConfirmed
    case capped, findMatch, findNoMatch, findUnlistedKey, findWhileLoading
    case movePending, moveSucceededStillListed, moveSucceededLeftList, moveSucceededRefreshFailed
    case moveFailedNeedsFields, moveFailedSignInRejected, moveFailedConflict, moveFailedNotAccepted
    case moveFailedNotFound, moveFailedOffline, moveFailedLostContact
    case issueGoneBetweenRefreshes, openedAsPanel, longStrings, veryMany, nullFields
    case doneStageCollapsedAndExpanded
}

/// What a scripted transition does once its 1 s of pending is over (§7.1).
enum ScriptedMove: Hashable, Sendable {
    case staysPending
    case succeeded(stillListed: Bool)
    case succeededRefreshFailed
    case failed(MoveFailure)
}

/// One transition chosen on one issue.
struct FixtureMoveRequest: Hashable, Sendable {
    let key: String
    let transition: TransitionOption
}

/// One Refresh step of a fixture.
struct FixtureStep: Sendable {
    var sync: SyncState
    var now: Date
    var markers: [String: ChangeMarker] = [:]
}

/// The mutable part of a running fixture: what the window shows right now.
struct FixtureState: Hashable, Sendable {
    var step: Int
    var sync: SyncState
    var now: Date
    var markers: [String: ChangeMarker]
    var moves: [String: MoveOutcome]
    var selection: RowID?
    var findText: String
}

/// A fixture: safe fictional data, its steps and its scripted move.
struct FixtureScenario: Sendable {
    let fixture: PreviewFixture
    let authKind: JiraAuthKind
    let site: String
    let steps: [FixtureStep]
    let findText: String
    let initialSelection: RowID?
    /// Done-stage sections open at launch (`doneExpanded`); every other fixture opens them collapsed.
    let expandedSections: Set<String>
    /// Applied at launch so the outcome shows without interaction (move fixtures).
    let launchMove: FixtureMoveRequest?
    let scriptedMove: ScriptedMove?
    let hasUpdate: Bool
    /// The §2.5a variant the status item shows at launch.
    let expectedStatusItem: StatusItemContent.Variant
    let covers: Set<MatrixState>

    static let refreshMinutes = 5
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York") ?? .gmt
        return calendar
    }()
    static let locale = Locale(identifier: "en_US")
    /// Tuesday 22 December 2026, 09:30 local.
    static let now: Date = calendar.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 9, minute: 30)) ?? .distantPast
    static let today = JiraDay(containing: now, in: calendar)

    var name: String { fixture.rawValue }

    // MARK: - Running

    /// The state at launch: step 1, the find text with its selection rule, and any launch move applied.
    func launchState() -> FixtureState {
        let step = steps[0]
        var state = FixtureState(
            step: 0, sync: step.sync, now: step.now, markers: step.markers, moves: [:],
            selection: initialSelection, findText: findText
        )
        if !findText.isEmpty {
            state.selection = findSelection(in: state)
        }
        if let launchMove {
            state = applyMove(launchMove, to: state)
        }
        return state
    }

    func input(for state: FixtureState) -> PopoverInput {
        PopoverInput(
            sync: state.sync, authKind: authKind, site: site, refreshMinutes: Self.refreshMinutes,
            now: state.now, calendar: Self.calendar, locale: Self.locale, markers: state.markers,
            moves: state.moves, selection: state.selection, findText: state.findText,
            isFindOpen: !state.findText.isEmpty, expandedSections: expandedSections,
            hasUpdate: hasUpdate, fixtureName: name
        )
    }

    func summary(for state: FixtureState) -> PopoverSummary {
        PopoverSummary.make(input(for: state))
    }

    /// The selection rule of §2.7.7 for the state's find text.
    func findSelection(in state: FixtureState) -> RowID? {
        let ranked = summary(for: FixtureState(
            step: state.step, sync: state.sync, now: state.now, markers: state.markers,
            moves: state.moves, selection: nil, findText: ""
        )).ranked
        let rows = ranked.needsYou + ranked.stageGroups.flatMap(\.issues)
        let projectKeys = Set(state.sync.snapshot?.issues.map(\.projectKey) ?? [])
        let result = FindMatcher.result(text: state.findText, rows: rows, projectKeys: projectKeys)
        switch FindMatcher.selection(for: result) {
        case .issue(let key): return .issue(key)
        case .unlistedKey(let key): return .openKey(key)
        case .none: return nil
        }
    }

    /// Advances one step on Refresh; the last step repeats. Selection follows §2.7.2.
    func advance(_ state: FixtureState) -> FixtureState {
        guard state.step + 1 < steps.count else { return state }
        let before = summary(for: state)
        let next = steps[state.step + 1]
        var result = state
        result.step += 1
        result.sync = next.sync
        result.now = next.now
        result.markers = next.markers
        let after = summary(for: FixtureState(
            step: result.step, sync: result.sync, now: result.now, markers: result.markers,
            moves: result.moves, selection: nil, findText: result.findText
        ))
        let oldRows = before.visibleIssueKeys
        let newRows = after.visibleIssueKeys
        let kept = SelectionPolicy.afterRefresh(
            previous: before.selection?.issueKey, oldRows: oldRows, newRows: newRows,
            defaultSelection: SelectionPolicy.defaultSelection(needsYou: after.ranked.needsYou.map(\.key))
        )
        result.selection = kept.map { RowID.issue($0) }
        return result
    }

    /// The pending state while the POST is in flight (1 s in fixture mode).
    func pending(_ request: FixtureMoveRequest, in state: FixtureState) -> FixtureState {
        var result = state
        result.selection = .issue(request.key)
        result.moves[request.key] = .pending(target: request.transition.targetStatus)
        return result
    }

    /// The scripted outcome of a transition, and the snapshot and sync state the refresh after it reports.
    func applyMove(_ request: FixtureMoveRequest, to state: FixtureState) -> FixtureState {
        var result = pending(request, in: state)
        guard let scriptedMove, var snapshot = state.sync.snapshot else { return result }
        let target = request.transition.targetStatus
        switch scriptedMove {
        case .staysPending:
            break
        case .succeeded(let stillListed):
            let rowsBefore = summary(for: result).visibleIssueKeys
            if stillListed, let index = snapshot.issues.firstIndex(where: { $0.key == request.key }) {
                let status = target ?? snapshot.issues[index].statusName
                snapshot.issues[index].statusName = status
                snapshot.issues[index].stage = PreviewFixtureIssues.stage(forStatus: status)
                snapshot.issues[index].transitions = PreviewFixtureIssues.transitions(forStatus: status)
                result.moves[request.key] = .succeeded(reportedStatus: status, stillListed: true)
            } else {
                snapshot.issues.removeAll { $0.key == request.key }
                result.moves[request.key] = .succeeded(reportedStatus: target ?? "", stillListed: false)
                let next = SelectionPolicy.afterRemoval(of: request.key, rows: rowsBefore)
                result.selection = next.map { RowID.issue($0) }
            }
            result.sync.snapshot = snapshot
        case .succeededRefreshFailed:
            result.moves[request.key] = .succeededRefreshFailed
            result.sync.lastFailure = .hostUnreachable
        case .failed(let failure):
            switch failure {
            case .needsFields: result.moves[request.key] = .failed(.needsFields(target: target))
            default: result.moves[request.key] = .failed(failure)
            }
            switch failure {
            case .signInRejected: result.sync.lastFailure = .signInRejected(.unauthorized)
            case .offline: result.sync.lastFailure = .offline
            default: break
            }
        }
        return result
    }
}

// MARK: - The catalogue

extension FixtureScenario {
    private typealias Issues = PreviewFixtureIssues

    private static func snapshot(
        _ specs: [PreviewFixtureIssues.Spec],
        instance: JiraInstanceType = .cloud,
        fetchedMinutesAgo: Double = 3,
        capped: Bool = false,
        total: Int? = nil,
        at moment: Date = now
    ) -> IssueSnapshot {
        let site = instance == .cloud ? Issues.cloudSite : Issues.serverSite
        let records = specs.map { Issues.record($0, instance: instance, today: today, now: now) }
        return IssueSnapshot(
            issues: capped ? Array(records.prefix(10)) : records,
            fetchedAt: moment.addingTimeInterval(-fetchedMinutesAgo * 60),
            isCapped: capped,
            totalMatching: total,
            querySignature: IssueSnapshot.querySignature(instance: instance, site: site, jql: "fixture"),
            accountSignature: IssueSnapshot.accountSignature(instance: instance, site: site, login: "fixture"),
            identityDigest: Issues.avery.identity(instance).digest
        )
    }

    private static func known(_ instance: JiraInstanceType = .cloud) -> IdentityState {
        .known(digest: Issues.avery.identity(instance).digest)
    }

    private static func sync(
        _ snapshot: IssueSnapshot?,
        failure: SyncFailure? = nil,
        standing: SyncFailure? = nil,
        identity: IdentityState = known(),
        refreshing: Bool = false,
        configuration: ConfigurationStatus = .ready
    ) -> SyncState {
        SyncState(
            snapshot: snapshot, isRefreshing: refreshing, lastAttemptAt: now, lastFailure: failure,
            standingRejection: standing, identity: identity, configuration: configuration
        )
    }

    private static func scenario(
        _ fixture: PreviewFixture,
        _ expected: StatusItemContent.Variant,
        covers: Set<MatrixState>,
        authKind: JiraAuthKind = .cloudToken,
        steps: [FixtureStep],
        findText: String = "",
        selection: RowID? = nil,
        launchMove: FixtureMoveRequest? = nil,
        scriptedMove: ScriptedMove? = nil,
        hasUpdate: Bool = false,
        expandedSections: Set<String> = []
    ) -> FixtureScenario {
        FixtureScenario(
            fixture: fixture, authKind: authKind,
            site: authKind == .cloudToken ? Issues.cloudSite : Issues.serverSite,
            steps: steps, findText: findText, initialSelection: selection, expandedSections: expandedSections,
            launchMove: launchMove,
            scriptedMove: scriptedMove, hasUpdate: hasUpdate, expectedStatusItem: expected,
            covers: covers.union([.preview])
        )
    }

    private static func one(_ sync: SyncState, markers: [String: ChangeMarker] = [:]) -> [FixtureStep] {
        [FixtureStep(sync: sync, now: now, markers: markers)]
    }

    private static func move(_ key: String, _ transitionID: String, in specs: [PreviewFixtureIssues.Spec] = Issues.exceptions) -> FixtureMoveRequest? {
        guard let spec = specs.first(where: { $0.key == key }),
              let transition = Issues.transitions(forStatus: spec.status).first(where: { $0.id == transitionID })
        else { return nil }
        return FixtureMoveRequest(key: key, transition: transition)
    }

    private static func moveFixture(
        _ fixture: PreviewFixture,
        _ scripted: ScriptedMove,
        covers: MatrixState,
        key: String = "ABC-123",
        transitionID: String = "31",
        expected: StatusItemContent.Variant = .count,
        launch: Bool = true
    ) -> FixtureScenario {
        scenario(
            fixture, expected, covers: [covers],
            steps: one(sync(snapshot(Issues.exceptions))),
            selection: .issue(key),
            launchMove: launch ? move(key, transitionID) : nil,
            scriptedMove: scripted
        )
    }

    static func make(_ fixture: PreviewFixture) -> FixtureScenario {
        let cloudExceptions = snapshot(Issues.exceptions)
        let exceptionMarkers: [String: ChangeMarker] = ["ABC-123": .changed, "OPS-88": .new]
        switch fixture {
        // MARK: Setup and loading
        case .unconfigured:
            return scenario(fixture, .needsAction, covers: [.unconfigured],
                            steps: one(sync(nil, identity: .checking(failures: 0), configuration: .missing([.site, .credential]))))
        case .unconfiguredPlaceholderHost:
            let configuration = ConfigurationStatus.evaluate(
                instance: .server, orgName: "", jiraHost: ConfigurationStatus.placeholderHost,
                hasCredential: true
            )
            return scenario(fixture, .needsAction, covers: [.unconfigured], authKind: .serverToken,
                            steps: one(sync(nil, identity: .checking(failures: 0), configuration: configuration)))
        case .loading:
            return scenario(fixture, .dim, covers: [.loadingNoCache],
                            steps: one(sync(nil, identity: .checking(failures: 0), refreshing: true)))
        case .loadingFindKey:
            return scenario(fixture, .dim, covers: [.findWhileLoading],
                            steps: one(sync(nil, identity: .checking(failures: 0), refreshing: true)), findText: "ABC-140")
        case .loadingFindWords:
            return scenario(fixture, .dim, covers: [.findWhileLoading],
                            steps: one(sync(nil, identity: .checking(failures: 0), refreshing: true)), findText: "login")

        // MARK: Fresh
        case .normal:
            return scenario(fixture, .count, covers: [.freshExceptions], steps: one(sync(snapshot(Issues.normal))))
        case .exceptions:
            return scenario(fixture, .count, covers: [.freshExceptions, .openedAsPanel],
                            steps: one(sync(cloudExceptions), markers: exceptionMarkers))
        case .allClear:
            return scenario(fixture, .markAlone, covers: [.freshAllClear, .openedAsPanel], steps: one(sync(snapshot(Issues.allClear))))
        case .unrankedPriority:
            return scenario(fixture, .noneFoundLowerBound, covers: [.unrankedPriorityNoneFound],
                            steps: one(sync(snapshot(Issues.unrankedPriority))))
        case .empty:
            return scenario(fixture, .markAlone, covers: [.emptyQuery], steps: one(sync(snapshot([]))))
        case .refreshing:
            return scenario(fixture, .count, covers: [.refreshingWithCache],
                            steps: one(sync(cloudExceptions, refreshing: true), markers: exceptionMarkers))

        // MARK: Capped
        case .capped:
            return scenario(fixture, .count, covers: [.capped], authKind: .serverToken,
                            steps: one(sync(snapshot(Issues.serverExceptions, instance: .server, capped: true, total: 23),
                                            identity: known(.server))))
        case .cappedCloud:
            return scenario(fixture, .count, covers: [.capped], steps: one(sync(snapshot(Issues.exceptions, capped: true))))
        case .cappedNoneNeedYou:
            return scenario(fixture, .noneFoundLowerBound, covers: [.cappedNoneNeedYou],
                            steps: one(sync(snapshot(Issues.allClear, capped: true))))

        // MARK: Freshness and failures
        case .offlineWithinBudget:
            return scenario(fixture, .count, covers: [.failedWithinBudget], steps: one(sync(cloudExceptions, failure: .offline)))
        case .unreachableWithinBudget:
            return scenario(fixture, .count, covers: [.failedWithinBudget], steps: one(sync(cloudExceptions, failure: .hostUnreachable)))
        case .serverErrorWithinBudget:
            return scenario(fixture, .count, covers: [.failedWithinBudget], steps: one(sync(cloudExceptions, failure: .server(code: 503))))
        case .unreadableWithinBudget:
            return scenario(fixture, .count, covers: [.failedWithinBudget], steps: one(sync(cloudExceptions, failure: .unreadable)))
        case .stale:
            return scenario(fixture, .dim, covers: [.stale], steps: one(sync(snapshot(Issues.exceptions, fetchedMinutesAgo: 25))))
        case .offlinePastBudget:
            return scenario(fixture, .dim, covers: [.failedPastBudget],
                            steps: one(sync(snapshot(Issues.exceptions, fetchedMinutesAgo: 25), failure: .offline)))
        case .unreachablePastBudget:
            return scenario(fixture, .dim, covers: [.failedPastBudget],
                            steps: one(sync(snapshot(Issues.exceptions, fetchedMinutesAgo: 25), failure: .hostUnreachable)))
        case .serverErrorPastBudget:
            return scenario(fixture, .dim, covers: [.failedPastBudget],
                            steps: one(sync(snapshot(Issues.exceptions, fetchedMinutesAgo: 25), failure: .server(code: 502))))
        case .offlineBudgetCrossing:
            // One snapshot fetched at 09:25; offline at 09:30 (inside the budget) and at 09:45 (past it).
            let crossing = sync(snapshot(Issues.exceptions, fetchedMinutesAgo: 5), failure: .offline)
            return scenario(fixture, .count, covers: [.failedWithinBudget, .failedPastBudget], steps: [
                FixtureStep(sync: crossing, now: now),
                FixtureStep(sync: crossing, now: now.addingTimeInterval(15 * 60)),
            ])

        case .rateLimitedWithinBudget:
            return scenario(fixture, .count, covers: [.failedWithinBudget],
                            steps: one(sync(cloudExceptions, failure: .rateLimited(retryAt: now.addingTimeInterval(45)))))
        case .rateLimitedPastBudget:
            return scenario(fixture, .dim, covers: [.failedPastBudget],
                            steps: one(sync(snapshot(Issues.exceptions, fetchedMinutesAgo: 25),
                                            failure: .rateLimited(retryAt: now.addingTimeInterval(45)))))

        // MARK: Unavailable without cache
        case .unavailableOffline:
            return scenario(fixture, .dim, covers: [.unavailableNoCache], steps: one(sync(nil, failure: .offline, identity: .checking(failures: 0))))
        case .unavailableUnreachable:
            return scenario(fixture, .dim, covers: [.unavailableNoCache], steps: one(sync(nil, failure: .hostUnreachable, identity: .checking(failures: 0))))
        case .unavailableServerError:
            return scenario(fixture, .dim, covers: [.unavailableNoCache], steps: one(sync(nil, failure: .server(code: 500), identity: .checking(failures: 0))))
        case .unavailableRateLimited:
            return scenario(fixture, .dim, covers: [.unavailableNoCache],
                            steps: one(sync(nil, failure: .rateLimited(retryAt: now.addingTimeInterval(45)), identity: .checking(failures: 0))))
        case .unavailableSignInRejected:
            return scenario(fixture, .needsAction, covers: [.unavailableNoCache, .signInRejected],
                            steps: one(sync(nil, failure: .signInRejected(.unauthorized), identity: .checking(failures: 0))))
        case .unavailableServer403:
            return scenario(fixture, .needsAction, covers: [.unavailableNoCache, .signInRejected], authKind: .serverToken,
                            steps: one(sync(nil, failure: .signInRejected(.refused), identity: .checking(failures: 0))))
        case .unavailableQueryRejected:
            return scenario(fixture, .needsAction, covers: [.unavailableNoCache, .queryRejected],
                            steps: one(sync(nil, failure: .queryRejected(message: "The value 'ACME' does not exist for the field 'project'."),
                                            identity: .checking(failures: 0))))

        // MARK: Action needed
        case .signInRejected:
            return scenario(fixture, .needsAction, covers: [.signInRejected],
                            steps: one(sync(cloudExceptions, failure: .signInRejected(.unauthorized))))
        case .server403:
            return scenario(fixture, .needsAction, covers: [.signInRejected], authKind: .serverToken,
                            steps: one(sync(snapshot(Issues.serverExceptions, instance: .server), failure: .signInRejected(.refused),
                                            identity: known(.server))))
        case .queryRejected:
            let message = "Error in the JQL Query: The character '%' is a reserved JQL character. You must enclose it in a string or use the escape '\\u0025' instead. (line 1, character 24)"
            return scenario(fixture, .needsAction, covers: [.queryRejected],
                            steps: one(sync(cloudExceptions, failure: .queryRejected(message: message))))
        case .invalidSite:
            return scenario(fixture, .needsAction, covers: [.invalidSite],
                            steps: one(sync(cloudExceptions, failure: .invalidConfiguration)))

        // MARK: Identity
        case .identityChecking:
            return scenario(fixture, .dim, covers: [.identityChecking],
                            steps: one(sync(cloudExceptions, identity: .checking(failures: 1))))
        case .accountNotConfirmed:
            return scenario(fixture, .needsAction, covers: [.accountNotConfirmed],
                            steps: one(sync(cloudExceptions, identity: .notConfirmed(.probeFailures))))
        case .accountNotConfirmedServerToken:
            return scenario(fixture, .needsAction, covers: [.accountNotConfirmed], authKind: .serverToken,
                            steps: one(sync(snapshot(Issues.serverExceptions, instance: .server), identity: .notConfirmed(.serverDoesNotReport))))
        case .identityServerUsernameFallback:
            let identity = IdentityPolicy.next(
                state: .checking(failures: 0), probe: .headerAbsent, searchSucceeded: true,
                configuredUsername: Issues.avery.username, instance: .server
            )
            return scenario(fixture, .count, covers: [.freshExceptions], authKind: .serverPassword,
                            steps: one(sync(snapshot(Issues.serverExceptions, instance: .server), identity: identity)))
        case .identityCachedAtLaunch:
            let identity = IdentityPolicy.next(
                state: IdentityPolicy.atLaunch(cachedDigest: Issues.avery.identity(.cloud).digest),
                probe: .failed, searchSucceeded: true, configuredUsername: nil, instance: .cloud
            )
            return scenario(fixture, .count, covers: [.freshExceptions], steps: one(sync(cloudExceptions, identity: identity)))

        // MARK: Find
        case .findMatch:
            return scenario(fixture, .count, covers: [.findMatch], steps: one(sync(snapshot(Issues.findSet))), findText: "login")
        case .findExactKey:
            return scenario(fixture, .count, covers: [.findMatch], steps: one(sync(snapshot(Issues.findSet))), findText: "abc-123")
        case .findUnlistedKey:
            return scenario(fixture, .count, covers: [.findUnlistedKey], steps: one(sync(snapshot(Issues.findSet))), findText: "ABC-140")
        case .findKeyShapedWord:
            return scenario(fixture, .count, covers: [.findMatch, .findUnlistedKey],
                            steps: one(sync(snapshot(Issues.findSet))), findText: "utf-8")
        case .findNoMatch:
            return scenario(fixture, .count, covers: [.findNoMatch], steps: one(sync(snapshot(Issues.findSet))), findText: "zebra")

        // MARK: Move
        case .movePending:
            return moveFixture(fixture, .staysPending, covers: .movePending, transitionID: "21")
        case .moveSucceededStillListed:
            return moveFixture(fixture, .succeeded(stillListed: true), covers: .moveSucceededStillListed, key: "ABC-131", transitionID: "21")
        case .moveSucceededLeftList:
            return moveFixture(fixture, .succeeded(stillListed: false), covers: .moveSucceededLeftList, key: "ABC-131")
        case .moveSucceededRefreshFailed:
            return moveFixture(fixture, .succeededRefreshFailed, covers: .moveSucceededRefreshFailed)
        case .moveNeedsFields:
            return moveFixture(fixture, .failed(.needsFields(target: nil)), covers: .moveFailedNeedsFields)
        case .moveSignInRejected:
            return moveFixture(fixture, .failed(.signInRejected), covers: .moveFailedSignInRejected, expected: .needsAction)
        case .moveConflict:
            return moveFixture(fixture, .failed(.conflict), covers: .moveFailedConflict)
        case .moveNotAccepted:
            return moveFixture(fixture, .failed(.notAccepted(code: 400, message: "The transition 'Done' is not available for ABC-123 in its current status.")),
                               covers: .moveFailedNotAccepted)
        case .moveNotFound:
            return moveFixture(fixture, .failed(.notFound), covers: .moveFailedNotFound)
        case .moveOffline:
            return moveFixture(fixture, .failed(.offline), covers: .moveFailedOffline)
        case .moveLostContact:
            return moveFixture(fixture, .failed(.lostContact), covers: .moveFailedLostContact)
        case .moveFromContextMenuFailed:
            // Launches unmoved; Control-click OPS-88, Move to ▸ Done: the row is selected first, then the outcome shows.
            return moveFixture(fixture, .failed(.needsFields(target: nil)), covers: .moveFailedNeedsFields, launch: false)
        case .moveSucceededIntoDone:
            // ABC-131 (In Progress, selected) moves to Done: its collapsed section expands and it stays selected.
            return moveFixture(fixture, .succeeded(stillListed: true), covers: .moveSucceededStillListed,
                               key: "ABC-131", transitionID: "31")

        // MARK: Selection and markers
        case .selectionFallback:
            // WEB-57 is the last (only) row of "In Review" while "Needs you" has rows; step 2 removes it.
            let after = snapshot(Issues.exceptions.filter { $0.key != "WEB-57" }, fetchedMinutesAgo: 0)
            return scenario(fixture, .count, covers: [.issueGoneBetweenRefreshes], steps: [
                FixtureStep(sync: sync(cloudExceptions), now: now),
                FixtureStep(sync: sync(after), now: now),
            ], selection: .issue("WEB-57"))
        case .issueGone:
            let after = snapshot(Issues.exceptions.filter { $0.key != "ABC-128" }, fetchedMinutesAgo: 0)
            return scenario(fixture, .count, covers: [.issueGoneBetweenRefreshes], steps: [
                FixtureStep(sync: sync(cloudExceptions), now: now),
                FixtureStep(sync: sync(after), now: now),
            ], selection: .issue("ABC-128"))
        case .markersSelfTouched:
            // ABC-123 was opened in Jira and then edited by Avery; WEB-57 was edited by Noor.
            let first = snapshot(Issues.exceptions)
            let edited = Issues.exceptions.map { spec -> PreviewFixtureIssues.Spec in
                var spec = spec
                if spec.key == "ABC-123" || spec.key == "WEB-57" { spec.updatedMinutesAgo = 1 }
                return spec
            }
            let second = snapshot(edited, fetchedMinutesAgo: 0)
            let baseline = ChangeBaseline(issues: first.issues)
            return scenario(fixture, .count, covers: [.freshExceptions], steps: [
                FixtureStep(sync: sync(first), now: now),
                FixtureStep(sync: sync(second), now: now,
                            markers: ChangeLedger.markers(current: second.issues, baseline: baseline, selfTouched: ["ABC-123"])),
            ])
        case .midnightRollover:
            let lateEvening = now.addingTimeInterval((14 * 60 + 28) * 60)   // 23:58
            let afterMidnight = lateEvening.addingTimeInterval(3 * 60)        // 00:01
            let midnightSync = sync(snapshot(Issues.midnight, fetchedMinutesAgo: 3, at: lateEvening))
            return scenario(fixture, .count, covers: [.freshExceptions], steps: [
                FixtureStep(sync: midnightSync, now: lateEvening),
                FixtureStep(sync: midnightSync, now: afterMidnight),
            ])

        case .doneExpanded:
            return scenario(fixture, .count, covers: [.doneStageCollapsedAndExpanded],
                            steps: one(sync(snapshot(Issues.normal))), selection: .section("status:Done"),
                            expandedSections: ["status:Done"])

        // MARK: Extremes
        case .longStrings:
            return scenario(fixture, .count, covers: [.longStrings], steps: one(sync(snapshot(Issues.longStrings)),
                            markers: ["PLATFORMOPS-12345": .changed, "PLATFORMOPS-12346": .new]), hasUpdate: true)
        case .veryMany:
            return scenario(fixture, .count, covers: [.veryMany], steps: one(sync(snapshot(Issues.veryMany))))
        case .nullFields:
            return scenario(fixture, .markAlone, covers: [.nullFields], steps: one(sync(snapshot(Issues.nullFields))),
                            selection: .issue("ABC-150"))
        case .detailOneLine:
            return scenario(fixture, .count, covers: [.freshExceptions], steps: one(sync(snapshot(Issues.detailExtremes))),
                            selection: .issue("OPS-97"))
        case .detailSixLine:
            return scenario(fixture, .count, covers: [.freshExceptions], steps: one(sync(snapshot(Issues.detailExtremes)),
                            markers: ["ABC-160": .changed]), selection: .issue("ABC-160"))

        // MARK: Precedence pairs
        case .staleSignInRejected:
            return scenario(fixture, .needsAction, covers: [.signInRejected, .stale],
                            steps: one(sync(snapshot(Issues.exceptions, fetchedMinutesAgo: 40), failure: .signInRejected(.unauthorized))))
        case .offlineQueryRejected:
            return scenario(fixture, .needsAction, covers: [.queryRejected, .failedWithinBudget],
                            steps: one(sync(cloudExceptions, failure: .offline, standing: .queryRejected(message: "Field 'sprint' does not exist or you do not have permission to view it."))))
        case .cappedStale:
            return scenario(fixture, .dim, covers: [.capped, .stale],
                            steps: one(sync(snapshot(Issues.exceptions, fetchedMinutesAgo: 30, capped: true))))
        case .cappedOffline:
            return scenario(fixture, .count, covers: [.capped, .failedWithinBudget],
                            steps: one(sync(snapshot(Issues.exceptions, capped: true), failure: .offline)))
        case .identityCheckingStale:
            return scenario(fixture, .dim, covers: [.identityChecking, .stale],
                            steps: one(sync(snapshot(Issues.exceptions, fetchedMinutesAgo: 30), identity: .checking(failures: 2))))
        case .accountNotConfirmedCapped:
            return scenario(fixture, .needsAction, covers: [.accountNotConfirmed, .capped],
                            steps: one(sync(snapshot(Issues.exceptions, capped: true), identity: .notConfirmed(.probeFailures))))
        }
    }
}
#endif
