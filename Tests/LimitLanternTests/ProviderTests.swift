import Foundation
import Testing
@testable import LimitLantern

private func fixture(_ name: String) throws -> Data {
    try Data(contentsOf: URL(filePath: #filePath)
        .appending(path: "../../../knowledge/fixtures/\(name).json").standardized)
}

/// 26 Nov 2026, the day the samples were recorded.
private let now = parseDate("2026-11-26T15:00:00Z")!

@Test func claudeUsageAndFreeReset() throws {
    let snapshot = try ClaudeProvider.parse(fixture("claude-usage"), plan: "Pro", now: now)
    #expect(snapshot.windows.map(\.name) == ["5-hour", "Weekly"])
    #expect(snapshot.windows.map(\.usedFraction) == [0.05, 0.01])
    #expect(snapshot.windows.allSatisfy { $0.resetsAt != nil })
    #expect(snapshot.freeResets == [FreeReset(kind: "full", expiresAt: parseDate("2026-12-10T22:00:00+00:00"))])
    #expect(ClaudeProvider.plan(["chat", "claude_pro"]) == "Pro")
}

@Test func claudeBreakdownAndCodexDaily() throws {
    let claude = try ClaudeProvider.parse(fixture("claude-usage"), plan: nil, now: now)
    #expect(claude.breakdown.map(\.name) == ["Claude Code", "Cowork"])
    #expect(claude.details == [Detail(label: "Extra usage", value: "Off")])
    let daily = try CodexProvider.parseDaily(fixture("codex-daily"))
    #expect(daily.map(\.model) == ["gpt-6.2-sol", "gpt-6.2-sol"])   // unused models are dropped
}

@Test func codexProductSplit() throws {
    let shares = try CodexProvider.parseProducts(fixture("codex-daily"), now: parseDate("2026-11-26T15:00:00Z")!)
    #expect(shares.map(\.name) == ["Work web", "CLI", "VS Code", "Other"])
    #expect(shares.map { Int($0.percent.rounded()) } == [60, 30, 6, 4])
}

@Test func claudeExpiredResetIsHidden() throws {
    let later = parseDate("2027-01-01T00:00:00Z")!
    #expect(try ClaudeProvider.parse(fixture("claude-usage"), plan: nil, now: later).freeResets.isEmpty)
}

@Test func codexUsageAndBankedResets() throws {
    let snapshot = try CodexProvider.parse(usage: fixture("codex-usage"),
                                           resets: fixture("codex-resets"), now: now)
    #expect(snapshot.plan == "Plus")
    #expect(snapshot.windows.map(\.name) == ["5-hour", "Weekly"])
    #expect(snapshot.windows[0].resetsAt == Date(timeIntervalSince1970: 1_795_719_982))
    #expect(snapshot.freeResets.count == 2)
    #expect(snapshot.freeResets.compactMap(\.expiresAt).count == 2)
}

@Test func codexKeepsResetCountWhenListFails() throws {
    let snapshot = try CodexProvider.parse(usage: fixture("codex-usage"), resets: nil, now: now)
    #expect(snapshot.freeResets.count == 4)
}

@Test func cursorUsage() throws {
    let snapshot = try CursorProvider.parse(fixture("cursor-usage-summary"), now: now)
    #expect(snapshot.plan == "Free")
    #expect(snapshot.windows.first?.usedFraction == 0)
    #expect(snapshot.windows.first?.resetsAt == parseDate("2026-12-26T14:05:05.367Z"))
}

@Test func oneRejectionIsNotASignOut() async throws {
    actor Server {
        var rejections: Int
        init(_ rejections: Int) { self.rejections = rejections }
        func answer() throws -> String {
            if rejections > 0 { rejections -= 1; throw ProviderError.signedOut }
            return "ok"
        }
    }
    let hiccup = Server(1)
    #expect(try await confirmingSignOut(delay: .zero) { try await hiccup.answer() } == "ok")
    let gone = Server(2)
    await #expect(throws: ProviderError.signedOut) {
        try await confirmingSignOut(delay: .zero) { try await gone.answer() }
    }
}

