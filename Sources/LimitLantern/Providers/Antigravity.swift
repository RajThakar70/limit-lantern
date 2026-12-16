import Foundation

struct AntigravityProvider: UsageProvider {
    let id = ProviderID.antigravity

    private static let defaultDirs = [
        FileManager.default.homeDirectoryForCurrentUser.appending(path: ".local/bin"),
        URL(filePath: "/opt/homebrew/bin"), URL(filePath: "/usr/local/bin")
    ]

    static func findAgy(in dirs: [URL] = defaultDirs) -> URL? {
        dirs.lazy.map { $0.appending(path: "agy") }.first {
            FileManager.default.isExecutableFile(atPath: $0.path)
        }
    }

    func fetch(cookies: [HTTPCookie]) async throws -> UsageSnapshot {
        guard let agy = Self.findAgy() else { throw ProviderError.cliMissing }
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                continuation.resume(with: Result { try Self.run(agy) })
            }
        }
    }

    private static func run(_ agy: URL) throws -> UsageSnapshot {
        let process = Process()
        process.executableURL = agy
        process.arguments = ["usage", "--json"]
        process.currentDirectoryURL = FileManager.default.temporaryDirectory
        process.environment = ProcessInfo.processInfo.environment
        process.environment?["AGY_CLI_DISABLE_AUTO_UPDATE"] = "true"
        process.standardInput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        let pipe = Pipe()
        process.standardOutput = pipe
        let exited = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in exited.signal() }
        try process.run()
        defer {
            if process.isRunning { kill(process.processIdentifier, SIGKILL) }
        }

        // Bound both pipe reads and exit, even if agy closes stdout before hanging.
        let deadline = DispatchTime.now() + 90
        let output = pipe.fileHandleForReading
        var descriptor = pollfd(fd: output.fileDescriptor, events: Int16(POLLIN), revents: 0)
        var data = Data()
        let limit = 1 << 20
        var buffer = [UInt8](repeating: 0, count: 16384)
        while true {
            let now = DispatchTime.now()
            guard now < deadline else { throw ProviderError.http(0) }
            let ms = Int32((deadline.uptimeNanoseconds - now.uptimeNanoseconds) / 1_000_000)
            guard poll(&descriptor, 1, ms) > 0 else { throw ProviderError.http(0) }
            if data.count == limit {
                guard descriptor.revents & Int16(POLLIN) == 0 else { throw ProviderError.http(0) }
                break
            }
            let size = min(buffer.count, limit - data.count)
            let count = read(descriptor.fd, &buffer, size)
            guard count >= 0 else { throw ProviderError.http(0) }
            if count == 0 { break }
            data.append(contentsOf: buffer.prefix(count))
        }
        guard exited.wait(timeout: deadline) == .success else { throw ProviderError.http(0) }
        guard process.terminationStatus == 0 else { throw ProviderError.signedOut }
        return try parse(data, now: .now)
    }

    private struct Response: Decodable {
        let status: String
        let command: Command?
        struct Command: Decodable { let data: Quota }
        struct Quota: Decodable { let groups: [Group] }
        struct Group: Decodable {
            let name: String
            let buckets: [Bucket]
        }
        struct Bucket: Decodable {
            let window: String
            let remainingFraction: Double?
            let resetTime: String?
        }
    }

    static func parse(_ data: Data, now: Date) throws -> UsageSnapshot {
        let response = try decodeJSON(Response.self, from: data)
        guard response.status == "SUCCESS" else { throw ProviderError.signedOut }
        guard let groups = response.command?.data.groups else { throw ProviderError.http(0) }
        var windows: [UsageWindow] = []
        for group in groups {
            let name = switch group.name {
            case "Gemini Models": "Gemini"
            case "Claude and GPT models": "Claude & GPT"
            default: group.name
            }
            for (key, suffix) in [("weekly", "Weekly"), ("5h", "5-hour")] {
                guard let bucket = group.buckets.first(where: { $0.window == key }) else { continue }
                windows.append(UsageWindow(name: "\(name) · \(suffix)",
                                           usedFraction: bucket.remainingFraction.map { 1 - $0 },
                                           usedAmount: nil, limitAmount: nil, resetsAt: parseDate(bucket.resetTime)))
            }
        }
        return UsageSnapshot(fetchedAt: now, plan: nil, windows: windows, freeResets: [], credits: nil)
    }
}
