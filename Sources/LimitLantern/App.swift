import SwiftUI

@main
struct LimitLanternApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
    @State private var store = UsageStore()

    init() {
        // Versions up to 0.1.0 cached provider replies on disk; remove what is left.
        URLCache.shared.removeAllCachedResponses()
    }

    private static let dashboardSize = CGSize(width: 980, height: 780)
    private static let signInSize = CGSize(width: 560, height: 720)

    var body: some Scene {
        // The item in the top-right menu bar, and the panel it opens.
        MenuBarExtra {
            PopoverView(store: store)
        } label: {
            MenuBarLabel(store: store, delegate: delegate)
        }
        .menuBarExtraStyle(.window)

        Window("Limit Lantern Dashboard", id: "dashboard") {
            DashboardView(store: store)
                .background(ResetSizeOnClose(size: Self.dashboardSize))
        }
        .defaultSize(Self.dashboardSize)
        .restorationBehavior(.disabled)

        WindowGroup("Sign in", id: LoginWindow.sceneID, for: ProviderID.self) { $provider in
            if let provider {
                LoginWindow(provider: provider, store: store).themed()
                    .background(ResetSizeOnClose(size: Self.signInSize))
            }
        }
        .defaultSize(Self.signInSize)
        .restorationBehavior(.disabled)

        Settings {
            SettingsView(store: store)
        }
        .windowResizability(.contentMinSize)
    }
}

/// Opens the Dashboard when the Dock icon is clicked.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    var openDashboard: (() -> Void)?

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        guard let openDashboard else { return true }
        openDashboard()
        NSApp.activate()
        return false
    }
}

/// Always on screen, so it is where the delegate gets a way to open windows.
struct MenuBarLabel: View {
    let store: UsageStore
    let delegate: AppDelegate
    @Environment(\.openWindow) private var openWindow
    @AppStorage(MenuBarIcon.settingKey) private var choice = "auto"

    var body: some View {
        var usage: [ProviderID: Double] = [:]
        var changed: [ProviderID: Date] = [:]
        for id in ProviderID.allCases {
            usage[id] = store.fullest(id)
            changed[id] = store.history.lastChange(id)
        }
        let id = MenuBarIcon.account(choice, usage: usage, changed: changed, expired: store.expired)
        return Group {
            if let id, usage[id] != nil || store.expired.contains(id) {
                Image(nsImage: MenuBarIcon.image(
                    icon: ProviderIcon.image(id),
                    bars: store.snapshots[id]?.windows.compactMap { $0.usedFraction.map { 1 - $0 } } ?? [],
                    // "!" means the sign-in expired. Shows the fullest limit as what's left.
                    text: usage[id].map { "\((1 - $0).formatted(.percent.precision(.fractionLength(0)))) left" } ?? "!"))
            } else {
                Image(systemName: "gauge.with.dots.needle.50percent")
            }
        }
        .onAppear {
            delegate.openDashboard = { openWindow(id: "dashboard") }
            Notifier.onClick = {
                DashboardContent.showNotifications()
                openWindow(id: "dashboard")
                NSApp.activate()
            }
        }
    }
}
