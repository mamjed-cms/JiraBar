import SwiftUI

/// Projects, Issue types or Priority (settings DESIGN §2.2 E7.3): a bordered button showing the
/// selection summary, which opens the multi-select popover. The full list is its tooltip and
/// accessibility value.
struct FacetButton: View {
    @Bindable var model: SettingsModel
    let kind: FacetKind
    @State private var isPresented = false

    private var title: String {
        switch kind {
        case .projects: SettingsCopy.projects
        case .issueTypes: SettingsCopy.issueTypes
        case .priorities: SettingsCopy.priority
        case .savedFilters: ""
        }
    }

    /// Display names of the chosen values: a loaded item's name, otherwise the value as written.
    private var names: [String] {
        let items = model.catalog.state(kind).items + (kind == .projects ? model.catalog.chosenProjects : [])
        return model.values(kind).map { FacetListOrder.match($0, in: items, kind: kind)?.name ?? $0 }
    }

    var body: some View {
        let names = names
        let summary = FacetSummary.text(names, kind: kind)
        LabeledContent(title) {
            Button {
                isPresented.toggle()
            } label: {
                HStack(spacing: 4) {
                    Text(summary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.up.chevron.down")
                        .imageScale(.small)
                        .foregroundStyle(.secondary)
                }
                .frame(width: 180)
            }
            .buttonStyle(.bordered)
            .help(names.isEmpty ? summary : names.joined(separator: ", "))
            .accessibilityLabel(title)
            .accessibilityValue(names.isEmpty ? summary : names.joined(separator: ", "))
            .accessibilityHint(SettingsCopy.listHint(kind.noun))
            .popover(isPresented: $isPresented, arrowEdge: .bottom) {
                MultiSelectPopover(model: model, kind: kind)
            }
        }
    }
}
