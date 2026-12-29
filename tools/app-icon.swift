// Draws the app icon: a face asleep with one eye open.
// usage: app-icon <folder.iconset>    (then: iconutil -c icns <folder.iconset>)
import AppKit

func draw(_ s: CGFloat) {   // s = side of the whole canvas; the tile follows Apple's 824/1024 icon grid
    let tile = NSRect(x: s * 0.0977, y: s * 0.0977, width: s * 0.8046, height: s * 0.8046)
    let t = tile.width
    func p(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: tile.minX + x * t, y: tile.minY + y * t) }

    let shape = NSBezierPath(roundedRect: tile, xRadius: t * 0.225, yRadius: t * 0.225)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.3); shadow.shadowBlurRadius = s * 0.02; shadow.shadowOffset = NSSize(width: 0, height: -s * 0.01)
    shadow.set()
    NSColor(srgbRed: 0.07, green: 0.08, blue: 0.16, alpha: 1).setFill()
    shape.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: NSColor(srgbRed: 0.05, green: 0.06, blue: 0.13, alpha: 1),
               ending: NSColor(srgbRed: 0.17, green: 0.19, blue: 0.36, alpha: 1))!.draw(in: shape, angle: 90)

    let cream = NSColor(srgbRed: 1.0, green: 0.95, blue: 0.84, alpha: 1)

    // closed eye: a sleeping curve
    let lid = NSBezierPath()
    lid.move(to: p(0.17, 0.53))
    lid.curve(to: p(0.43, 0.53), controlPoint1: p(0.22, 0.41), controlPoint2: p(0.38, 0.41))
    lid.lineWidth = t * 0.05; lid.lineCapStyle = .round
    cream.setStroke(); lid.stroke()

    // open eye, with a warm glow
    func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> NSBezierPath {
        NSBezierPath(ovalIn: NSRect(x: p(x, y).x - r * t, y: p(x, y).y - r * t, width: 2 * r * t, height: 2 * r * t))
    }
    NSGraphicsContext.saveGraphicsState()
    let glow = NSShadow()
    glow.shadowColor = NSColor(srgbRed: 1, green: 0.8, blue: 0.4, alpha: 0.75); glow.shadowBlurRadius = s * 0.07
    glow.set()
    cream.setFill(); circle(0.69, 0.51, 0.155).fill()
    NSGraphicsContext.restoreGraphicsState()
    NSColor(srgbRed: 0.07, green: 0.08, blue: 0.16, alpha: 1).setFill(); circle(0.67, 0.505, 0.08).fill()
    cream.setFill(); circle(0.70, 0.54, 0.026).fill()
}

let folder = CommandLine.arguments[1]
try! FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
for points in [128, 256, 512] {   // no 16 and 32: macOS puts a gray frame around those, but scales the larger ones down fine
    for scale in [1, 2] {
        let side = points * scale
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8, samplesPerPixel: 4,
                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        draw(CGFloat(side))
        NSGraphicsContext.restoreGraphicsState()
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: folder + "/" + name))
    }
}
