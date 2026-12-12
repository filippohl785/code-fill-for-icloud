// Generates Resources/dmg-background.tiff (1x + 2x): the background of the
// installer window, which shows the app on the left, an arrow, and the
// Applications folder on the right.
// Run from the repo root:  swift scripts/make-dmg-background.swift
//
// Window content is 660×400 points. The icons are placed by
// scripts/dmg-settings.py at (165, 190) and (495, 190), measured from the
// top left.

import AppKit
import CoreGraphics

let width: CGFloat = 660, height: CGFloat = 400

func color(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

func text(_ ctx: CGContext, _ s: String, size: CGFloat, weight: NSFont.Weight, color c: CGColor, centerX: CGFloat, y: CGFloat) {
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size, weight: weight),
        .foregroundColor: NSColor(cgColor: c)!,
    ]
    let str = NSAttributedString(string: s, attributes: attrs)
    let line = CTLineCreateWithAttributedString(str)
    let w = CTLineGetTypographicBounds(line, nil, nil, nil)
    ctx.textPosition = CGPoint(x: centerX - CGFloat(w) / 2, y: y)
    CTLineDraw(line, ctx)
}

func render(scale: CGFloat) -> CGImage {
    let px = Int(width * scale), py = Int(height * scale)
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(data: nil, width: px, height: py, bitsPerComponent: 8, bytesPerRow: 0,
                        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.scaleBy(x: scale, y: scale)

    // Mid-tone graphite: Finder draws the icon labels black (light mode) or
    // white (dark mode), and both stay readable on it.
    let g = CGGradient(colorsSpace: cs, colors: [color(0x6A707B), color(0x50555E)] as CFArray, locations: nil)!
    ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: height), end: CGPoint(x: 0, y: 0), options: [])

    // Soft glow behind each icon (icons are 128 pt, centred at y = 400 - 190).
    let iconY = height - 190
    for x in [165.0, 495.0] {
        let glow = CGGradient(colorsSpace: cs, colors: [color(0xFFFFFF, 0.13), color(0xFFFFFF, 0)] as CFArray,
                              locations: [0, 1])!
        ctx.drawRadialGradient(glow, startCenter: CGPoint(x: x, y: iconY), startRadius: 0,
                               endCenter: CGPoint(x: x, y: iconY), endRadius: 110, options: [])
    }

    // Arrow from the app to the Applications folder.
    ctx.setStrokeColor(color(0xDCE6F2, 0.95))
    ctx.setLineWidth(5)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    let (x0, x1) = (262.0, 398.0)
    ctx.move(to: CGPoint(x: x0, y: iconY))
    ctx.addLine(to: CGPoint(x: x1, y: iconY))
    ctx.move(to: CGPoint(x: x1 - 18, y: iconY + 16))
    ctx.addLine(to: CGPoint(x: x1, y: iconY))
    ctx.addLine(to: CGPoint(x: x1 - 18, y: iconY - 16))
    ctx.strokePath()

    // Instructions (English, then Czech).
    text(ctx, "Drag Code Fill for iCloud into Applications", size: 17, weight: .semibold,
         color: color(0xF2F4F7), centerX: width / 2, y: 104)
    text(ctx, "Přetáhni Code Fill for iCloud do složky Aplikace", size: 13, weight: .regular,
         color: color(0xE3E7ED), centerX: width / 2, y: 80)
    text(ctx, "Then open it from Applications · Pak ho otevři ze složky Aplikace", size: 11, weight: .regular,
         color: color(0xCDD3DB), centerX: width / 2, y: 46)
    return ctx.makeImage()!
}

let out = URL(fileURLWithPath: "Resources/dmg-background.tiff")
let dest = CGImageDestinationCreateWithURL(out as CFURL, "public.tiff" as CFString, 2, nil)!
for scale in [1.0, 2.0] {
    let props = [kCGImagePropertyDPIWidth: 72 * scale, kCGImagePropertyDPIHeight: 72 * scale] as CFDictionary
    CGImageDestinationAddImage(dest, render(scale: scale), props)
}
guard CGImageDestinationFinalize(dest) else { fatalError("could not write \(out.path)") }
print("Wrote \(out.path)")
