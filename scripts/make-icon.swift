// Generates Resources/AppIcon.icns: a rounded square with six code boxes.
// Run from the repo root:  swift scripts/make-icon.swift

import AppKit

func render(_ px: Int) -> Data {
    let s = CGFloat(px)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    // macOS icon grid: 824/1024 body, corner radius ~185/1024.
    let inset = s * 100 / 1024
    let body = NSRect(x: inset, y: inset, width: s - 2 * inset, height: s - 2 * inset)
    let radius = s * 185 / 1024
    let path = NSBezierPath(roundedRect: body, xRadius: radius, yRadius: radius)

    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.25)
    shadow.shadowBlurRadius = s * 0.02
    shadow.shadowOffset = NSSize(width: 0, height: -s * 0.01)
    shadow.set()
    NSColor(calibratedRed: 0.20, green: 0.42, blue: 0.95, alpha: 1).setFill()
    path.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGradient(starting: NSColor(calibratedRed: 0.36, green: 0.60, blue: 1.00, alpha: 1),
               ending: NSColor(calibratedRed: 0.22, green: 0.27, blue: 0.86, alpha: 1))!
        .draw(in: path, angle: -90)

    // Six digit boxes in one row.
    let boxes = 6, gap = body.width * 0.025
    let boxW = (body.width * 0.80 - gap * CGFloat(boxes - 1)) / CGFloat(boxes)
    let boxH = boxW * 1.35
    let startX = body.midX - (boxW * CGFloat(boxes) + gap * CGFloat(boxes - 1)) / 2
    let y = body.midY - boxH / 2
    let digits = Array("123456")
    let font = NSFont.monospacedDigitSystemFont(ofSize: boxH * 0.62, weight: .bold)
    for i in 0..<boxes {
        let r = NSRect(x: startX + CGFloat(i) * (boxW + gap), y: y, width: boxW, height: boxH)
        NSColor.white.setFill()
        NSBezierPath(roundedRect: r, xRadius: boxW * 0.22, yRadius: boxW * 0.22).fill()
        let str = NSAttributedString(string: String(digits[i]), attributes: [
            .font: font, .foregroundColor: NSColor(calibratedRed: 0.16, green: 0.22, blue: 0.55, alpha: 1)])
        let sz = str.size()
        str.draw(at: NSPoint(x: r.midX - sz.width / 2, y: r.midY - sz.height / 2))
    }

    NSGraphicsContext.restoreGraphicsState()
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
let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
p.arguments = ["-c", "icns", iconset.path, "-o", "Resources/AppIcon.icns"]
try! p.run()
p.waitUntilExit()
print(p.terminationStatus == 0 ? "Resources/AppIcon.icns written" : "iconutil failed")
