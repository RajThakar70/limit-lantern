import Foundation
import Testing
@testable import LimitLantern

private var utc: Calendar {
    var calendar = Calendar(identifier: .iso8601)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}
/// Monday 30 November 2026, 10:00 UTC.
private let now = utc.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: 10))!
private let day: TimeInterval = 86_400

private func reset(_ days: Double) -> FreeReset { FreeReset(kind: "full", expiresAt: now + days * day) }

@Test func resetsSeenFirstTimeAreNotCountedAsGained() {
    var log = Weekly.track([reset(10)], of: .claude, into: [], now: now - 3 * day)
    #expect(log.map(\.firstSeen) == [nil])
    log = Weekly.track([reset(10), reset(20)], of: .claude, into: log, now: now)
    #expect(log.count == 2)
    #expect(Weekly.summary(samples: [], resets: log, now: now).resetsGained == 1)
    // A reply without dates says nothing about which resets exist.
    #expect(Weekly.track([FreeReset(kind: "reset", expiresAt: nil)], of: .claude, into: log, now: now) == log)
}

@Test func onlyResetsStillThereAtExpiryCountAsExpired() {
    // One is still listed an hour before it expires; the other vanished five days early: used.
    var log = Weekly.track([reset(-1), reset(-2)], of: .claude, into: [], now: now - 7 * day)
    log = Weekly.track([reset(-1)], of: .claude, into: log, now: now - day - 3600)
    #expect(Weekly.summary(samples: [], resets: log, now: now).resetsExpired == 1)
}

@Test func summarisesTheLastSevenDays() {
    func sample(_ used: Double, _ daysAgo: Double, _ window: String = "Weekly") -> Sample {
        Sample(time: now - daysAgo * day, provider: "claude", window: window, used: used)
    }
    let samples = [sample(0.1, 9), sample(0.4, 5), sample(0.95, 3), sample(0.05, 2), sample(0.2, 1),
                   sample(0.2, 4, "5-hour"), sample(0.92, 4, "5-hour")]
        .sorted { $0.time < $1.time }
    let summary = Weekly.summary(samples: samples, resets: [], now: now)
    #expect(summary.peakWeekly == 0.95)
    #expect(summary.timesNearlyFull == 2)          // once each for the weekly and 5-hour limits
    #expect(summary.activeDays == 5)            // 5, 4, 3, 2 and 1 days ago
    #expect(abs(summary.used - (0.3 + 0.55 + 0.05 + 0.15)) < 0.0001)
}

@Test func noticeIsDueFromMondayMorningOnce() {
    #expect(!Weekly.dueSince(lastSent: nil, now: now, calendar: utc))                // first install
    #expect(Weekly.dueSince(lastSent: now - 7 * day, now: now, calendar: utc))
    #expect(!Weekly.dueSince(lastSent: now - 60, now: now, calendar: utc))
    // Before 9:00 on Monday it is still last week's turn.
    #expect(!Weekly.dueSince(lastSent: now - 6 * day, now: now - 2 * 3600, calendar: utc))
    // The Mac was off on Monday: still sent later in the week.
    #expect(Weekly.dueSince(lastSent: now - 7 * day, now: now + 2 * day, calendar: utc))
}
