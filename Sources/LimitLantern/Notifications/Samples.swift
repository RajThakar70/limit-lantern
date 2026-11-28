import Foundation

/// One of each kind of alert, produced by the real rules, so Dev testing shows the real wording.
enum SampleAlerts {
    static func all(now: Date = .now) -> [Notice] {
        func snapshot(_ used: Double, resetsIn: TimeInterval = 5 * 3600, resets: [FreeReset] = []) -> UsageSnapshot {
            UsageSnapshot(fetchedAt: now, plan: nil,
                          windows: [UsageWindow(name: "5-hour", usedFraction: used, usedAmount: nil,
                                                limitAmount: nil, resetsAt: now + resetsIn)],
                          freeResets: resets, credits: nil)
        }
        let settings = AlertSettings.standard
        var state = NotifyState()
        func run(_ snapshot: UsageSnapshot, forecast: Forecast? = nil) -> [Notice] {
            Rules.notices(.claude, snapshot, forecasts: forecast.map { ["5-hour": $0] } ?? [:],
                          settings: settings, state: &state, now: now)
        }
        let later = FreeReset(kind: "full", expiresAt: now + 30 * 86_400)
        let soon = FreeReset(kind: "full", expiresAt: now + 2 * 86_400)

        var notices = run(snapshot(0.1, resets: [later]))           // quiet first run
        notices += run(snapshot(0.92, resets: [later]),             // threshold, filling fast
                       forecast: Forecast(perHour: 0.5, fullAt: now + 600))
        notices += run(snapshot(0.92, resetsIn: 480, resets: [later]))  // resets soon
        notices += run(snapshot(0.05, resets: [later, soon]))       // has reset, new and expiring
        notices += [Rules.signedOut(.claude, settings: settings, state: &state)].compactMap { $0 }
        return notices.map { Notice(id: "sample/\($0.id)", title: "Sample: \($0.title)", body: $0.body, kind: $0.kind) }
    }
}
