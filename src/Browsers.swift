// Supported browsers, and the checks that tie a code card to the browser that
// asked for it.
//
// Each browser starts its own copy of Apple's Passwords helper (the native
// messaging host of the iCloud Passwords extension), and that copy shows the
// "Enable Password AutoFill" card with the code. Code Fill only reads a helper
// that is Apple's genuine one, runs from the system volume, and was started by
// a supported browser that is signed by its vendor, and it only types that
// helper's code into that same browser. So a code can never go to a different
// app, and a fake "browser" that started the helper itself gets nothing.

import AppKit
import Darwin
import Security

struct BrowserFamily {
    let name: String
    /// Apple Developer Team ID of the vendor, from the browser's code signature.
    let team: String
    let bundleIDs: [String]
}

/// Firefox and Google Chrome are tested; the others use the same extension and
/// helper. A wrong team ID only makes that browser unsupported (fails closed).
let supportedBrowsers: [BrowserFamily] = [
    BrowserFamily(name: "Firefox", team: "43AQ936H96",
                  bundleIDs: ["org.mozilla.firefox", "org.mozilla.firefoxdeveloperedition", "org.mozilla.nightly"]),
    BrowserFamily(name: "Google Chrome", team: "EQHXZ8M8AV",
                  bundleIDs: ["com.google.Chrome", "com.google.Chrome.beta", "com.google.Chrome.dev",
                              "com.google.Chrome.canary"]),
    BrowserFamily(name: "Microsoft Edge", team: "UBF8T346G9",
                  bundleIDs: ["com.microsoft.edgemac", "com.microsoft.edgemac.Beta", "com.microsoft.edgemac.Dev",
                              "com.microsoft.edgemac.Canary"]),
    BrowserFamily(name: "Brave", team: "KL8N8XSYF4",
                  bundleIDs: ["com.brave.Browser", "com.brave.Browser.beta", "com.brave.Browser.nightly"]),
    BrowserFamily(name: "Vivaldi", team: "4XF3XNRN6Y", bundleIDs: ["com.vivaldi.Vivaldi"]),
    BrowserFamily(name: "Arc", team: "S6N382Y83G", bundleIDs: ["company.thebrowser.Browser"]),
]

func browserFamily(bundleID: String?) -> BrowserFamily? {
    guard let bundleID else { return nil }
    return supportedBrowsers.first { $0.bundleIDs.contains(bundleID) }
}

/// Apple's Passwords helper: exact identifier, signed by Apple itself.
let helperBundleID = "com.apple.PasswordManagerBrowserExtensionHelper"
private let helperRequirementText = "identifier \"\(helperBundleID)\" and anchor apple"

// MARK: - Process facts from the kernel

/// Parent process ID and start time, from the kernel's process table.
func processInfo(_ pid: pid_t) -> (parent: pid_t, started: Double)? {
    var info = kinfo_proc()
    var size = MemoryLayout<kinfo_proc>.stride
    var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
    guard sysctl(&mib, u_int(mib.count), &info, &size, nil, 0) == 0, size > 0 else { return nil }
    let tv = info.kp_proc.p_un.__p_starttime
    return (info.kp_eproc.e_ppid, Double(tv.tv_sec) + Double(tv.tv_usec) / 1e6)
}

/// Path of the running executable, from the kernel.
func executablePath(_ pid: pid_t) -> String? {
    var buf = [CChar](repeating: 0, count: 4096)
    return proc_pidpath(pid, &buf, UInt32(buf.count)) > 0 ? String(cString: buf) : nil
}

/// Does the running process satisfy this code requirement? Checks the
/// signature of the code the kernel actually runs, not just a name.
func satisfies(_ pid: pid_t, _ requirement: String) -> Bool {
    var req: SecRequirement?
    guard SecRequirementCreateWithString(requirement as CFString, [], &req) == errSecSuccess, let req else { return false }
    var code: SecCode?
    let attrs = [kSecGuestAttributePid: NSNumber(value: pid)] as CFDictionary
    guard SecCodeCopyGuestWithAttributes(nil, attrs, [], &code) == errSecSuccess, let code else { return false }
    return SecCodeCheckValidity(code, [], req) == errSecSuccess
}

// MARK: - Verdicts (cached per process, keyed by its start time)

private var verdicts: [pid_t: (started: Double, ok: Bool)] = [:]

private func cached(_ pid: pid_t, _ check: () -> Bool) -> Bool {
    guard let started = processInfo(pid)?.started else { return false }
    if let v = verdicts[pid], v.started == started { return v.ok }
    let ok = check()
    verdicts[pid] = (started, ok)
    return ok
}

/// Forget processes that ended (their IDs can be reused).
func pruneVerdicts() {
    verdicts = verdicts.filter { isAlive($0.key) }
}

/// A supported browser, validly signed by its vendor.
func isGenuineBrowser(_ app: NSRunningApplication) -> Bool {
    guard let id = app.bundleIdentifier, let family = browserFamily(bundleID: id) else { return false }
    return cached(app.processIdentifier) {
        satisfies(app.processIdentifier,
                  "identifier \"\(id)\" and anchor apple generic and certificate leaf[subject.OU] = \"\(family.team)\"")
    }
}

/// The frontmost app, if it is a genuine supported browser.
func frontBrowser() -> NSRunningApplication? {
    guard let app = NSWorkspace.shared.frontmostApplication, isGenuineBrowser(app) else { return nil }
    return app
}

struct PasswordsHelper {
    let pid: pid_t
    let browser: NSRunningApplication
    var browserName: String { browserFamily(bundleID: browser.bundleIdentifier)?.name ?? "browser" }
}

enum HelperVerdict: Equatable {
    case ok
    case notApple, notSystem, noParent, parentNotBrowser, browserNotGenuine
    var reason: String {
        switch self {
        case .ok: return "ok"
        case .notApple: return "not Apple's signed Passwords helper"
        case .notSystem: return "not running from the system volume"
        case .noParent: return "parent process unknown"
        case .parentNotBrowser: return "not started by a supported browser"
        case .browserNotGenuine: return "started by a browser that is not signed by its vendor"
        }
    }
}

/// Checks one process that claims to be the Passwords helper.
func checkHelper(_ pid: pid_t) -> (verdict: HelperVerdict, helper: PasswordsHelper?) {
    guard cached(pid, { satisfies(pid, helperRequirementText) }) else { return (.notApple, nil) }
    guard let path = executablePath(pid), path.hasPrefix("/System/") else { return (.notSystem, nil) }
    guard let parent = processInfo(pid)?.parent, parent > 1,
          let app = NSRunningApplication(processIdentifier: parent) else { return (.noParent, nil) }
    guard browserFamily(bundleID: app.bundleIdentifier) != nil else { return (.parentNotBrowser, nil) }
    guard isGenuineBrowser(app) else { return (.browserNotGenuine, nil) }
    return (.ok, PasswordsHelper(pid: pid, browser: app))
}

/// Running processes that present themselves as the Passwords helper.
func helperCandidates() -> [pid_t] {
    NSWorkspace.shared.runningApplications
        .filter { $0.bundleIdentifier == helperBundleID && !$0.isTerminated }
        .map(\.processIdentifier)
}

/// The helpers that pass every check.
func verifiedHelpers() -> [PasswordsHelper] {
    helperCandidates().compactMap { checkHelper($0).helper }
}
