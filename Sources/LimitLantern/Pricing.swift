import Foundation

/// API list prices, to show what local sessions would cost on the API. Not what a subscription bills.
enum Pricing {
    /// USD per 1M tokens: input, cache read, output. Checked 2026-12-20; see the dashboard design note.
    private static let perMillion: [String: (input: Double, cached: Double, output: Double)] = [
        "claude-fable-5-2": (8, 0.20, 40),
        "claude-opus-5-5": (4, 0.20, 20),
        "claude-sonnet-5-5": (2, 0.10, 10),
        "claude-sonnet-5": (2, 0.20, 10),
        "claude-haiku-5-5": (0.10, 0.01, 0.50),
        "gpt-6.3-astra": (8, 0.40, 40),
        "gpt-6.2-sol": (2, 0.10, 10),
        "gpt-6-luna": (0.10, 0.01, 0.50),
    ]
    // Longest first, so "claude-sonnet-5" never takes "claude-sonnet-5-5"'s price.
    private static let names = perMillion.keys.sorted { $0.count > $1.count }

    /// Nil when the model has no listed price: it is never guessed.
    static func cost(_ record: TokenRecord) -> Double? {
        guard let name = names.first(where: { record.model.hasPrefix($0) }), let price = perMillion[name] else { return nil }
        // shortcut: Claude's input includes cache writes, priced at the input rate (writes cost 25% more); split them if exact cost matters.
        return Double(record.input) / 1e6 * price.input + Double(record.cached) / 1e6 * price.cached
            + Double(record.output) / 1e6 * price.output
    }

    /// USD a month for the plan names the providers report.
    static func monthly(_ id: ProviderID, plan: String?) -> Double? {
        switch (id, plan) {
        case (.claude, "Pro"): 20
        case (.claude, "Max 5x"): 100
        case (.claude, "Max 20x"): 200
        case (.codex, "Plus"): 20
        case (.codex, "Pro"): 200
        default: nil
        }
    }
}
