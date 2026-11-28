import SwiftUI

/// A normal window (close, minimise, resize) around the provider's login page.
struct LoginWindow: View {
    static let sceneID = "signin"
    let provider: ProviderID
    let store: UsageStore
    @Environment(\.dismissWindow) private var dismissWindow
    @State private var address = ""

    var body: some View {
        VStack(spacing: 0) {
            // The page actually shown, so you can check before typing a password.
            Label(address, systemImage: address.hasPrefix("Not secure") ? "exclamationmark.triangle" : "lock")
                .font(Theme.Fonts.body)
                .textSelection(.enabled)
                .padding(Theme.Spacing.m)
            LoginWebView(url: provider.loginURL, address: $address)
            HStack {
                Text("This window closes once you are signed in to \(provider.name).")
                    .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
                Spacer()
                Button("Done") { dismissWindow() }
                    .buttonStyle(.borderedProminent)
            }
            .padding(Theme.Spacing.l)
        }
        .frame(minWidth: 480, minHeight: 600)
        .navigationTitle("Sign in to \(provider.name)")
        // Closing by either route checks the account at once.
        .onDisappear { Task { await store.reload(provider) } }
        .task { await closeWhenSignedIn() }
    }

    /// Tries a usage request whenever the cookies change; success means the sign-in is done.
    /// Cancelled with the window.
    private func closeWhenSignedIn() async {
        var last = await signature()
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(2))
            let current = await signature()
            guard current != last else { continue }
            last = current
            let cookies = await Session.cookies(for: provider.host)
            if (try? await provider.provider.fetch(cookies: cookies)) != nil, !Task.isCancelled {
                dismissWindow()
                return
            }
        }
    }

    private func signature() async -> Set<String> {
        Set(await Session.cookies(for: provider.host).map { "\($0.name)=\($0.value)" })
    }
}
