import Foundation
import os

enum ProviderError: LocalizedError, Equatable {
    case cliMissing
    case signedOut
    case http(Int)

    var errorDescription: String? {
        switch self {
        case .cliMissing: "Install the Antigravity CLI (agy) and sign in."
        case .signedOut: "Not signed in. Sign in from Settings."
        case .http(let code): "Request failed (HTTP \(code))"
        }
    }
}

/// Read with: log show --predicate 'subsystem == "dev.llmusagetracker.app"' --last 1h
let fetchLog = Logger(subsystem: Bundle.main.bundleIdentifier ?? "dev.llmusagetracker.app", category: "fetch")

/// One rejection can be a passing hiccup, so only a second one counts as signed out.
func confirmingSignOut<T: Sendable>(delay: Duration = .seconds(3),
                                    isolation: isolated (any Actor)? = #isolation,
                                    _ operation: () async throws -> T) async throws -> T {
    do {
        return try await operation()
    } catch ProviderError.signedOut {
        try await Task.sleep(for: delay)
        return try await operation()
    }
}

extension ProviderID {
    var provider: any UsageProvider {
        switch self {
        case .claude: ClaudeProvider()
        case .codex: CodexProvider()
        case .cursor: CursorProvider()
        case .antigravity: AntigravityProvider()
        }
    }

    /// GET a path on this provider's own host; throws unless the answer is 200.
    func get(_ path: String, cookies: [HTTPCookie], bearer: String? = nil) async throws -> Data {
        let url = URL(string: "https://\(host)\(path)")!
        let (data, code) = try await Session.get(url, cookies: cookies, bearer: bearer)
        // Host and status only: paths can hold account IDs.
        if code != 200 { fetchLog.notice("\(host, privacy: .public) HTTP \(code), \(cookies.count) cookies") }
        switch code {
        case 200: return data
        case 300..<400, 401, 403: throw ProviderError.signedOut
        default: throw ProviderError.http(code)
        }
    }
}

/// `snake_case` JSON into camelCase structs; unknown keys are ignored.
func decodeJSON<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    return try decoder.decode(type, from: data)
}

/// ISO 8601, with or without fractional seconds.
func parseDate(_ string: String?) -> Date? {
    guard let string else { return nil }
    return (try? Date(string, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)))
        ?? (try? Date(string, strategy: Date.ISO8601FormatStyle()))
}
