import SwiftUI

struct DisplayTab: View {
    @AppStorage(MenuBarIcon.settingKey) private var account = "auto"

    var body: some View {
        Form {
            Section("Menu bar") {
                Picker("Show", selection: $account) {
                    Text("Auto").tag("auto")
                    ForEach(ProviderID.allCases) { Text($0.name).tag($0.rawValue) }
                }
                Text("Auto shows the account whose usage changed most recently. The bars are its "
                     + "limits; the number is the fullest one.")
                    .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
            }
            .listRowBackground(Theme.Colors.card)
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
    }
}
