import SwiftUI

/// "Refresh" (settings DESIGN §2.2 E9): the existing intervals.
struct RefreshSection: View {
    @Bindable var model: SettingsModel

    static let intervals = [1, 5, 10, 15, 30]

    var body: some View {
        Section {
            Picker(SettingsCopy.refreshEvery, selection: $model.refreshRate) {
                ForEach(Self.intervals, id: \.self) { minutes in
                    Text(SettingsCopy.minutes(minutes)).tag(minutes)
                }
            }
        } header: {
            Text(SettingsCopy.refreshSection).accessibilityHeading(.h2)
        }
    }
}
