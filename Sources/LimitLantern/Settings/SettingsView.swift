import SwiftUI

struct SettingsView: View {
    let store: UsageStore
    // Remembered, so changing the theme (which redraws everything) stays on its tab.
    @AppStorage("settingsTab") private var tab = "display"

    var body: some View {
        TabView(selection: $tab) {
            DisplayTab(store: store)
                .tabItem { Label("Display", systemImage: "menubar.rectangle") }.tag("display")
            ThemeTab()
                .tabItem { Label("Theme", systemImage: "paintpalette") }.tag("theme")
            AccountsTab(store: store)
                .tabItem { Label("Accounts", systemImage: "person.crop.circle") }.tag("accounts")
            AlertsTab(store: store)
                .tabItem { Label("Alerts", systemImage: "bell") }.tag("alerts")
            PhoneTab()
                .tabItem { Label("Phone", systemImage: "iphone") }.tag("phone")
            DevTestingTab(store: store)
                .tabItem { Label("Dev testing", systemImage: "hammer") }.tag("dev")
        }
        .frame(minWidth: 540, maxWidth: .infinity, minHeight: 460, maxHeight: .infinity)
        .background(AllWindowButtons())
        .themed(opaqueToolbar: true)
        .onAppear { NSApp.activate() }
    }
}
