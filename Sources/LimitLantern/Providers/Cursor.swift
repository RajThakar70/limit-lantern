import Foundation

struct CursorProvider: UsageProvider {
    let id = ProviderID.cursor

    func fetch(cookies: [HTTPCookie]) async throws -> UsageSnapshot {
        var snapshot = try Self.parse(await id.get("/api/usage-summary", cookies: cookies), now: .now)
        if let me = try? await id.get("/api/auth/me", cookies: cookies) {
            snapshot.email = try? decodeJSON(Me.self, from: me).email
        }
        return snapshot
    }

    private struct Me: Decodable {
        let email: String?
    }

    // ponytail: percentage only. Money units are unverified (only a free account to test).
    static func parse(_ data: Data, now: Date) throws -> UsageSnapshot {
        // This response is already camelCase, which the decoder leaves as is.
        let summary = try decodeJSON(Summary.self, from: data)
        let window = UsageWindow(name: "Monthly",
                                 usedFraction: summary.individualUsage?.plan?.totalPercentUsed.map { $0 / 100 },
                                 usedAmount: nil, limitAmount: nil,
                                 resetsAt: parseDate(summary.billingCycleEnd))
        return UsageSnapshot(fetchedAt: now, plan: summary.membershipType?.capitalized,
                             windows: [window], freeResets: [], credits: nil)
    }

    private struct Summary: Decodable {
        let billingCycleEnd: String?
        let membershipType: String?
        let individualUsage: Individual?
    }
    private struct Individual: Decodable {
        let plan: Plan?
    }
    private struct Plan: Decodable {
        let totalPercentUsed: Double?
    }
}
