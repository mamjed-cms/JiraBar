import AppKit
import Defaults
import os

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "JiraBar", category: "IssueStore")

/// The issue window's data in normal use (§6.4): the sync state, identity, the on-disk snapshot,
/// markers, move outcomes and the refresh path. One search per refresh, with `/myself` only while the
/// identity is not known (§2.5). Closure-based `JiraClient` calls on the main queue.
@MainActor
final class IssueStore: PopoverBackend {
    private let client: JiraClient
    private let connection: ConnectionMonitor
    private let cache: SnapshotCache?
    private let connectivity = ConnectivityMonitor()
    private let openSettings: (SettingsFocus?) -> Void
    private let openAbout: () -> Void
    private(set) var session: PopoverSession!

    var releaseURL: URL? {
        didSet { session.backendDidChange() }
    }

    private var sync = SyncState()
    private var markers: [String: ChangeMarker] = [:]
    /// Keys opened in Jira or moved from JiraBar since the window last opened (F10).
    private var selfTouched: Set<String> = []
    private var moves: [String: MoveOutcome] = [:]
    /// Moves Jira accepted whose refresh has not finished, with the transition's target.
    private var awaitingRefresh: [String: String?] = [:]
    private var generation = 0
    private var notificationGate = NotificationGate()
    private var windowOpen = false
    private var retriedConnectivity = false
    private var lastAccountSignature: String?
    private var rateLimitTask: Task<Void, Never>?
    private var transientTasks: [String: Task<Void, Never>] = [:]
    private var wakeObserver: NSObjectProtocol?

    init(
        client: JiraClient,
        connection: ConnectionMonitor,
        cache: SnapshotCache? = .standard(),
        openSettings: @escaping (SettingsFocus?) -> Void,
        openAbout: @escaping () -> Void
    ) {
        self.client = client
        self.connection = connection
        self.cache = cache
        self.openSettings = openSettings
        self.openAbout = openAbout
        session = PopoverSession(backend: self)
    }

