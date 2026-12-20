import Foundation

struct ClaudeProvider: UsageProvider {
    let id = ProviderID.claude

    func fetch(cookies: [HTTPCookie]) async throws -> UsageSnapshot {
        let orgs = try decodeJSON([Organization].self,
                                  from: await id.get("/api/organizations", cookies: cookies))
        guard let org = orgs.first(where: { $0.capabilities?.contains("chat") == true }) ?? orgs.first
        else { throw ProviderError.signedOut }
        // It goes into the next URL, so it must look like an ID.
        guard Self.isOrganizationID(org.uuid) else { throw ProviderError.http(0) }
        let data = try await id.get("/api/organizations/\(org.uuid)/usage?cedar_ember=1", cookies: cookies)
        var snapshot = try Self.parse(data, plan: Self.plan(org.capabilities ?? []), now: .now)
        // A nicety: usage still shows if this fails.
        if let account = try? await id.get("/api/account", cookies: cookies) {
            snapshot.email = try? decodeJSON(Account.self, from: account).emailAddress
        }
        return snapshot
    }

    /// "claude_pro" becomes "Pro".
    static func plan(_ capabilities: [String]) -> String? {
        capabilities.first { $0.hasPrefix("claude_") }?.dropFirst("claude_".count).capitalized
    }

    static func isOrganizationID(_ text: String) -> Bool {
        !text.isEmpty && text.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }
    }

    static func parse(_ data: Data, plan: String?, now: Date) throws -> UsageSnapshot {
        let usage = try decodeJSON(Usage.self, from: data)
        let windows = usage.limits.map { limit in
            // A model-scoped limit (Max's Fable weekly) is named after its model.
            UsageWindow(name: limit.scope?.model?.displayName.map { "\($0) · Weekly" }
                            ?? ["session": "5-hour", "weekly_all": "Weekly"][limit.kind]
                            ?? limit.kind.replacingOccurrences(of: "_", with: " ").capitalized,
                        usedFraction: limit.percent.map { $0 / 100 },
                        usedAmount: nil, limitAmount: nil,
                        resetsAt: parseDate(limit.resetsAt))
        }
        let resets = (usage.cedarEmber?.grants ?? []).flatMap { grant -> [FreeReset] in
            let expiry = parseDate(grant.endsAt)
            let starts = parseDate(grant.startsAt)
            guard grant.paused != true, expiry.map({ $0 > now }) ?? true,
                  starts.map({ $0 <= now }) ?? true else { return [] }
            // The label names the model ("one Fable reset for Max…"); type is only "full".
            let model = grant.label?.firstMatch(of: /(\w+) reset/)?.1.capitalized
            return Array(repeating: FreeReset(kind: model ?? grant.type ?? "reset", expiresAt: expiry),
                         count: min(max(0, grant.resetsLeft ?? 0), 50))
        }
        // The tier tells Max 5x from Max 20x, which the plan price needs; capabilities only say "Max".
        let tier = ["claude_pro": "Pro", "claude_max_5x": "Max 5x", "claude_max_20x": "Max 20x"][usage.cedarEmber?.eventProps?.tier ?? ""]
        var snapshot = UsageSnapshot(fetchedAt: now, plan: tier ?? plan, windows: windows,
                                     freeResets: resets, credits: nil)
        snapshot.breakdown = (usage.sevenDayBreakdown?.rows ?? [])
            .map { Share(name: $0.displayName, percent: $0.percent) }
        if let spend = usage.spend {
            var value = "Off"
            if spend.enabled == true, let used = spend.used {
                let amount = Decimal(used.amountMinor) / pow(10, min(max(0, used.exponent), 6))
                value = amount.formatted(.currency(code: used.currency)) + " used"
            }
            snapshot.details = [Detail(label: "Extra usage", value: value)]
        }
        return snapshot
    }

    private struct Organization: Decodable {
        let uuid: String
        let capabilities: [String]?
    }
    private struct Usage: Decodable {
        let limits: [Limit]
        let cedarEmber: Resets?
        let sevenDayBreakdown: Breakdown?
        let spend: Spend?
    }
    private struct Account: Decodable {
        let emailAddress: String?
    }
    private struct Breakdown: Decodable {
        let rows: [Row]?
    }
    private struct Row: Decodable {
        let displayName: String
        let percent: Double
    }
    private struct Spend: Decodable {
        let enabled: Bool?
        let used: Money?
    }
    private struct Money: Decodable {
        let amountMinor: Int
        let currency: String
        let exponent: Int
    }
    private struct Limit: Decodable {
        let kind: String
        let percent: Double?
        let resetsAt: String?
        let scope: Scope?
    }
    private struct Scope: Decodable {
        let model: Model?
    }
    private struct Model: Decodable {
        let displayName: String?
    }
    private struct Resets: Decodable {
        let grants: [Grant]?
        let eventProps: EventProps?
    }
    private struct EventProps: Decodable {
        let tier: String?
    }
    private struct Grant: Decodable {
        let type: String?
        let label: String?
        let resetsLeft: Int?
        let startsAt: String?
        let endsAt: String?
        let paused: Bool?
    }
}
