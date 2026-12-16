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

@Test func paceIsTheShareOfTimeStillToCome() throws {
    let pace = try #require(paceFraction(window("5-hour", resetsIn: 3600), now: now))
    #expect(abs(pace - 0.2) < 0.0001)
    #expect(paceFraction(window("5-hour", resetsIn: nil), now: now) == nil)
    #expect(paceFraction(window("Monthly", resetsIn: 3600), now: now) == nil)
    #expect(paceFraction(window("Weekly", resetsIn: -60), now: now) == 0)
}
