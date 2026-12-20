import SwiftUI

struct DashboardView: View {
    let store: UsageStore
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        var trends: [ProviderID: [String: Trend]] = [:]
        for (id, snapshot) in store.snapshots {
            for window in snapshot.windows { trends[id, default: [:]][window.name] = store.trend(id, window) }
        }
        var weeks: [ProviderID: WeekSummary] = [:]
        for id in store.snapshots.keys { weeks[id] = store.weekSummary(id) }
        return DashboardContent(
            snapshots: store.snapshots, samples: store.history.samples, forecasts: store.forecasts,
            trends: trends, errors: store.errors, expired: store.expired, shares: store.shares,
            log: store.log, isRefreshing: store.isRefreshing,
            refresh: { Task { await store.refresh(force: true) } },
            openSettings: {
                openSettings()
                NSApp.activate()
            },
            clearLog: store.clearLog, hasUnread: store.hasUnread, markSeen: store.markSeen,
            weeks: weeks, tokens: store.tokens)
            .themed()
    }
}

/// One tab per account; the bell opens the notification list. Driven only by values, so it can be drawn with samples.
struct DashboardContent: View {
    static let notificationsTab = "notifications"
    /// Makes the Dashboard show the notification list, whether or not it is open yet.
    static func showNotifications() {
        UserDefaults.standard.set(notificationsTab, forKey: "dashboardAccount")
    }

    let snapshots: [ProviderID: UsageSnapshot]
    let samples: [Sample]
    var forecasts: [ProviderID: [String: Forecast]] = [:]
    var trends: [ProviderID: [String: Trend]] = [:]
    var errors: [ProviderID: String] = [:]
    var expired: Set<ProviderID> = []
    var shares: [ShareDay] = []
    var log: [LogEntry] = []
    var isRefreshing = false
    var refresh: () -> Void = {}
    var openSettings: () -> Void = {}
    var clearLog: () -> Void = {}
    var hasUnread = false
    var markSeen: () -> Void = {}
    var weeks: [ProviderID: WeekSummary] = [:]
    var tokens: [ProviderID: [TokenRecord]] = [:]
    @AppStorage("dashboardAccount") private var selected = ProviderID.claude.rawValue

    var body: some View {
        VStack(spacing: 0) {
            header
            Rectangle().fill(Theme.Colors.line).frame(height: 1)
            ScrollView {
                Group {
                    if selected == Self.notificationsTab {
                        NotificationsPage(log: log, resets: freeResets, clear: clearLog, openSettings: openSettings)
                            .onAppear(perform: markSeen)
                            .onChange(of: log.first?.id) { markSeen() }
                    } else {
                        let id = ProviderID(rawValue: selected) ?? .claude
                        AccountPage(id: id, snapshot: snapshots[id],
                                    samples: samples.filter { $0.provider == id.rawValue },
                                    forecasts: forecasts[id] ?? [:], trends: trends[id] ?? [:],
                                    error: errors[id], isExpired: expired.contains(id),
                                    shares: shares.filter { $0.provider == id.rawValue },
                                    openSettings: openSettings,
                                    openNotifications: { selected = Self.notificationsTab },
                                    week: weeks[id], tokens: tokens[id] ?? [])
                    }
                }
                .padding(Theme.Spacing.xl)
            }
        }
        .frame(minWidth: 860, minHeight: 560)
    }

    /// Every banked reset, soonest expiry first.
    private var freeResets: [(provider: ProviderID, reset: FreeReset)] {
        snapshots.flatMap { id, snapshot in snapshot.freeResets.map { (provider: id, reset: $0) } }
            .sorted { ($0.reset.expiresAt ?? .distantFuture) < ($1.reset.expiresAt ?? .distantFuture) }
    }

    private var header: some View {
        HStack(spacing: Theme.Spacing.s) {
            ForEach(ProviderID.visible) { id in
                tab(id.rawValue, id.name, color: Theme.Colors.provider(id)) { ProviderIconView(id: id, size: 18) }
            }
            Spacer()
            UpdatedLabel(date: snapshots.values.map(\.fetchedAt).min(), isRefreshing: isRefreshing)
            Button(action: refresh) { Image(systemName: "arrow.clockwise").toolbarIcon() }
                .disabled(isRefreshing)
                .help("Refresh now").accessibilityLabel("Refresh now")
                .padding(.leading, Theme.Spacing.m)
            NotificationBell(unread: hasUnread) { selected = Self.notificationsTab }
                .toolbarIcon(selected: selected == Self.notificationsTab)
            Button(action: openSettings) { Image(systemName: "gearshape").toolbarIcon() }
                .help("Settings").accessibilityLabel("Settings")
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Theme.Spacing.xl)
        .padding(.vertical, Theme.Spacing.l)
    }

    private func tab(_ value: String, _ title: String, color: Color,
                     @ViewBuilder icon: () -> some View) -> some View {
        Button { selected = value } label: {
            HStack(spacing: Theme.Spacing.m) {
                icon()
                Text(title).font(Theme.Fonts.title).lineLimit(1).fixedSize()
            }
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.vertical, Theme.Spacing.m)
            .background(selected == value ? color.opacity(0.2) : .clear,
                        in: .rect(cornerRadius: Theme.Radius.card))
            .contentShape(.rect)
        }
        .accessibilityAddTraits(selected == value ? .isSelected : [])
    }
}

private extension View {
    /// Toolbar icons: one size and colour, the same square, raised while their page is shown.
    func toolbarIcon(selected: Bool = false) -> some View {
        font(.system(size: 13, weight: .medium))
            .foregroundStyle(selected ? Theme.Colors.text : Theme.Colors.dim)
            .frame(width: 26, height: 26)
            .background(selected ? Theme.Colors.raised : .clear, in: .rect(cornerRadius: 7))
            .contentShape(.rect)
    }
}
