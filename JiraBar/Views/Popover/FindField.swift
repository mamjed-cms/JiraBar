import SwiftUI

/// E5: the system search field, which brings the rounded border, the leading magnifying glass and the
/// clear button when non-empty. Arrow keys, Return and Esc are handled by the window's key routing,
/// so typing never leaves the field.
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
        return field
    }

    func updateNSView(_ field: NSSearchField, context: Context) {
        context.coordinator.text = $text
        if field.stringValue != text {
            field.stringValue = text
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
