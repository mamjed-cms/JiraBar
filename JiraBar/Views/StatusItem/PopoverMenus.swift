import AppKit

/// The AppKit menus of the window (§2.1, §2.2 order 1, §2.6). Each item that has a key in the window
/// shows that key equivalent.
@MainActor
enum PopoverMenus {
    struct Commands {
        var refresh: () -> Void
        var openSettings: () -> Void
        /// `nil` in the no-list states: the item shows disabled.
        var find: (() -> Void)?
        var openSearchResults: () -> Void
        var createIssue: () -> Void
        var openHelp: () -> Void
        var openAbout: () -> Void
        var quit: () -> Void
        /// Present only when a newer release exists; always the last item (§8 Q12).
        var openRelease: (() -> Void)?
    }

    /// E7: Jira's transitions in Jira's order. Nothing is highlighted until ↓ or ↑ (A20).
    static func move(_ transitions: [TransitionOption], choose: @escaping (TransitionOption) -> Void) -> NSMenu {
        let menu = NSMenu(title: PopoverCopy.moveSubmenu)
        menu.autoenablesItems = false
        for transition in transitions {
            menu.addItem(ClosureMenuItem(transition.name) { choose(transition) })
        }
        return menu
    }

    /// C3: Refresh · Settings… · Find · Open search results · Create issue · JiraBar Help · About JiraBar
    /// · Quit JiraBar · New version available (last, only when present; owner decision Q12).
    static func gear(_ commands: Commands) -> NSMenu {
        let menu = NSMenu(title: PopoverCopy.gear)
        menu.autoenablesItems = false
        menu.addItem(ClosureMenuItem(PopoverCopy.refresh, keyEquivalent: "r", handler: commands.refresh))
        menu.addItem(ClosureMenuItem(PopoverCopy.settingsMenuItem, keyEquivalent: ",", handler: commands.openSettings))
        let find = ClosureMenuItem(PopoverCopy.find, keyEquivalent: "f", handler: commands.find ?? {})
        find.isEnabled = commands.find != nil
        menu.addItem(find)
        menu.addItem(.separator())
        menu.addItem(ClosureMenuItem(PopoverCopy.openSearchResults, handler: commands.openSearchResults))
        menu.addItem(ClosureMenuItem(PopoverCopy.createIssue, handler: commands.createIssue))
        menu.addItem(.separator())
        menu.addItem(ClosureMenuItem(PopoverCopy.help, keyEquivalent: "?", handler: commands.openHelp))
        menu.addItem(ClosureMenuItem(PopoverCopy.about, handler: commands.openAbout))
        menu.addItem(.separator())
        menu.addItem(ClosureMenuItem(PopoverCopy.quit, keyEquivalent: "q", handler: commands.quit))
        if let openRelease = commands.openRelease {
            menu.addItem(ClosureMenuItem(PopoverCopy.updateAvailable, handler: openRelease))
        }
        return menu
    }

    /// Secondary click or Control-click on the status item: the short command list.
    static func secondary(_ commands: Commands) -> NSMenu {
        let menu = NSMenu(title: PopoverCopy.windowTitle)
        menu.autoenablesItems = false
        menu.addItem(ClosureMenuItem(PopoverCopy.refresh, keyEquivalent: "r", handler: commands.refresh))
        menu.addItem(ClosureMenuItem(PopoverCopy.settingsMenuItem, keyEquivalent: ",", handler: commands.openSettings))
        menu.addItem(.separator())
        menu.addItem(ClosureMenuItem(PopoverCopy.help, keyEquivalent: "?", handler: commands.openHelp))
        menu.addItem(ClosureMenuItem(PopoverCopy.about, handler: commands.openAbout))
        menu.addItem(ClosureMenuItem(PopoverCopy.quit, keyEquivalent: "q", handler: commands.quit))
        if let openRelease = commands.openRelease {
            menu.addItem(ClosureMenuItem(PopoverCopy.updateAvailable, handler: openRelease))
        }
        return menu
    }
}
