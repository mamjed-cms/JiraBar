import AppKit

/// What the issue window's views read and call. `PopoverSession` conforms, for the real store and for
/// DEBUG fixtures alike. Views never build copy or decide state; they render `summary`.
@MainActor
protocol PopoverModel: AnyObject, Observable {
    var summary: PopoverSummary { get }
    var findText: String { get set }
    var selection: RowID? { get set }
    /// Computed when the window opens and held while it is open (§2.1 Size).
    var contentHeight: Double { get }
    var releaseURL: URL? { get }
    /// A brief notice in the footnote row at the window's foot, or `nil`.
    var notice: String? { get }
    /// AppKit views the menus pop up from (E7, C3) and the find field.
    var anchors: PopoverAnchors { get }

    func perform(_ command: PopoverCommand)
    /// Double-click on a row, or "Open in Jira" in its context menu.
    func open(_ row: RowID)
    /// A click on a row or a done-stage title, with the event's click count: the first click selects
    /// (and toggles a title); the second click of a double-click opens what the first one selected.
    func click(_ row: RowID, count: Int)
    /// A transition chosen from a row's context menu: the row is selected first (F3).
    func chooseTransition(_ transition: TransitionOption, forIssue key: String)
    /// E7 click, or → from the list or an empty find field.
    func showMoveMenu()
    /// C3 click, or ⇧⌘M.
    func showGearMenu()
}

/// Weak references to the AppKit views that menus pop up from, registered by `MenuAnchorView`, and
/// the find field the window focuses when find opens.
@MainActor
final class PopoverAnchors {
    weak var move: NSView?
    weak var gear: NSView?
    weak var find: NSSearchField?

    /// Makes the find field first responder. With `selectAll`, its text is selected (⌘F while open);
    /// otherwise the insertion point goes to the end, so a typed seed is kept (§2.7.10).
    @discardableResult
    func focusFind(selectAll: Bool) -> Bool {
        guard let field = find, let window = field.window else { return false }
        guard window.makeFirstResponder(field) else { return false }
        let length = field.stringValue.utf16.count
        field.currentEditor()?.selectedRange = selectAll ? NSRange(location: 0, length: length) : NSRange(location: length, length: 0)
        return true
    }

    /// Whether the find field holds the keyboard focus (its field editor is first responder).
    var isFindFocused: Bool {
        guard let field = find, let editor = field.window?.firstResponder as? NSText else { return false }
        return editor.delegate === field
    }
}
