import SwiftUI
import Testing
@testable import LimitLantern

@MainActor @Observable private final class Model { var height: CGFloat = 800 }

private struct Resizing: View {
    let model: Model
    var body: some View { Color.red.frame(width: 320, height: model.height).background(FitWindow()) }
}

/// The popover's window once stayed tall when its content shrank, which left a gap under the menu bar.
@MainActor @Test func windowFollowsItsContentAndKeepsItsTopEdge() async throws {
    let model = Model()
    let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 320, height: 800),
                          styleMask: .borderless, backing: .buffered, defer: false)
    // Inside a plain view, so the hosting view can't size the window by itself.
    let container = NSView(frame: NSRect(x: 0, y: 0, width: 320, height: 800))
    let host = NSHostingView(rootView: Resizing(model: model))
    host.frame = container.bounds
    host.autoresizingMask = [.width, .height]
    container.addSubview(host)
    window.contentView = container
    func settle() async throws {
        host.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(300))
    }
    try await settle()

    for height in [700.0, 760.0] {
        model.height = height
        try await settle()
        #expect(abs(window.frame.height - height) < 0.5)
        #expect(abs(window.frame.maxY - 900) < 0.5)
    }

    // The system may bring back an old height when the popover opens again.
    window.setFrame(NSRect(x: 100, y: 80, width: 320, height: 820), display: false)
    try await settle()
    #expect(abs(window.frame.height - 760) < 0.5)
    #expect(abs(window.frame.maxY - 900) < 0.5)
}
