import Foundation

struct AntigravityProvider: UsageProvider {
    let id = ProviderID.antigravity

    func fetch(cookies: [HTTPCookie]) async throws -> UsageSnapshot {
        throw ProviderError.http(0)
    }

    private struct Response: Decodable {
        let status: String
        let command: Command?
        struct Command: Decodable { let data: Quota }
        struct Quota: Decodable { let groups: [Group] }
        struct Group: Decodable {
            let name: String
            let buckets: [Bucket]
        }
        struct Bucket: Decodable {
            let window: String
            let remainingFraction: Double?
            let resetTime: String?
        }
    }

    static func parse(_ data: Data, now: Date) throws -> UsageSnapshot {
        let response = try decodeJSON(Response.self, from: data)
        guard response.status == "SUCCESS" else { throw ProviderError.signedOut }
        guard let groups = response.command?.data.groups else { throw ProviderError.http(0) }
        var windows: [UsageWindow] = []
        for group in groups {
            let name = switch group.name {
            case "Gemini Models": "Gemini"
            case "Claude and GPT models": "Claude & GPT"
            default: group.name
            }
            for (key, suffix) in [("5h", "5-hour"), ("weekly", "Weekly")] {
                guard let bucket = group.buckets.first(where: { $0.window == key }) else { continue }
                windows.append(UsageWindow(name: "\(name) · \(suffix)",
                                           usedFraction: bucket.remainingFraction.map { 1 - $0 },
                                           usedAmount: nil, limitAmount: nil, resetsAt: parseDate(bucket.resetTime)))
            }
        }
        return UsageSnapshot(fetchedAt: now, plan: nil, windows: windows, freeResets: [], credits: nil)
    }
}
