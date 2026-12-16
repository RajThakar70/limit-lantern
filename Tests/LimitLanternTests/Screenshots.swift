import SwiftUI
import Testing
@testable import LimitLantern

/// Draws the README pictures from made-up data: `./scripts/screenshots.sh`.
@MainActor @Test(.enabled(if: ProcessInfo.processInfo.environment["SCREENSHOTS"] != nil))
func readmeScreenshots() throws {
    let now = Date.now
    let folder = URL(filePath: #filePath).appending(path: "../../../screenshots").standardized

    func window(_ name: String, _ used: Double, _ left: TimeInterval) -> UsageWindow {
        UsageWindow(name: name, usedFraction: used, usedAmount: nil, limitAmount: nil, resetsAt: now + left)
    }
    func snapshot(_ plan: String, _ five: Double, _ week: Double, reset: String) -> UsageSnapshot {
        var snapshot = UsageSnapshot(fetchedAt: now, plan: plan,
                                     windows: [window("5-hour", five, 6_600), window("Weekly", week, 270_000)],
                                     freeResets: [FreeReset(kind: reset, expiresAt: now + 700_000)], credits: nil)
        snapshot.email = "you@example.com"
        return snapshot
    }
    var claude = snapshot("Pro", 0.5, 0.41, reset: "full")
    claude.breakdown = [Share(name: "Claude Code", percent: 68), Share(name: "Chat", percent: 27),
                        Share(name: "Other", percent: 5)]
    let codex = snapshot("Plus", 0.18, 0.93, reset: "Full reset (Weekly + 5 hr)")
    let antigravity = UsageSnapshot(fetchedAt: now, plan: nil, windows: [
        window("Gemini · 5-hour", 0.1, 11_000), window("Gemini · Weekly", 0.07, 490_000),
        window("Claude & GPT · 5-hour", 0.32, 9_000), window("Claude & GPT · Weekly", 0.5, 500_000)],
        freeResets: [], credits: nil)

    var samples: [Sample] = []
    for step in 0..<48 {
        let time = now - Double(47 - step) * 1800
        samples.append(Sample(time: time, provider: "claude", window: "5-hour", used: Double(step % 10) / 14))
        samples.append(Sample(time: time, provider: "claude", window: "Weekly", used: 0.2 + Double(step) / 230))
    }
    let forecast = Forecast(perHour: 0.12, fullAt: nil)

    func save(_ view: some View, _ name: String, width: CGFloat, height: CGFloat? = nil) throws {
        let host = NSHostingView(rootView: view)
        host.frame = NSRect(x: 0, y: 0, width: width, height: height ?? host.fittingSize.height)
        let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date.now + 0.8)
        let image = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: image)
        try #require(image.representation(using: .png, properties: [:]))
            .write(to: folder.appending(path: "\(name).png"))
    }

    let popover = PopoverContent(snapshots: [.claude: claude, .codex: codex, .antigravity: antigravity],
                                 errors: [:],
                                 forecasts: [.claude: ["5-hour": forecast]],
                                 trends: [.claude: ["5-hour": .up], .codex: ["5-hour": .down]],
                                 isRefreshing: false, refresh: {}, openDashboard: {},
                                 checkForUpdates: {}, canCheck: true)
    try save(popover.themed(), "popover", width: Theme.popoverWidth)

    UserDefaults.standard.set("claude", forKey: "dashboardAccount")
    defer { UserDefaults.standard.removeObject(forKey: "dashboardAccount") }
    let dashboard = DashboardContent(snapshots: [.claude: claude], samples: samples,
                                     forecasts: [.claude: ["5-hour": forecast]])
    try save(dashboard.themed(), "dashboard", width: 980, height: 900)
}
