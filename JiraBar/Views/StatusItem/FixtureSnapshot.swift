#if DEBUG
import AppKit
import SwiftUI

/// DEBUG snapshot mode: `-JiraBarSnapshot <outputDir> [-JiraBarFixture <state>|all]`.
///
/// Renders the popover root view for each fixture in light and dark, offscreen, at 2x and the spec's
/// window width, writes `<state>-light.png` and `<state>-dark.png`, prints one line per file and exits 0.
/// It reads no Keychain, makes no network request and needs no Screen Recording permission: the views
/// are drawn into a bitmap by AppKit itself, not captured from the screen. Arguments come from
/// `ProcessInfo` only, never `UserDefaults`.
struct FixtureSnapshotOptions: Equatable {
    static let snapshotArgument = "-JiraBarSnapshot"
    /// `EX_USAGE`.
    static let usageExitStatus: Int32 = 64

    var outputDirectory: URL
    var fixtures: [PreviewFixture]

    enum Command: Equatable {
        case run(FixtureSnapshotOptions)
        case invalid(String)
    }

    /// `nil` when `-JiraBarSnapshot` is absent.
    static func parse(_ arguments: [String]) -> Command? {
        guard let index = arguments.firstIndex(of: snapshotArgument) else { return nil }
        guard let directory = value(after: index, in: arguments) else {
            return .invalid("\(snapshotArgument) needs an output directory.")
        }
        var fixtures = PreviewFixture.allCases
        if let fixtureIndex = arguments.firstIndex(of: FixtureLaunchOptions.fixtureArgument) {
            let name = value(after: fixtureIndex, in: arguments) ?? ""
            if name != "all" {
                guard let fixture = PreviewFixture(rawValue: name) else {
                    return .invalid("Unknown fixture \"\(name)\". Fixtures:\n" + FixtureLaunchOptions.catalogueListing)
                }
                fixtures = [fixture]
            }
        }
        return .run(FixtureSnapshotOptions(outputDirectory: URL(fileURLWithPath: directory, isDirectory: true), fixtures: fixtures))
    }

    private static func value(after index: Int, in arguments: [String]) -> String? {
        let next = arguments.index(after: index)
        guard next < arguments.endIndex else { return nil }
        let value = arguments[next]
        return value.hasPrefix("-") ? nil : value
    }
}

@MainActor
enum FixtureSnapshot {
    private static let scale = 2
    /// Fixed so the window height, which the spec derives from the screen, is the same on every machine.
    private static let visibleScreenHeight = 900.0

