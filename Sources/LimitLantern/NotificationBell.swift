import SwiftUI

/// A bell, with a red dot while there is something not yet looked at.
struct NotificationBell: View {
    let unread: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "bell")
                .overlay(alignment: .topTrailing) {
                    if unread {
                        Circle().fill(Theme.Colors.critical).frame(width: 7, height: 7).offset(x: 1, y: -1)
                    }
                }
        }
        .help(unread ? "New notifications" : "Notifications")
        .accessibilityLabel(unread ? "Notifications, new" : "Notifications")
    }
}
