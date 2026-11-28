import Foundation

/// A list kept in a small JSON file in Application Support.
struct JSONFile<Item: Codable> {
    let url: URL

    static func appSupport(_ name: String) -> JSONFile {
        // "Limit Lantern", or "LimitLantern-dev" for the development build, so they never share files.
        let folder = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "LimitLantern"
        return JSONFile(url: URL.applicationSupportDirectory.appending(path: "\(folder)/\(name)"))
    }

    func load() -> [Item] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        if let items = try? JSONDecoder().decode([Item].self, from: data) { return items }
        // Unreadable: set it aside rather than overwrite it.
        try? FileManager.default.moveItem(at: url, to: url.appendingPathExtension("bad"))
        return []
    }

    // ponytail: rewrites the whole file; fine for 30 days of small records.
    func save(_ items: [Item]) {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                 withIntermediateDirectories: true)
        try? JSONEncoder().encode(items).write(to: url, options: .atomic)
    }
}
