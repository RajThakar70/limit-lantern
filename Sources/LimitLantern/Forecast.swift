import Foundation

/// How fast a limit is filling, and when it would be full at that pace.
struct Forecast: Equatable {
    let perHour: Double     // fraction of the limit
    let fullAt: Date?       // nil if the window resets before it fills

    /// Short windows look at the last hour; weekly and monthly ones at the last day,
    /// so that one busy hour doesn't predict a whole week.
    static func lookback(_ window: String) -> (span: TimeInterval, minimum: TimeInterval) {
        window.hasSuffix("-hour") ? (3600, 15 * 60) : (86_400, 3 * 3600)
    }

    /// `samples` are one provider's history for this window, oldest first.
    static func make(_ window: UsageWindow, samples: [Sample], now: Date) -> Forecast? {
        guard let used = window.usedFraction else { return nil }
        let (span, minimum) = lookback(window.name)
        let cutoff = now - span

        var points = samples.filter { $0.time >= cutoff && $0.time <= now }.map { ($0.time, $0.used) }
        // The value still holding when the period began, unless the app wasn't running then.
        if let held = samples.last(where: { $0.time < cutoff }),
           cutoff.timeIntervalSince(held.time) <= History.heartbeat * 2 {
            points.insert((cutoff, held.used), at: 0)
        }
        points.append((now, used))
        // Start again after a reset (any drop).
        if let drop = points.indices.dropFirst().last(where: { points[$0].1 < points[$0 - 1].1 }) {
            points.removeFirst(drop)
        }

        let first = points[0]
        let elapsed = now.timeIntervalSince(first.0)
        guard elapsed >= minimum, used > first.1 else { return nil }
        let perSecond = (used - first.1) / elapsed
        var fullAt: Date? = used < 1 ? now + (1 - used) / perSecond : nil
        if let full = fullAt, let reset = window.resetsAt, full >= reset { fullAt = nil }
        return Forecast(perHour: perSecond * 3600, fullAt: fullAt)
    }

    /// "16%/hr" for short windows, "%/day" for long ones.
    func rate(_ window: String) -> String {
        let short = Self.lookback(window).span <= 3600
        let value = perHour * (short ? 1 : 24)
        return value.formatted(.percent.precision(.fractionLength(0...1))) + (short ? "/hr" : "/day")
    }

    var warning: String? {
        fullAt.map { "At this pace, full \($0.formatted(.dateTime.weekday(.abbreviated).hour().minute()))" }
    }
}
