// Menu bar icon: a monochrome version of the app icon (cloud + code boxes),
// drawn as a template image so macOS tints it for light/dark menu bars.

import AppKit

/// Generic cloud silhouette in the app icon's 1024-unit design space
/// (bounds x 240…784, y 410…785; y up). Same shape as scripts/make-icon.swift.
func cloudPath() -> CGPath {
    let parts: [CGPath] = [
        CGPath(ellipseIn: CGRect(x: 512 - 175, y: 610 - 175, width: 350, height: 350), transform: nil),
        CGPath(ellipseIn: CGRect(x: 360 - 120, y: 530 - 120, width: 240, height: 240), transform: nil),
        CGPath(ellipseIn: CGRect(x: 672 - 135, y: 545 - 135, width: 270, height: 270), transform: nil),
        CGPath(roundedRect: CGRect(x: 240, y: 410, width: 544, height: 230),
               cornerWidth: 115, cornerHeight: 115, transform: nil),
    ]
    return parts.dropFirst().reduce(parts[0]) { $0.union($1) }
}

/// `unlocked` adds a check mark in the lower right corner: the code was
/// accepted and iCloud Passwords is unlocked in the running Firefox.
func menuBarIcon(unlocked: Bool = false) -> NSImage {
    let img = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
        guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
        ctx.setFillColor(NSColor.black.cgColor)

        // Cloud in the upper part.
        let target = CGRect(x: 1.5, y: 7.2, width: 15, height: 10.3)
        var t = CGAffineTransform(translationX: target.minX, y: target.minY)
            .scaledBy(x: target.width / 544, y: target.height / 375)
            .translatedBy(x: -240, y: -410)
        if let cloud = cloudPath().copy(using: &t) {
            ctx.addPath(cloud)
            ctx.fillPath()
        }

        // A row of code boxes below it.
        let n = 4, w: CGFloat = 3.2
        let gap = (15 - CGFloat(n) * w) / CGFloat(n - 1)
        for i in 0..<(unlocked ? 2 : n) { // unlocked: the check takes the last two boxes' place
            let r = CGRect(x: 1.5 + CGFloat(i) * (w + gap), y: 1.2, width: w, height: 4.6)
            ctx.addPath(CGPath(roundedRect: r, cornerWidth: 0.9, cornerHeight: 0.9, transform: nil))
        }
        ctx.fillPath()

        if unlocked {
            // Knock a round hole into the shape, then draw the check in it.
            let c = CGPoint(x: 13.9, y: 4.4)
            ctx.setBlendMode(.clear)
            ctx.fillEllipse(in: CGRect(x: c.x - 4.6, y: c.y - 4.6, width: 9.2, height: 9.2))
            ctx.setBlendMode(.normal)
            ctx.setStrokeColor(NSColor.black.cgColor)
            ctx.setLineWidth(1.7)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.move(to: CGPoint(x: c.x - 2.6, y: c.y + 0.1))
            ctx.addLine(to: CGPoint(x: c.x - 0.8, y: c.y - 1.8))
            ctx.addLine(to: CGPoint(x: c.x + 2.8, y: c.y + 2.3))
            ctx.strokePath()
        }
        return true
    }
    img.isTemplate = true
    img.accessibilityDescription = "Code Fill for iCloud"
    return img
}
