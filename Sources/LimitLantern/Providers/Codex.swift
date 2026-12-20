import Foundation

struct CodexProvider: UsageProvider {
    let id = ProviderID.codex

    func fetch(cookies: [HTTPCookie]) async throws -> UsageSnapshot {
        // The usage API rejects cookies; they only buy a short-lived token. Never stored.
        var session: AuthSession?
        do {
            session = try decodeJSON(AuthSession.self,
                                     from: await id.get("/api/auth/session", cookies: cookies))
        } catch ProviderError.signedOut {}
        if session?.accessToken == nil { fetchLog.notice("Codex session had no token, \(cookies.count) cookies") }
        let web = session?.accessToken
        // The web token can be refused while the web sign-in still works; Codex's own token still is accepted.
        let (usage, token): (Data, String) = try await Self.firstAccepted([web, Self.cliToken()]) { token in
            (try await id.get("/backend-api/wham/usage", cookies: token == web ? cookies : [], bearer: token), token)
        }
        let sent = token == web ? cookies : []
        // Expiry dates are a bonus: without them, still show usage and the reset count.
        let resets = try? await id.get("/backend-api/wham/rate-limit-reset-credits",
                                       cookies: sent, bearer: token)
        var snapshot = try Self.parse(usage: usage, resets: resets, now: .now)
        snapshot.email = session?.user?.email
        let daily = try? await id.get("/backend-api/wham/usage/daily-token-usage-breakdown",
                                      cookies: sent, bearer: token)
        snapshot.daily = daily.flatMap { try? Self.parseDaily($0) } ?? []
        snapshot.breakdown = daily.flatMap { try? Self.parseProducts($0, now: .now) } ?? []
        return snapshot
    }

    static func parseDaily(_ data: Data) throws -> [DailyUse] {
        let format = Date.ISO8601FormatStyle(timeZone: .current).year().month().day()
        return try decodeJSON(Daily.self, from: data).data.flatMap { day -> [DailyUse] in
            guard let date = try? Date(day.date, strategy: format) else { return [] }
            return (day.models ?? []).filter { $0.credits > 0 }
                .map { DailyUse(day: date, model: $0.model, value: $0.credits) }
        }
    }

    /// This week's use by product (CLI, desktop app, ...) as shares of 100: the top three, then "Other".
    static func parseProducts(_ data: Data, now: Date) throws -> [Share] {
        let format = Date.ISO8601FormatStyle(timeZone: .current).year().month().day()
        var totals: [String: Double] = [:]
        // Read as plain JSON: the product keys must stay exactly as sent.
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        for day in json?["data"] as? [[String: Any]] ?? [] {
            guard let text = day["date"] as? String, let date = try? Date(text, strategy: format),
                  now.timeIntervalSince(date) < 7 * 86_400 else { continue }
            for (key, value) in day["product_surface_usage_values"] as? [String: Any] ?? [:] {
                totals[key, default: 0] += (value as? NSNumber)?.doubleValue ?? 0
            }
        }
        let sum = totals.values.reduce(0, +)
        guard sum > 0 else { return [] }
        let ranked = totals.filter { $0.value > 0 }.sorted { ($0.value, $1.key) > ($1.value, $0.key) }
        var shares = ranked.prefix(3).map { Share(name: productName($0.key), percent: $0.value / sum * 100) }
        let rest = ranked.dropFirst(3).reduce(0) { $0 + $1.value }
        if rest > 0 { shares.append(Share(name: "Other", percent: rest / sum * 100)) }
        return shares
    }

    private static func productName(_ key: String) -> String {
        let special = ["cli": "CLI", "vscode": "VS Code", "jetbrains": "JetBrains", "sdk": "SDK", "github": "GitHub"]
        let words = key.replacingOccurrences(of: "_", with: " ")
        return special[key] ?? words.prefix(1).uppercased() + words.dropFirst()
    }

    static func parse(usage: Data, resets: Data?, now: Date) throws -> UsageSnapshot {
        let usage = try decodeJSON(Usage.self, from: usage)
        let windows = [usage.rateLimit?.primaryWindow, usage.rateLimit?.secondaryWindow]
            .compactMap { $0 }
            .map { window in
                UsageWindow(name: name(seconds: window.limitWindowSeconds),
                            usedFraction: window.usedPercent / 100,
                            usedAmount: nil, limitAmount: nil,
                            resetsAt: window.resetAt.map { Date(timeIntervalSince1970: $0) })
            }

        let freeResets: [FreeReset]
        if let resets, let list = try? decodeJSON(ResetList.self, from: resets) {
            freeResets = list.credits
                .filter { $0.status == "available" }
                .map { FreeReset(kind: $0.title ?? "reset", expiresAt: parseDate($0.expiresAt)) }
                .filter { $0.expiresAt.map { $0 > now } ?? true }
        } else {
            freeResets = Array(repeating: FreeReset(kind: "reset", expiresAt: nil),
                               count: min(max(0, usage.rateLimitResetCredits?.availableCount ?? 0), 50))
        }

        let credits = usage.credits?.balance.flatMap { Decimal(string: $0) }
        var snapshot = UsageSnapshot(fetchedAt: now, plan: usage.planType?.capitalized, windows: windows,
                                     freeResets: freeResets, credits: credits)
        snapshot.details = credits.map { [Detail(label: "Credits", value: $0.formatted())] } ?? []
        return snapshot
    }

    /// The Codex app's own sign-in. Read only: never refreshed or written, so Codex stays logged in.
    static func cliToken(at file: URL = .homeDirectory.appending(path: ".codex/auth.json")) -> String? {
        struct Auth: Decodable { struct Tokens: Decodable { let accessToken: String? }; let tokens: Tokens? }
        guard let data = try? Data(contentsOf: file) else { return nil }
        return (try? decodeJSON(Auth.self, from: data))?.tokens?.accessToken
    }

    /// Tries each token in turn; only a sign-in rejection moves on to the next.
    static func firstAccepted<T>(_ tokens: [String?], _ request: (String) async throws -> T) async throws -> T {
        for token in tokens.compactMap({ $0 }) {
            do { return try await request(token) } catch ProviderError.signedOut {}
        }
        throw ProviderError.signedOut
    }

    static func name(seconds: Int) -> String {
        switch seconds {
        case 604_800: "Weekly"
        case 86_400...: "\(seconds / 86_400)-day"
        default: "\(seconds / 3600)-hour"
        }
    }

    private struct AuthSession: Decodable {
        let accessToken: String?
        let user: User?
    }
    private struct User: Decodable {
        let email: String?
    }
    private struct Daily: Decodable {
        let data: [Day]
    }
    private struct Day: Decodable {
        let date: String
        let models: [Model]?
    }
    private struct Model: Decodable {
        let model: String
        let credits: Double
    }
    private struct Usage: Decodable {
        let planType: String?
        let rateLimit: RateLimit?
        let credits: Credits?
        let rateLimitResetCredits: ResetCount?
    }
    private struct RateLimit: Decodable {
        let primaryWindow: Window?
        let secondaryWindow: Window?
    }
    private struct Window: Decodable {
        let usedPercent: Double
        let limitWindowSeconds: Int
        let resetAt: Double?
    }
    private struct Credits: Decodable {
        let balance: String?
    }
    private struct ResetCount: Decodable {
        let availableCount: Int?
    }
    private struct ResetList: Decodable {
        let credits: [Reset]
    }
    private struct Reset: Decodable {
        let status: String
        let expiresAt: String?
        let title: String?
    }
}
