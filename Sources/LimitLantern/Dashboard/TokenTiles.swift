import SwiftUI

/// Today's and the last 30 days' tokens from local logs, valued at API prices.
struct TokenSummary: Equatable {
    let tokensToday: Int
    let costToday: Double
    let cost30: Double
    let cacheShare: Double      // Claude's input includes cache writes, so this reads slightly low there
    let unpriced: Bool          // some tokens came from a model without a listed price

    static func make(_ records: [TokenRecord], now: Date, calendar: Calendar = .current) -> TokenSummary? {
        let recent = records.filter { $0.time >= now - 30 * 86_400 && $0.time <= now }
        guard !recent.isEmpty else { return nil }
        let today = recent.filter { calendar.isDate($0.time, inSameDayAs: now) }
        let input = recent.reduce(0) { $0 + $1.input }, cached = recent.reduce(0) { $0 + $1.cached }
        return TokenSummary(tokensToday: today.reduce(0) { $0 + $1.input + $1.output },
                            costToday: today.compactMap(Pricing.cost).reduce(0, +),
                            cost30: recent.compactMap(Pricing.cost).reduce(0, +),
                            cacheShare: input + cached == 0 ? 0 : Double(cached) / Double(input + cached),
                            unpriced: recent.contains { Pricing.cost($0) == nil })
    }
}

struct TokenTiles: View {
    let summary: TokenSummary
    let monthly: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            let tiles = [tile(summary.tokensToday.formatted(.number.notation(.compactName)), "Tokens today"),
                         tile(money(summary.costToday), "API value today"),
                         tile(money(summary.cost30), "API value, 30 days",
                              note: monthly.map { "on a \(money($0)) a month plan" }),
                         tile(summary.cacheShare.formatted(.percent.precision(.fractionLength(0))), "Input from cache")]
            // One row when the window is wide enough, else two.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: Theme.Spacing.l) { ForEach(tiles.indices, id: \.self) { tiles[$0] } }
                Grid(horizontalSpacing: Theme.Spacing.l, verticalSpacing: Theme.Spacing.l) {
                    GridRow { tiles[0]; tiles[1] }
                    GridRow { tiles[2]; tiles[3] }
                }
            }
            Text("What these sessions on this Mac would cost at API prices, not what you pay."
                 + (summary.unpriced ? " Some models have no listed price and count as tokens only." : ""))
                .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
        }
    }

    private func money(_ value: Double) -> String {
        value.formatted(.currency(code: "USD").precision(.fractionLength(value < 10 ? 2 : 0)))
    }

    private func tile(_ value: String, _ name: String, note: String? = nil) -> AnyView {
        AnyView(VStack(alignment: .leading, spacing: 2) {
            Text(value).font(Theme.Fonts.percent).monospacedDigit()
            Text(name).font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
            if let note { Text(note).font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim) }
        }
        .frame(minWidth: 150, maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .card(padding: Theme.Spacing.xl))
    }
}
