import Foundation
import Testing
@testable import LimitLantern

private var utc: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}
private func clock(_ hour: Int, _ minute: Int = 0) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: hour, minute: minute))!
}

@Test func quietHoursWrapPastMidnight() {
    let night = QuietHours(isOn: true, from: 22 * 60, to: 7 * 60)
    #expect(night.contains(clock(23), calendar: utc))
    #expect(night.contains(clock(6, 59), calendar: utc))
    #expect(!night.contains(clock(7), calendar: utc))
    #expect(!night.contains(clock(12), calendar: utc))
    let lunch = QuietHours(isOn: true, from: 12 * 60, to: 13 * 60)
    #expect(lunch.contains(clock(12, 30), calendar: utc) && !lunch.contains(clock(13), calendar: utc))
    #expect(!QuietHours(isOn: true, from: 60, to: 60).contains(clock(1), calendar: utc))
    #expect(!QuietHours(isOn: false, from: 0, to: 1439).contains(clock(1), calendar: utc))
}

@Test func settingsFromTheLastVersionKeepTheirRules() throws {
    let old = #"{"rules":[{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","isOn":true,"limit":"any","trigger":"crosses","percent":20,"minutes":10,"onlyIfUsed":0}],"freeResets":true,"pace":false,"signIn":true}"#
    let settings = try JSONDecoder().decode(AlertSettings.self, from: Data(old.utf8))
    #expect(settings.rules.map(\.percent) == [20])
    #expect(!settings.isQuiet(clock(23), calendar: utc))
}

@Test func savingPowerSlowsOnlyTheQuietChecks() {
    func snapshot(_ used: Double) -> UsageSnapshot {
        UsageSnapshot(fetchedAt: clock(1), plan: nil,
                      windows: [UsageWindow(name: "Weekly", usedFraction: used, usedAmount: nil,
                                            limitAmount: nil, resetsAt: nil)],
                      freeResets: [], credits: nil)
    }
    #expect(Polling.interval(after: snapshot(0.2), now: clock(1), saving: true) == Polling.saving)
    #expect(Polling.interval(after: snapshot(0.9), now: clock(1), saving: true) == Polling.urgent)
    #expect(Polling.interval(after: snapshot(0.2), now: clock(1)) == Polling.normal)
}
