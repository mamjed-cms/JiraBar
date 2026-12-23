import Foundation
import Testing

/// Background offline is silent; a user-clicked Refresh always notifies; NotificationGate decides
/// the rest while the window is closed (§2.7.5, OD8).
struct RefreshNotificationPolicyTests {
    private let background: [RefreshTrigger] = [.launch, .timer, .wake, .networkReturn, .windowOpen, .afterMove, .settingsClosed]

    @Test func backgroundOfflineNeverNotifies() {
        for trigger in background {
            #expect(RefreshNotificationPolicy.decision(for: .offline, trigger: trigger, windowOpen: false) == .silent)
            #expect(RefreshNotificationPolicy.decision(for: .offline, trigger: trigger, windowOpen: true) == .silent)
        }
    }

    @Test(arguments: [RefreshTrigger.userInitiated, .tryAgain])
    func aUserRefreshAlwaysNotifies(trigger: RefreshTrigger) {
        for failure: SyncFailure in [.offline, .hostUnreachable, .server(code: 503), .signInRejected(.unauthorized)] {
            #expect(RefreshNotificationPolicy.decision(for: failure, trigger: trigger, windowOpen: true) == .notify)
            #expect(RefreshNotificationPolicy.decision(for: failure, trigger: trigger, windowOpen: false) == .notify)
        }
    }

    @Test func otherBackgroundFailuresShowInPlaceOrGoThroughTheGate() {
        let failure = SyncFailure.server(code: 502)
        #expect(RefreshNotificationPolicy.decision(for: failure, trigger: .timer, windowOpen: true) == .silent)
        #expect(RefreshNotificationPolicy.decision(for: failure, trigger: .timer, windowOpen: false) == .gated)
        let limited = SyncFailure.rateLimited(retryAt: .now)
        #expect(RefreshNotificationPolicy.decision(for: limited, trigger: .wake, windowOpen: false) == .gated)
    }

    @Test func onlyWakeAndNetworkReturnRetryAConnectivityFailure() {
        #expect(RefreshTrigger.wake.retriesConnectivityFailure)
        #expect(RefreshTrigger.networkReturn.retriesConnectivityFailure)
        #expect(!RefreshTrigger.timer.retriesConnectivityFailure)
        #expect(!RefreshTrigger.userInitiated.retriesConnectivityFailure)
    }
}
