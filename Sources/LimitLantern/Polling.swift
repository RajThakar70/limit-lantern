import Foundation

/// How long to wait before asking a provider again.
enum Polling {
    static let normal: TimeInterval = 5 * 60
    static let urgent: TimeInterval = 60
    static let saving: TimeInterval = 15 * 60       // on battery or Low Power Mode
    static let maxBackoff: TimeInterval = 60 * 60

    /// Faster when a limit is nearly full or about to reset.
    static func interval(after snapshot: UsageSnapshot, now: Date, saving: Bool = false) -> TimeInterval {
        let hot = snapshot.windows.contains { window in
            let used = window.usedFraction ?? 0
            let resetsSoon = used > 0 && window.resetsAt.map { (0...(15 * 60)).contains($0.timeIntervalSince(now)) } == true
            return used >= 0.8 || resetsSoon
        }
        return hot ? urgent : saving ? Self.saving : normal
    }

    /// 5, 10, 20, 40, then 60 minutes.
    static func backoff(failures: Int) -> TimeInterval {
        min(normal * pow(2, Double(max(0, min(failures, 10) - 1))), maxBackoff)
    }
}
