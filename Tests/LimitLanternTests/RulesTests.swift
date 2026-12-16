import Foundation
import Testing
@testable import LimitLantern

private let now = Date(timeIntervalSince1970: 1_000_000)

private func snapshot(_ used: Double, resets: [FreeReset] = [], resetsIn: TimeInterval = 3600) -> UsageSnapshot {
    UsageSnapshot(fetchedAt: now, plan: nil,
                  windows: [UsageWindow(name: "Weekly", usedFraction: used, usedAmount: nil,
                                        limitAmount: nil, resetsAt: now + resetsIn)],
                  freeResets: resets, credits: nil)
}

private let standard = AlertSettings.standard

private func titles(_ s: UsageSnapshot, _ state: inout NotifyState,
                    _ settings: AlertSettings = standard) -> [String] {
    Rules.notices(.claude, s, settings: settings, state: &state, now: now).map(\.title)
}

@Test func thresholdsFireOnceThenReportTheReset() {
    var state = NotifyState()
    #expect(titles(snapshot(0.5), &state) == [])
    #expect(titles(snapshot(0.82), &state) == ["Claude Weekly: 20% left"])
    #expect(titles(snapshot(0.85), &state) == [])
    #expect(titles(snapshot(0.93), &state) == ["Claude Weekly: 10% left"])
    #expect(titles(snapshot(0), &state) == ["Claude Weekly has reset"])
    #expect(titles(snapshot(0), &state) == [])
}

@Test func nearTheLimitMentionsTheBankedReset() {
    var state = NotifyState()
    let reset = FreeReset(kind: "full", expiresAt: now + 30 * 86_400)
    let body = Rules.notices(.claude, snapshot(0.92, resets: [reset]), settings: standard, state: &state, now: now).first?.body
    #expect(body?.hasPrefix("You have 8% left.") == true)
    #expect(body?.contains("1 free reset, expires") == true)
}

@Test func resetSoonOnlyWhenBusy() {
    var state = NotifyState()
    var settings = AlertSettings.standard
    settings.rules = [AlertRule(trigger: .resetsSoon, onlyIfUsed: 80)]
    #expect(titles(snapshot(0.1, resetsIn: 300), &state, settings) == [])
    #expect(titles(snapshot(0.85, resetsIn: 300), &state, settings) == ["Claude Weekly resets soon"])
    #expect(titles(snapshot(0.85, resetsIn: 200), &state, settings) == [])
}

@Test func rulesCanBeLimitedAndSwitchedOff() {
    var state = NotifyState()
    var settings = AlertSettings.standard
    settings.rules = [AlertRule(provider: .codex, percent: 50),
                      AlertRule(limit: .session, percent: 50),
                      AlertRule(isOn: false, percent: 50)]
    // The snapshot is Claude's weekly limit: none of the three applies.
    #expect(titles(snapshot(0.9), &state, settings) == [])
    settings.rules.append(AlertRule(provider: .claude, limit: .weekly, percent: 60))
    #expect(titles(snapshot(0.9), &state, settings) == ["Claude Weekly: 40% left"])
}

@Test func freeResetsNewAndExpiring() {
    var state = NotifyState()
    let old = FreeReset(kind: "full", expiresAt: now + 30 * 86_400)
    let fresh = FreeReset(kind: "full", expiresAt: now + 40 * 86_400)
    let ending = FreeReset(kind: "full", expiresAt: now + 2 * 86_400)
    #expect(titles(snapshot(0, resets: [old]), &state) == [])   // first run is silent
    #expect(titles(snapshot(0, resets: [old, fresh]), &state) == ["New free Claude reset"])
    // The list request failing (no dates) must not make them "new" again.
    #expect(titles(snapshot(0, resets: [FreeReset(kind: "reset", expiresAt: nil)]), &state) == [])
    #expect(titles(snapshot(0, resets: [old, fresh]), &state) == [])
    #expect(titles(snapshot(0, resets: [old, fresh, ending]), &state)
            == ["New free Claude reset", "Free Claude reset expiring"])
    #expect(titles(snapshot(0, resets: [old, fresh, ending]), &state) == [])
}

@Test func signInExpiryOnlyAfterItHadWorked() {
    var state = NotifyState()
    #expect(Rules.signedOut(.codex, settings: standard, state: &state) == nil)
    _ = Rules.notices(.codex, snapshot(0), settings: standard, state: &state, now: now)
    #expect(Rules.signedOut(.codex, settings: standard, state: &state) != nil)
    #expect(state.expired == ["codex"])
    #expect(Rules.signedOut(.codex, settings: standard, state: &state) == nil)
    // Signing out on purpose is not an expiry.
    _ = Rules.notices(.codex, snapshot(0), settings: standard, state: &state, now: now)
    Rules.forget(.codex, state: &state)
    #expect(Rules.signedOut(.codex, settings: standard, state: &state) == nil)
    #expect(state.expired?.isEmpty == true)
}

@Test func samplesCoverEveryKindOfAlert() {
    let titles = SampleAlerts.all(now: now).map(\.title).joined(separator: "|")
    for kind in ["% left", "filling fast", "resets soon", "has reset", "New free", "expiring", "sign-in expired"] {
        #expect(titles.contains(kind), "missing \(kind)")
    }
}

@Test func pollingSpeedsUpAndBacksOff() {
    #expect(Polling.interval(after: snapshot(0.2), now: now) == Polling.normal)
    #expect(Polling.interval(after: snapshot(0.85), now: now) == Polling.urgent)
    #expect(Polling.interval(after: snapshot(0.2, resetsIn: 600), now: now) == Polling.urgent)
    #expect([1, 2, 3, 9].map(Polling.backoff) == [300, 600, 1200, 3600])
}

@Test func alertEditorRoundTrip() {
    #expect(AlertRule.leftPercent(fromStored: 90) == 10)
    #expect(AlertRule.stored(fromLeft: 10) == 90)
    #expect(AlertRule(percent: 90).summary == "When any limit drops below 10% left")
    #expect(AlertRule(trigger: .hasReset, onlyIfUsed: 80).summary == "When any limit has reset, if 20% or less left")
}
