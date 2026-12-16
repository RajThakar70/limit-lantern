import AppKit

/// One account in the menu bar: "[icon] [bars] 90% left", bars filled by what's left. Drawn here because the menu bar
/// shows only one image.
@MainActor
enum MenuBarIcon {
    /// UserDefaults key holding "auto" or a provider's raw value.
    static let settingKey = "menuBarAccount"

    /// Which account to show. "auto" means the one whose usage changed last.
    static func account(_ choice: String, usage: [ProviderID: Double],
                        changed: [ProviderID: Date], expired: Set<ProviderID>) -> ProviderID? {
        if let chosen = ProviderID(rawValue: choice), ProviderID.visible.contains(chosen) { return chosen }
        let live = ProviderID.visible.filter { usage[$0] != nil }
        return live.max {
            (changed[$0] ?? .distantPast, usage[$0] ?? 0) < (changed[$1] ?? .distantPast, usage[$1] ?? 0)
        } ?? ProviderID.visible.first(where: expired.contains)
    }

    static func image(icon: NSImage, bars: [Double], text: String) -> NSImage {
        let height: CGFloat = 18, iconSize: CGFloat = 16, gap: CGFloat = 5
        let barWidth: CGFloat = 4, barGap: CGFloat = 2, barHeight: CGFloat = 13
        let font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        let textWidth = (text as NSString).size(withAttributes: [.font: font]).width.rounded(.up)
        let barsWidth = bars.isEmpty ? 0 : CGFloat(bars.count) * (barWidth + barGap) - barGap + gap
        let width = iconSize + gap + barsWidth + textWidth

        let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { _ in
            // labelColor is resolved while drawing, so it suits a light or dark menu bar.
            icon.draw(in: NSRect(x: 0, y: (height - iconSize) / 2, width: iconSize, height: iconSize))
            var x = iconSize + gap
            for fraction in bars {
                let track = NSRect(x: x, y: (height - barHeight) / 2, width: barWidth, height: barHeight)
                NSColor.labelColor.withAlphaComponent(0.25).setFill()
                NSBezierPath(roundedRect: track, xRadius: 1.5, yRadius: 1.5).fill()
                if fraction > 0 {
                    var fill = track
                    fill.size.height = max(2, barHeight * min(fraction, 1))
                    NSColor.labelColor.setFill()
                    NSBezierPath(roundedRect: fill, xRadius: 1.5, yRadius: 1.5).fill()
                }
                x += barWidth + barGap
            }
            if !bars.isEmpty { x += gap - barGap }
            let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.labelColor]
            let size = (text as NSString).size(withAttributes: attributes)
            (text as NSString).draw(at: NSPoint(x: x, y: (height - size.height) / 2), withAttributes: attributes)
            return true
        }
        image.accessibilityDescription = "Limits: \(text)"
        return image
    }
}
