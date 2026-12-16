import SwiftUI

enum AccountStatus: Equatable {
    case signedIn, expired, notSignedIn, checking
    case problem(String)

    var text: String {
        switch self {
        case .signedIn: "Signed in"
        case .expired: "Sign-in expired"
        case .notSignedIn: "Not signed in"
        case .checking: "Checking…"
        case .problem(let message): message
        }
    }

    var color: Color {
        switch self {
        case .signedIn: Theme.Colors.ok
        case .expired: Theme.Colors.critical
        case .problem: Theme.Colors.warning
        case .notSignedIn, .checking: Theme.Colors.dim
        }
    }
}

struct AccountsTab: View {
    let store: UsageStore
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Form {
            Section("Accounts") {
                ForEach(ProviderID.visible) { row($0) }
            }
            .listRowBackground(Theme.Colors.card)
            Text("Sign in on the provider’s page or through agy. Limit Lantern never sees your password.")
                .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        // So the status is current as soon as you look.
        .task { await store.refresh(force: true) }
    }

    private func status(_ id: ProviderID) -> AccountStatus {
        if id == .antigravity {
            guard let error = store.errors[id] else { return store.snapshots[id] == nil ? .checking : .signedIn }
            return .problem(error == ProviderError.signedOut.errorDescription ? "Run agy once to sign in." : error)
        }
        // While asking again, don't repeat an old verdict.
        if store.expired.contains(id) { return store.isRefreshing ? .checking : .expired }
        if let error = store.errors[id] {
            return error == ProviderError.signedOut.errorDescription ? .notSignedIn : .problem(error)
        }
        return store.snapshots[id] != nil ? .signedIn : .checking
    }

    private func row(_ id: ProviderID) -> some View {
        let status = status(id)
        return HStack(spacing: Theme.Spacing.l) {
            ProviderIconView(id: id)
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(id.name).font(Theme.Fonts.title)
                    if let plan = store.snapshots[id]?.plan {
                        Text(plan).font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
                    }
                }
                if let email = store.snapshots[id]?.email {
                    Text(email).font(Theme.Fonts.caption).textSelection(.enabled)
                }
                Text(id == .antigravity && status == .signedIn ? "Uses your agy sign-in" : status.text)
                    .font(Theme.Fonts.caption).foregroundStyle(status.color)
            }
            Spacer()
            if id != .antigravity {
                // A network problem doesn't mean signed out, so offer sign out there too.
                if store.snapshots[id] != nil {
                    Button("Sign out") { Task { await store.signOut(id) } }
                } else {
                    Button(status == .expired ? "Sign in again" : "Sign in") {
                        openWindow(id: LoginWindow.sceneID, value: id)
                        NSApp.activate()
                    }
                }
            }
        }
    }
}
