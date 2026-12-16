import SwiftUI

extension View {
    /// The standard card.
    func card(padding: CGFloat = Theme.Spacing.l) -> some View {
        self.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(padding)
            .background(Theme.Colors.card, in: .rect(cornerRadius: Theme.Radius.card))
    }

    /// Applied at the root of every window: dark, themed, no focus rings.
    /// The `id` redraws everything when the scheme changes.
    func themed(opaqueToolbar: Bool = false) -> some View { modifier(Themed(opaqueToolbar: opaqueToolbar)) }
}

private struct Themed: ViewModifier {
    /// For windows whose content scrolls under a toolbar (Settings' tabs).
    let opaqueToolbar: Bool
    @AppStorage(Theme.schemeKey) private var scheme = Theme.Scheme.warm.rawValue

    func body(content: Content) -> some View {
        content
            .id(scheme)
            .foregroundStyle(Theme.Colors.text)
            .tint(Theme.Colors.button)
            .background(Theme.Colors.surface)
            // The window itself, title bar included, in the theme's color, focused or not.
            .containerBackground(Theme.Colors.surface, for: .window)
            .toolbarBackground(Theme.Colors.surface, for: .windowToolbar)
            .toolbarBackgroundVisibility(opaqueToolbar ? .visible : .hidden, for: .windowToolbar)
            .preferredColorScheme(.dark)
            .focusEffectDisabled()
    }
}

/// Windows open at their default size, also after being resized and closed.
struct ResetSizeOnClose: NSViewRepresentable {
    let size: CGSize

    func makeNSView(context: Context) -> Watcher { Watcher(size: size) }
    func updateNSView(_ view: Watcher, context: Context) {}

    final class Watcher: NSView {
        let size: CGSize

        init(size: CGSize) {
            self.size = size
            super.init(frame: .zero)
        }

        required init?(coder: NSCoder) { fatalError("not used") }

        override func viewDidMoveToWindow() {
            NotificationCenter.default.removeObserver(self)
            guard let window else { return }
            NotificationCenter.default.addObserver(self, selector: #selector(reset),
                                                   name: NSWindow.willCloseNotification, object: window)
            // macOS may restore an old size on first opening; run after that.
            DispatchQueue.main.async { [weak self] in self?.reset() }
        }

        @objc private func reset() {
            guard let window else { return }
            let top = window.frame.maxY
            window.setContentSize(size)
            window.setFrameTopLeftPoint(NSPoint(x: window.frame.minX, y: top))
        }
    }
}

/// macOS greys out minimise and zoom on Settings windows; turn them back on.
struct AllWindowButtons: NSViewRepresentable {
    func makeNSView(context: Context) -> Enabler { Enabler() }
    func updateNSView(_ view: Enabler, context: Context) { view.enableSoon() }

    final class Enabler: NSView {
        override func viewDidMoveToWindow() {
            NotificationCenter.default.removeObserver(self)
            guard let window else { return }
            // SwiftUI can switch them off again, so repeat whenever the window is used.
            NotificationCenter.default.addObserver(self, selector: #selector(enable),
                                                   name: NSWindow.didBecomeKeyNotification, object: window)
            enableSoon()
        }

        func enableSoon() {
            DispatchQueue.main.async { [weak self] in self?.enable() }
        }

        @objc private func enable() {
            guard let window else { return }
            window.styleMask.formUnion([.miniaturizable, .resizable])
            window.standardWindowButton(.miniaturizeButton)?.isEnabled = true
            window.standardWindowButton(.zoomButton)?.isEnabled = true
        }
    }
}

/// ▼ "left" is falling (usage rising), ▲ rising, – unchanged. Neutral, except when on course to fill
/// before the reset. `trend` is stored as usage; only the glyph follows the "left" shown.
struct TrendMark: View {
    let trend: Trend
    let willFill: Bool

    var body: some View {
        let label = trend == .up ? "Falling" : trend == .down ? "Rising" : "No change"
        Text(trend == .up ? "▼" : trend == .down ? "▲" : "–")
            .font(Theme.Fonts.caption)
            .foregroundStyle(trend == .up && willFill ? Theme.Colors.warning : Theme.Colors.dim)
            .help(label)
            .accessibilityLabel(label)
    }
}

/// The window's full length, from its name; nil when unknown.
func windowLength(_ name: String) -> TimeInterval? {
    name.contains("5-hour") ? 18_000 : name.contains("Weekly") ? 604_800 : nil
}

/// Share of the window's time still to come, 0...1; nil when the reset or the length is unknown.
func paceFraction(_ window: UsageWindow, now: Date) -> Double? {
    guard let resetsAt = window.resetsAt, let length = windowLength(window.name) else { return nil }
    return min(max(resetsAt.timeIntervalSince(now) / length, 0), 1)
}

