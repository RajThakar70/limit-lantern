import SwiftUI

/// The one place for the app's look (dark only). Views use these, never raw colors or numbers.
/// Values come from knowledge/design/mockups.html.
enum Theme {
    enum Scheme: String, CaseIterable, Identifiable {
        case warm, neon
        var id: Self { self }
        var name: String { self == .warm ? "Warm dark" : "Neon Dracula" }
        var palette: Palette { self == .warm ? .warm : .neon }
    }

    /// UserDefaults key of the chosen scheme.
    static let schemeKey = "theme"
    static var scheme: Scheme {
        UserDefaults.standard.string(forKey: schemeKey).flatMap(Scheme.init) ?? .warm
    }

    struct Palette {
        let surface, text, dim, line, card, raised: Color
        let accent, ok, warning, critical: Color
        let claude, codex, cursor, antigravity: Color
        let series: [Color]                 // chart lines, products and models: six, all different
        let button: Color                   // primary buttons and switches

        static let warm = Palette(
            surface: hex(0x1E1815), text: hex(0xF5EBDF), dim: hex(0xB3A193), line: hex(0xF5EBDF, 0.12),
            card: hex(0x2B231E), raised: hex(0x4A3D34), accent: hex(0xC585E0), ok: hex(0x9DC08B),
            warning: hex(0xF2C14E), critical: hex(0xF0605D), claude: hex(0xE8875F), codex: hex(0x9DC08B),
            cursor: hex(0x8FB8DE), antigravity: hex(0x7B8CDE),
            series: [hex(0xE8875F), hex(0x5FA8E8), hex(0xC9B458), hex(0xB58BE0), hex(0x6CC6B0), hex(0xE06C8C)], button: hex(0x8F5A41))

        static let neon = Palette(
            surface: hex(0x0F0D1C), text: hex(0xF4F1FF), dim: hex(0x9D97C4), line: hex(0xB967FF, 0.28),
            card: hex(0x19162E), raised: hex(0x2B2550), accent: hex(0xC77DFF), ok: hex(0x39FF9D),
            warning: hex(0xFFF23D), critical: hex(0xFF3864), claude: hex(0xFF8A3D), codex: hex(0x39FF9D),
            cursor: hex(0x00E5FF), antigravity: hex(0x6B7BFF),
            series: [hex(0xFF2BD6), hex(0x00E5FF), hex(0xC77DFF), hex(0x39FF9D), hex(0xFFF23D), hex(0xFF8A3D)], button: hex(0x5A3D99))

        private static func hex(_ value: Int, _ opacity: Double = 1) -> Color {
            Color(.sRGB, red: Double((value >> 16) & 0xFF) / 255, green: Double((value >> 8) & 0xFF) / 255,
                  blue: Double(value & 0xFF) / 255, opacity: opacity)
        }
    }

    enum Colors {
        private static var p: Palette { Theme.scheme.palette }
        static var surface: Color { p.surface }
        static var text: Color { p.text }
        static var dim: Color { p.dim }
        static var line: Color { p.line }
        static var card: Color { p.card }
        static var raised: Color { p.raised }
        static var accent: Color { p.accent }
        static var ok: Color { p.ok }
        static var warning: Color { p.warning }
        static var critical: Color { p.critical }
        static var button: Color { p.button }
        static var banner: Color { p.warning.opacity(0.16) }

        static func provider(_ id: ProviderID) -> Color {
            switch id {
            case .claude: p.claude
            case .codex: p.codex
            case .cursor: p.cursor
            case .antigravity: p.antigravity
            }
        }

        static func series(_ index: Int) -> Color {
            p.series[index % p.series.count]
        }

        /// Straight-line distance between two colours in sRGB, 0...~1.7.
        static func distance(_ a: Color, _ b: Color) -> Double {
            guard let x = NSColor(a).usingColorSpace(.sRGB), let y = NSColor(b).usingColorSpace(.sRGB) else { return 0 }
            return sqrt(pow(x.redComponent - y.redComponent, 2) + pow(x.greenComponent - y.greenComponent, 2)
                        + pow(x.blueComponent - y.blueComponent, 2))
        }

        /// Series colours led by `first` (a provider's own), dropping the palette colour nearest to it.
        static func series(_ index: Int, startingWith first: Color) -> Color {
            var rest = p.series
            if let twin = rest.indices.min(by: { distance(rest[$0], first) < distance(rest[$1], first) }) {
                rest.remove(at: twin)
            }
            return index == 0 ? first : rest[(index - 1) % rest.count]
        }

        /// Bar color: the provider's own, until the limit (0...1) gets close.
        static func usage(_ fraction: Double, of id: ProviderID) -> Color {
            fraction >= 0.9 ? critical : fraction >= 0.7 ? warning : provider(id)
        }
    }

    /// Soft glow, only in the neon scheme.
    static func glow(_ color: Color) -> Color { scheme == .neon ? color.opacity(0.7) : .clear }

    /// The provider's app, whose icon we show.
    static func appBundleID(_ id: ProviderID) -> String {
        switch id {
        case .claude: "com.anthropic.claudefordesktop"
        case .codex: "com.openai.codex"
        case .cursor: "com.todesktop.230313mzl4w4u92"
        case .antigravity: "com.google.antigravity"
        }
    }

    /// SF Symbol used when that app isn't installed.
    static func icon(_ id: ProviderID) -> String {
        switch id {
        case .claude: "sparkle"
        case .codex: "terminal"
        case .cursor: "cursorarrow"
        case .antigravity: "arrow.up.forward"
        }
    }

    enum Spacing {
        static let s: CGFloat = 4
        static let m: CGFloat = 8
        static let l: CGFloat = 12
        static let xl: CGFloat = 16
    }

    enum Radius {
        static let card: CGFloat = 12
    }

    enum Fonts {
        static let title = Font.headline
        static let body = Font.callout
        static let caption = Font.caption
        static let percent = Font.system(size: 26, weight: .bold, design: .rounded)
        static let smallPercent = Font.system(.callout, design: .rounded, weight: .semibold)
    }

    static let popoverWidth: CGFloat = 320
    static let badgeSize: CGFloat = 28
}
