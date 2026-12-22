import Foundation
import Testing
@testable import LimitLantern

private let now = Date(timeIntervalSince1970: 1_000_000)

private func window(_ name: String, resetsIn: TimeInterval?) -> UsageWindow {
    UsageWindow(name: name, usedFraction: 0.5, usedAmount: nil, limitAmount: nil,
                resetsAt: resetsIn.map { now + $0 })
}

@Test func windowLengthFromTheName() {
    #expect(windowLength("Gemini · 5-hour") == 18_000)
    #expect(windowLength("Weekly") == 604_800)
    #expect(windowLength("Monthly") == nil)
}

@Test func limitSymbolFollowsTheWindowLength() {
    #expect(windowSymbol("Gemini · 5-hour") == "clock")
    #expect(windowSymbol("Fable · Weekly") == "calendar")
    #expect(windowSymbol("Monthly") == "hourglass")
}

@Test func paceIsTheShareOfTimeStillToCome() throws {
    let pace = try #require(paceFraction(window("5-hour", resetsIn: 3600), now: now))
    #expect(abs(pace - 0.2) < 0.0001)
    #expect(paceFraction(window("5-hour", resetsIn: nil), now: now) == nil)
    #expect(paceFraction(window("Monthly", resetsIn: 3600), now: now) == nil)
    #expect(paceFraction(window("Weekly", resetsIn: -60), now: now) == 0)
}

@Test func tokenSummaryCountsTodayAndCache() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    let noon = parseDate("2026-12-20T12:00:00Z")!
    func record(_ model: String, _ time: String) -> TokenRecord {
        TokenRecord(key: time + model, time: parseDate(time)!, model: model, input: 1_000_000, output: 1_000_000, cached: 3_000_000)
    }
    let today = record("claude-opus-5-5", "2026-12-20T00:30:00Z")
    let yesterday = record("claude-opus-5-5", "2026-12-19T23:30:00Z")
    let summary = TokenSummary.make([today, yesterday], now: noon, calendar: calendar)
    #expect(summary?.tokensToday == 2_000_000)
    #expect(summary?.costToday == Pricing.cost(today))
    #expect(summary?.cost30 == 2 * Pricing.cost(today)!)
    #expect(summary?.cacheShare == 0.75)
    #expect(summary?.unpriced == false)
    #expect(TokenSummary.make([today, record("opus", "2026-12-20T01:00:00Z")], now: noon, calendar: calendar)?.unpriced == true)
    #expect(TokenSummary.make([], now: noon, calendar: calendar) == nil)
}

/// Up to six chart lines never share a colour, and none is the grey used for secondary text.
@Test func seriesColoursAreDistinct() {
    for palette in [Theme.Palette.warm, .neon] {
        #expect(palette.series.count >= 6)
        #expect(Set(palette.series).count == palette.series.count)
        #expect(!palette.series.contains(palette.dim))
    }
    #expect(Theme.Colors.series(3) != Theme.Colors.dim)
}

@Test func limitLinesStartWithTheProviderColour() {
    for id in ProviderID.allCases {
        let first = Theme.Colors.provider(id)
        let colours = (0..<6).map { Theme.Colors.series($0, startingWith: first) }
        #expect(colours[0] == first)
        #expect(Set(colours).count == 6)
        // No later line is a near twin of the first (Antigravity's blue-purple vs the palette blue).
        for colour in colours.dropFirst() { #expect(Theme.Colors.distance(colour, first) > 0.2) }
    }
}
