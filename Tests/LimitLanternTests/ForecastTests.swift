import Foundation
import Testing
@testable import LimitLantern

private let now = Date(timeIntervalSince1970: 1_000_000)

private func window(_ used: Double, _ name: String = "5-hour", resetsIn: TimeInterval = 5 * 3600) -> UsageWindow {
    UsageWindow(name: name, usedFraction: used, usedAmount: nil, limitAmount: nil, resetsAt: now + resetsIn)
}

private func sample(_ used: Double, ago: TimeInterval) -> Sample {
    Sample(time: now - ago, provider: "claude", window: "5-hour", used: used)
}

@Test func forecastsFromTheRecentPace() throws {
    // 20% to 50% over half an hour is 60%/hr, so the other half takes 50 minutes.
    let forecast = try #require(Forecast.make(window(0.5), samples: [sample(0.2, ago: 1800)], now: now))
    #expect(abs(forecast.perHour - 0.6) < 0.0001)
    #expect(abs(forecast.fullAt!.timeIntervalSince(now) - 3000) < 1)
}

@Test func noFullTimeWhenItResetsFirst() {
    let forecast = Forecast.make(window(0.5, resetsIn: 600), samples: [sample(0.2, ago: 1800)], now: now)
    #expect(forecast != nil && forecast?.fullAt == nil)
}

@Test func ignoresUsageFromBeforeAResetAndThinData() {
    // Only 5 minutes since the reset: too little to say.
    let samples = [sample(0.9, ago: 1800), sample(0.05, ago: 300)]
    #expect(Forecast.make(window(0.1), samples: samples, now: now) == nil)
    #expect(Forecast.make(window(0.5), samples: [], now: now) == nil)
    #expect(Forecast.make(window(0.2), samples: [sample(0.2, ago: 1800)], now: now) == nil)  // idle
    // A weekly limit needs hours of data.
    #expect(Forecast.make(window(0.5, "Weekly"), samples: [sample(0.2, ago: 1800)], now: now) == nil)
}

@Test func projectionNotifiesOncePerCycle() {
    var state = NotifyState()
    let settings = AlertSettings(rules: [])
    let soon = ["5-hour": Forecast(perHour: 0.6, fullAt: now + 3000)]
    func titles(_ used: Double) -> [String] {
        Rules.notices(.claude, UsageSnapshot(fetchedAt: now, plan: nil, windows: [window(used)],
                                             freeResets: [], credits: nil),
                      forecasts: soon, settings: settings, state: &state, now: now).map(\.title)
    }
    #expect(titles(0.3) == [])      // too early to bother
    #expect(titles(0.55) == ["Claude 5-hour is filling fast"])
    #expect(titles(0.6) == [])
    #expect(titles(0.1) == [])
    #expect(titles(0.55) == ["Claude 5-hour is filling fast"])
}

@Test func stateSavedByAnOlderVersionStillLoads() throws {
    let old = #"{"level":{"claude/Weekly":80},"soon":[],"seenResets":{},"expiryWarned":[],"signedIn":["claude"]}"#
    let state = try JSONDecoder().decode(NotifyState.self, from: Data(old.utf8))
    #expect(state.signedIn == ["claude"] && state.fired == nil)
}
