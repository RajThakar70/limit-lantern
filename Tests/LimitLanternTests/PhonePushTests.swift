import Foundation
import Testing
@testable import LimitLantern

private let notice = Notice(id: "x", title: "Claude 5-hour passed 80%", body: "You're at 81%.")

@Test func phoneRequestCarriesOnlyTheAlert() throws {
    let push = PhonePush(isOn: true, server: "https://ntfy.sh", topic: "limitlantern-abc")
    let request = try #require(push.request(for: notice))
    #expect(request.url?.absoluteString == "https://ntfy.sh")
    #expect(request.httpMethod == "POST")
    let body = try JSONDecoder().decode([String: String].self, from: #require(request.httpBody))
    #expect(body == ["topic": "limitlantern-abc", "title": notice.title, "message": notice.body])
}

@Test func phoneRefusesPlainHTTPAndEmptyTopic() {
    #expect(PhonePush(server: "http://ntfy.sh", topic: "t").request(for: notice) == nil)
    #expect(PhonePush(server: "not a url", topic: "t").request(for: notice) == nil)
    #expect(PhonePush(topic: "").request(for: notice) == nil)
    #expect(PhonePush().isOn == false)
    #expect(PhonePush.newTopic() != PhonePush.newTopic())
}
