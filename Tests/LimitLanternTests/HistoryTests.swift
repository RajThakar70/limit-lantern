import Foundation
import Testing
@testable import LimitLantern

private func snapshot(_ used: Double, at seconds: TimeInterval) -> UsageSnapshot {
    UsageSnapshot(fetchedAt: Date(timeIntervalSince1970: seconds), plan: nil,
                  windows: [UsageWindow(name: "Weekly", usedFraction: used, usedAmount: nil,
                                        limitAmount: nil, resetsAt: nil)],
                  freeResets: [], credits: nil)
}

private func temporaryFile() -> URL {
    URL.temporaryDirectory.appending(path: "\(UUID().uuidString)/history.json")
}

@Test func historySkipsRepeatsPrunesAndReloads() {
    let file = temporaryFile()
    var history = History(file: file)
    history.record(.claude, snapshot(0.1, at: 0))
    history.record(.claude, snapshot(0.1, at: 300))                   // unchanged: skipped
    history.record(.claude, snapshot(0.2, at: 600))                   // changed
    history.record(.claude, snapshot(0.2, at: 600 + History.heartbeat))
    #expect(history.samples.map(\.used) == [0.1, 0.2, 0.2])
    #expect(History(file: file).samples == history.samples)
    history.record(.claude, snapshot(0.3, at: History.keep + 100))    // first one is now too old
    #expect(history.samples.map(\.used) == [0.2, 0.2, 0.3])
}

@Test func lastChangeIgnoresRepeats() {
    var history = History(file: temporaryFile())
    history.record(.claude, snapshot(0.1, at: 0))
    #expect(history.lastChange(.claude) == nil)
    history.record(.claude, snapshot(0.2, at: 600))
    history.record(.claude, snapshot(0.2, at: 600 + History.heartbeat))
    #expect(history.lastChange(.claude) == Date(timeIntervalSince1970: 600))
}

@MainActor @Test func menuBarShowsTheChosenOrMostRecentlyChanged() {
    let usage: [ProviderID: Double] = [.claude: 0.2, .codex: 0.9]
    func pick(_ choice: String, _ changed: [ProviderID: Date]) -> ProviderID? {
        MenuBarIcon.account(choice, usage: usage, changed: changed, expired: [])
    }
    #expect(pick("auto", [.claude: .now, .codex: .distantPast]) == .claude)
    #expect(pick("auto", [:]) == .codex)            // nothing changed yet: the fullest
    #expect(pick("claude", [.codex: .now]) == .claude)
}

@Test func unreadableHistoryIsSetAsideNotOverwritten() throws {
    let file = temporaryFile()
    try FileManager.default.createDirectory(at: file.deletingLastPathComponent(),
                                            withIntermediateDirectories: true)
    try Data("not json".utf8).write(to: file)
    #expect(History(file: file).samples.isEmpty)
    #expect(try String(contentsOf: file.appendingPathExtension("bad"), encoding: .utf8) == "not json")
}

private func point(_ window: String, _ used: Double, _ seconds: TimeInterval) -> Sample {
    Sample(time: Date(timeIntervalSince1970: seconds), provider: "claude", window: window, used: used)
}

@Test func trendLooksAtTheLastRecentChange() {
    func trend(_ samples: [Sample], _ current: Double, at now: TimeInterval) -> Trend {
        Activity.trend(samples, window: "5-hour", current: current, now: Date(timeIntervalSince1970: now))
    }
    let rising = [point("5-hour", 0.1, 0), point("5-hour", 0.2, 600)]
    #expect(trend(rising, 0.2, at: 900) == .up)
    #expect(trend(rising, 0.2, at: 10_000) == .flat)        // too long ago
    #expect(trend([point("5-hour", 0.8, 0), point("5-hour", 0, 600)], 0, at: 700) == .down)
    #expect(trend([], 0.2, at: 0) == .flat)
}

@Test func dailyUseAndSessionPeaks() {
    let weekly = [point("Weekly", 0.1, 0), point("Weekly", 0.3, 100), point("Weekly", 0.05, 200)]
    #expect(abs(Activity.dailyUse(weekly).values.reduce(0, +) - 0.25) < 0.0001)   // +20, reset, +5
    let sessions = [point("5-hour", 0.2, 0), point("5-hour", 0.6, 1), point("5-hour", 0, 2),
                    point("5-hour", 0.3, 3), point("Weekly", 0.9, 4)]
    #expect(Activity.sessionPeaks(sessions) == [0.6, 0.3])
}

@Test func productSplitKeepsOneRecordPerDay() {
    let now = Date(timeIntervalSince1970: 3_000_000)
    var log = Activity.recording([Share(name: "Chat", percent: 10)], of: .claude, into: [], now: now)
    log = Activity.recording([Share(name: "Chat", percent: 20)], of: .claude, into: log, now: now + 60)
    #expect(log.map(\.percent) == [20])
    log = Activity.recording([Share(name: "Chat", percent: 30)], of: .claude, into: log, now: now + 86_400)
    #expect(log.map(\.percent) == [20, 30])
}
