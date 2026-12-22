import SwiftUI

struct PopoverView: View {
    let store: UsageStore
    let updater: Updater
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openSettings) private var openSettings

    /// The popover doesn't make this app active, so the polite `activate()` is ignored
    /// and windows open behind the app in front. Clicking a popover button is a clear request.
    private static func comeForward() {
        NSApp.activate(ignoringOtherApps: true)
    }

    var body: some View {
        var trends: [ProviderID: [String: Trend]] = [:]
        for (id, snapshot) in store.snapshots {
            for window in snapshot.windows { trends[id, default: [:]][window.name] = store.trend(id, window) }
        }
        return PopoverContent(snapshots: store.snapshots, errors: store.errors, expired: store.expired,
                              forecasts: store.forecasts, trends: trends, isRefreshing: store.isRefreshing,
                              refresh: { Task { await store.refresh(force: true) } },
                              openDashboard: {
                                  dismiss()       // close the popover
                                  openWindow(id: "dashboard")
                                  Self.comeForward()
                              },
                              openSettings: {
                                  dismiss()
                                  openSettings()
                                  Self.comeForward()
                              },
                              checkForUpdates: updater.isAvailable ? {
                                  dismiss()
                                  updater.checkForUpdates()
                              } : nil,
                              canCheck: updater.canCheck,
                              hasUnread: store.hasUnread,
                              openNotifications: {
                                  DashboardContent.showNotifications()
                                  dismiss()
                                  openWindow(id: "dashboard")
                                  Self.comeForward()
                              })
            // Retry right away if something failed, e.g. just after signing in.
            .onAppear { Task { await store.refresh(force: !store.errors.isEmpty) } }
            .background(FitWindow())
            .themed()
    }
}

/// The popover's look, driven only by values so it can be drawn with sample data.
struct PopoverContent: View {
    let snapshots: [ProviderID: UsageSnapshot]
    let errors: [ProviderID: String]
    var expired: Set<ProviderID> = []
    var forecasts: [ProviderID: [String: Forecast]] = [:]
    var trends: [ProviderID: [String: Trend]] = [:]
    let isRefreshing: Bool
    let refresh: () -> Void
    let openDashboard: () -> Void
    var openSettings: () -> Void = {}
    var checkForUpdates: (() -> Void)?
    var canCheck = false
    var hasUnread = false
    var openNotifications: () -> Void = {}

