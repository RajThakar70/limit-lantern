import SwiftUI

struct NotificationsPage: View {
    enum Filter: String, CaseIterable, Identifiable {
        case all = "All", rules = "Rules", resets = "Resets", freeResets = "Free resets", signIn = "Sign-in"
        var id: Self { self }
        func includes(_ kind: Notice.Kind) -> Bool {
            switch self {
            case .all: true
            case .rules: kind == .rule || kind == .pace
            case .resets: kind == .reset
            case .freeResets: kind == .freeReset
            case .signIn: kind == .signIn
            }
        }
    }

    let log: [LogEntry]
    let resets: [(provider: ProviderID, reset: FreeReset)]
    let clear: () -> Void
    let openSettings: () -> Void
    @State private var filter = Filter.all

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            Text("Notifications").font(.title3.bold())
            HStack {
                Picker("Show", selection: $filter) {
                    ForEach(Filter.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented).labelsHidden().fixedSize()
                Spacer()
                Button("Clear all", action: clear)
                    .buttonStyle(.borderedProminent)
                    .disabled(log.isEmpty)
            }
            // Banked resets are listed whether or not anything was announced about them.
            if filter == .all || filter == .freeResets { freeResets }
            let shown = log.filter { filter.includes($0.kind) }
            if shown.isEmpty {
                VStack(spacing: Theme.Spacing.m) {
                    Image(systemName: "bell")
                    Text(log.isEmpty ? "No notifications yet." : "Nothing of this kind.")
                    Text("Alerts from your rules, resets and sign-in problems are listed here.")
                        .font(Theme.Fonts.caption)
                    Button("Alert settings", action: openSettings).buttonStyle(.borderedProminent)
                }
                .foregroundStyle(Theme.Colors.dim)
                .frame(maxWidth: .infinity, minHeight: 200)
            }
            let calendar = Calendar.current
            ForEach(Dictionary(grouping: shown) { calendar.startOfDay(for: $0.time) }
                .sorted { $0.key > $1.key }, id: \.key) { day, entries in
                Text(calendar.isDateInToday(day) ? "Today" : calendar.isDateInYesterday(day) ? "Yesterday" : shortDay(day))
                    .font(Theme.Fonts.title)
                VStack(spacing: 0) {
                    ForEach(entries) { row($0) }
                }
                .card()
            }
            Text("Kept for 30 days on this Mac.").font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
        }
    }

    /// "full" becomes "Full reset"; "Full reset (Weekly + 5 hr)" stays as it is.
    private static func title(_ kind: String) -> String {
        let name = kind.prefix(1).uppercased() + kind.dropFirst()
        return name.localizedCaseInsensitiveContains("reset") ? name : "\(name) reset"
    }

    @ViewBuilder
    private var freeResets: some View {
        if !resets.isEmpty {
            Text("Free resets you have").font(Theme.Fonts.title)
            VStack(spacing: 0) {
                ForEach(resets.indices, id: \.self) { index in
                    let item = resets[index]
                    HStack(spacing: Theme.Spacing.l) {
                        ProviderIconView(id: item.provider, size: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(item.provider.name) · \(Self.title(item.reset.kind))")
                                .font(Theme.Fonts.title)
                            Text(item.reset.expiresAt.map {
                                "Expires \($0.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute()))"
                            } ?? "No expiry date")
                                .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
                        }
                        Spacer()
                        if let expiry = item.reset.expiresAt {
                            let days = Int(expiry.timeIntervalSinceNow / 86_400)
                            Text(days < 1 ? "Less than a day left" : "\(days) day\(days == 1 ? "" : "s") left")
                                .font(Theme.Fonts.caption)
                                .foregroundStyle(days < 3 ? Theme.Colors.warning : Theme.Colors.dim)
                        }
                    }
                    .padding(.vertical, Theme.Spacing.m)
                }
                Text("Redeem a reset on the provider's own site. Limit Lantern never does it for you.")
                    .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, Theme.Spacing.s)
            }
            .card()
        }
    }

    private func row(_ entry: LogEntry) -> some View {
        let (label, color): (String, Color) = switch entry.kind {
        case .rule: ("Rule", Theme.Colors.accent)
        case .pace: ("Pace", Theme.Colors.warning)
        case .reset: ("Reset", Theme.Colors.ok)
        case .freeReset: ("Free reset", Theme.Colors.series(0))
        case .signIn: ("Sign-in", Theme.Colors.critical)
        }
        return HStack(spacing: Theme.Spacing.l) {
            ProviderIconView(id: entry.provider, size: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.title).font(Theme.Fonts.title)
                Text(entry.body).font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
            }
            Spacer()
            Text(label).font(Theme.Fonts.caption).foregroundStyle(color)
                .padding(.horizontal, Theme.Spacing.m).padding(.vertical, 2)
                .background(color.opacity(0.15), in: .capsule)
            Text(entry.time.formatted(date: .omitted, time: .shortened))
                .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
                .monospacedDigit().frame(width: 60, alignment: .trailing)
        }
        .padding(.vertical, Theme.Spacing.m)
    }
}
