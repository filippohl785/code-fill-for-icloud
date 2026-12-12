// Security checks. Code Fill holds the Accessibility permission, so it only
// ever reads windows of processes that are signed by Apple itself.

import Foundation
import Security

private let appleRequirement: SecRequirement? = {
    var req: SecRequirement?
    // "anchor apple" = Apple's own code (OS components), not third-party
    // Developer ID apps ("anchor apple generic").
    return SecRequirementCreateWithString("anchor apple" as CFString, [], &req) == errSecSuccess ? req : nil
}()

/// Is the running process `pid` validly signed by Apple? A process that
/// merely copies the Passwords helper's bundle ID or name fails this check.
func isAppleSigned(_ pid: pid_t) -> Bool {
    guard let req = appleRequirement else { return false }
    var code: SecCode?
    let attrs = [kSecGuestAttributePid: NSNumber(value: pid)] as CFDictionary
    guard SecCodeCopyGuestWithAttributes(nil, attrs, [], &code) == errSecSuccess, let code else { return false }
    return SecCodeCheckValidity(code, [], req) == errSecSuccess
}

/// Replaces anything that looks like a verification code with XXXXXX, so
/// diagnostic output can be shared safely.
func redactCodes(_ s: String) -> String {
    s.replacingOccurrences(of: "(?<![0-9])[0-9](?:[\\s\\u00a0\\u2009\\u202f]?[0-9]){5}(?![0-9])",
                           with: "XXXXXX", options: .regularExpression)
}

/// Strips control characters (newlines etc.) from text that goes into the
/// log, so other apps' names cannot forge log lines.
func sanitizeForLog(_ s: String) -> String {
    String(s.unicodeScalars.map { CharacterSet.controlCharacters.contains($0) ? " " : Character($0) })
}

/// This app's designated requirement. With the project certificate it is the
/// same for every release, which is what lets macOS keep the Accessibility
/// permission across updates. An ad-hoc build gives a different one each time.
func ownSignature() -> String? {
    var code: SecCode?
    guard SecCodeCopySelf([], &code) == errSecSuccess, let code else { return nil }
    var staticCode: SecStaticCode?
    guard SecCodeCopyStaticCode(code, [], &staticCode) == errSecSuccess, let staticCode else { return nil }
    var req: SecRequirement?
    guard SecCodeCopyDesignatedRequirement(staticCode, [], &req) == errSecSuccess, let req else { return nil }
    var text: CFString?
    guard SecRequirementCopyString(req, [], &text) == errSecSuccess, let text else { return nil }
    return text as String
}
