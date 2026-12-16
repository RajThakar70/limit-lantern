import Foundation

/// A user-editable rule such as "When Weekly drops below 10% left". Stored as used; shown as left.
struct AlertRule: Codable, Identifiable, Equatable {
    enum Limit: String, Codable, CaseIterable, Identifiable {
        case any, session, weekly, monthly
        var id: Self { self }
        var name: String {
            switch self {
            case .any: "any limit"
            case .session: "5-hour"
            case .weekly: "weekly"
            case .monthly: "monthly"
            }
        }
        func matches(_ window: String) -> Bool {
            switch self {
            case .any: true
            case .session: window.hasSuffix("-hour")
            case .weekly: window.hasPrefix("Weekly")
            case .monthly: window.hasPrefix("Monthly")
            }
        }
    }

    enum Trigger: String, Codable, CaseIterable, Identifiable {
        case crosses, resetsSoon, hasReset
        var id: Self { self }
        var name: String {
            switch self {
            case .crosses: "drops below"
            case .resetsSoon: "is about to reset"
            case .hasReset: "has reset"
            }
        }
    }

    var id = UUID()
    var isOn = true
    var provider: ProviderID?       // nil = all
    var limit = Limit.any
    var trigger = Trigger.crosses
    var percent = 90                // for .crosses
    var minutes = 10                // for .resetsSoon
    var onlyIfUsed = 0              // condition for the two reset triggers, in percent

    var summary: String {
        let who = provider.map { "\($0.name) " } ?? ""
        let what = who + limit.name
        let condition = onlyIfUsed > 0 ? ", if \(Self.leftPercent(fromStored: onlyIfUsed))% or less left" : ""
        return switch trigger {
        case .crosses: "When \(what) drops below \(Self.leftPercent(fromStored: percent))% left"
        case .resetsSoon: "\(minutes) min before \(what) resets\(condition)"
        case .hasReset: "When \(what) has reset\(condition)"
        }
    }

    /// The editor shows "% left"; rules keep storing "% used".
    static func leftPercent(fromStored used: Int) -> Int { 100 - used }
    static func stored(fromLeft left: Int) -> Int { 100 - left }
}

/// Times of day with no notifications, in minutes after midnight.
struct QuietHours: Codable, Equatable {
    var isOn = false
    var from = 22 * 60
    var to = 7 * 60

    func contains(_ date: Date, calendar: Calendar = .current) -> Bool {
        guard isOn, from != to else { return false }
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        let minute = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        return from < to ? minute >= from && minute < to : minute >= from || minute < to
    }
}

struct AlertSettings: Codable, Equatable {
    var rules: [AlertRule]
    var freeResets = true
    var pace = true
    var signIn = true
    // Added later, so optional: settings saved by an older version must still load.
    var quiet: QuietHours?
    var weekly: Bool?                   // nil means on

    func isQuiet(_ date: Date, calendar: Calendar = .current) -> Bool {
        quiet?.contains(date, calendar: calendar) == true
    }

    static var standard: AlertSettings {
        AlertSettings(rules: [80, 90, 100].map { AlertRule(percent: $0) } + [
            AlertRule(trigger: .resetsSoon, onlyIfUsed: 80),
            AlertRule(trigger: .hasReset, onlyIfUsed: 80),
        ])
    }

    private static let key = "alertSettings"

    static func load() -> AlertSettings {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode(AlertSettings.self, from: data) { return saved }
        let settings = standard
        settings.save()     // keeps the rule IDs the same from now on
        return settings
    }

    func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }
}
