import SwiftUI

/// Group 5 of "Issues" (settings DESIGN §2.2 E10, §2.5): Paste, Edit in Jira and Advanced. JQL is
/// editable only under the collapsed "Advanced" disclosure (OD-Q6).
struct JiraSearchRows: View {
    @Bindable var model: SettingsModel
    var focus: FocusState<SettingsField?>.Binding

    var body: some View {
        Section {
            // The system Paste button reads the clipboard only when clicked, so it never raises the
            // pasteboard access alert; macOS calls it only with at least one string (A40).
            LabeledContent {
                PasteButton(payloadType: String.self) { strings in
                    Task { @MainActor in model.paste(strings) }
                }
            } label: {
                Text(SettingsCopy.fromJira)
                Text(SettingsCopy.pasteFootnote)
            }

            VStack(alignment: .leading, spacing: 2) {
                Button {
                    if let url = model.editInJiraURL { NSWorkspace.shared.open(url) }
                } label: {
                    Label(SettingsCopy.editInJira, systemImage: "arrow.up.forward.app")
                }
                .buttonStyle(.link)
                .disabled(model.editInJiraURL == nil)
                Text(SettingsCopy.editInJiraFootnote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            DisclosureGroup(SettingsCopy.advanced, isExpanded: $model.advancedExpanded) {
                advancedField
            }
        }
    }

    private var advancedField: some View {
        let isFocused = focus.wrappedValue == .advancedQuery
        return VStack(alignment: .leading, spacing: 4) {
            LabeledContent(SettingsCopy.jql) {
                TextField(SettingsCopy.jql, text: $model.advancedDraft, axis: .vertical)
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .lineLimit(3...6)
                    .font(.body.monospaced())
                    .autocorrectionDisabled()
                    .focused(focus, equals: .advancedQuery)
                    .onSubmit { model.endEditing(.advanced, trigger: .returnKey) }
            }
            Text(SettingsCopy.advancedFootnote)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if isFocused {
                Text(SettingsCopy.advancedEditing)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else if model.isDraftDirty(.advanced), model.workspace.needsFilter != .advanced {
                Text(SettingsCopy.notSavedYet)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
