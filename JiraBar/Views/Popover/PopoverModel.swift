import AppKit

/// What the issue window's views read and call. Phase 1: `FixtureSession` (DEBUG). Phase 2: the store
/// that runs real refreshes. Views never build copy or decide state; they render `summary`.
@MainActor
protocol PopoverModel: AnyObject, Observable {
    var summary: PopoverSummary { get }
    var findText: String { get set }
    var selection: RowID? { get set }
    /// Computed when the window opens and held while it is open (§2.1 Size).
    var contentHeight: Double { get }
    var releaseURL: URL? { get }
    /// A brief notice shown at the window's foot, or `nil`. Phase 1 fixtures use it for actions the
    /// prototype cannot perform; the default is none.
    var notice: String? { get }
    /// AppKit views the menus pop up from (E7, C3) and the find field that holds focus.
    var anchors: PopoverAnchors { get }

    func perform(_ command: PopoverCommand)
    /// Double-click on a row, or "Open in Jira" in its context menu.
    func open(_ row: RowID)
    /// A transition chosen from a row's context menu: the row is selected first (F3).
    func chooseTransition(_ transition: TransitionOption, forIssue key: String)
    /// E7 click, or → from the list or an empty find field.
    func showMoveMenu()
    /// C3 click, or ⇧⌘M.
    func showMoreMenu()
}

/// Weak references to the AppKit views that menus pop up from, registered by `MenuAnchorView`.
@MainActor
final class PopoverAnchors {
    weak var move: NSView?
    weak var more: NSView?
    weak var find: NSSearchField?
}

extension PopoverModel {
    var notice: String? { nil }
}
