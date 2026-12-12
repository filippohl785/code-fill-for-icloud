// Generates Resources/AppIcon.icns and docs/icon.png: a glossy cloud on a
// graphite background with a filled-in 6-digit code in front of it.
// Run from the repo root:  swift scripts/make-icon.swift

import AppKit
import CoreGraphics

/// Generic cloud silhouette (union of circles and a rounded base) in a
/// 1024-unit design space, y pointing up.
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

func color(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

func linear(_ ctx: CGContext, _ colors: [CGColor], from: CGPoint, to: CGPoint) {
    let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray, locations: nil)!
    ctx.drawLinearGradient(g, start: from, end: to, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}

func render(_ px: Int) -> Data {
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.scaleBy(x: CGFloat(px) / 1024, y: CGFloat(px) / 1024)

    // --- Graphite squircle background (macOS grid: 824 body, radius ~185)
    let body = CGRect(x: 100, y: 100, width: 824, height: 824)
    let bg = CGPath(roundedRect: body, cornerWidth: 185, cornerHeight: 185, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: color(0x000000, 0.35))
    ctx.addPath(bg); ctx.setFillColor(color(0x24262B)); ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(bg); ctx.clip()
    linear(ctx, [color(0x454850), color(0x2A2C32), color(0x141518)],
           from: CGPoint(x: 512, y: 924), to: CGPoint(x: 512, y: 100))
    // soft top sheen
    linear(ctx, [color(0xFFFFFF, 0.10), color(0xFFFFFF, 0)],
           from: CGPoint(x: 512, y: 924), to: CGPoint(x: 512, y: 600))
    ctx.restoreGState()
    // hairline rim
    ctx.addPath(CGPath(roundedRect: body.insetBy(dx: 1.5, dy: 1.5), cornerWidth: 184, cornerHeight: 184, transform: nil))
    ctx.setStrokeColor(color(0xFFFFFF, 0.10)); ctx.setLineWidth(3); ctx.strokePath()

    // --- Glossy cloud
    let cloud = cloudPath()
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 40, color: color(0x000000, 0.55))
    ctx.addPath(cloud); ctx.setFillColor(color(0xDDE6F3)); ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(cloud); ctx.clip()
    linear(ctx, [color(0xFFFFFF), color(0xE9F0FA), color(0xB9C9E2)],
           from: CGPoint(x: 512, y: 785), to: CGPoint(x: 512, y: 410))
    // glossy highlight across the upper half
    ctx.addEllipse(in: CGRect(x: 300, y: 600, width: 430, height: 230))
    ctx.clip()
    linear(ctx, [color(0xFFFFFF, 0.85), color(0xFFFFFF, 0)],
           from: CGPoint(x: 512, y: 830), to: CGPoint(x: 512, y: 620))
    ctx.restoreGState()

    // --- Filled code in front: six glossy boxes with digits
    let boxes = 6
    let boxW: CGFloat = 92, gap: CGFloat = 14, boxH: CGFloat = 124
    let totalW = CGFloat(boxes) * boxW + CGFloat(boxes - 1) * gap
    let x0 = 512 - totalW / 2, y0: CGFloat = 300
    let digits = Array("482917")
    let font = CTFontCreateWithName("SFProRounded-Bold" as CFString, 82, nil)
    let fallback = NSFont.monospacedDigitSystemFont(ofSize: 82, weight: .heavy)
    let usedFont: CTFont = (CTFontCopyPostScriptName(font) as String).contains("Rounded") ? font : fallback as CTFont

    for i in 0..<boxes {
        let r = CGRect(x: x0 + CGFloat(i) * (boxW + gap), y: y0, width: boxW, height: boxH)
        let p = CGPath(roundedRect: r, cornerWidth: 22, cornerHeight: 22, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 18, color: color(0x000000, 0.55))
        ctx.addPath(p); ctx.setFillColor(color(0xF4F7FB)); ctx.fillPath()
        ctx.restoreGState()
        ctx.saveGState()
        ctx.addPath(p); ctx.clip()
        linear(ctx, [color(0xFFFFFF), color(0xDCE3EE)], from: CGPoint(x: r.midX, y: r.maxY), to: CGPoint(x: r.midX, y: r.minY))
        linear(ctx, [color(0xFFFFFF, 0.9), color(0xFFFFFF, 0)],
               from: CGPoint(x: r.midX, y: r.maxY), to: CGPoint(x: r.midX, y: r.midY + 10))
        ctx.restoreGState()

        let str = NSAttributedString(string: String(digits[i]), attributes: [
            .font: usedFont, .foregroundColor: NSColor(cgColor: color(0x1F2228))!])
        let line = CTLineCreateWithAttributedString(str)
        let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
        ctx.textPosition = CGPoint(x: r.midX - bounds.midX, y: r.midY - bounds.midY)
        CTLineDraw(line, ctx)
    }

    // --- Green "filled" check badge on the cloud's upper right edge
    let c = CGPoint(x: 772, y: 668), rad: CGFloat = 66
    let badge = CGPath(ellipseIn: CGRect(x: c.x - rad, y: c.y - rad, width: rad * 2, height: rad * 2), transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 16, color: color(0x000000, 0.5))
    ctx.addPath(badge); ctx.setFillColor(color(0x2FB457)); ctx.fillPath()
    ctx.restoreGState()
    ctx.saveGState()
    ctx.addPath(badge); ctx.clip()
    linear(ctx, [color(0x5EE07F), color(0x1E9A44)], from: CGPoint(x: c.x, y: c.y + rad), to: CGPoint(x: c.x, y: c.y - rad))
    linear(ctx, [color(0xFFFFFF, 0.55), color(0xFFFFFF, 0)], from: CGPoint(x: c.x, y: c.y + rad), to: CGPoint(x: c.x, y: c.y))
    ctx.restoreGState()
    ctx.addPath(CGPath(ellipseIn: CGRect(x: c.x - rad, y: c.y - rad, width: rad * 2, height: rad * 2).insetBy(dx: -5, dy: -5), transform: nil))
    ctx.setStrokeColor(color(0x1B1C20)); ctx.setLineWidth(10); ctx.strokePath()
    let check = CGMutablePath()
    check.move(to: CGPoint(x: c.x - 28, y: c.y + 2))
    check.addLine(to: CGPoint(x: c.x - 7, y: c.y - 20))
    check.addLine(to: CGPoint(x: c.x + 30, y: c.y + 22))
    ctx.addPath(check)
    ctx.setStrokeColor(color(0xFFFFFF)); ctx.setLineWidth(17); ctx.setLineCap(.round); ctx.setLineJoin(.round)
    ctx.strokePath()

    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    return rep.representation(using: .png, properties: [:])!
}

let fm = FileManager.default
let iconset = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("AppIcon.iconset")
try? fm.removeItem(at: iconset)
try! fm.createDirectory(at: iconset, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    try! render(base).write(to: iconset.appendingPathComponent("icon_\(base)x\(base).png"))
    try! render(base * 2).write(to: iconset.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
try! fm.createDirectory(atPath: "Resources", withIntermediateDirectories: true)
try! fm.createDirectory(atPath: "docs", withIntermediateDirectories: true)
try! render(256).write(to: URL(fileURLWithPath: "docs/icon.png"))
let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
p.arguments = ["-c", "icns", iconset.path, "-o", "Resources/AppIcon.icns"]
try! p.run()
p.waitUntilExit()
print(p.terminationStatus == 0 ? "Resources/AppIcon.icns and docs/icon.png written" : "iconutil failed")
