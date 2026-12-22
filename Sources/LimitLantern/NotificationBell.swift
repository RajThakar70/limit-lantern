import SwiftUI

/// A bell that wiggles for something new, with a red dot while there is something not yet looked at.
struct NotificationBell: View {
    let unread: Bool
    let action: () -> Void
    @State private var wiggles = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            Image(systemName: "bell")
                .symbolEffect(.wiggle, value: wiggles)
                .overlay(alignment: .topTrailing) {
                    if unread {
                        Circle().fill(Theme.Colors.critical).frame(width: 7, height: 7).offset(x: 1, y: -1)
                    }
                }
        }
        .onChange(of: unread, initial: true) {
            if unread && !reduceMotion { wiggles += 1 }
        }
        .help(unread ? "New notifications" : "Notifications")
        .accessibilityLabel(unread ? "Notifications, new" : "Notifications")
    }
}
