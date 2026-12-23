import Cocoa
import SwiftUI
import Foundation
import Defaults
import os

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "JiraBar", category: "AppDelegate")


@main
class AppDelegate: NSObject, NSApplicationDelegate {

    @Default(.refreshRate) var refreshRate
    @Default(.jql) var jql

    /// Built on first use (the first refresh at launch), so fixture mode never constructs it.
    lazy var jiraClient = JiraClient()

    var statusBarItem: NSStatusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let menu: NSMenu = NSMenu()

    var timer: Timer? = nil
    /// True once a refresh has succeeded; until then a failed refresh shows the empty ("0") state.
    var hasLoadedOnce = false
    /// Release page of a newer version, set when the launch update check finds one.
    var latestReleaseURL: URL?
    /// Incremented on every refresh; identifies which refresh a completion belongs to.
    var refreshGeneration = 0
    /// Throttles error notifications from background refreshes.
    var notificationGate = NotificationGate()
    
    var preferencesWindow: NSWindow?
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
        guard let statusButton = statusBarItem.button else { return }
        let icon = NSImage(named: "mark-gradient-white-jira")
        icon?.size = NSSize(width: 18, height: 18)
        icon?.isTemplate = true
        statusButton.image = icon
        statusButton.imagePosition = NSControl.ImagePosition.imageLeft
        
        statusBarItem.menu = menu
        
        scheduleRefreshTimer()
        
        NSApp.setActivationPolicy(.accessory)
        
        checkForUpdates()
    }

    func applicationWillTerminate(_ aNotification: Notification) {
        // Insert code here to tear down your application
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }

}

extension AppDelegate {
    /// (Re)creates the repeating refresh timer and fires it once immediately.
    /// Called at launch and when the Preferences window closes.
    func scheduleRefreshTimer() {
        timer?.invalidate()
        let newTimer = Timer(timeInterval: RefreshInterval.seconds(forMinutes: refreshRate), repeats: true) { [weak self] _ in
            // The timer is added to the main run loop, so this always runs on the main thread.
            MainActor.assumeIsolated { self?.refreshMenu() }
        }
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
        newTimer.fire()
    }
    
    /// The "Refresh" menu item: a user-initiated refresh always reports a failure.
    @objc
    func manualRefresh(_ sender: Any?) {
        refreshMenu(userInitiated: true)
    }

    func refreshMenu(userInitiated: Bool = false) {
        logger.debug("Refreshing menu")
        refreshGeneration += 1
        let generation = refreshGeneration
        
        jiraClient.getIssuesByJql() { result in
            // A newer refresh has started; its result will replace the menu, so drop this one.
            guard generation == self.refreshGeneration else {
                logger.debug("Dropping stale refresh result")
                return
            }
            let response: JiraResponse
            switch result {
            case .success(let resp):
                response = resp
                self.hasLoadedOnce = true
                self.notificationGate.recordSuccess()
            case .failure(let error):
                // Always record in the gate so later timer refreshes don't repeat this message.
                let gateAllows = self.notificationGate.shouldNotify(message: error.localizedDescription, generation: generation)
                if gateAllows || userInitiated {
                    sendNotification(body: error.localizedDescription)
                }
                // Keep the previous menu and count; only the very first failed load shows an empty menu.
                if self.hasLoadedOnce { return }
                response = JiraResponse()
            }
            
            self.statusBarItem.button?.title = response.issues == nil ? String(0) : IssueCountTitle.title(for: response)
            self.menu.items = self.makeMenuItems(for: response)
        }
    }
    
