import Foundation

/// One point on a chart. Percentages only: never cookies, tokens or account details.
struct Sample: Codable, Equatable {
    let time: Date
    let provider: String
    let window: String
    let used: Double    // 0...1
}

/// Usage over time, kept in a JSON file.
struct History {
    static let keep: TimeInterval = 30 * 86_400
    /// An unchanged value is still recorded this often, so quiet periods show on the chart.
    static let heartbeat: TimeInterval = 30 * 60

    private(set) var samples: [Sample]
    private let file: JSONFile<Sample>

    init(file: URL = JSONFile<Sample>.appSupport("history.json").url) {
        self.file = JSONFile(url: file)
        samples = self.file.load()
    }

    /// When this provider's usage last actually changed.
    func lastChange(_ id: ProviderID) -> Date? {
        var previous: [String: Double] = [:]
        var latest: Date?
        for sample in samples where sample.provider == id.rawValue {
            if let old = previous[sample.window], old != sample.used { latest = sample.time }
            previous[sample.window] = sample.used
        }
        return latest
    }

    mutating func record(_ id: ProviderID, _ snapshot: UsageSnapshot) {
        let new = snapshot.windows.compactMap { window -> Sample? in
            guard let used = window.usedFraction else { return nil }
            let last = samples.last { $0.provider == id.rawValue && $0.window == window.name }
            if let last, last.used == used,
               snapshot.fetchedAt.timeIntervalSince(last.time) < Self.heartbeat { return nil }
            return Sample(time: snapshot.fetchedAt, provider: id.rawValue, window: window.name, used: used)
        }
        guard !new.isEmpty else { return }
        samples += new
        samples.removeAll { snapshot.fetchedAt.timeIntervalSince($0.time) > Self.keep }
        file.save(samples)
    }
}