    /// Renders every requested fixture, prints one line per file and exits the process.
    static func run(_ options: FixtureSnapshotOptions) async -> Never {
        do {
            try FileManager.default.createDirectory(at: options.outputDirectory, withIntermediateDirectories: true)
        } catch {
            fail("Cannot create \(options.outputDirectory.path): \(error.localizedDescription)")
        }
        for fixture in options.fixtures {
            for (suffix, appearanceName) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
                let file = options.outputDirectory.appendingPathComponent("\(fixture.rawValue)-\(suffix).png")
                guard let png = await render(fixture, appearance: NSAppearance(named: appearanceName)) else {
                    fail("Could not render \(fixture.rawValue) (\(suffix)).")
                }
                do {
                    try png.write(to: file)
                } catch {
                    fail("Cannot write \(file.path): \(error.localizedDescription)")
                }
                print(file.path)
            }
        }
        fflush(stdout)
        exit(0)
    }

    private static func fail(_ message: String) -> Never {
        FileHandle.standardError.write(Data((message + "\n").utf8))
        exit(1)
    }

    private static func render(_ fixture: PreviewFixture, appearance: NSAppearance?) async -> Data? {
        let backend = FixtureSession(options: FixtureLaunchOptions(fixture: fixture))
        defer { withExtendedLifetime(backend) {} }
        let session: PopoverSession = backend.session
        let size = session.windowWillOpen(visibleScreenHeight: visibleScreenHeight)
        let frame = NSRect(origin: .zero, size: size)

        let hosting = NSHostingView(rootView: PopoverRootView(model: session))
        hosting.frame = frame
        // The real window sits on the popover material; offscreen there is nothing behind it to blur,
        // so the window background colour stands in for it.
        let backdrop = SnapshotBackdropView(frame: frame)
        backdrop.addSubview(hosting)

        // The list is a table view that loads its rows only inside a window that is on the window list,
        // so the window is ordered in far outside every display: nothing shows and nothing is captured
        // from the screen.
        let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = appearance
        window.contentView = backdrop
        window.setFrameOrigin(NSPoint(x: -40_000, y: -40_000))
        window.orderFrontRegardless()
        // Let SwiftUI finish its first update and the table view load its rows.
        for _ in 0..<4 {
            try? await Task.sleep(for: .milliseconds(100))
            backdrop.layoutSubtreeIfNeeded()
            window.displayIfNeeded()
            CATransaction.flush()
        }

        let png = Self.png(of: backdrop, size: size, appearance: appearance)
        window.orderOut(nil)
        window.contentView = nil
        return png
    }

    /// Draws the view into a 2x bitmap. A SwiftUI `List` is an `NSScrollView` whose table paints an opaque
    /// white sheet when it is drawn as part of its parent (its edge effect has nothing to blur
    /// offscreen), so the scroll views are left out of the parent pass and each table row, which draws
    /// correctly by itself, is drawn into place afterwards.
    private static func png(of view: NSView, size: NSSize, appearance: NSAppearance?) -> Data? {
        guard let content = makeRep(size), let output = makeRep(size) else { return nil }

        let scrollViews = descendants(of: view).compactMap { $0 as? NSScrollView }
        // SwiftUI wraps each scroll view in a host view; hidden, it leaves its area transparent.
        let hosts = scrollViews.compactMap(\.superview)
        (appearance ?? NSApp.effectiveAppearance).performAsCurrentDrawingAppearance {
            for host in hosts { host.isHidden = true }
            view.cacheDisplay(in: view.bounds, to: content)
            for host in hosts { host.isHidden = false }

            guard let context = NSGraphicsContext(bitmapImageRep: output) else { return }
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = context
            NSColor.windowBackgroundColor.setFill()
            NSRect(origin: .zero, size: size).fill()
            composite(content, in: NSRect(origin: .zero, size: size))
            for scrollView in scrollViews {
                NSGraphicsContext.saveGraphicsState()
                // Rows stop below the header's bar (and above any bottom bar), which belong to the parent pass.
                var visible = scrollView.convert(scrollView.bounds, to: view)
                let insets = scrollView.contentInsets
                visible.origin.y += view.isFlipped ? insets.top : insets.bottom
                visible.size.height -= insets.top + insets.bottom
                NSBezierPath(rect: visible).addClip()
                let tableRows = descendants(of: scrollView).filter { String(describing: type(of: $0)).hasSuffix("TableRowView") }
                if tableRows.isEmpty {
                    // A SwiftUI scroll view (the issue list): its clip view draws the visible content.
                    let clip = scrollView.contentView
                    if let clipRep = clip.bitmapImageRepForCachingDisplay(in: clip.bounds) {
                        clip.cacheDisplay(in: clip.bounds, to: clipRep)
                        composite(clipRep, in: clip.convert(clip.bounds, to: view))
                    }
                }
                for row in tableRows {
                    // An unselected row paints an opaque white fill offscreen where the window shows through
                    // live, so only its contents are drawn; a selected row also needs its highlight.
                    let parts = (row as? NSTableRowView)?.isSelected == true ? [row] : row.subviews
                    for part in parts {
                        guard let partRep = part.bitmapImageRepForCachingDisplay(in: part.bounds) else { continue }
                        part.cacheDisplay(in: part.bounds, to: partRep)
                        composite(partRep, in: part.convert(part.bounds, to: view))
                    }
                }
                NSGraphicsContext.restoreGraphicsState()
            }
            NSGraphicsContext.restoreGraphicsState()
        }
        return output.representation(using: .png, properties: [:])
    }

    /// `NSImageRep.draw(in:)` copies, which would erase what is under a transparent area; this composites.
    private static func composite(_ rep: NSBitmapImageRep, in rect: NSRect) {
        let image = NSImage(size: rep.size)
        image.addRepresentation(rep)
        image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1)
    }

    private static func makeRep(_ size: NSSize) -> NSBitmapImageRep? {
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(size.width) * scale,
            pixelsHigh: Int(size.height) * scale,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )
        rep?.size = size
        return rep
    }

    private static func descendants(of view: NSView) -> [NSView] {
        view.subviews.flatMap { [$0] + descendants(of: $0) }
    }
}

/// Fills with the window background in the view's own appearance.
private final class SnapshotBackdropView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        NSColor.windowBackgroundColor.setFill()
        dirtyRect.fill()
    }
}
#endif