    var body: some View {
        VStack(spacing: Theme.Spacing.m) {
            header
            ResetBanner(snapshots: snapshots)
            // Re-drawn every minute so countdowns stay current.
            TimelineView(.periodic(from: .now, by: 60)) { context in
                VStack(spacing: Theme.Spacing.m) {
                    ForEach(ProviderID.visible) { card($0, now: context.date) }
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                Button(action: openDashboard) {
                    HStack {
                        Label("Open Dashboard", systemImage: "chart.xyaxis.line")
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
                    }
                    .footerRow()
                }
                if let checkForUpdates {
                    Button(action: checkForUpdates) {
                        Label("Check for Updates…", systemImage: "arrow.down.circle")
                            .footerRow()
                    }
                    .disabled(!canCheck)
                }
            }
            .buttonStyle(.plain)
            .font(Theme.Fonts.body)
        }
        .padding(Theme.Spacing.l)
        .frame(width: Theme.popoverWidth)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var header: some View {
        HStack(spacing: Theme.Spacing.s) {
            Text("Limit Lantern").font(Theme.Fonts.title)
            UpdatedLabel(date: snapshots.values.map(\.fetchedAt).min(), isRefreshing: isRefreshing)
                .padding(.leading, Theme.Spacing.s)
            Spacer()
            RefreshButton(isRefreshing: isRefreshing, action: refresh)
            NotificationBell(unread: hasUnread, action: openNotifications).toolbarIcon()
            Button(action: openSettings) { Image(systemName: "gearshape").toolbarIcon() }
                .help("Settings")
                .accessibilityLabel("Settings")
            Button { NSApp.terminate(nil) } label: { Image(systemName: "power").toolbarIcon() }
                .help("Quit")
                .accessibilityLabel("Quit")
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Theme.Spacing.s)
    }

    private func card(_ id: ProviderID, now: Date) -> some View {
        let snapshot = snapshots[id]
        return VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            HStack(spacing: Theme.Spacing.m) {
                ProviderIconView(id: id, size: 24)
                Text(id.name).font(Theme.Fonts.title)
                if let plan = snapshot?.plan {
                    Text(plan).font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
                        .padding(.horizontal, Theme.Spacing.m)
                        .padding(.vertical, 1)
                        .background(Theme.Colors.raised, in: .capsule)
                }
                Spacer()
                if snapshot != nil, let error = errors[id] {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(Theme.Colors.warning)
                        .help("Showing older numbers. \(error)")
                }
            }
            if let snapshot {
                // Two limits per line: Antigravity's four make two lines, one per model group.
                Grid(alignment: .topLeading, horizontalSpacing: Theme.Spacing.l, verticalSpacing: Theme.Spacing.l) {
                    ForEach(Array(stride(from: 0, to: snapshot.windows.count, by: 2)), id: \.self) { start in
                        GridRow {
                            ForEach(snapshot.windows[start..<min(start + 2, snapshot.windows.count)], id: \.name) { window in
                                LimitColumn(provider: id, window: window,
                                            trend: trends[id]?[window.name] ?? .flat,
                                            willFill: forecasts[id]?[window.name]?.fullAt != nil, now: now)
                            }
                        }
                    }
                }
                notes(id, snapshot)
            } else {
                signedOutRow(id)
            }
        }
        .card()
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func notes(_ id: ProviderID, _ snapshot: UsageSnapshot) -> some View {
        ForEach(snapshot.windows, id: \.name) { window in
            if let full = forecasts[id]?[window.name]?.fullAt {
                Label("At this pace, \(window.name) is full \(full.formatted(.dateTime.weekday(.abbreviated).hour().minute()))",
                      systemImage: "gauge.with.dots.needle.67percent")
                    .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.warning)
            } else if let used = window.usedFraction, used >= 0.9 {
                Label("\(window.name) is nearly full", systemImage: "exclamationmark.triangle.fill")
                    .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.critical)
            }
        }
    }

    private func signedOutRow(_ id: ProviderID) -> some View {
        let isExpired = expired.contains(id)
        return HStack {
            Text(isExpired ? "⚠︎ Sign-in expired" : errors[id] ?? "Loading…")
                .font(Theme.Fonts.caption)
                .foregroundStyle(isExpired ? Theme.Colors.critical : Theme.Colors.dim)
            Spacer()
            if errors[id] != nil {
                Button(isExpired ? "Sign in again" : "Settings", action: openSettings).controlSize(.small)
            }
        }
    }
}

private extension View {
    /// A full-width row that lights up under the pointer.
    func footerRow() -> some View {
        padding(.horizontal, Theme.Spacing.m)
            .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
            .hoverHighlight()
    }
}

/// The free reset that expires first, plus how many more there are.
struct ResetBanner: View {
    let snapshots: [ProviderID: UsageSnapshot]
    @State private var bounces = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let resets = snapshots.flatMap { id, snapshot in snapshot.freeResets.map { (id: id, reset: $0) } }
        let first = resets.min {
            ($0.reset.expiresAt ?? .distantFuture) < ($1.reset.expiresAt ?? .distantFuture)
        }
        if let first {
            HStack(spacing: Theme.Spacing.m) {
                Image(systemName: "gift.fill").foregroundStyle(Theme.Colors.warning)
                    .symbolEffect(.bounce, value: bounces)
                    .onAppear { if !reduceMotion { bounces += 1 } }
                Text(first.reset.expiresAt.map { "Free \(first.id.name) reset expires \(shortDay($0))" }
                     ?? "You have a free \(first.id.name) reset")
                    .font(Theme.Fonts.body)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if resets.count > 1 {
                    Text("+\(resets.count - 1)").font(Theme.Fonts.smallPercent)
                        .foregroundStyle(Theme.Colors.warning)
                        .help("\(resets.count - 1) more free resets")
                }
            }
            .padding(Theme.Spacing.l)
            .background(Theme.Colors.banner, in: .rect(cornerRadius: Theme.Radius.card))
        }
    }
}
