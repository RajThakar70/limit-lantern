import Foundation

/// How long to wait before asking a provider again.
enum Polling {
    static let normal: TimeInterval = 5 * 60
    static let urgent: TimeInterval = 60
    static let saving: TimeInterval = 15 * 60       // on battery or Low Power Mode
    static let maxBackoff: TimeInterval = 60 * 60
    /// The refresh loop's longest sleep between looks at what is due.
    static let tick: TimeInterval = 30
    /// Wait this long after a reset, so the provider has the new numbers.
    static let resetGrace: TimeInterval = 5

    /// Faster when a limit is nearly full or around its reset, and never sleeps past a reset.
    static func interval(after snapshot: UsageSnapshot, now: Date, saving: Bool = false) -> TimeInterval {
        let hot = snapshot.windows.contains { ($0.usedFraction ?? 0) >= 0.8 }
        // Only limits in use have a reset worth announcing. Below zero: passed, but the numbers are still old.
        let resets = snapshot.windows.filter { ($0.usedFraction ?? 0) > 0 }
            .compactMap { $0.resetsAt?.timeIntervalSince(now) }
        let nearReset = resets.contains { abs($0) <= 15 * 60 }
        let usual = hot || nearReset ? urgent : saving ? Self.saving : normal
        return min(usual, resets.filter { $0 > 0 }.min().map { $0 + resetGrace } ?? usual)
    }

    /// Sleep until the next check is due, between one second and one tick.
    static func nap(until due: [Date], now: Date) -> TimeInterval {
        min(max(due.min()?.timeIntervalSince(now) ?? tick, 1), tick)
    }

    /// 5, 10, 20, 40, then 60 minutes.
    static func backoff(failures: Int) -> TimeInterval {
        min(normal * pow(2, Double(max(0, min(failures, 10) - 1))), maxBackoff)
    }
}
