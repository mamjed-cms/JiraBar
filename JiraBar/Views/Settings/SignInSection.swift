import SwiftUI

/// "Sign-in" (settings DESIGN §2.2 E5, E6): the credential fields, the Keychain note, the existing
/// help copy, and "Check connection", the window's one prominent button.
struct SignInSection: View {
    @Bindable var model: SettingsModel
    var focus: FocusState<SettingsField?>.Binding
    @State private var login: String

    init(model: SettingsModel, focus: FocusState<SettingsField?>.Binding) {
        self.model = model
        self.focus = focus
        let saved = model.saved
        _login = State(initialValue: saved.instance == .cloud ? saved.cloudUsername : saved.serverUsername)
    }

    var body: some View {
        let summary = model.summary(now: .now)
        let kind = model.saved.authKind
        Section {
            if model.instance == .cloud {
                loginField(SettingsCopy.email, field: .email)
                secretField(SettingsCopy.apiToken, summary: summary, kind: kind)
                footnote(SettingsCopy.keychainNote(site: model.saved.endpoints.host))
                Text(.init(SettingsCopy.cloudTokenHelp))
                    .font(.footnote)
                    .accessibilityHint(SettingsCopy.getAPIToken)
            } else {
                Picker(SettingsCopy.signInWith, selection: $model.serverAuth) {
                    Text(SettingsCopy.personalAccessToken).tag(JiraServerAuthType.pat)
                    Text(SettingsCopy.usernameAndPassword).tag(JiraServerAuthType.basic)
                }
                loginField(SettingsCopy.username, field: .username, note: usernameNote(summary))
                secretField(model.serverAuth == .pat ? SettingsCopy.token : SettingsCopy.password, summary: summary, kind: kind)
                footnote(model.serverAuth == .pat ? SettingsCopy.serverTokenHelp : SettingsCopy.serverPasswordHelp)
                footnote(SettingsCopy.keychainNote(site: model.saved.endpoints.host))
            }
            checkRow(summary)
        } header: {
            Text(SettingsCopy.signInSection).accessibilityHeading(.h2)
        }
        .onChange(of: model.instance) {
            let saved = model.saved
            login = saved.instance == .cloud ? saved.cloudUsername : saved.serverUsername
        }
    }

    private func loginField(_ label: String, field: SettingsField, note: FieldNote? = nil) -> some View {
        LabeledContent {
            DebounceTextField(label: label, value: $login) { model.setLogin($0) }
                .labelsHidden()
                .frame(width: 280)
                .focused(focus, equals: field)
                .accessibilityHint(note?.text ?? "")
        } label: {
            Text(label)
            if let note {
                Text(note.text).foregroundStyle(note.isError ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
            }
        }
    }

    /// The Server username: required for a password; optional for a token, with its footnote.
    private func usernameNote(_ summary: SettingsSummary) -> FieldNote? {
        if let inline = summary.usernameInline { return inline }
        return model.serverAuth == .pat ? FieldNote(text: SettingsCopy.serverUsernameOptional, isError: false) : nil
    }

    private func secretField(_ label: String, summary: SettingsSummary, kind: JiraAuthKind) -> some View {
        let note: FieldNote? = model.keychainFailed
            ? FieldNote(text: SettingsCopy.keychainWriteFailed(kind), isError: true)
            : summary.credentialInline
        return LabeledContent {
            SecureField(label, text: $model.secretText)
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
                .frame(width: 280)
                .focused(focus, equals: .credential)
                .accessibilityLabel(label)
                .accessibilityHint(note?.text ?? "")
        } label: {
            Text(label)
            if let note {
                Text(note.text).foregroundStyle(note.isError ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
            }
        }
    }

    private func footnote(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(.secondary)
    }

    /// "Checked {time}" beside the button, never the verdict (F5). Return runs the check only while
    /// a sign-in field has focus.
    private func checkRow(_ summary: SettingsSummary) -> some View {
        HStack {
            if let checked = summary.checkedLine {
                Text(checked)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Spacer()
            Button {
                if let wait = model.rateLimitAnnouncement(now: .now) {
                    AccessibilityNotification.Announcement(wait).post()
                } else {
                    model.checkConnection()
                }
            } label: {
                Text(model.isChecking ? SettingsCopy.checking : SettingsCopy.checkConnection)
                    .frame(minWidth: 120)
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(focus.wrappedValue?.isSignInField == true ? .defaultAction : nil)
        }
    }
}
