import AppKit
import SwiftUI

/// The Settings window's content (settings DESIGN §2.2): the status block pinned above a grouped form
/// with four sections in dependency order. Native controls and system materials only (OD-V1).
struct SettingsView: View {
    static let width: CGFloat = 500

    @Bindable var model: SettingsModel
    @FocusState private var focus: SettingsField?

    private var maxHeight: CGFloat {
        (NSScreen.main?.visibleFrame.height ?? 900) - 40
    }

    var body: some View {
        Form {
            SiteSection(model: model, focus: $focus)
            SignInSection(model: model, focus: $focus)
            IssuesSection(model: model, focus: $focus)
            RefreshSection(model: model)
        }
        .formStyle(.grouped)
        .safeAreaBar(edge: .top) {
            StatusSection(model: model, focus: $focus)
        }
        .scrollEdgeEffectStyle(.hard, for: .top)
        .frame(width: Self.width)
        .frame(maxHeight: maxHeight)
        .onAppear(perform: model.appeared)
        .onChange(of: focus) { old, new in
            leave(old, for: new)
        }
        .onChange(of: model.requestedFocus) {
            applyRequestedFocus()
        }
        .task {
            applyRequestedFocus()
        }
        .onChange(of: model.announcements) { old, new in
            if let text = SettingsSummary.announcement(from: old, to: new) {
                AccessibilityNotification.Announcement(text).post()
            }
        }
        .onChange(of: model.network.isSatisfied) {
            model.networkChanged()
        }
        .onChange(of: model.connection.gate) {
            model.connectionChanged()
        }
        .onChange(of: model.connection.sync.lastSuccessAt) {
            model.connectionChanged()
        }
    }

    /// Leaving a draft field saves it (owner override OD-Q15); a close that has begun saves nothing.
    private func leave(_ old: SettingsField?, for new: SettingsField?) {
        guard old != new else { return }
        switch old {
        case .site?: model.endEditing(.site, trigger: .focusLeft)
        case .jiraURL?: model.endEditing(.jiraURL, trigger: .focusLeft)
        case .advancedQuery?: model.endEditing(.advanced, trigger: .focusLeft)
        default: break
        }
    }

    private func applyRequestedFocus() {
        guard let field = model.requestedFocus else { return }
        if field == .advancedQuery { model.advancedExpanded = true }
        model.requestedFocus = nil
        Task { @MainActor in
            focus = field
        }
    }
}
