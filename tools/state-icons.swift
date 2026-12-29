// Renders the real menu bar icons for the README, one PNG per state, white on a dark strip.
// usage: swiftc -parse-as-library app/Core.swift app/Icon.swift tools/state-icons.swift -o /tmp/icons && /tmp/icons docs/images
import AppKit

@main
struct StateIcons {
    static func main() {
        let size = NSSize(width: 64, height: 32), scale: CGFloat = 3
        for state in AwakeState.allCases {
            guard let icon = statusImage(for: state) else { fatalError("cannot draw \(state)") }
            save(bitmap(size, scale) {
                NSColor(white: 0.13, alpha: 1).setFill()
                NSBezierPath(roundedRect: NSRect(origin: .zero, size: size), xRadius: 8, yRadius: 8).fill()
                let white = NSImage(size: icon.size)
                white.addRepresentation(bitmap(icon.size, 2) {
                    icon.draw(in: NSRect(origin: .zero, size: icon.size))
                    NSColor.white.set()
                    NSRect(origin: .zero, size: icon.size).fill(using: .sourceIn)
                })
                white.draw(in: NSRect(x: (size.width - icon.size.width) / 2, y: (size.height - icon.size.height) / 2,
                                      width: icon.size.width, height: icon.size.height))
            }, "\(CommandLine.arguments[1])/state-\(state).png")
        }
    }

    static func bitmap(_ size: NSSize, _ scale: CGFloat, _ draw: () -> Void) -> NSBitmapImageRep {
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        rep.size = size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        draw()
        NSGraphicsContext.restoreGraphicsState()
        return rep
    }

    static func save(_ rep: NSBitmapImageRep, _ path: String) {
        try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
    }
}
