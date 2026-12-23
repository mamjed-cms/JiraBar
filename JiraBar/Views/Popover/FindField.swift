import SwiftUI

/// E5: the system search field (rounded border, leading magnifying glass, clear button when non-empty),
/// in the anchor's place and only while find is open (OD-V2). Arrow keys, Return and Esc are routed by
/// the window's key monitor, so typing never leaves the field. It takes focus as soon as it is in the
/// window, with the insertion point after a typed seed.
struct FindField: NSViewRepresentable {
    @Binding var text: String
    let anchors: PopoverAnchors

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    func makeNSView(context: Context) -> NSSearchField {
        let field = NSSearchField()
        field.placeholderString = PopoverCopy.findPrompt
        field.sendsSearchStringImmediately = true
        field.sendsWholeSearchString = false
        field.delegate = context.coordinator
        field.setAccessibilityLabel(PopoverCopy.findPrompt)
        field.stringValue = text
        anchors.find = field
        let anchors = anchors
        Task { @MainActor in
            // The field joins the window after this update; focus it then (SwiftUI focus is asynchronous).
            for _ in 0..<10 {
                if anchors.focusFind(selectAll: false) { return }
                try? await Task.sleep(for: .milliseconds(16))
            }
        }
        return field
    }

    func updateNSView(_ field: NSSearchField, context: Context) {
        context.coordinator.text = $text
        if field.stringValue != text {
            field.stringValue = text
            if let editor = field.currentEditor() {
                editor.selectedRange = NSRange(location: text.utf16.count, length: 0)
            }
        }
        anchors.find = field
    }

    @MainActor
    final class Coordinator: NSObject, NSSearchFieldDelegate {
        var text: Binding<String>

        init(text: Binding<String>) {
            self.text = text
        }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSSearchField else { return }
            text.wrappedValue = field.stringValue
        }
    }
}
