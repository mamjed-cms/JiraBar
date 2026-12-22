//
//  DebounceTextField.swift
//  jiraBar
//
//  Created by Pavel Makhov on 2024-09-30.
//

import SwiftUI

/// Text field that reports edits through `valueChanged` after a short pause.
/// A pending edit is flushed immediately on Return or when the field disappears (e.g. the
/// Preferences window closes), so the last edit inside the debounce window is never lost.
struct DebounceTextField: View {
    
    let label: String
    @Binding var value: String
    var valueChanged: ((_ value: String) -> Void)?
    
    let debounceSeconds = 0.5
    
    @State private var debounceTask: Task<Void, Never>?
    @State private var hasPendingChange = false
    
    var body: some View {
        TextField(label, text: $value)
            .disableAutocorrection(true)
            .textFieldStyle(.roundedBorder)
            .onChange(of: value) { _ in
                scheduleFlush()
            }
            .onSubmit(flush)
            .onDisappear(perform: flush)
    }
    
    private func scheduleFlush() {
        hasPendingChange = true
        debounceTask?.cancel()
        debounceTask = Task { @MainActor in
            do {
                try await Task.sleep(for: .seconds(debounceSeconds))
            } catch {
                return
            }
            flush()
        }
    }
    
    private func flush() {
        debounceTask?.cancel()
        debounceTask = nil
        guard hasPendingChange else { return }
        hasPendingChange = false
        valueChanged?(value)
    }
}

//#Preview {
//    DebounceTextField()
//}
