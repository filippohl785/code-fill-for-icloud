// Shared configuration, localization and logging.

import Foundation

// MARK: - Configuration

let repoURL = URL(string: "https://github.com/filippohl785/code-fill-for-icloud")!

/// The process that shows the "Enable Password AutoFill for Firefox" card.
/// Firefox starts it itself as the native messaging host of the extension.
let knownCardOwner = "com.apple.PasswordManagerBrowserExtensionHelper"

/// Outside the built-in card process (e.g. if Apple renames the helper and the
/// hotkey finds the card elsewhere), a window only counts as the card if it
/// mentions Firefox and one of these words.
let anchorWords = ["autofill", "password", "heslo", "hesla", "hesel", "vyplň",
                   "verification", "ověř", "kód", "code"]
/// The card is a small dialog. Windows with more texts (chat, mail, web page)
/// are never treated as the card, even if they contain the same words.
let maxCardTexts = 60
let maxNodesPerWindow = 3000
let maxDepth = 25

let firefoxBundles: Set<String> = ["org.mozilla.firefox",
                                   "org.mozilla.firefoxdeveloperedition",
                                   "org.mozilla.nightly"]

/// Pause between digits; the six-box form moves focus in JavaScript.
let keyDelay = 0.03
/// Every event from the card process triggers an attempt after 50 ms (bursts
/// of events are coalesced). After the first event, fallback attempts run at
/// these times, in case the card is still rendering or the popup gets focus
/// a moment later and no further event arrives.
let quickAttemptDelay = 0.05
let autoAttemptDelays: [Double] = [0.15, 0.3, 0.5, 0.8, 1.2, 1.8, 2.6, 3.5, 5.0]
/// Auto-fill types only when Firefox's frontmost window is small (the
/// extension popup), never into the main browser window.
let popupMaxSize = CGSize(width: 800, height: 900)

enum DefaultsKey {
    static let cardOwner = "cardOwner"
    static let autoFillDisabled = "autoFillDisabled"
    static let didFirstRun = "didFirstRun"
    /// Code signature (designated requirement) that last held the permission.
    static let trustedSignature = "trustedSignature"
    /// Signature for which a stale permission entry was already removed.
    static let resetForSignature = "resetForSignature"
    static let updateChecksDisabled = "updateChecksDisabled"
    /// Newest version the user was already told about (asked once per version).
    static let announcedVersion = "announcedVersion"
}

let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"

// MARK: - Localization (English / Czech, by the system's preferred language)

let isCzech = Locale.preferredLanguages.first?.hasPrefix("cs") ?? false

/// Picks the English or the Czech text.
func L(_ en: String, _ cs: String) -> String { isCzech ? cs : en }

// MARK: - Log (never contains codes)

let logURL = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Logs/CodeFill.log")
let interactive = isatty(STDERR_FILENO) != 0

func log(_ message: String) {
    let line = "\(ISO8601DateFormatter().string(from: Date())) \(sanitizeForLog(message))\n"
    if interactive { FileHandle.standardError.write(line.data(using: .utf8)!) }
    if let h = try? FileHandle(forWritingTo: logURL) {
        h.seekToEndOfFile()
        h.write(line.data(using: .utf8)!)
        try? h.close()
    } else {
        try? line.write(to: logURL, atomically: true, encoding: .utf8)
    }
}

func trimLogIfLarge() {
    let size = (try? FileManager.default.attributesOfItem(atPath: logURL.path)[.size] as? Int) ?? 0
    if size > 512_000 { try? FileManager.default.removeItem(at: logURL) }
}
