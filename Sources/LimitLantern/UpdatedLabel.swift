import SwiftUI

/// Clock plus the age of the oldest numbers on screen: "now", "3 min".
struct UpdatedLabel: View {
    let date: Date?
    let isRefreshing: Bool

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            HStack(spacing: Theme.Spacing.s) {
                Image(systemName: "clock")
                Text(isRefreshing ? "…" : Self.age(date, now: context.date))
                    .monospacedDigit()
            }
            .font(Theme.Fonts.caption)
            .foregroundStyle(Theme.Colors.dim)
            .help("Time since the last update")
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(isRefreshing ? "Refreshing" : "Updated \(Self.age(date, now: context.date)) ago")
        }
    }

    static func age(_ date: Date?, now: Date) -> String {
        guard let date else { return "–" }
        let minutes = Int(now.timeIntervalSince(date) / 60)
        return minutes < 1 ? "now" : minutes < 60 ? "\(minutes) min" : "\(minutes / 60) hr"
    }
}
