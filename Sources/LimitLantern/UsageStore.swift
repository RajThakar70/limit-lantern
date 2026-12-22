import AppKit
import Observation

@MainActor @Observable
final class UsageStore {
    private(set) var snapshots: [ProviderID: UsageSnapshot] = [:]
    private(set) var errors: [ProviderID: String] = [:]
    private(set) var isRefreshing = false
    private(set) var history = History()
    private(set) var shares = JSONFile<ShareDay>.appSupport("shares.json").load()
    /// Notifications raised, newest first, kept 30 days.
    private(set) var log = JSONFile<LogEntry>.appSupport("notifications.json").load()
    /// Free resets seen so far, for the weekly summary.
    private(set) var resetRecords = JSONFile<ResetRecord>.appSupport("resets.json").load()
    /// Token counts from local logs, last 30 days. Empty unless the user turned reading on.
    private(set) var tokens: [ProviderID: [TokenRecord]] = [:]
    @ObservationIgnored private let tokenReader = TokenReader()
    @ObservationIgnored private var tokensRead = Date.distantPast
    /// When the list was last looked at.
    private(set) var seen = UserDefaults.standard.object(forKey: "notificationsSeen") as? Date ?? .distantPast

    var hasUnread: Bool { log.first.map { $0.time > seen } ?? false }

    func markSeen() {
        seen = .now
        UserDefaults.standard.set(seen, forKey: "notificationsSeen")
    }
    private(set) var forecasts: [ProviderID: [String: Forecast]] = [:]
    /// Providers whose sign-in stopped working.
    private(set) var expired: Set<ProviderID> = []
    var alerts = AlertSettings.load() {
        didSet { alerts.save() }
    }

    @ObservationIgnored private var nextDue: [ProviderID: Date] = [:]
    @ObservationIgnored private var failures: [ProviderID: Int] = [:]
    @ObservationIgnored private let notifier = Notifier()

