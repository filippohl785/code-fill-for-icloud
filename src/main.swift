// Code Fill for iCloud — fills in the iCloud Passwords extension's verification code in
// Firefox and Chromium browsers. See README.md for what it does and how.
//
// Diagnostics from Terminal:
//   CodeFill --helpers   list Passwords helpers, the browser that started each, and the checks
// These need the Accessibility permission for Terminal:
//   CodeFill --find      find the card, print the code and the owning process
//   CodeFill --dump      print window texts of verified helpers (codes redacted)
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
    if looksLikeCard(lines), let code = findCode(in: lines) { print(code); exit(0) }
    exit(2)
}

if args.contains("--dump") || args.contains("--find") {
    guard AXIsProcessTrusted() else {
        FileHandle.standardError.write("Terminal needs the Accessibility permission.\n".data(using: .utf8)!)
        exit(5)
    }
    let helpers = verifiedHelpers()
    if args.contains("--dump") { _ = findCard(in: helpers.map(\.pid), dump: true); exit(0) }
    guard let card = findCard(in: helpers.map(\.pid)) else { print("card not found"); exit(2) }
    let name = helpers.first { $0.pid == card.pid }?.browserName ?? "?"
    print("\(card.code)  ← Passwords helper pid \(card.pid), started by \(name)")
    exit(0)
}

if args.contains("--helpers") {
    let candidates = helperCandidates()
    if candidates.isEmpty { print("no Passwords helper running (open a browser with iCloud Passwords)") }
    for pid in candidates {
        let t = Date()
        let r = checkHelper(pid)
        let ms = Int(Date().timeIntervalSince(t) * 1000)
        let parent = processInfo(pid)?.parent ?? 0
        let pname = NSRunningApplication(processIdentifier: parent)?.bundleIdentifier ?? "?"
        print("helper pid \(pid)  parent \(parent) [\(pname)]  → \(r.verdict.reason)  (\(ms) ms)")
    }
    if let front = NSWorkspace.shared.frontmostApplication, browserFamily(bundleID: front.bundleIdentifier) != nil {
        let p = popupInFront(front)
        print("front: \(front.bundleIdentifier ?? "?") genuine=\(isGenuineBrowser(front)) front window \(p.size) popup=\(p.ok)")
    }
    exit(0)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
app.delegate = Controller.shared
app.run()
