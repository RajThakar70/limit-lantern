import SwiftUI

/// Placed behind the popover's content: keeps the window exactly as tall as the content.
/// `MenuBarExtra` normally does this itself, but was seen with a window 100 pt too tall and the content
/// centred in it: a gap under the menu bar and square corners. What triggers that is unknown.
struct FitWindow: NSViewRepresentable {
    func makeNSView(context: Context) -> Fitter { Fitter() }
    func updateNSView(_ view: Fitter, context: Context) {}

    final class Fitter: NSView {
        override func viewDidMoveToWindow() {
            NotificationCenter.default.removeObserver(self)
            guard let window else { return }
            // The system can bring back an old height when the popover opens again.
            for name in [NSWindow.didResizeNotification, NSWindow.didBecomeKeyNotification] {
                NotificationCenter.default.addObserver(self, selector: #selector(fitSoon), name: name, object: window)
            }
            fitSoon()
        }

        override func setFrameSize(_ newSize: NSSize) {
            super.setFrameSize(newSize)
            fitSoon()
        }

        /// After the current layout pass; resizing a window during one is not allowed.
        @objc private func fitSoon() {
            DispatchQueue.main.async { [weak self] in self?.fit() }
        }

        private func fit() {
            guard let window, frame.height > 0, abs(window.frame.height - frame.height) >= 1 else { return }
            var fitted = window.frame
            fitted.origin.y = fitted.maxY - frame.height    // the top edge stays at the menu bar
            fitted.size.height = frame.height
            window.setFrame(fitted, display: true)
        }
    }
}
