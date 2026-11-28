import SwiftUI

/// Tools for checking that things work.
struct DevTestingTab: View {
    let store: UsageStore
    @State private var status: [ProviderID: String] = [:]
    @State private var testResult = ""

    var body: some View {
        Form {
            Section("Usage request") {
                ForEach(ProviderID.allCases) { provider in
                    LabeledContent(provider.name) {
                        Text(status[provider] ?? "").foregroundStyle(Theme.Colors.dim)
                        Button("Check") {
                            status[provider] = "Checking…"
                            Task { status[provider] = await check(provider) }
                        }
                    }
                }
            }
            .listRowBackground(Theme.Colors.card)
            Section("Notifications") {
                LabeledContent("Test notification") {
                    Text(testResult).foregroundStyle(Theme.Colors.dim)
                    Button("Send test") { Task { testResult = await Notifier.test() } }
                }
                LabeledContent("One of each alert") {
                    Button("Send samples") {
                        Task {
                            testResult = await Notifier.test()
                            guard testResult == "Sent" else { return }
                            for notice in SampleAlerts.all() {
                                Notifier.send(notice)
                                store.record([notice], for: .claude)    // so the list can be checked too
                                try? await Task.sleep(for: .seconds(1))
                            }
                        }
                    }
                }
            }
            .listRowBackground(Theme.Colors.card)
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
    }

    private func check(_ id: ProviderID) async -> String {
        do {
            _ = try await id.provider.fetch(cookies: await Session.cookies(for: id.host))
            return "Working"
        } catch ProviderError.signedOut {
            return "Not signed in"
        } catch {
            return error.localizedDescription
        }
    }
}
