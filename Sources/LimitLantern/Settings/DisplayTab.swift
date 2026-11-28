import SwiftUI

struct DisplayTab: View {
    let store: UsageStore
    @AppStorage(UsageStore.readLogsKey) private var readLogs = false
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
            Section("Tokens from this Mac") {
                Toggle("Read token counts from Claude Code and Codex logs", isOn: $readLogs)
                    .onChange(of: readLogs) { Task { await store.readTokens(force: true) } }
                Text("Only time, model and token counts are read, never your messages, and nothing leaves "
                     + "this Mac. Phone, web and other computers are not included.")
                    .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
            }
            .listRowBackground(Theme.Colors.card)
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
    }
}
