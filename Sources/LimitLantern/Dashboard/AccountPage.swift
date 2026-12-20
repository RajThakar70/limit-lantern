import SwiftUI

struct AccountPage: View {
    let id: ProviderID
    let snapshot: UsageSnapshot?
    let samples: [Sample]
    let forecasts: [String: Forecast]
    let trends: [String: Trend]
    let error: String?
    let isExpired: Bool
    let shares: [ShareDay]
    let openSettings: () -> Void
    let openNotifications: () -> Void
    var week: WeekSummary? = nil
    var tokens: [TokenRecord] = []

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
            if let snapshot {
                account(snapshot)
                if !snapshot.freeResets.isEmpty { banner(snapshot.freeResets) }
                limits(snapshot)
                if let summary = TokenSummary.make(tokens, now: .now) {
                    TokenTiles(summary: summary, monthly: Pricing.monthly(id, plan: snapshot.plan))
                }
                LimitsChart(id: id, windows: snapshot.windows, samples: samples, forecasts: forecasts)
                    .card(padding: Theme.Spacing.xl)
                breakdowns(snapshot)
                if let week {
                    // One 5-hour limit's samples: Antigravity's two would mix their sessions.
                    let hour = snapshot.windows.first { $0.name.hasSuffix("-hour") }?.name
                    thisWeek(week, peaks: hour.map { name in Activity.sessionPeaks(samples.filter { $0.window == name }, limit: 5) } ?? [])
                }
                if !tokens.isEmpty { TokenUsageChart(records: tokens).card(padding: Theme.Spacing.xl) }
            } else {
                signedOut
                if !samples.isEmpty {
                    LimitsChart(id: id, windows: [], samples: samples, forecasts: [:])
                        .card(padding: Theme.Spacing.xl).opacity(0.6)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var signedOut: some View {
        VStack(spacing: Theme.Spacing.l) {
            ProviderIconView(id: id, size: 36)
            Text(isExpired ? "⚠︎ Sign-in expired" : error ?? "Loading…")
                .foregroundStyle(isExpired ? Theme.Colors.critical : Theme.Colors.dim)
            if isExpired || error != nil {
                Button(isExpired ? "Sign in again" : "Settings", action: openSettings)
                    .buttonStyle(.borderedProminent)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 150)
        .card()
    }

    private func account(_ snapshot: UsageSnapshot) -> some View {
        HStack(spacing: Theme.Spacing.l) {
            ProviderIconView(id: id, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(snapshot.email ?? id.name).font(.title3.bold()).textSelection(.enabled)
                Text(([snapshot.plan.map { "\($0) plan" }] + snapshot.details.map { "\($0.label): \($0.value)" })
                    .compactMap { $0 }.joined(separator: " · "))
                    .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
            }
        }
    }

    /// Details are in the notification list.
    private func banner(_ resets: [FreeReset]) -> some View {
        let next = resets.compactMap(\.expiresAt).min()
        return Button(action: openNotifications) {
            HStack {
                Label("\(resets.count) free reset\(resets.count == 1 ? "" : "s")."
                      + (next.map { " Next expires \(shortDay($0))." } ?? ""), systemImage: "gift.fill")
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Theme.Colors.dim)
            }
            .padding(Theme.Spacing.l)
            .background(Theme.Colors.banner, in: .rect(cornerRadius: Theme.Radius.card))
        }
        .buttonStyle(.plain)
    }

    /// Models (Codex) and products side by side; either one alone takes the row.
    @ViewBuilder
    private func breakdowns(_ snapshot: UsageSnapshot) -> some View {
        if !snapshot.daily.isEmpty || !snapshot.breakdown.isEmpty {
            SplitRow(fraction: 0.5) {
                if !snapshot.daily.isEmpty { ModelUse(days: snapshot.daily).card(padding: Theme.Spacing.xl) }
                if !snapshot.breakdown.isEmpty { productSplit(snapshot) }
            }
        }
    }

    private func productSplit(_ snapshot: UsageSnapshot) -> some View {
        ProductSplit(current: snapshot.breakdown, shares: shares).card(padding: Theme.Spacing.xl)
    }

    private func thisWeek(_ week: WeekSummary, peaks: [Double]) -> some View {
        var figures = [("Highest weekly", week.peakWeekly.map { $0.formatted(.percent.precision(.fractionLength(0))) } ?? "–"),
                       ("Reached 90%", "\(week.timesNearlyFull)×"),
                       ("Active days", "\(week.activeDays) of 7")]
        if week.resetsGained > 0 { figures.append(("Resets gained", "\(week.resetsGained)")) }
        if week.resetsExpired > 0 { figures.append(("Resets expired", "\(week.resetsExpired)")) }
        return VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            Text("This week").font(Theme.Fonts.title)
            HStack(alignment: .bottom, spacing: Theme.Spacing.xl) {
                ForEach(figures, id: \.0) { name, value in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(value).font(Theme.Fonts.percent).monospacedDigit()
                        Text(name).font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                if !peaks.isEmpty {
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        HStack(alignment: .bottom, spacing: 5) {
                            ForEach(peaks.indices, id: \.self) { index in
                                UnevenRoundedRectangle(topLeadingRadius: 3, topTrailingRadius: 3)
                                    .fill(Theme.Colors.usage(peaks[index], of: id))
                                    .frame(width: 12, height: max(3, 30 * min(peaks[index], 1)))
                                    .help("Peak \(Int((peaks[index] * 100).rounded()))%")
                            }
                        }
                        .frame(height: 30, alignment: .bottom)
                        Text("Last \(peaks.count) session peaks").font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            Text("From what was recorded while Limit Lantern ran.")
                .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
        }
        .card(padding: Theme.Spacing.xl)
    }

    private func limits(_ snapshot: UsageSnapshot) -> some View {
        // One row of up to three; Antigravity's four wrap to two rows of two.
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Theme.Spacing.l, alignment: .top),
                                 count: min(snapshot.windows.count == 4 ? 2 : snapshot.windows.count, 3)), spacing: Theme.Spacing.l) {
            ForEach(snapshot.windows, id: \.name) { window in
                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    LimitColumn(provider: id, window: window, trend: trends[window.name] ?? .flat,
                                willFill: forecasts[window.name]?.fullAt != nil, now: .now, showsPace: true)
                    if let forecast = forecasts[window.name] {
                        Text(forecast.rate(window.name) + (forecast.warning.map { " · \($0)" } ?? ""))
                            .font(Theme.Fonts.caption)
                            .foregroundStyle(forecast.fullAt == nil ? Theme.Colors.dim : Theme.Colors.warning)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .card(padding: Theme.Spacing.xl)
            }
        }
    }

}
