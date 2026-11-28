import Foundation

/// Tokens of one model reply, from a log on this Mac.
struct TokenRecord: Equatable, Sendable {
    let key: String         // the same reply logged twice has the same key
    let time: Date
    let model: String
    let input: Int          // not served from cache
    let output: Int
    let cached: Int
}

/// Reads Claude Code and Codex logs. Only time, model and token counts are decoded: the message
/// text in the same lines is never taken out, kept or sent anywhere.
enum TokenLog {
    static func claude(_ text: String) -> [TokenRecord] {
        decode(ClaudeLine.self, text, containing: ["\"usage\""]).compactMap { line in
            guard let message = line.message, let usage = message.usage, let time = parseDate(line.timestamp),
                  let model = message.model, model != "<synthetic>" else { return nil }
            return TokenRecord(key: "\(message.id ?? "")/\(line.requestId ?? line.timestamp ?? "")",
                               time: time, model: model,
                               input: (usage.inputTokens ?? 0) + (usage.cacheCreationInputTokens ?? 0),
                               output: usage.outputTokens ?? 0, cached: usage.cacheReadInputTokens ?? 0)
        }
    }

    static func codex(_ text: String, file: String) -> [TokenRecord] {
        var model = "unknown", total = -1
        var records: [TokenRecord] = []
        for line in decode(CodexLine.self, text, containing: ["turn_context", "token_count"]) {
            if line.type == "turn_context" { model = line.payload?.model ?? model }
            guard line.payload?.type == "token_count", let info = line.payload?.info, let last = info.lastTokenUsage,
                  let time = parseDate(line.timestamp) else { continue }
            // The same event is written more than once; the running total shows it.
            if let now = info.totalTokenUsage?.totalTokens {
                guard now != total else { continue }
                total = now
            }
            let cached = last.cachedInputTokens ?? 0
            records.append(TokenRecord(key: "\(file)/\(records.count)", time: time, model: model,
                                       input: max(0, (last.inputTokens ?? 0) - cached),
                                       output: last.outputTokens ?? 0, cached: cached))
        }
        return records
    }

    /// One record per key, keeping the one with the most output (replies are logged as they grow).
    static func merged(_ records: [TokenRecord]) -> [TokenRecord] {
        Array(Dictionary(records.map { ($0.key, $0) }, uniquingKeysWith: { $0.output >= $1.output ? $0 : $1 }).values)
    }

    private static func decode<T: Decodable>(_ type: T.Type, _ text: String, containing: [String]) -> [T] {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return text.split(separator: "\n").compactMap { line in
            guard containing.contains(where: line.contains) else { return nil }
            return try? decoder.decode(T.self, from: Data(line.utf8))       // half-written lines are skipped
        }
    }

    private struct ClaudeLine: Decodable {
        let timestamp: String?
        let requestId: String?
        let message: Message?
        struct Message: Decodable {
            let id: String?
            let model: String?
            let usage: Usage?
        }
        struct Usage: Decodable {
            let inputTokens, outputTokens, cacheCreationInputTokens, cacheReadInputTokens: Int?
        }
    }

    private struct CodexLine: Decodable {
        let timestamp: String?
        let type: String?
        let payload: Payload?
        struct Payload: Decodable {
            let type: String?
            let model: String?
            let info: Info?
        }
        struct Info: Decodable {
            let totalTokenUsage: Total?
            let lastTokenUsage: Last?
        }
        struct Total: Decodable { let totalTokens: Int? }
        struct Last: Decodable { let inputTokens, cachedInputTokens, outputTokens: Int? }
    }
}

/// Reads the log folders off the main thread, parsing a file again only when it changes.
actor TokenReader {
    private let folders: [ProviderID: URL]
    private var cache: [URL: (changed: Date, records: [TokenRecord])] = [:]

    init(claudeFolder: URL = .homeDirectory.appending(path: ".claude/projects"),
         codexFolder: URL = .homeDirectory.appending(path: ".codex/sessions")) {
        folders = [.claude: claudeFolder, .codex: codexFolder]
    }

    func read(_ id: ProviderID, since: Date) -> [TokenRecord] {
        guard let folder = folders[id],
              let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.contentModificationDateKey])
        else { return [] }
        var all: [TokenRecord] = []
        for case let file as URL in files where file.pathExtension == "jsonl" {
            guard let changed = try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate,
                  changed >= since else { continue }
            if let known = cache[file], known.changed == changed {
                all += known.records
                continue
            }
            let records: [TokenRecord] = autoreleasepool {
                guard let text = try? String(contentsOf: file, encoding: .utf8) else { return [] }
                return id == .claude ? TokenLog.claude(text) : TokenLog.codex(text, file: file.lastPathComponent)
            }
            cache[file] = (changed, records)
            all += records
        }
        return TokenLog.merged(all).filter { $0.time >= since }
    }
}
