import SwiftUI

/// Each provider's own icon, read from its app if installed on this Mac. Nothing is bundled
/// with Limit Lantern; without the app we show a system symbol.
@MainActor
enum ProviderIcon {
    private static var cache: [ProviderID: NSImage] = [:]

    static func image(_ id: ProviderID) -> NSImage {
        if let cached = cache[id] { return cached }
        let image = NSWorkspace.shared.urlForApplication(withBundleIdentifier: Theme.appBundleID(id))
            .map { NSWorkspace.shared.icon(forFile: $0.path) }
            ?? NSImage(systemSymbolName: Theme.icon(id), accessibilityDescription: id.name)!
        cache[id] = image
        return image
    }
}

struct ProviderIconView: View {
    let id: ProviderID
    var size = Theme.badgeSize

    var body: some View {
        Image(nsImage: ProviderIcon.image(id))
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