    /// Renders the cached snapshot with its identity digest before any request (§2.7.1, A9), then
    /// starts the launch refresh, the wake observer and the network-return recovery.
    func start(statusItem: NSStatusItem) {
        sync.configuration = client.configurationStatus
        if case .ready = sync.configuration {
            let signatures = currentSignatures()
            lastAccountSignature = signatures.account
            if let cached = cache?.load(querySignature: signatures.query, accountSignature: signatures.account) {
                sync.snapshot = cached
                sync.identity = IdentityPolicy.atLaunch(cachedDigest: cached.identityDigest)
            }
        }
        session.attach(statusItem: statusItem)
        connectivity.onReturn = { [weak self] in self?.networkReturned() }
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.didWake() }
        }
        refresh(trigger: .launch)
    }

    // MARK: - PopoverBackend

    func popoverInput() -> PopoverInput {
        PopoverInput(
            sync: sync, authKind: client.authKind, site: client.siteName,
            refreshMinutes: Defaults[.refreshRate], now: Date(), calendar: .current, locale: .current,
            markers: markers, moves: moves, hasUpdate: releaseURL != nil
        )
    }

    func perform(_ route: Route) -> Bool {
        switch route {
        case .settings(let focus):
            openSettings(focus)
            return true
        case .about:
            openAbout()
            return true
        default:
            guard let url = route.url(endpoints: client.endpoints, jql: client.jql) else {
                // An unusable site explains itself in the status line (STRUCTURE A4).
                logger.error("Invalid Jira configuration, cannot open \(String(describing: route), privacy: .public)")
                sync.lastFailure = .invalidConfiguration
                sync.standingRejection = .invalidConfiguration
                session.backendDidChange()
                return false
            }
            if case .issue(let key) = route { selfTouched.insert(key) }
            NSWorkspace.shared.open(url)
            return true
        }
    }

    func windowDidOpen() {
        windowOpen = true
        if let snapshot = sync.snapshot {
            markers = ChangeLedger.markers(current: snapshot.issues, baseline: snapshot.baseline, selfTouched: selfTouched)
            if let baseline = snapshot.baseline {
                sync.snapshot?.baseline = ChangeLedger.rebaseline(baseline, selfTouched: selfTouched, latest: snapshot.issues)
            }
        }
        selfTouched = []
        for (key, outcome) in moves {
            if case .succeeded = outcome { clearTransient(key) }
        }
        // Opening starts a refresh when the last attempt is older than 60 s (§2.7.1).
        if !sync.isRefreshing, (sync.lastAttemptAt.map { Date().timeIntervalSince($0) > 60 } ?? true) {
            refresh(trigger: .windowOpen)
        }
    }

    /// The marker baseline is the list as the window closes; markers clear; held failures that clear on
    /// close do (§2.7.4, §2.7.6).
    func windowDidClose() {
        windowOpen = false
        markers = [:]
        if let snapshot = sync.snapshot {
            sync.snapshot?.baseline = ChangeBaseline(issues: snapshot.issues)
            save()
        }
        moves = moves.filter { _, outcome in
            switch outcome {
            case .failed(.lostContact), .succeededRefreshFailed, .pending: true
            default: false
            }
        }
    }

    // MARK: - Refresh

    func refresh(trigger: RefreshTrigger) {
        sync.configuration = client.configurationStatus
        guard case .ready = sync.configuration else {
            // Sign-out (the credential removed in Settings) clears the snapshot and the cache (OD5).
            generation += 1
            sync = SyncState(identity: .checking(failures: 0), configuration: sync.configuration)
            markers = [:]
            moves = [:]
            cache?.clear()
            lastAccountSignature = nil
            session.backendDidChange(userInitiated: trigger.isUserInitiated)
            return
        }
        let signatures = currentSignatures()
        reconcile(signatures)

        // While Jira has asked JiraBar to slow down, no request is sent before its time (A41).
        if case .rateLimited(let retryAt)? = sync.lastFailure, retryAt > Date() {
            scheduleRateLimitRetry(at: retryAt)
            return
        }

        generation += 1
        let current = generation
        sync.isRefreshing = true
        sync.lastAttemptAt = Date()
        sync.lastAttemptUserInitiated = trigger.isUserInitiated
        connection.refreshStarted()
        session.backendDidChange()

        let instance = client.instanceType
        if instance == .cloud, IdentityPolicy.shouldProbe(sync.identity, isTryAgain: trigger == .tryAgain) {
            client.getMyself { [weak self] result in
                guard let self, current == self.generation else { return }
                let probe: IdentityProbeResult = switch result {
                case .success(let myself): SignedInIdentity.reading(myself: myself, instance: .cloud).map { .answered($0) } ?? .failed
                case .failure: .failed
                }
                self.search(current, trigger: trigger, signatures: signatures, cloudProbe: probe)
            }
        } else {
            search(current, trigger: trigger, signatures: signatures, cloudProbe: .notRun)
        }
    }

    private func search(_ current: Int, trigger: RefreshTrigger, signatures: Signatures, cloudProbe: IdentityProbeResult) {
        let instance = client.instanceType
        client.getIssuesByJql { [weak self] result in
            guard let self, current == self.generation else { return }
            switch result {
            case .success(let found):
                guard instance == .server else {
                    self.succeed(found, probe: cloudProbe, trigger: trigger, signatures: signatures)
                    return
                }
                switch SignedInIdentity.reading(serverUsernameHeader: found.usernameHeader) {
                case .anonymous:
                    self.fail(.signInRejected(.anonymous), body: nil, message: "Jira didn't accept your sign-in", trigger: trigger)
                case .identity(let identity):
                    self.succeed(found, probe: .answered(identity), trigger: trigger, signatures: signatures)
                case .absent:
                    let needsProbe = self.client.configuredServerUsername == nil
                        && IdentityPolicy.shouldProbe(self.sync.identity, isTryAgain: trigger == .tryAgain)
                    guard needsProbe else {
                        self.succeed(found, probe: self.sync.identity.isKnown ? .notRun : .headerAbsent, trigger: trigger, signatures: signatures)
                        return
                    }
                    self.client.getMyself { [weak self] myself in
                        guard let self, current == self.generation else { return }
                        let probe: IdentityProbeResult = switch myself {
                        case .success(let answer): SignedInIdentity.reading(myself: answer, instance: .server).map { .answered($0) } ?? .failed
                        case .failure(let error): (error as? JiraRequestFailure)?.statusCode == 401 ? .unauthorized : .failed
                        }
                        self.succeed(found, probe: probe, trigger: trigger, signatures: signatures)
                    }
                }
            case .failure(let error):
                let failure = JiraRequestFailure.syncFailure(error, instance: instance)
                self.fail(failure, body: (error as? JiraRequestFailure)?.body, message: error.localizedDescription, trigger: trigger)
            }
        }
    }

    private func succeed(_ found: JiraSearchResult, probe: IdentityProbeResult, trigger: RefreshTrigger, signatures: Signatures) {
        let instance = client.instanceType
        let records = (found.response.issues ?? []).map { IssueRecord(issue: $0, instance: instance) }
        let before = sync.identity
        let identity = IdentityPolicy.next(
            state: before, probe: probe, searchSucceeded: true,
            configuredUsername: client.configuredServerUsername, instance: instance
        )
        var baseline = sync.snapshot?.baseline
        if IdentityPolicy.identityChanged(from: before, to: identity) {
            // A different signed-in identity clears the cache (§6.4).
            cache?.clear()
            baseline = nil
            markers = [:]
            selfTouched = []
        }
        sync.snapshot = IssueSnapshot(
            issues: records, fetchedAt: Date(),
            isCapped: IssueCountTitle.isCapped(found.response, returned: records.count),
            totalMatching: found.response.total,
            querySignature: signatures.query, accountSignature: signatures.account,
            identityDigest: identity.digest, baseline: baseline
        )
        sync.identity = identity
        sync.isRefreshing = false
        sync.lastFailure = nil
        sync.standingRejection = nil
        retriedConnectivity = false
        notificationGate.recordSuccess()
        save()
        connection.refreshSucceeded(
            key: SavedSettings.load().key, query: DefaultQuery.effective(client.jql), count: records.count,
            isCapped: sync.snapshot?.isCapped ?? false, limit: ResultLimit.parse(client.maxResults)
        )

        // Outcomes that clear on a successful refresh, and moves waiting for it (§2.7.4, F14).
        moves = moves.filter { _, outcome in outcome != .succeededRefreshFailed && outcome != .failed(.lostContact) }
        for (key, target) in awaitingRefresh {
            if let issue = records.first(where: { $0.key == key }) {
                moves[key] = .succeeded(reportedStatus: issue.statusName, stillListed: true)
            } else {
                moves[key] = .succeeded(reportedStatus: target ?? "", stillListed: false)
            }
            if windowOpen { clearTransient(key) } else { moves[key] = nil }
        }
        awaitingRefresh = [:]
        session.backendDidChange(userInitiated: trigger.isUserInitiated)
    }

    private func fail(_ failure: SyncFailure, body: Data?, message: String, trigger: RefreshTrigger) {
        // A wake or network-return failure that is offline or unreachable is retried once, 15 s later,
        // before it is recorded (§2.7.3).
        if trigger.retriesConnectivityFailure, failure.isConnectivity, !retriedConnectivity {
            retriedConnectivity = true
            sync.isRefreshing = false
            session.backendDidChange()
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(15))
                self?.refresh(trigger: trigger)
            }
            return
        }
        sync.isRefreshing = false
        sync.lastFailure = failure
        if failure.needsAction { sync.standingRejection = failure }
        for key in awaitingRefresh.keys { moves[key] = .succeededRefreshFailed }
        awaitingRefresh = [:]
        connection.refreshFailed(CheckFailure(failure, body: body), key: SavedSettings.load().key, query: DefaultQuery.effective(client.jql))

        // The gate always records, so later timer refreshes don't repeat this message (§2.7.5).
        let gateAllows = notificationGate.shouldNotify(message: message, generation: generation)
        switch RefreshNotificationPolicy.decision(for: failure, trigger: trigger, windowOpen: windowOpen) {
        case .notify: sendNotification(body: message)
        case .gated: if gateAllows { sendNotification(body: message) }
        case .silent: break
        }
        if case .rateLimited(let retryAt) = failure { scheduleRateLimitRetry(at: retryAt) }
        session.backendDidChange(userInitiated: trigger.isUserInitiated)
    }

    private func scheduleRateLimitRetry(at date: Date) {
        rateLimitTask?.cancel()
        rateLimitTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(max(1, date.timeIntervalSinceNow)))
            guard !Task.isCancelled else { return }
            self?.refresh(trigger: .timer)
        }
    }

    // MARK: - Moves (§2.7.4)

    func move(issueKey key: String, transition: TransitionOption) {
        guard moves[key]?.isPending != true else { return }
        transientTasks[key]?.cancel()
        let target = transition.targetStatus
        moves[key] = .pending(target: target)
        session.backendDidChange()
        announce(key)
        client.transitionIssue(issueKey: key, to: transition.id) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success:
                self.selfTouched.insert(key)
                self.awaitingRefresh[key] = target
                if !self.windowOpen { sendNotification(title: "JiraBar", body: "Successfully transitioned issue") }
                self.refresh(trigger: .afterMove)
            case .failure(let error):
                let failure = JiraRequestFailure.moveFailure(error, instance: self.client.instanceType, target: target)
                self.moves[key] = .failed(failure)
                switch failure {
                case .signInRejected:
                    let rejection: SignInRejection = (error as? JiraRequestFailure)?.statusCode == 403 ? .refused : .unauthorized
                    self.sync.lastFailure = .signInRejected(rejection)
                    self.sync.standingRejection = .signInRejected(rejection)
                case .offline:
                    self.sync.lastFailure = .offline
                case .conflict, .notAccepted, .notFound:
                    self.refresh(trigger: .afterMove)
                case .needsFields, .lostContact:
                    break
                }
                if !self.windowOpen { sendNotification(body: error.localizedDescription) }
                self.session.backendDidChange()
                self.announce(key)
            }
        }
    }

    private func announce(_ key: String) {
        guard let outcome = moves[key] else { return }
        session.announce(PopoverCopy.moveAnnouncement(outcome, key: key, site: client.siteName, kind: client.authKind))
    }

    /// "Moved to {status}" and "It's no longer in your list" show for 4 s (§3).
    private func clearTransient(_ key: String) {
        transientTasks[key]?.cancel()
        transientTasks[key] = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled, let self else { return }
            if case .succeeded? = self.moves[key] { self.moves[key] = nil }
            self.session.backendDidChange()
        }
    }

    // MARK: - Wake and network return (§2.7.3)

    private func didWake() {
        connectivity.waitForSatisfiedPath { [weak self] satisfied in
            guard let self else { return }
            if satisfied {
                self.refresh(trigger: .wake)
            } else if self.sync.snapshot != nil || self.sync.lastFailure == nil {
                // Still no network after 60 s: offline, silently.
                self.sync.lastFailure = .offline
                self.session.backendDidChange()
            }
        }
    }

    private func networkReturned() {
        guard !sync.isRefreshing, let failure = sync.lastFailure, failure.isConnectivity else { return }
        refresh(trigger: .networkReturn)
    }

    // MARK: - Snapshot and signatures

    private struct Signatures {
        let query: String
        let account: String
    }

    private func currentSignatures() -> Signatures {
        let site = client.siteName
        return Signatures(
            query: IssueSnapshot.querySignature(instance: client.instanceType, site: site, jql: client.jql),
            account: IssueSnapshot.accountSignature(instance: client.instanceType, site: site, login: client.accountLogin)
        )
    }

    /// A changed query or account drops the snapshot and the cache; a changed account (a site or
    /// credential change) also resets the identity and discards its digest (§2.5, §6.4).
    private func reconcile(_ signatures: Signatures) {
        if let last = lastAccountSignature, last != signatures.account {
            sync.identity = IdentityPolicy.afterConfigurationChange()
            sync.standingRejection = nil
            sync.lastFailure = nil
            selfTouched = []
        }
        lastAccountSignature = signatures.account
        if let snapshot = sync.snapshot, !snapshot.isValid(querySignature: signatures.query, accountSignature: signatures.account) {
            sync.snapshot = nil
            markers = [:]
            cache?.clear()
        }
    }

    private func save() {
        guard let snapshot = sync.snapshot else { return }
        do {
            try cache?.save(snapshot)
        } catch {
            logger.error("Could not save the snapshot cache: \(error.localizedDescription, privacy: .public)")
        }
    }
}
