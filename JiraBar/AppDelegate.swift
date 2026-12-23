import Cocoa
import SwiftUI
import Foundation
import Defaults
import os

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "JiraBar", category: "AppDelegate")


@main
class AppDelegate: NSObject, NSApplicationDelegate {

    @Default(.refreshRate) var refreshRate

    /// Built on first use (the store at launch), so fixture mode never constructs it.
    lazy var jiraClient = JiraClient()
    /// The connection gate and the latest refreshes and checks, for Settings (settings DESIGN §2.6).
    /// Built with the store at launch: settings unchanged since an earlier run are trusted.
    lazy var connection = ConnectionMonitor(launchKey: SavedSettings.load().key)

    var statusBarItem: NSStatusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

    /// The issue window's data and refresh path (§6.4); `nil` in fixture and snapshot modes.
    var store: IssueStore?
    var timer: Timer? = nil

    var settingsWindowController: SettingsWindowController?
    var aboutWindow: NSWindow?

    #if DEBUG
    /// Set only when launched with `-JiraBarFixture <state>` (DESIGN §7.1).
    var fixtureSession: FixtureSession?
    #endif
    
    func applicationDidFinishLaunching(_ aNotification: Notification) {
        #if DEBUG
        if let snapshot = FixtureSnapshotOptions.parse(ProcessInfo.processInfo.arguments) {
            NSApp.setActivationPolicy(.accessory)
            switch snapshot {
            case .invalid(let message):
                FileHandle.standardError.write(Data((message + "\n").utf8))
                exit(FixtureSnapshotOptions.usageExitStatus)
            case .run(let options):
                Task { @MainActor in await FixtureSnapshot.run(options) }
            }
            return
        }
        if let command = FixtureLaunchOptions.parse(ProcessInfo.processInfo.arguments) {
            startFixtureMode(command)
            return
        }
        #endif
        NotificationCenter.default.addObserver(self, selector: #selector(AppDelegate.windowClosed), name: NSWindow.willCloseNotification, object: nil)
        NSApp.setActivationPolicy(.accessory)

        // The status item shows the needs-you count and opens the issue window; the old NSMenu is gone.
        let store = IssueStore(
            client: jiraClient,
            connection: connection,
            openSettings: { [weak self] focus in self?.openSettingsWindow(focus: focus) },
            openAbout: { [weak self] in self?.openAboutWindow(nil) }
        )
        self.store = store
        store.start(statusItem: statusBarItem)
        scheduleRefreshTimer(refreshNow: false)

        checkForUpdates()
    }

    func applicationWillTerminate(_ aNotification: Notification) {
        // Insert code here to tear down your application
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }

    /// Finder or Spotlight reopen always shows the reopen panel, never anchored to the status item
    /// (§2.1, D10).
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        #if DEBUG
        if let fixtureSession {
            fixtureSession.showReopenPanel()
            return false
        }
        #endif
        guard let store else { return true }
        store.session.showReopenPanel()
        return false
    }

}

extension AppDelegate {
    /// (Re)creates the repeating refresh timer. At launch the store has already started its first
    /// refresh; when the Settings window closes the refresh reads the saved values only and is never
    /// gated (OD-Q14).
    func scheduleRefreshTimer(refreshNow: Bool = true) {
        timer?.invalidate()
        let newTimer = Timer(timeInterval: RefreshInterval.seconds(forMinutes: refreshRate), repeats: true) { [weak self] _ in
            // The timer is added to the main run loop, so this always runs on the main thread.
            MainActor.assumeIsolated { self?.timerFired() }
        }
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
        if refreshNow { store?.refresh(trigger: .settingsClosed) }
    }

    /// While Settings is open, the timer skips a configuration no check or refresh has succeeded with
    /// (settings DESIGN §2.6). Closed, it always refreshes.
    private func timerFired() {
        guard connection.allowsTimerRefresh else {
            logger.debug("Skipping timer refresh: Settings is open with unchecked settings")
            return
        }
        store?.refresh(trigger: .timer)
    }

    /// Opens Settings, or brings the open window forward (P13), focusing `focus` when a remedy asks.
    func openSettingsWindow(focus: SettingsFocus?) {
        logger.debug("Open settings window")
        if let existing = settingsWindowController {
            existing.present(focus: focus)
            return
        }
        let controller = SettingsWindowController(model: SettingsModel(connection: connection, focus: focus))
        settingsWindowController = controller
        controller.showWindow(self)
        controller.present(focus: nil)
    }
    
    @objc
    func openAboutWindow(_ sender: Any?) {
        logger.debug("Open about window")
        if let existing = aboutWindow {
            existing.makeKeyAndOrderFront(nil)
            NSApplication.shared.activate(ignoringOtherApps: true)
            return
        }
        let contentView = AboutView()
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 240, height: 340),
            styleMask: [.closable, .titled],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        aboutWindow = window
        
        window.title = "About"
        window.contentView = NSHostingView(rootView: contentView)
        window.makeKeyAndOrderFront(nil)
        window.styleMask.remove(.resizable)
        
        // allow the preference window can be focused automatically when opened
        NSApplication.shared.activate(ignoringOtherApps: true)
        
        let controller = NSWindowController(window: window)
        controller.showWindow(self)
        
        window.center()
        window.orderFrontRegardless()
    }
    
    @objc
    func windowClosed(notification: NSNotification) {
        guard let window = notification.object as? NSWindow else { return }
        if window === settingsWindowController?.window {
            // Forget the closed window and its drafts so the next open builds a fresh one, then refresh
            // with the saved values only (P2, OD-Q14).
            settingsWindowController = nil
            connection.isSettingsOpen = false
            scheduleRefreshTimer()
        } else if window === aboutWindow {
            aboutWindow = nil
        }
    }
    
    @objc
    func checkForUpdates() {
        guard let currentVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else {
            logger.error("CFBundleShortVersionString missing, skipping update check")
            return
        }
        GithubClient().getLatestRelease { latestRelease in
            if let latestRelease = latestRelease,
               VersionComparator.isNewer(latestTag: latestRelease.tagName, than: currentVersion) {
                // "New version available" shows last in the window, the gear menu and the secondary menu.
                self.store?.releaseURL = URL(string: latestRelease.htmlUrl)
            }
        }
    }
}

#if DEBUG
extension AppDelegate {
    /// Fixture mode replaces the refresh path: no `JiraClient`, Keychain, cache, notification, timer or
    /// update check. Without the argument this is never reached and the app behaves as before.
    private func startFixtureMode(_ command: FixtureLaunchOptions.Command) {
        switch command {
        case .list:
            print(FixtureLaunchOptions.catalogueListing, terminator: "")
            exit(0)
        case .unknown(let name):
            let message = "Unknown fixture \"\(name)\". Fixtures:\n" + FixtureLaunchOptions.catalogueListing
            FileHandle.standardError.write(Data(message.utf8))
            exit(FixtureLaunchOptions.unknownFixtureExitStatus)
        case .run(let options):
            NSApp.setActivationPolicy(.accessory)
            switch options.appearance {
            case .light?: NSApp.appearance = NSAppearance(named: .aqua)
            case .dark?: NSApp.appearance = NSAppearance(named: .darkAqua)
            case nil: break
            }
            let session = FixtureSession(options: options)
            fixtureSession = session
            session.start(statusItem: statusBarItem)
        }
    }
}
#endif