/// One limit, full width: name and big "N% left" with trend, then a bar whose fill is what's left,
/// the used part hatched, a white pace marker and a countdown pill at its right end.
struct LimitRow: View {
    let provider: ProviderID
    let window: UsageWindow
    let trend: Trend
    let willFill: Bool
    let freeResets: Int
    let now: Date

    var body: some View {
        let left = window.usedFraction.map { 1 - min(max($0, 0), 1) }
        wide(left)
    }

    private func wide(_ left: Double?) -> some View {
        HStack(spacing: Theme.Spacing.l) {
            VStack(alignment: .leading, spacing: 0) {
                Text(window.name).font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(left?.formatted(.percent.precision(.fractionLength(0))) ?? "–")
                        .font(Theme.Fonts.percent).monospacedDigit()
                        .shadow(color: Theme.glow(Theme.Colors.provider(provider)), radius: 4)
                    if left != nil { Text("left").font(Theme.Fonts.body).foregroundStyle(Theme.Colors.dim) }
                    TrendMark(trend: trend, willFill: willFill)
                }
            }
            .fixedSize()
            .frame(minWidth: 150, alignment: .leading)   // bars line up
            bar(left ?? 0)
        }
        .accessibilityElement(children: .combine)
    }

    private func bar(_ left: Double) -> some View {
        let height: CGFloat = 28
        let color = Theme.Colors.provider(provider)
        return GeometryReader { geometry in
            let width = geometry.size.width
            ZStack(alignment: .leading) {
                Canvas { context, size in
                    var hatch = Path()
                    for x in stride(from: -size.height, to: size.width, by: 5) {
                        hatch.move(to: CGPoint(x: x, y: size.height))
                        hatch.addLine(to: CGPoint(x: x + size.height, y: 0))
                    }
                    context.stroke(hatch, with: .color(Theme.Colors.dim.opacity(0.35)), lineWidth: 1)
                }
                .background(Theme.Colors.raised.opacity(0.5))
                Rectangle().fill(color).frame(width: width * left)
                    .shadow(color: Theme.glow(color), radius: 4)
                if let pace = paceFraction(window, now: now) {
                    Capsule().fill(.white)
                        .frame(width: 2, height: height - 4)
                        .offset(x: min(max(width * pace - 1, 0), width - 2))
                }
            }
            .clipShape(.rect(cornerRadius: 8))
            .accessibilityHidden(true)
            .overlay(alignment: .trailing) { pill.padding(.trailing, 4) }
        }
        .frame(height: height)
    }

    @ViewBuilder
    private var pill: some View {
        if let resetsAt = window.resetsAt {
            HStack(spacing: 3) {
                Image(systemName: "arrow.clockwise").accessibilityLabel("Resets in")
                Text(countdownText(to: resetsAt, now: now)).monospacedDigit()
                if freeResets > 0 {
                    Text("·").accessibilityHidden(true)
                    Image(systemName: "ticket").accessibilityLabel("Free resets:")
                    Text("\(freeResets)")
                }
            }
            .font(Theme.Fonts.caption)
            .foregroundStyle(Theme.Colors.text)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Theme.Colors.surface.opacity(0.85), in: .capsule)
        }
    }
}

/// One limit in the popover: name, big "% left" with trend, thin bar, countdown.
struct LimitColumn: View {
    let provider: ProviderID
    let window: UsageWindow
    let trend: Trend
    let willFill: Bool
    let now: Date

    var body: some View {
        let left = window.usedFraction.map { 1 - min(max($0, 0), 1) }
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text(window.name).font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(left?.formatted(.percent.precision(.fractionLength(0))) ?? "–")
                    .font(Theme.Fonts.percent).monospacedDigit()
                    .shadow(color: Theme.glow(Theme.Colors.provider(provider)), radius: 4)
                if left != nil { Text("left").font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim) }
                TrendMark(trend: trend, willFill: willFill)
            }
            UsageBar(fraction: left ?? 0, provider: provider, height: 8)
            if let resetsAt = window.resetsAt {
                Text("Resets in \(countdownText(to: resetsAt, now: now))")
                    .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

struct UsageBar: View {
    let fraction: Double
    let provider: ProviderID
    let height: CGFloat

    var body: some View {
        let color = Theme.Colors.provider(provider)
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(color.opacity(0.2))
                if fraction > 0 {
                    // At least a dot, so a tiny amount is still visible.
                    Capsule().fill(color)
                        .frame(width: max(height, geometry.size.width * min(fraction, 1)))
                        .shadow(color: Theme.glow(color), radius: 4)
                }
            }
        }
        .frame(height: height)
    }
}

/// "3h 11m", or "now" in the last minute.
func countdownText(to date: Date, now: Date) -> String {
    let left = date.timeIntervalSince(now)
    guard left >= 60 else { return "now" }
    return Duration.seconds(left).formatted(
        .units(allowed: [.days, .hours, .minutes], width: .narrow, maximumUnitCount: 2))
}

func shortDay(_ date: Date) -> String { date.formatted(.dateTime.day().month(.abbreviated)) }
