import Foundation

struct Notice: Equatable {
    enum Kind: String, Codable { case rule, pace, reset, freeReset, signIn }
    let id: String
    let title: String
    let body: String
    var kind = Kind.rule
}

/// What has already been announced, so each thing is said once. Saved between launches.
/// New fields must be optional, so state saved by an older version still loads.
struct NotifyState: Codable, Equatable {
    var seenResets: [String: Set<String>] = [:] // provider -> free resets already known
    var expiryWarned: Set<String> = []
    var signedIn: Set<String> = []
    var projected: Set<String>?
    var fired: Set<String>?                     // "rule/provider/window" currently triggered
    var expired: Set<String>?                   // signed out without the user asking
}

enum Rules {
    static func notices(_ id: ProviderID, _ snapshot: UsageSnapshot,
                        forecasts: [String: Forecast] = [:], settings: AlertSettings,
                        state: inout NotifyState, now: Date) -> [Notice] {
        var notices: [Notice] = []
        var fired = state.fired ?? []
        state.signedIn.insert(id.rawValue)
        state.expired?.remove(id.rawValue)

        for window in snapshot.windows {
            guard let used = window.usedFraction else { continue }
            let key = "\(id.rawValue)/\(window.name)"
            let label = "\(id.name) \(window.name)"
            let percent = Int((used * 100).rounded(.down))
            let left = window.resetsAt?.timeIntervalSince(now) ?? .infinity
            var crossed: [Int] = []

            for rule in settings.rules where rule.isOn
                && (rule.provider == nil || rule.provider == id) && rule.limit.matches(window.name) {
                let ruleKey = "\(rule.id)/\(key)"
                switch rule.trigger {
                case .crosses:
                    if percent < rule.percent { fired.remove(ruleKey) }
                    else if fired.insert(ruleKey).inserted { crossed.append(rule.percent) }
                case .resetsSoon:
                    if percent >= max(1, rule.onlyIfUsed), left > 0, left <= Double(rule.minutes) * 60 {
                        if fired.insert(ruleKey).inserted {
                            notices.append(Notice(id: ruleKey, title: "\(label) resets soon",
                                                  body: "In about \(max(1, Int(left / 60))) min.", kind: .reset))
                        }
                    } else {
                        fired.remove(ruleKey)
                    }
                case .hasReset:
                    // Armed while in use; a drop back under the mark means it reset.
                    if percent >= max(1, rule.onlyIfUsed) { fired.insert(ruleKey) }
                    else if fired.remove(ruleKey) != nil {
                        notices.append(Notice(id: ruleKey, title: "\(label) has reset",
                                              body: "You have \(100 - percent)% left.", kind: .reset))
                    }
                }
            }

            // Several thresholds crossed at once: say only the highest.
            if let top = crossed.max() {
                var body = "You have \(100 - percent)% left."
                if percent >= 90, !snapshot.freeResets.isEmpty {
                    let count = snapshot.freeResets.count
                    body += " You have \(count) free reset\(count == 1 ? "" : "s")"
                    if let expiry = snapshot.freeResets.compactMap(\.expiresAt).min() {
                        body += ", \(count == 1 ? "expires" : "next expires") \(day(expiry))"
                    }
                    body += "."
                }
                notices.append(Notice(id: "\(key)/level", title: "\(label): \(100 - top)% left", body: body))
            }

            // Once per cycle: at least half used and on course to be full within 2 hours.
            if used < 0.5 {
                state.projected?.remove(key)
            } else if settings.pace, used < 1, let full = forecasts[window.name]?.fullAt,
                      full.timeIntervalSince(now) <= 2 * 3600,
                      state.projected?.contains(key) != true {
                state.projected = (state.projected ?? []).union([key])
                let minutes = max(1, Int(full.timeIntervalSince(now) / 60))
                notices.append(Notice(id: "\(key)/pace", title: "\(label) is filling fast",
                                      body: "At this pace it's full in about \(minutes) min.", kind: .pace))
            }
        }
        state.fired = fired

        // Tracked even when the alerts are off, so turning them on doesn't replay old news.
        let freeResetNotices = freeResetNotices(id, snapshot, state: &state, now: now)
        return settings.freeResets ? notices + freeResetNotices : notices
    }

    private static func freeResetNotices(_ id: ProviderID, _ snapshot: UsageSnapshot,
                                         state: inout NotifyState, now: Date) -> [Notice] {
        var notices: [Notice] = []
        // Only resets with an expiry date can be told apart.
        let dated = snapshot.freeResets.compactMap { reset in
            reset.expiresAt.map { (key: "\(id.rawValue)/\(Int($0.timeIntervalSince1970))", expiry: $0) }
        }
        // Nothing recorded yet means first run: remember what is there without announcing it.
        if let seen = state.seenResets[id.rawValue] {
            for reset in dated where !seen.contains(reset.key) {
                notices.append(Notice(id: "\(reset.key)/new", title: "New free \(id.name) reset",
                                      body: "Expires \(day(reset.expiry)).", kind: .freeReset))
            }
        }
        // A failed reset list has no dates; don't let that count as "no resets seen".
        if !dated.isEmpty || snapshot.freeResets.isEmpty {
            state.seenResets[id.rawValue, default: []].formUnion(dated.map(\.key))
        }
        for reset in dated {
            let left = reset.expiry.timeIntervalSince(now)
            guard left > 0, let days = [1, 3].first(where: { left <= Double($0) * 86_400 }),
                  state.expiryWarned.insert("\(reset.key)/\(days)").inserted else { continue }
            notices.append(Notice(id: "\(reset.key)/expiry", title: "Free \(id.name) reset expiring",
                                  body: "Expires within \(days) day\(days == 1 ? "" : "s") (\(day(reset.expiry))).",
                                  kind: .freeReset))
        }
        return notices
    }

    /// Marks the sign-in as expired if this provider had been working.
    static func signedOut(_ id: ProviderID, settings: AlertSettings, state: inout NotifyState) -> Notice? {
        guard state.signedIn.remove(id.rawValue) != nil else { return nil }
        state.expired = (state.expired ?? []).union([id.rawValue])
        guard settings.signIn else { return nil }
        return Notice(id: "\(id.rawValue)/signin", title: "\(id.name) sign-in expired",
                      body: "Sign in again from Settings.", kind: .signIn)
    }

    /// The user signed out on purpose: nothing expired.
    static func forget(_ id: ProviderID, state: inout NotifyState) {
        state.signedIn.remove(id.rawValue)
        state.expired?.remove(id.rawValue)
    }

    private static func day(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day())
    }
}
