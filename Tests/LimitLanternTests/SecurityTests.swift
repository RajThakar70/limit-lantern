import Foundation
import Testing
@testable import LimitLantern

@Test func requestsKeepNothingOnDisk() {
    let configuration = Session.network.configuration
    #expect(configuration.urlCache == nil)
    #expect(configuration.httpCookieStorage == nil)
}

@Test func signOutAlsoForgetsRelatedLogins() {
    #expect(Session.clearedBySignOut("claude.ai", of: .claude))
    #expect(Session.clearedBySignOut(".google.com", of: .claude))        // "Sign in with Google"
    #expect(Session.clearedBySignOut("appleid.apple.com", of: .codex))
    #expect(Session.clearedBySignOut("authenticator.cursor.sh", of: .cursor))
    // Signing out of one provider leaves the others signed in.
    #expect(!Session.clearedBySignOut("chatgpt.com", of: .claude))
    #expect(!Session.clearedBySignOut("claude.ai", of: .cursor))
    #expect(!Session.clearedBySignOut("evilgoogle.com", of: .claude))
}

@MainActor @Test func signInWindowShowsWhereYouReallyAre() {
    #expect(LoginWebView.address(URL(string: "https://claude.ai/login?x=1")) == "claude.ai")
    #expect(LoginWebView.address(URL(string: "https://claude.ai.evil.example/")) == "claude.ai.evil.example")
    #expect(LoginWebView.address(URL(string: "http://claude.ai/")) == "Not secure: claude.ai")
    #expect(LoginWebView.address(nil) == "")
}

@Test func oddProviderRepliesDoNotCrash() throws {
    let reply = #"""
    {"limits": [], "cedar_ember": {"grants": [{"type": "full", "resets_left": 1000000000}]},
     "spend": {"enabled": true, "used": {"amount_minor": 5, "currency": "USD", "exponent": -40}}}
    """#
    let snapshot = try ClaudeProvider.parse(Data(reply.utf8), plan: nil, now: .now)
    #expect(snapshot.freeResets.count == 50)
    #expect(ClaudeProvider.isOrganizationID("0b1c2d3e-aaaa-bbbb-cccc-0123456789ab"))
    #expect(!ClaudeProvider.isOrganizationID("a b/../c"))
    #expect(!ClaudeProvider.isOrganizationID(""))
}
