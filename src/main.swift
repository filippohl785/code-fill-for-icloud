// Code Fill for iCloud — fills in the iCloud Passwords extension's verification code in
// Firefox. See README.md for what it does and how.
//
// Diagnostics from Terminal (Terminal then needs the Accessibility permission):
//   CodeFill --find      find the card, print the code and the owning process
//   CodeFill --dump      print window texts of Apple-signed processes (codes redacted)
//   CodeFill --match     texts of one window on stdin → code (tests the matching)
//   CodeFill --signature print the code signature macOS ties the permission to
//   CodeFill --verify-update <app>   is this app an officially signed release?
//   CodeFill --update    check GitHub and install a newer release in place (no restart)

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

if let i = args.firstIndex(of: "--verify-update"), i + 1 < args.count {
    let ok = isOfficialApp(at: URL(fileURLWithPath: args[i + 1]))
    print(ok ? "official" : "not official")
    exit(ok ? 0 : 3)
}

if let i = args.firstIndex(of: "--compare-versions"), i + 2 < args.count {
    switch compareVersions(args[i + 1], args[i + 2]) {
    case .orderedAscending: print("<")
    case .orderedSame: print("=")
    case .orderedDescending: print(">")
    }
    exit(0)
}

if args.contains("--update") {
    Task {
        do {
            let r = try await fetchLatestRelease()
            print("installed \(appVersion), latest \(r.version)")
            guard compareVersions(r.version, appVersion) == .orderedDescending else { print("up to date"); exit(0) }
            guard let target = await Updater.shared.installTarget else { print("app folder not writable"); exit(4) }
            let app = try await downloadVerifiedApp(r, replacing: target)
            _ = try FileManager.default.replaceItemAt(target, withItemAt: app)
            print("updated \(target.path) to \(r.version)")
            exit(0)
        } catch {
            print("update failed: \(error.localizedDescription)")
            exit(1)
        }
    }
    dispatchMain()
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
