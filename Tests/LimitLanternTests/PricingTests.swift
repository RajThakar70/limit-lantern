import Foundation
import Testing
@testable import LimitLantern

private func million(_ model: String) -> TokenRecord {
    TokenRecord(key: model, time: .now, model: model, input: 1_000_000, output: 1_000_000, cached: 1_000_000)
}

@Test func pricesKnownModelsAndNotAliases() {
    #expect(Pricing.cost(million("claude-opus-5-5")) == 4 + 0.20 + 20)
    #expect(Pricing.cost(million("claude-sonnet-5")) == 2 + 0.20 + 10)
    #expect(Pricing.cost(million("claude-sonnet-5-5")) == 2 + 0.10 + 10)
    #expect(Pricing.cost(million("claude-opus-5-5-20261101")) == Pricing.cost(million("claude-opus-5-5")))
    #expect(Pricing.cost(million("gpt-6.2-sol")) == 2 + 0.10 + 10)
    #expect(Pricing.cost(million("opus")) == nil)
    #expect(Pricing.cost(million("gpt-9")) == nil)
    #expect(Pricing.cost(million("gpt-6.2-sol-mini")) == nil)      // a variant is not its parent model
    #expect(Pricing.monthly(.claude, plan: "Max 5x") == 100)
    #expect(Pricing.monthly(.codex, plan: "Pro") == 200)
    #expect(Pricing.monthly(.claude, plan: "Max") == nil)
}
