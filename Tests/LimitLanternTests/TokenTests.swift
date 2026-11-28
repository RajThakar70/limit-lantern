import Foundation
import Testing
@testable import LimitLantern

private func claudeLine(_ id: String, output: Int, text: String = "private words") -> String {
    #"{"timestamp":"2026-11-27T10:00:00.000Z","requestId":"r-\#(id)","message":{"id":"m-\#(id)","model":"claude-x","content":"\#(text)","usage":{"input_tokens":10,"cache_creation_input_tokens":5,"cache_read_input_tokens":100,"output_tokens":\#(output)}}}"#
}

@Test func claudeRecordsAreCountedOnce() {
    let log = [claudeLine("1", output: 3), claudeLine("1", output: 20), claudeLine("2", output: 7),
               #"{"type":"user","message":{"content":"hello"}}"#,
               #"{"timestamp":"2026-11-27T10:00:00.000Z","message":{"usage":{"input_"#].joined(separator: "\n")
    let records = TokenLog.merged(TokenLog.claude(log))
    #expect(records.count == 2)
    #expect(records.map(\.output).sorted() == [7, 20])      // the fullest copy of a repeat wins
    #expect(records.allSatisfy { $0.input == 15 && $0.cached == 100 && $0.model == "claude-x" })
}

@Test func codexTakesTheModelFromTheTurnAndSkipsRepeats() {
    func count(_ total: Int) -> String {
        #"{"timestamp":"2026-11-27T10:00:01Z","type":"event_msg","payload":{"type":"token_count","info":{"total_token_usage":{"total_tokens":\#(total)},"last_token_usage":{"input_tokens":100,"cached_input_tokens":60,"output_tokens":9}}}}"#
    }
    let turn = #"{"timestamp":"2026-11-27T10:00:00Z","type":"turn_context","payload":{"model":"gpt-x","cwd":"/secret"}}"#
    let records = TokenLog.codex([turn, count(109), count(109), count(218)].joined(separator: "\n"), file: "a")
    #expect(records.count == 2)
    #expect(records.allSatisfy { $0.model == "gpt-x" && $0.input == 40 && $0.cached == 60 && $0.output == 9 })
    #expect(Set(records.map(\.key)).count == 2)
}

@Test func readerSkipsOldDaysAndMissingFolders() async throws {
    let folder = URL.temporaryDirectory.appending(path: "tokens-\(UUID().uuidString)/project")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try claudeLine("1", output: 3).write(to: folder.appending(path: "s.jsonl"), atomically: true, encoding: .utf8)
    let reader = TokenReader(claudeFolder: folder.deletingLastPathComponent(),
                             codexFolder: folder.appending(path: "nothing-here"))
    let since = parseDate("2026-11-01T00:00:00Z")!
    #expect(await reader.read(.claude, since: since).count == 1)
    #expect(await reader.read(.claude, since: parseDate("2026-12-01T00:00:00Z")!).isEmpty)
    #expect(await reader.read(.codex, since: since).isEmpty)
    #expect(await reader.read(.cursor, since: since).isEmpty)
}
