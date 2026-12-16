import Foundation

enum ProviderID: String, CaseIterable, Identifiable, Codable {
    case claude, codex, cursor, antigravity

    static let visible: [ProviderID] = [.claude, .codex, .antigravity]

    var id: Self { self }
    var name: String { rawValue.capitalized }
    /// Every domain this provider keeps sign-in data on.
    var ownDomains: [String] {
        switch self {
        case .claude: ["claude.ai", "anthropic.com"]
        case .codex: ["chatgpt.com", "openai.com"]
        case .cursor: ["cursor.com", "cursor.sh", "workos.com"]
        case .antigravity: []
        }
    }
    var host: String {
        switch self {
        case .claude: "claude.ai"
        case .codex: "chatgpt.com"
        case .cursor: "cursor.com"
        case .antigravity: "antigravity.google"
        }
    }
    var loginURL: URL {
        switch self {
        case .claude: URL(string: "https://claude.ai/login")!
        case .codex: URL(string: "https://chatgpt.com/auth/login")!
        case .cursor: URL(string: "https://cursor.com/dashboard")!
        case .antigravity: URL(string: "https://antigravity.google")!
        }
    }
}

/// One limit, e.g. "5-hour" or "Weekly". Every provider is converted into these.
struct UsageWindow: Equatable, Sendable {
    let name: String
    let usedFraction: Double?   // 0...1
    let usedAmount: Decimal?
    let limitAmount: Decimal?
    let resetsAt: Date?
}

extension [UsageWindow] {
    /// Weekly limits first (owner's choice); the order is otherwise kept.
    var weeklyFirst: [UsageWindow] {
        filter { $0.name.hasSuffix("Weekly") } + filter { !$0.name.hasSuffix("Weekly") }
    }
}

/// A banked reset the user can redeem on the provider's site. The app never redeems it.
struct FreeReset: Equatable, Sendable {
    let kind: String
    let expiresAt: Date?
}

struct UsageSnapshot: Equatable, Sendable {
    let fetchedAt: Date
    let plan: String?
    let windows: [UsageWindow]
    let freeResets: [FreeReset]
    let credits: Decimal?
    var email: String? = nil            // shown on screen only, never written to history
    var breakdown: [Share] = []         // this week's usage by product (Claude)
    var daily: [DailyUse] = []          // use per day and model (Codex)
    var details: [Detail] = []          // extra usage, credits
}

struct Share: Equatable, Sendable {
    let name: String
    let percent: Double                 // 0...100, of what was used
}

struct DailyUse: Equatable, Sendable {
    let day: Date
    let model: String
    let value: Double                   // percent, as the provider reports it
}

struct Detail: Equatable, Sendable {
    let label: String
    let value: String
}

/// One per provider. See knowledge/providers.md for the endpoints.
protocol UsageProvider: Sendable {
    var id: ProviderID { get }
    func fetch(cookies: [HTTPCookie]) async throws -> UsageSnapshot
}
