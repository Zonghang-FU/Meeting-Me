import AppKit

// Render the same jade waveform mark used in the sidebar at each native size.
let folder = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let n = size * scale
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.scaleBy(x: CGFloat(n) / 1024, y: CGFloat(n) / 1024)
        NSColor(srgbRed: 0.02, green: 0.49, blue: 0.40, alpha: 1).setFill()
        NSBezierPath(ovalIn: NSRect(x: 60, y: 60, width: 904, height: 904)).fill()
        NSColor.white.setStroke()
        for (i, h) in [90, 310, 506, 236, 116].enumerated() {
            let x = CGFloat(512 + (i - 2) * 123)
            let path = NSBezierPath(); path.lineWidth = 64; path.lineCapStyle = .round
            path.move(to: NSPoint(x: x, y: 512 - CGFloat(h) / 2));
            path.line(to: NSPoint(x: x, y: 512 + CGFloat(h) / 2)); path.stroke()
        }
        NSGraphicsContext.restoreGraphicsState()
        let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(name))
    }
}