    init() {
        expired = Set(ProviderID.visible.filter(notifier.isExpired))
        // Refresh right after the Mac wakes, once the network has had a moment.
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(10))
                await self?.refresh(force: true)
            }
        }
        // ponytail: App Nap may delay ticks by a little; begin an activity if alerts arrive late.
        Task { [weak self] in
            await self?.notifier.requestPermission()
            while let self {
                await self.refresh()
                self.sendWeeklyIfDue()
                await self.readTokens()
                let nap = Polling.nap(until: Array(self.nextDue.values), now: .now)
                try? await Task.sleep(for: .seconds(nap), tolerance: .seconds(1))
            }
        }
    }

    /// A provider's fullest limit (0...1).
    func fullest(_ id: ProviderID) -> Double? {
        snapshots[id]?.windows.compactMap(\.usedFraction).max()
    }

    /// Fetches providers that are due; `force` fetches all of them now.
    func refresh(force: Bool = false) async {
        guard !isRefreshing else { return }
        let due = ProviderID.visible.filter { force || (nextDue[$0] ?? .distantPast) <= .now }
        guard !due.isEmpty else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        await withTaskGroup(of: Void.self) { group in
            for id in due { group.addTask { await self.fetch(id) } }
        }
    }

    /// Fetches one provider now, e.g. right after signing in.
    func reload(_ id: ProviderID) async {
        nextDue[id] = nil
        await refresh()
    }

    func signOut(_ id: ProviderID) async {
        notifier.forget(id)
        expired.remove(id)
        await Session.signOut(id)
        await reload(id)
    }

    /// Adds raised notifications to the list. Also used by Dev testing's samples.
    func record(_ notices: [Notice], for id: ProviderID) {
        guard !notices.isEmpty else { return }
        let now = Date.now
        log = notices.map { LogEntry(time: now, provider: id, kind: $0.kind, title: $0.title, body: $0.body) }
            + log.filter { now.timeIntervalSince($0.time) <= History.keep }
        JSONFile.appSupport("notifications.json").save(log)
    }

    func clearLog() {
        log = []
        JSONFile<LogEntry>.appSupport("notifications.json").save([])
    }

    func weekSummary(_ id: ProviderID) -> WeekSummary {
        Weekly.summary(samples: history.samples.filter { $0.provider == id.rawValue },
                       resets: resetRecords.filter { $0.provider == id }, now: .now)
    }

    private func sendWeeklyIfDue() {
        let key = "weeklySent"
        let last = UserDefaults.standard.object(forKey: key) as? Date
        // The first run only starts the clock. Wait for fresh data before reporting.
        guard let last else { return UserDefaults.standard.set(Date.now, forKey: key) }
        guard Weekly.dueSince(lastSent: last, now: .now), !snapshots.isEmpty else { return }
        UserDefaults.standard.set(Date.now, forKey: key)
        guard alerts.weekly != false,
              let notice = Weekly.notice(Dictionary(uniqueKeysWithValues: snapshots.keys.map { ($0, weekSummary($0)) })),
              let id = snapshots.keys.first
        else { return }
        record([notice], for: id)
        if !alerts.isQuiet(.now) { Notifier.deliver(notice) }
    }

    static let readLogsKey = "readLocalTokens"

    /// At most every 5 minutes, unless forced (the switch was just changed).
    func readTokens(force: Bool = false) async {
        guard UserDefaults.standard.bool(forKey: Self.readLogsKey) else { return tokens = [:] }
        guard force || Date.now.timeIntervalSince(tokensRead) > (Power.isSaving ? 900 : 300) else { return }
        tokensRead = .now
        let since = Date.now - History.keep
        for id in [ProviderID.claude, .codex] {
            tokens[id] = await tokenReader.read(id, since: since)
        }
    }

    func trend(_ id: ProviderID, _ window: UsageWindow) -> Trend {
        guard let used = window.usedFraction else { return .flat }
        return Activity.trend(history.samples.filter { $0.provider == id.rawValue },
                              window: window.name, current: used, now: .now)
    }

    private func forecast(_ id: ProviderID, _ snapshot: UsageSnapshot) -> [String: Forecast] {
        var result: [String: Forecast] = [:]
        for window in snapshot.windows {
            let samples = history.samples.filter { $0.provider == id.rawValue && $0.window == window.name }
            result[window.name] = Forecast.make(window, samples: samples, now: snapshot.fetchedAt)
        }
        return result
    }

    private func fetch(_ id: ProviderID) async {
        do {
            let snapshot = try await confirmingSignOut {
                try await id.provider.fetch(cookies: await Session.cookies(for: id.host))
            }
            snapshots[id] = snapshot
            errors[id] = nil
            failures[id] = 0
            nextDue[id] = .now + Polling.interval(after: snapshot, now: .now, saving: Power.isSaving)
            history.record(id, snapshot)
            forecasts[id] = forecast(id, snapshot)
            record(notifier.update(id, snapshot: snapshot, forecasts: forecasts[id] ?? [:],
                                   settings: alerts), for: id)
            if !snapshot.breakdown.isEmpty {
                shares = Activity.recording(snapshot.breakdown, of: id, into: shares, now: .now)
                JSONFile.appSupport("shares.json").save(shares)
            }
            expired.remove(id)
            resetRecords = Weekly.track(snapshot.freeResets, of: id, into: resetRecords, now: .now)
            JSONFile.appSupport("resets.json").save(resetRecords)
        } catch {
            errors[id] = error.localizedDescription
            // Signed out: old numbers would mislead. Other errors keep the last good ones.
            if error as? ProviderError == .signedOut {
                snapshots[id] = nil
                forecasts[id] = nil
                nextDue[id] = .now + Polling.normal
                record(notifier.signedOut(id, settings: alerts), for: id)
                if notifier.isExpired(id) { expired.insert(id) }
            } else {
                failures[id, default: 0] += 1
                nextDue[id] = .now + Polling.backoff(failures: failures[id, default: 1])
            }
        }
    }
}
