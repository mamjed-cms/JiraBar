import AppKit

/// The three AppKit menus of the window (§2.1, §2.2 order 6, §2.6). Each item that has a key in the
/// window shows that key equivalent.
@MainActor
enum PopoverMenus {
    struct Commands {
        var refresh: () -> Void
        var openSettings: () -> Void
        var openSearchResults: () -> Void
        var createIssue: () -> Void
        var openHelp: () -> Void
        var openAbout: () -> Void
        var quit: () -> Void
        /// Present only when a newer release exists; always the last item.
        var openRelease: (() -> Void)?
    }

    /// E7: Jira's transitions in Jira's order. Nothing is highlighted until ↓ or ↑ (A20).
    static func move(_ transitions: [TransitionOption], choose: @escaping (TransitionOption) -> Void) -> NSMenu {
        let menu = NSMenu(title: "Move to")
        menu.autoenablesItems = false
        for transition in transitions {
            menu.addItem(ClosureMenuItem(transition.name) { choose(transition) })
        }
        return menu
    }

    /// C3: Open search results · Create issue · JiraBar Help · About JiraBar · Quit JiraBar · update.
    static func more(_ commands: Commands) -> NSMenu {
        let menu = NSMenu(title: "More")
        menu.autoenablesItems = false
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
        let menu = NSMenu(title: "JiraBar")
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
