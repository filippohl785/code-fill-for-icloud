// Reads the verification code from the native macOS card through the
// Accessibility API (the same interface VoiceOver uses). No screenshots, no OCR.

import AppKit
import ApplicationServices

func attr(_ el: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    return AXUIElementCopyAttributeValue(el, name as CFString, &value) == .success ? value : nil
}

/// Texts of one element: value, title, description.
func texts(of el: AXUIElement) -> [String] {
    var out: [String] = []
    for name in [kAXValueAttribute, kAXTitleAttribute, kAXDescriptionAttribute] {
        if let s = attr(el, name as String) as? String {
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { out.append(t) }
        }
    }
    return out
}

/// Walks a window's element tree depth-first and collects texts in tree order.
func collect(_ root: AXUIElement) -> [String] {
    var out: [String] = []
    var budget = maxNodesPerWindow
    func walk(_ el: AXUIElement, _ depth: Int) {
        guard budget > 0, depth <= maxDepth else { return }
        budget -= 1
        if let role = attr(el, kAXRoleAttribute as String) as? String, role == kAXMenuBarRole as String {
            return
        }
        out.append(contentsOf: texts(of: el))
        if let children = attr(el, kAXChildrenAttribute as String) as? [AXUIElement] {
            for c in children { walk(c, depth + 1) }
        }
    }
    walk(root, 0)
    return out
}

/// Finds the code: "123456", "123 456" or "1 2 3 4 5 6" in one text, or six
/// consecutive one-digit texts. Never part of a longer number.
func findCode(in strings: [String]) -> String? {
    let six = try! NSRegularExpression(pattern: "(?<![0-9])[0-9]{6}(?![0-9])")
    for s in strings {
        let joined = s.replacingOccurrences(of: "(?<=[0-9])[\\s\\u00a0\\u2009\\u202f]+(?=[0-9])",
                                            with: "", options: .regularExpression)
        let matches = six.matches(in: joined, range: NSRange(joined.startIndex..., in: joined))
        if matches.count == 1, let r = Range(matches[0].range, in: joined) {
            return String(joined[r])
        }
    }
    var run = ""
    for s in strings {
        if s.count == 1, let c = s.first, c.isASCII, c.isNumber {
            run += s
            if run.count == 6 { return run }
        } else {
            run = ""
        }
    }
    return nil
}

/// Does this window look like the card? Only windows of a verified Passwords
/// helper are read at all (see Browsers.swift), so it is enough that the window
/// is small: any UI language, any browser name.
func looksLikeCard(_ strings: [String]) -> Bool {
    strings.count <= maxCardTexts
}

struct Card {
    let code: String
    let pid: pid_t
}

/// Searches the windows of the given Passwords helpers for the card. Callers
/// pass only helpers that passed `checkHelper`; browsers themselves are never
/// queried (that would also switch on their accessibility engine). With
/// `dump`, prints the texts of those windows, codes redacted.
func findCard(in pids: [pid_t], dump: Bool = false) -> Card? {
    for pid in pids {
        if pid == getpid() { continue }
        let app = NSRunningApplication(processIdentifier: pid)
        let bundle = app?.bundleIdentifier ?? ""

        let el = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(el, 0.3) // a hung app must not stall us
        let windows = (attr(el, kAXChildrenAttribute as String) as? [AXUIElement]) ?? []
        if dump { print("=== pid \(pid)  \(app?.localizedName ?? "?")  [\(bundle)]  \(windows.count) windows") }

        for win in windows {
            let strings = collect(win)
            if dump {
                if strings.isEmpty { continue }
                print("  --- window: \(strings.count) texts")
                for s in strings.prefix(80) {
                    print("     " + redactCodes(s).replacingOccurrences(of: "\n", with: " ⏎ "))
                }
                continue
            }
            if looksLikeCard(strings), let code = findCode(in: strings) {
                return Card(code: code, pid: pid)
            }
        }
    }
    return nil
}
