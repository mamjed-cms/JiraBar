import SwiftUI

/// The multi-select list for Projects, Issue types and Priority (settings DESIGN §2.4, §3.4): a search
/// field, "Any {noun}", the chosen items in the order chosen, then the rest. Every toggle writes the
/// query at once (OD-S1). Esc, Return or a click outside closes it.
struct MultiSelectPopover: View {
    @Bindable var model: SettingsModel
    let kind: FacetKind
    @State private var search = ""
    @Environment(\.dismiss) private var dismiss

    static let width: CGFloat = 300
    static let maxListHeight: CGFloat = 360
    static let rowHeight: CGFloat = 24

    private var site: String { model.saved.endpoints.host ?? "your Jira site" }

    private var state: FacetListState {
        if kind == .projects, let search = model.catalog.projectSearch { return search.state }
        return model.catalog.state(kind)
    }

    private var showsSearch: Bool {
        kind == .projects || model.catalog.state(kind).items.count > 12
    }

    /// The loaded items to offer, filtered locally unless a Cloud project search answered.
    private var available: [FacetItem] {
        var items = state.items
        if kind == .projects, model.catalog.projectSearch == nil {
            items += model.catalog.chosenProjects.filter { chosen in !items.contains { $0.value == chosen.value } }
        }
        let text = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, model.catalog.projectSearch == nil || kind != .projects else { return items }
        return items.filter {
            $0.name.localizedCaseInsensitiveContains(text) || ($0.detail?.localizedCaseInsensitiveContains(text) ?? false)
        }
    }

    var body: some View {
        let chosen = model.values(kind)
        let known = model.catalog.state(kind).items + (kind == .projects ? model.catalog.chosenProjects : [])
        let chosenRows = chosen.map { value in (value, FacetListOrder.match(value, in: known, kind: kind)) }
        let rest = available.filter { item in !chosen.contains { FacetListOrder.match($0, in: [item], kind: kind) != nil } }
        let message = listMessage(rest: rest)
        let rowCount = 1 + chosenRows.count + rest.count + (message == nil ? 0 : 2)

        VStack(alignment: .leading, spacing: 0) {
            if showsSearch {
                HStack(spacing: 6) {
                    SettingsSearchField(text: $search, prompt: SettingsCopy.searchList(kind.noun))
                        .accessibilityLabel(SettingsCopy.searchList(kind.noun))
                    if case .loading = state, kind == .projects, model.catalog.projectSearch != nil {
                        ProgressView().controlSize(.small)
                    }
                }
                .padding(8)
                if kind == .projects, model.catalog.projectSearch != nil, case .loading = state {
                    Text(SettingsCopy.searching)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                }
            }
            List {
                Toggle(kind.anyLabel, isOn: anyBinding(chosen.isEmpty))
                    .toggleStyle(.checkbox)
                if !chosenRows.isEmpty {
                    Section {
                        ForEach(chosenRows, id: \.0) { value, item in
                            chosenRow(value: value, item: item)
                        }
                    }
                }
                Section {
                    ForEach(rest) { item in
                        FacetRow(item: item, isOn: false) { model.toggle(item, in: kind) }
                    }
                }
                if let message {
                    statusRow(message)
                }
            }
            .listStyle(.plain)
            .frame(height: min(Self.maxListHeight, CGFloat(rowCount) * Self.rowHeight + 8))
        }
        .frame(width: Self.width)
        .onChange(of: search) {
            if kind == .projects { model.catalog.searchProjects(search) }
        }
        .onKeyPress(.return) {
            dismiss()
            return .handled
        }
    }

    private func anyBinding(_ isOn: Bool) -> Binding<Bool> {
        Binding(get: { isOn }, set: { newValue in if newValue { model.clearValues(kind) } })
    }

    @ViewBuilder
    private func chosenRow(value: String, item: FacetItem?) -> some View {
        if let item {
            FacetRow(item: item, isOn: true) { model.toggle(item, in: kind) }
        } else {
            // A chosen value the loaded list does not contain stays listed so it can be removed.
            let isLoaded = { if case .loaded = model.catalog.state(kind) { return true } else { return false } }()
            Toggle(isOn: Binding(get: { true }, set: { _ in model.removeValue(value, in: kind) })) {
                HStack {
                    Text(verbatim: value)
                    if isLoaded {
                        Spacer()
                        Text(SettingsCopy.notFound(on: site)).foregroundStyle(.secondary)
                    }
                }
            }
            .toggleStyle(.checkbox)
            .accessibilityLabel(isLoaded ? "\(value), \(SettingsCopy.notFound(on: site))" : value)
        }
    }

    private func listMessage(rest: [FacetItem]) -> String? {
        if let text = state.message(kind, site: site, format: model.format) { return text }
        let typed = search.trimmingCharacters(in: .whitespacesAndNewlines)
        if !typed.isEmpty, rest.isEmpty, case .loaded = state { return SettingsCopy.noMatch(kind.noun, text: typed) }
        if kind == .projects, model.catalog.projectSearch == nil, case .loaded(_, true) = state {
            return SettingsCopy.typeToSearchProjects
        }
        return nil
    }

    private func statusRow(_ message: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            if state == .loading { ProgressView().controlSize(.small) }
            Text(message)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            if state.canTryAgain {
                Button(SettingsCopy.tryAgain) { model.tryAgain(kind) }
                    .controlSize(.small)
                    .frame(minHeight: 24)
                    .contentShape(.rect)
            }
        }
    }
}

/// One checkbox row: the name, and for projects the key in secondary text.
private struct FacetRow: View {
    let item: FacetItem
    let isOn: Bool
    let toggle: () -> Void

    var body: some View {
        Toggle(isOn: Binding(get: { isOn }, set: { _ in toggle() })) {
            HStack {
                Text(verbatim: item.name)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if let detail = item.detail, detail != item.name {
                    Spacer()
                    Text(verbatim: detail).foregroundStyle(.secondary)
                }
            }
        }
        .toggleStyle(.checkbox)
        .help(item.name)
        .accessibilityLabel(item.detail.map { "\(item.name), \($0)" } ?? item.name)
    }
}
