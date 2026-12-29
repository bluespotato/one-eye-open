// The menu bar icon: a MacBook that never changes, plus a badge at the lower right.
import AppKit

/// The menu bar is 22 pt high; at 15 pt the MacBook is about as large as the system's own icons
private let pointSize: CGFloat = 15
private let badgePointSize = pointSize * 0.5
private let badgeHalo = pointSize * 0.09   // gap cut out around the badge

private let body = symbol("macbook", pointSize, .regular)

/// The smallest box that fits every badge. Badges are centered in it, so changing the badge moves nothing else
private let badgeSlot: NSSize = AwakeState.allCases.compactMap(\.badgeName)
    .compactMap { symbol($0, badgePointSize, .bold)?.size }
    .reduce(.zero) { NSSize(width: max($0.width, $1.width), height: max($0.height, $1.height)) }

/// Same canvas for all states: the MacBook, with 45% of the badge box sticking out to the right
private let canvas = NSSize(width: ceil((body?.size.width ?? 0) + badgeSlot.width * 0.45),
                            height: ceil(max(body?.size.height ?? 0, badgeSlot.height)))

/// A template image, so it follows the menu bar's light or dark look. nil if a symbol name does not exist
func statusImage(for state: AwakeState) -> NSImage? {
    guard let body else { return nil }
    var badge: NSImage?
    if let name = state.badgeName {
        badge = symbol(name, badgePointSize, .bold)
        if badge == nil { return nil }   // better no icon than one that shows the wrong state
    }

    // Everything is drawn in one pass: drawing a finished bitmap again would resample it and blur the edges
    let image = rasterize(canvas) {
        let bodyY = floor((canvas.height - body.size.height) / 2)
        body.draw(in: NSRect(origin: NSPoint(x: 0, y: bodyY), size: body.size))

        guard let badge else { return }
        let slot = NSRect(x: canvas.width - badgeSlot.width, y: 0, width: badgeSlot.width, height: badgeSlot.height)
        let spot = NSRect(x: slot.midX - badge.size.width / 2, y: slot.midY - badge.size.height / 2,
                          width: badge.size.width, height: badge.size.height)
        // Erase the badge's shape shifted in 24 directions: this clears a gap so it doesn't merge with the MacBook
        for k in 0..<24 {
            let angle = Double(k) / 24 * 2 * .pi
            badge.draw(in: spot.offsetBy(dx: badgeHalo * cos(angle), dy: badgeHalo * sin(angle)),
                       from: .zero, operation: .destinationOut, fraction: 1)
        }
        badge.draw(in: spot, from: .zero, operation: .destinationOut, fraction: 1)
        badge.draw(in: spot, from: .zero, operation: .sourceOver, fraction: 1)
    }
    image.isTemplate = true
    image.accessibilityDescription = state.statusText
    return image
}

private func symbol(_ name: String, _ pointSize: CGFloat, _ weight: NSFont.Weight) -> NSImage? {
    NSImage(systemSymbolName: name, accessibilityDescription: nil)?
        .withSymbolConfiguration(.init(pointSize: pointSize, weight: weight))
}

/// Draws into bitmaps of its own (1x and 2x). Erasing would otherwise cut through the menu bar's background
private func rasterize(_ size: NSSize, _ draw: () -> Void) -> NSImage {
    let image = NSImage(size: size)
    for scale in [1, 2] as [CGFloat] {
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(ceil(size.width * scale)), pixelsHigh: Int(ceil(size.height * scale)),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { continue }
        rep.size = size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        draw()
        NSGraphicsContext.restoreGraphicsState()
        image.addRepresentation(rep)
    }
    return image
}
