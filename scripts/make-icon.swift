// Draws the app icon. Rebuild with:
//   swift scripts/make-icon.swift build/AppIcon.iconset && iconutil -c icns build/AppIcon.iconset -o Resources/AppIcon.icns
import AppKit

let folder = URL(filePath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

func draw(_ pixels: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let s = CGFloat(pixels) / 1024
    let tile = NSRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s)
    NSGradient(starting: NSColor(srgbRed: 0.24, green: 0.22, blue: 0.55, alpha: 1),
               ending: NSColor(srgbRed: 0.48, green: 0.46, blue: 0.93, alpha: 1))!
        .draw(in: NSBezierPath(roundedRect: tile, xRadius: 185 * s, yRadius: 185 * s), angle: 90)
    // Three gauges with room left at the top.
    for (index, level) in [0.75, 0.45, 0.6].enumerated() {
        let track = NSRect(x: (268 + CGFloat(index) * 188) * s, y: 262 * s, width: 112 * s, height: 500 * s)
        NSColor.white.withAlphaComponent(0.25).setFill()
        NSBezierPath(roundedRect: track, xRadius: 56 * s, yRadius: 56 * s).fill()
        var fill = track
        fill.size.height *= level
        NSColor.white.setFill()
        NSBezierPath(roundedRect: fill, xRadius: 56 * s, yRadius: 56 * s).fill()
    }
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

for size in [16, 32, 128, 256, 512] {
    try draw(size).write(to: folder.appending(path: "icon_\(size)x\(size).png"))
    try draw(size * 2).write(to: folder.appending(path: "icon_\(size)x\(size)@2x.png"))
}
