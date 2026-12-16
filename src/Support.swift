// Shared configuration, localization and logging.

import Foundation

// MARK: - Configuration

let repoURL = URL(string: "https://github.com/filippohl785/code-fill-for-icloud")!

// The browsers and Apple's Passwords helper are defined in Browsers.swift.

/// The card is a small dialog. Windows with more texts (chat, mail, web page)
/// are never treated as the card, even if they contain the same words.
let maxCardTexts = 60
let maxNodesPerWindow = 3000
let maxDepth = 25

/// Pause between digits; the six-box form moves focus in JavaScript.
let keyDelay = 0.03
/// Pause before the first key: a popup opened from the toolbar button gives its
/// first box focus a moment after the card appears, and a key sent earlier is
/// lost. Short enough not to notice.
let firstKeyDelay = 0.15
/// If the card still shows the same code this long after typing, and the same
/// popup is still in front unchanged, a digit got lost (the toolbar popup can
/// take the first key before its first box has focus): clear the boxes and
/// type once more. The normal path never waits for this.
let retryCheckDelay = 1.0
/// Deletes sent before typing again: enough to clear six boxes even where a
/// delete in an empty box only moves back.
let clearDeletes = 12
/// Every event from the card process triggers an attempt after 50 ms (bursts
/// of events are coalesced). After the first event, fallback attempts run at
/// these times, in case the card is still rendering or the popup gets focus
/// a moment later and no further event arrives.
let quickAttemptDelay = 0.05
let autoAttemptDelays: [Double] = [0.15, 0.3, 0.5, 0.8, 1.2, 1.8, 2.6, 3.5, 5.0]
/// Auto-fill types only when the browser's frontmost window is small (the
/// extension popup), never into the main browser window.
let popupMaxSize = CGSize(width: 800, height: 900)

enum DefaultsKey {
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