@Test func antigravityGroupsAndWindows() throws {
    let snapshot = try AntigravityProvider.parse(fixture("agy-usage"), now: now)
    let windows = snapshot.windows
    try #require(windows.map(\.name) == ["Gemini · 5-hour", "Gemini · Weekly",
                                       "Claude & GPT · 5-hour", "Claude & GPT · Weekly"])
    #expect(windows.compactMap(\.usedFraction).map { ($0 * 100).rounded() / 100 } == [0.10, 0.07, 0, 0.5])
    #expect(windows[2].resetsAt == nil)
    #expect(windows[1].resetsAt == parseDate("2026-12-22T11:45:01Z"))
    #expect(snapshot.plan == nil)
    #expect(snapshot.freeResets.isEmpty)
}

@Test func antigravityFailureIsSignedOut() throws {
    #expect(throws: ProviderError.signedOut) {
        try AntigravityProvider.parse(Data(#"{"status":"ERROR"}"#.utf8), now: now)
    }
    let data = Data("""
        {"status":"SUCCESS","command":{"data":{"groups":[{"name":"Other","buckets":[{"window":"5h"}]}]}}}
        """.utf8)
    let snapshot = try AntigravityProvider.parse(data, now: now)
    #expect(snapshot.windows.first?.name == "Other · 5-hour")
    #expect(snapshot.windows.first?.usedFraction == nil)
}

@Test func agyIsFoundOnTheFixedPaths() throws {
    let files = FileManager.default
    let dir = files.temporaryDirectory.appending(path: UUID().uuidString)
    try files.createDirectory(at: dir, withIntermediateDirectories: false)
    defer { try? files.removeItem(at: dir) }
    let agy = dir.appending(path: "agy")
    try Data().write(to: agy)
    #expect(AntigravityProvider.findAgy(in: [dir]) == nil)
    try files.setAttributes([.posixPermissions: 0o700], ofItemAtPath: agy.path)
    #expect(AntigravityProvider.findAgy(in: [dir]) == agy)
    #expect(AntigravityProvider.findAgy(in: []) == nil)
}

@Test @MainActor func hiddenProviderIsNotShownInTheMenuBar() {
    let usage: [ProviderID: Double] = [.cursor: 0.5, .claude: 0.2]
    #expect(MenuBarIcon.account("cursor", usage: usage, changed: [:], expired: []) == .claude)
    #expect(MenuBarIcon.account("auto", usage: usage, changed: [:], expired: []) == .claude)
    #expect(MenuBarIcon.account("auto", usage: [:], changed: [:], expired: [.cursor]) == nil)
}

@Test func codexReadsOnlyTheAccessTokenFromItsLogin() throws {
    let file = FileManager.default.temporaryDirectory.appending(path: "codex-auth-\(UUID()).json")
    try Data(#"{"auth_mode":"chatgpt","tokens":{"access_token":"cli","refresh_token":"r"}}"#.utf8).write(to: file)
    defer { try? FileManager.default.removeItem(at: file) }
    #expect(CodexProvider.cliToken(at: file) == "cli")
    #expect(CodexProvider.cliToken(at: file.appending(path: "missing")) == nil)
}

@Test func codexFallsBackToTheNextTokenOnlyWhenRejected() async throws {
    let rejectWeb: (String) async throws -> String = { token in
        if token == "web" { throw ProviderError.signedOut }
        return token
    }
    #expect(try await CodexProvider.firstAccepted(["web", "cli"], rejectWeb) == "cli")
    #expect(try await CodexProvider.firstAccepted([nil, "cli"], rejectWeb) == "cli")
    await #expect(throws: ProviderError.signedOut) {
        try await CodexProvider.firstAccepted(["web", nil], rejectWeb)
    }
    await #expect(throws: ProviderError.http(500)) {
        try await CodexProvider.firstAccepted(["web", "cli"]) { _ -> String in throw ProviderError.http(500) }
    }
}

@Test func claudeMaxNamesFableLimitAndReset() throws {
    let snapshot = try ClaudeProvider.parse(fixture("claude-usage-max"), plan: "Max", now: now)
    #expect(snapshot.windows.map(\.name) == ["5-hour", "Weekly", "Fable · Weekly"])
    #expect(snapshot.freeResets.map(\.kind) == ["Fable"])
    #expect(snapshot.plan == "Max 5x")
}
