import Testing
@testable import LimitLantern

@Test func cookiesOnlyGoToTheirOwnHost() {
    #expect(Session.matches(cookieDomain: "claude.ai", host: "claude.ai"))
    #expect(Session.matches(cookieDomain: ".claude.ai", host: "claude.ai"))
    #expect(!Session.matches(cookieDomain: "evilclaude.ai", host: "claude.ai"))
    #expect(!Session.matches(cookieDomain: "claude.ai", host: "evilclaude.ai"))
    #expect(!Session.matches(cookieDomain: "accounts.google.com", host: "claude.ai"))
}
