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

extension View {
    /// Header icons: one size and colour, the same square, raised under the pointer or while their page is shown.
    func toolbarIcon(selected: Bool = false) -> some View {
        font(.system(size: 13, weight: .medium))
            .foregroundStyle(selected ? Theme.Colors.text : Theme.Colors.dim)
            .frame(width: 26, height: 26)
            .hoverHighlight(selected: selected)
    }

    func hoverHighlight(selected: Bool = false) -> some View { modifier(HoverHighlight(selected: selected)) }
}

private struct HoverHighlight: ViewModifier {
    let selected: Bool
    @State private var hovering = false
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content
            .background(Theme.Colors.raised.opacity(selected ? 1 : hovering && isEnabled ? 0.6 : 0),
                        in: .rect(cornerRadius: 7))
            .contentShape(.rect)
            .onHover { hovering = $0 }
            .animation(.easeOut(duration: 0.15), value: hovering)
    }
}

/// Turns while the numbers are loading.
struct RefreshButton: View {
    let isRefreshing: Bool
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            Image(systemName: "arrow.clockwise")
                .symbolEffect(.rotate, isActive: isRefreshing && !reduceMotion)
                .toolbarIcon()
        }
        .disabled(isRefreshing)
        .help("Refresh now")
        .accessibilityLabel("Refresh now")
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

/// Arrow up, arrow down, or a dash for unchanged. Neutral, except when on course to fill before the reset.
struct TrendMark: View {
    let trend: Trend
    let willFill: Bool

    var body: some View {
        let label = trend == .up ? "Rising" : trend == .down ? "Dropped" : "No change"
        Image(systemName: trend == .up ? "arrow.up.right" : trend == .down ? "arrow.down.right" : "minus")
            .font(Theme.Fonts.caption.bold())
            .foregroundStyle(trend == .up && willFill ? Theme.Colors.warning : Theme.Colors.dim)
            .help(label)
            .accessibilityLabel(label)
    }
}

/// The window's full length, from its name; nil when unknown.
func windowLength(_ name: String) -> TimeInterval? {
    name.contains("5-hour") ? 18_000 : name.contains("Weekly") ? 604_800 : nil
}

/// SF Symbol for a limit, by how long its window is.
func windowSymbol(_ name: String) -> String {
    switch windowLength(name) {
    case 18_000: "clock"
    case 604_800: "calendar"
    default: "hourglass"
    }
}

/// Share of the window's time still to come, 0...1; nil when the reset or the length is unknown.
func paceFraction(_ window: UsageWindow, now: Date) -> Double? {
    guard let resetsAt = window.resetsAt, let length = windowLength(window.name) else { return nil }
    return min(max(resetsAt.timeIntervalSince(now) / length, 0), 1)
}

/// One limit: name, big "% used" with trend, thin bar with pace tick, countdown.
struct LimitColumn: View {
    let provider: ProviderID
    let window: UsageWindow
    let trend: Trend
    let willFill: Bool
    let now: Date
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            HStack(spacing: Theme.Spacing.s) {
                Image(systemName: windowSymbol(window.name)).accessibilityHidden(true)
                Text(window.name)
            }
            .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(window.usedFraction?.formatted(.percent.precision(.fractionLength(0))) ?? "–")
                    .font(Theme.Fonts.percent).monospacedDigit()
                    .contentTransition(.numericText(value: window.usedFraction ?? 0))
                    .animation(reduceMotion ? nil : .snappy, value: window.usedFraction)
                    .shadow(color: Theme.glow(Theme.Colors.provider(provider)), radius: 4)
                TrendMark(trend: trend, willFill: willFill)
            }
            UsageBar(fraction: window.usedFraction ?? 0, provider: provider, height: 8,
                     pace: paceFraction(window, now: now).map { 1 - $0 })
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
    /// Share of the window's time gone; fill past this tick = using faster than evenly.
    var pace: Double? = nil
    /// What the bar shows now: starts at zero and glides to `fraction`.
    @State private var shown = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let color = Theme.Colors.usage(fraction, of: provider)
        GeometryReader { geometry in
            let width = geometry.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(color.opacity(0.2))
                if fraction > 0 {
                    // At least a dot, so a tiny amount is still visible.
                    Capsule().fill(color)
                        .frame(width: max(height, width * min(shown, 1)))
                        .shadow(color: Theme.glow(color), radius: 4)
                }
            }
            // Over the bar, so the taller tick doesn't stretch it.
            .overlay(alignment: .leading) {
                if let pace {
                    Capsule().fill(.white)
                        .frame(width: 2, height: height + 4)
                        .offset(x: min(max(width * pace - 1, 0), width - 2))
                        .accessibilityHidden(true)
                }
            }
        }
        .frame(height: height)
        .onAppear { glide(to: fraction) }
        .onChange(of: fraction) { glide(to: fraction) }
        .onDisappear { shown = 0 }
    }

    private func glide(to value: Double) {
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.6)) { shown = value }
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
