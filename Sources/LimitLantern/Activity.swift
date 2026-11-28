import Foundation

enum Trend { case up, down, flat }

/// One day's product split, as the provider reported it that day.
struct ShareDay: Codable, Equatable {
    let day: Date
    let provider: String
    let name: String
    let percent: Double
}

/// A notification that was raised, for the Dashboard's list.
struct LogEntry: Codable, Equatable, Identifiable {
    var id = UUID()
    let time: Date
    let provider: ProviderID
    let kind: Notice.Kind
    let title: String
    let body: String
}

/// Figures worked out from recorded history. Pure, so they can be tested.
enum Activity {
    /// Compared with the last different value, if that change is recent enough to matter.
    static func trend(_ samples: [Sample], window: String, current: Double, now: Date) -> Trend {
        let series = samples.filter { $0.window == window }
        guard let index = series.lastIndex(where: { $0.used != current }) else { return .flat }
        let changedAt = series.indices.contains(index + 1) ? series[index + 1].time : now
        guard now.timeIntervalSince(changedAt) <= Forecast.lookback(window).span else { return .flat }
        return current > series[index].used ? .up : .down
    }

    /// How much of the weekly or monthly limit was used on each day (0...1).
    static func dailyUse(_ samples: [Sample], calendar: Calendar = .current) -> [Date: Double] {
        let series = samples.filter { $0.window == "Weekly" || $0.window == "Monthly" }
        var days: [Date: Double] = [:]
        for (before, after) in zip(series, series.dropFirst()) {
            // A drop is a reset: what shows afterwards was used since.
            let added = after.used >= before.used ? after.used - before.used : after.used
            if added > 0 { days[calendar.startOfDay(for: after.time), default: 0] += added }
        }
        return days
    }

    /// The highest point of each 5-hour session, oldest first. A drop starts a new session.
    static func sessionPeaks(_ samples: [Sample], limit: Int = 14) -> [Double] {
        var peaks: [Double] = []
        var peak = 0.0, previous = 0.0
        for sample in samples where sample.window.hasSuffix("-hour") {
            if sample.used < previous, peak > 0 {
                peaks.append(peak)
                peak = 0
            }
            peak = max(peak, sample.used)
            previous = sample.used
        }
        if peak > 0 { peaks.append(peak) }
        return Array(peaks.suffix(limit))
    }

    /// Today's split replaces anything recorded earlier today; 30 days are kept.
    static func recording(_ shares: [Share], of id: ProviderID, into log: [ShareDay],
                          now: Date, calendar: Calendar = .current) -> [ShareDay] {
        let today = calendar.startOfDay(for: now)
        return log.filter {
            now.timeIntervalSince($0.day) <= History.keep && !($0.provider == id.rawValue && $0.day == today)
        } + shares.map { ShareDay(day: today, provider: id.rawValue, name: $0.name, percent: $0.percent) }
    }
}
