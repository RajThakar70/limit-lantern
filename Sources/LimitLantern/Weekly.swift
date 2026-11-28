import Foundation

/// A free reset that has been seen, so we can tell later whether it appeared or expired unused.
struct ResetRecord: Codable, Equatable {
    let provider: ProviderID
    let expiry: Date
    let firstSeen: Date?        // nil: already there when we started looking
    var lastSeen: Date
}

struct WeekSummary: Equatable {
    var peakWeekly: Double?
    var timesNearlyFull = 0
    var activeDays = 0
    var resetsGained = 0
    var resetsExpired = 0
    var used = 0.0              // share of the weekly or monthly limit used in these 7 days
}

enum Weekly {
    private static let week: TimeInterval = 7 * 86_400

    static func track(_ resets: [FreeReset], of id: ProviderID, into log: [ResetRecord], now: Date) -> [ResetRecord] {
        // Without expiry dates they can't be told apart.
        guard resets.allSatisfy({ $0.expiresAt != nil }) else { return log }
        var log = log.filter { now.timeIntervalSince($0.expiry) <= History.keep }
        let firstLook = !log.contains { $0.provider == id }
        for expiry in Set(resets.compactMap(\.expiresAt)) {
            if let index = log.firstIndex(where: { $0.provider == id && $0.expiry == expiry }) {
                log[index].lastSeen = now
            } else {
                log.append(ResetRecord(provider: id, expiry: expiry, firstSeen: firstLook ? nil : now, lastSeen: now))
            }
        }
        return log
    }

    /// `samples` and `resets` are one provider's, samples oldest first.
    static func summary(samples: [Sample], resets: [ResetRecord], now: Date,
                        calendar: Calendar = .current) -> WeekSummary {
        let start = now - week
        var summary = WeekSummary()
        var previous: [String: Double] = [:]
        var days: Set<Date> = []
        for sample in samples {
            let before = previous[sample.window]
            previous[sample.window] = sample.used
            guard sample.time > start, sample.time <= now else { continue }
            let isLong = sample.window == "Weekly" || sample.window == "Monthly"
            if isLong { summary.peakWeekly = max(summary.peakWeekly ?? 0, sample.used) }
            if sample.used >= 0.9, (before ?? 0) < 0.9 { summary.timesNearlyFull += 1 }
            guard let before else { continue }
            // A drop is a reset: what shows afterwards was used since.
            let added = sample.used >= before ? sample.used - before : sample.used
            if added > 0 {
                days.insert(calendar.startOfDay(for: sample.time))
                if isLong { summary.used += added }
            }
        }
        summary.activeDays = days.count
        summary.resetsGained = resets.filter { ($0.firstSeen ?? .distantPast) > start }.count
        // Still listed in its last day means nobody used it.
        summary.resetsExpired = resets.filter {
            $0.expiry > start && $0.expiry <= now && $0.expiry.timeIntervalSince($0.lastSeen) <= 86_400
        }.count
        return summary
    }

    /// Due once from each Monday 9:00. Never on the first run, when there is no week to report.
    static func dueSince(lastSent: Date?, now: Date, calendar: Calendar = .current) -> Bool {
        guard let lastSent,
              let monday = calendar.nextDate(after: now, matching: DateComponents(hour: 9, weekday: 2),
                                             matchingPolicy: .nextTime, direction: .backward)
        else { return false }
        return lastSent < monday
    }

    static func notice(_ summaries: [ProviderID: WeekSummary]) -> Notice? {
        guard let top = summaries.max(by: { $0.value.used < $1.value.used }), top.value.activeDays > 0
        else { return nil }
        let full = summaries.values.reduce(0) { $0 + $1.timesNearlyFull }
        return Notice(id: "weekly", title: "Your week",
                      body: "\(top.key.name) was used most, on \(top.value.activeDays) days. "
                          + "Limits reached 90% \(full) time\(full == 1 ? "" : "s").")
    }
}
