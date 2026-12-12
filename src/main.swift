// Code Fill for iCloud — fills in the iCloud Passwords extension's verification code in
// Firefox. See README.md for what it does and how.
//
// Diagnostics from Terminal (Terminal then needs the Accessibility permission):
//   CodeFill --find      find the card, print the code and the owning process
//   CodeFill --dump      print window texts of Apple-signed processes (codes redacted)
//   CodeFill --match     texts of one window on stdin → code (tests the matching)
//   CodeFill --signature print the code signature macOS ties the permission to

import AppKit

let args = CommandLine.arguments

if args.contains("--redact") {
    while let l = readLine() { print(redactCodes(l)) }
    exit(0)
}

if args.contains("--signature") {
    print(ownSignature() ?? "unsigned")
    exit(0)
}

if args.contains("--match") {
    var lines: [String] = []
    while let l = readLine() { if !l.isEmpty { lines.append(l) } }
    let known = args.contains("--known-owner")
    if looksLikeCard(lines, knownOwner: known), let code = findCode(in: lines) { print(code); exit(0) }
    exit(2)
}

if args.contains("--dump") || args.contains("--find") {
    guard AXIsProcessTrusted() else {
        FileHandle.standardError.write("Terminal needs the Accessibility permission.\n".data(using: .utf8)!)
        exit(5)
    }
    if args.contains("--dump") { _ = findCard(in: onScreenPids(), dump: true); exit(0) }
    guard let card = findCard(in: onScreenPids()) else { print("card not found"); exit(2) }
    let app = NSRunningApplication(processIdentifier: card.pid)
    print("\(card.code)  ← pid \(card.pid) \(app?.localizedName ?? "?") [\(app.flatMap(identity) ?? "?")]")
    exit(0)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
app.delegate = Controller.shared
app.run()