    private func makeUpdateItem() -> NSMenuItem? {
        guard let url = latestReleaseURL else { return nil }
        let item = NSMenuItem(title: "New version available", action: #selector(self.openLink), keyEquivalent: "")
        item.representedObject = url
        return item
    }
    
    /// Builds the complete list of menu items off-screen so the visible menu is replaced in one step.
    private func makeMenuItems(for resp: JiraResponse) -> [NSMenuItem] {
        var items: [NSMenuItem] = []
        
        if let issues = resp.issues {
            let issuesByStatus = Dictionary(grouping: issues) { $0.fields.status.name }
                .sorted { $0.key < $1.key }
            
            for (status, issuess) in issuesByStatus {
                items.append(.separator())
                items.append(NSMenuItem(title: status, action: nil, keyEquivalent: ""))
                
                for issue in issuess {
                    let issueItem = NSMenuItem(title: "", action: #selector(self.openLink), keyEquivalent: "")
                    
                    let issueItemTitle = NSMutableAttributedString(string: "")
                        .appendString(string: issue.fields.summary.trunc(length: 50))
                        .appendNewLine()
                        .appendIcon(iconName: "hash", color: NSColor.gray)
                        .appendString(string: issue.key, color: NSColor.secondaryLabelColor)
                        .appendSeparator()
                        .appendIcon(iconName: "project", color: NSColor.gray)
                        .appendString(string: issue.fields.assignee?.displayName ?? "Unassigned", color: NSColor.secondaryLabelColor)
                        .appendSeparator()
                        .appendString(string: issue.fields.issuetype.name, color: NSColor.secondaryLabelColor)
                    
                    issueItem.attributedTitle = issueItemTitle
                    issueItem.setAccessibilityLabel("\(issue.key), \(issue.fields.summary), \(issue.fields.assignee?.displayName ?? "Unassigned"), \(issue.fields.issuetype.name)")
                    if issue.fields.summary.count > 50 {
                        issueItem.toolTip = issue.fields.summary
                    }
                    issueItem.representedObject = self.jiraClient.endpoints.browseURL(issueKey: issue.key)
                    
                    if let transitions = issue.transitions, !transitions.isEmpty {
                        let transitionsMenu = NSMenu()
                        issueItem.submenu = transitionsMenu
                        let header = NSMenuItem(title: "Transition to...", action: nil, keyEquivalent: "")
                        transitionsMenu.addItem(header)
                        for transition in transitions {
                            let transitionItem = NSMenuItem(title: transition.name, action: #selector(self.transitionIssue), keyEquivalent: "")
                            transitionItem.representedObject = [issue.key, transition.id]
                            transitionsMenu.addItem(transitionItem)
                        }
                    }
                    
                    items.append(issueItem)
                }
            }
        }
        
        items.append(.separator())
        let refreshItem = NSMenuItem(title: "Refresh", action: #selector(self.manualRefresh(_:)), keyEquivalent: "")
        refreshItem.image = NSImage(systemSymbolName: "arrow.clockwise", accessibilityDescription: "Refresh")
        items.append(refreshItem)
        
        let openSearchResultsItem = NSMenuItem(title: "Open Search results", action: #selector(self.openSearchResults), keyEquivalent: "")
        openSearchResultsItem.image = NSImage(systemSymbolName: "magnifyingglass", accessibilityDescription: "Open Search results")
        items.append(openSearchResultsItem)
        
        let createNewItem = NSMenuItem(title: "Create issue", action: #selector(self.openCreateNewIssue), keyEquivalent: "")
        createNewItem.image = NSImage(systemSymbolName: "plus", accessibilityDescription: "Create issue")
        items.append(createNewItem)
        
        items.append(.separator())
        items.append(NSMenuItem(title: "Preferences...", action: #selector(self.openPreferencesWindow), keyEquivalent: ","))
        items.append(NSMenuItem(title: "About JiraBar", action: #selector(self.openAboutWindow), keyEquivalent: ""))
        items.append(NSMenuItem(title: "Quit", action: #selector(self.quit), keyEquivalent: ""))
        
        if let updateItem = makeUpdateItem() {
            items.append(updateItem)
        }
        
        return items
    }
    
    
    @objc
    func transitionIssue(_ sender: NSMenuItem) {
        guard let issueKeyAndTo = sender.representedObject as? [String], issueKeyAndTo.count == 2 else {
            logger.error("Transition menu item has unexpected payload")
            return
        }
        
        jiraClient.transitionIssue(issueKey: issueKeyAndTo[0], to: issueKeyAndTo[1]) {
            logger.debug("Refreshing after transition")
            self.refreshMenu()
        }
    }
    
    @objc
    func openSearchResults() {
        guard let url = jiraClient.endpoints.searchResultsURL(jql: DefaultQuery.effective(jql)) else {
            logger.error("Invalid Jira configuration, cannot open search results")
            sendNotification(body: "Invalid Jira configuration")
            return
        }
        NSWorkspace.shared.open(url)
    }
    
    @objc
    func openCreateNewIssue() {
        guard let url = jiraClient.endpoints.createIssueURL else {
            logger.error("Invalid Jira configuration, cannot open create issue page")
            sendNotification(body: "Invalid Jira configuration")
            return
        }
        NSWorkspace.shared.open(url)
    }
    
    @objc
    func openLink(_ sender: NSMenuItem) {
        guard let url = sender.representedObject as? URL else {
            logger.error("Menu item has no URL to open")
            return
        }
        NSWorkspace.shared.open(url)
    }
    
    @objc
    func openPreferencesWindow(_ sender: Any?) {
        logger.debug("Open preferences window")
        if let existing = preferencesWindow {
            existing.makeKeyAndOrderFront(nil)
            NSApplication.shared.activate(ignoringOtherApps: true)
            return
        }
        let contentView = PreferencesView()
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 100, height: 100),
            styleMask: [.closable, .titled],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        preferencesWindow = window
        
        window.title = "Preferences"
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
    func quit(_ sender: Any?) {
        logger.debug("User click Quit")
        NSApplication.shared.terminate(self)
    }
    
    @objc
    func windowClosed(notification: NSNotification) {
        guard let window = notification.object as? NSWindow else { return }
        if window === preferencesWindow {
            // Forget the closed window so the next open builds a fresh one, as before.
            preferencesWindow = nil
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
            if let latestRelease = latestRelease {
                if VersionComparator.isNewer(latestTag: latestRelease.tagName, than: currentVersion) {
                    self.latestReleaseURL = URL(string: latestRelease.htmlUrl)
                    // If a menu was already built, append the item now (every rebuild adds it itself).
                    if !self.menu.items.isEmpty, !self.menu.items.contains(where: { $0.title == "New version available" }),
                       let updateItem = self.makeUpdateItem() {
                        self.menu.addItem(updateItem)
                    }
                }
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

    /// Finder or Spotlight reopen shows the reopen panel, in fixture mode only (§7.1); the real path waits
    /// for phase 2 and keeps the default behaviour.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        guard let fixtureSession else { return true }
        fixtureSession.showReopenPanel()
        return false
    }
}
#endif
