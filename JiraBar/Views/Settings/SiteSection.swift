import SwiftUI

/// "Jira site" (settings DESIGN §2.2 E4): the instance picker and the site field. The site and Jira
/// URL fields edit a draft that saves on Return or when focus leaves the field (owner override
/// OD-Q15); closing the window discards it.
struct SiteSection: View {
    @Bindable var model: SettingsModel
    var focus: FocusState<SettingsField?>.Binding

    var body: some View {
        let summary = model.summary(now: .now)
        Section {
            Picker(SettingsCopy.instanceType, selection: $model.instance) {
                Text(SettingsCopy.cloud).tag(JiraInstanceType.cloud)
                Text(SettingsCopy.server).tag(JiraInstanceType.server)
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            if model.instance == .cloud {
                LabeledContent {
                    HStack(spacing: 4) {
                        Text(verbatim: "https://").foregroundStyle(.secondary)
                        TextField(SettingsCopy.site, text: $model.siteDraft)
                            .labelsHidden()
                            .textFieldStyle(.roundedBorder)
                            .autocorrectionDisabled()
                            .frame(width: 150)
                            .focused(focus, equals: .site)
                            .onSubmit { model.endEditing(.site, trigger: .returnKey) }
                            .accessibilityHint(summary.siteInline?.text ?? "")
                        Text(verbatim: ".atlassian.net").foregroundStyle(.secondary)
                    }
                } label: {
                    Text(SettingsCopy.site)
                    note(summary.siteInline, draft: .site, field: .site)
                }
            } else {
                LabeledContent {
                    TextField(SettingsCopy.jiraURL, text: $model.jiraURLDraft, prompt: Text(verbatim: "https://jira.example.com"))
                        .labelsHidden()
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .frame(width: 280)
                        .focused(focus, equals: .jiraURL)
                        .onSubmit { model.endEditing(.jiraURL, trigger: .returnKey) }
                        .accessibilityHint(summary.siteInline?.text ?? "")
                } label: {
                    Text(SettingsCopy.jiraURL)
                    note(summary.siteInline, draft: .jiraURL, field: .jiraURL)
                }
            }
        } header: {
            Text(SettingsCopy.siteSection).accessibilityHeading(.h2)
        }
    }

    /// The field's error, or "Not saved yet" while it is being edited with a change.
    @ViewBuilder
    private func note(_ message: FieldNote?, draft: SettingsDraft.Field, field: SettingsField) -> some View {
        if focus.wrappedValue == field, model.isDraftDirty(draft) {
            Text(SettingsCopy.notSavedYet).foregroundStyle(.secondary)
        } else if let message {
            Text(message.text).foregroundStyle(message.isError ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
        }
    }
}
