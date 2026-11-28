import Foundation

/// Optional copy of each alert to the user's phone through ntfy (https://ntfy.sh).
/// Off unless switched on. Only the alert's title and text leave the Mac.
struct PhonePush: Codable, Equatable {
    var isOn = false
    var server = "https://ntfy.sh"
    var topic = PhonePush.newTopic()    // anyone who knows it can read the alerts

    /// Long and random, because the topic is the only protection.
    static func newTopic() -> String {
        let letters = "abcdefghijklmnopqrstuvwxyz0123456789"
        return "limit-lantern-" + String((0..<24).map { _ in letters.randomElement()! })
    }

    private static let key = "phonePush"

    static func load() -> PhonePush {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode(PhonePush.self, from: data) { return saved }
        let fresh = PhonePush()
        fresh.save()    // keeps the topic the same from now on
        return fresh
    }

    func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }

    /// ntfy's JSON publishing. Nil unless the server is https and there is a topic.
    func request(for notice: Notice) -> URLRequest? {
        guard let url = URL(string: server), url.scheme == "https", url.host() != nil, !topic.isEmpty
        else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(
            ["topic": topic, "title": notice.title, "message": notice.body])
        return request
    }

    /// Returns "Sent", or why it could not be.
    func send(_ notice: Notice) async -> String {
        guard let request = request(for: notice) else { return "Use an https:// server and a topic." }
        do {
            let (_, response) = try await Session.network.data(for: request)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            return code == 200 ? "Sent" : "Failed (HTTP \(code))"
        } catch {
            return error.localizedDescription
        }
    }
}
