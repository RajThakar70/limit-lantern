import Foundation
@preconcurrency import UserNotifications

/// Delivers what `Rules` decides. Needs the real .app bundle (scripts/run.sh).
@MainActor
final class Notifier {
    private static let key = "notifyState"
    /// Runs when a macOS notification from this app is clicked.
    static var onClick: (() -> Void)?
    private let delegate = ShowWhileActive()
    private var state = UserDefaults.standard.data(forKey: key)
        .flatMap { try? JSONDecoder().decode(NotifyState.self, from: $0) } ?? NotifyState()

    func requestPermission() async {
        let center = UNUserNotificationCenter.current()
        center.delegate = delegate
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
    }

    func update(_ id: ProviderID, snapshot: UsageSnapshot, forecasts: [String: Forecast],
                settings: AlertSettings) -> [Notice] {
        let notices = Rules.notices(id, snapshot, forecasts: forecasts, settings: settings,
                                    state: &state, now: .now)
        save()
        // In quiet hours they are listed under the bell, but make no noise.
        if !settings.isQuiet(.now) { notices.forEach(Self.deliver) }
        return notices
    }

    func signedOut(_ id: ProviderID, settings: AlertSettings) -> [Notice] {
        let notice = Rules.signedOut(id, settings: settings, state: &state)
        save()
        if !settings.isQuiet(.now) { notice.map(Self.deliver) }
        return notice.map { [$0] } ?? []
    }

    func forget(_ id: ProviderID) {
        Rules.forget(id, state: &state)
        save()
    }

    func isExpired(_ id: ProviderID) -> Bool { state.expired?.contains(id.rawValue) == true }

    /// A real alert: on this Mac, and on the phone if that is switched on.
    private static func deliver(_ notice: Notice) {
        send(notice)
        let push = PhonePush.load()
        guard push.isOn else { return }
        Task {
            let result = await push.send(notice)
            if result != "Sent" { fetchLog.notice("Phone alert: \(result, privacy: .public)") }
        }
    }

    static func send(_ notice: Notice) {
        let content = UNMutableNotificationContent()
        content.title = notice.title
        content.body = notice.body
        content.sound = .default
        UNUserNotificationCenter.current()
            .add(UNNotificationRequest(identifier: notice.id, content: content, trigger: nil))
    }

    /// For the Settings screen: sends a test and says why if it can't.
    static func test() async -> String {
        let center = UNUserNotificationCenter.current()
        do {
            guard try await center.requestAuthorization(options: [.alert, .sound]) else {
                return "Turned off. Allow in System Settings > Notifications."
            }
        } catch {
            return error.localizedDescription
        }
        send(Notice(id: "test", title: "Limit Lantern", body: "Notifications work."))
        return "Sent"
    }

    private func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(state), forKey: Self.key)
    }

    private final class ShowWhileActive: NSObject, UNUserNotificationCenterDelegate {
        func userNotificationCenter(_ center: UNUserNotificationCenter,
                                    willPresent notification: UNNotification) async
            -> UNNotificationPresentationOptions { [.banner, .sound] }

        func userNotificationCenter(_ center: UNUserNotificationCenter,
                                    didReceive response: UNNotificationResponse) async {
            await MainActor.run { Notifier.onClick?() }
        }
    }
}
