// Updates: checks GitHub for a newer release, and on the user's click
// downloads it, verifies it and replaces the app in place.
//
// Safety: an update is installed only if it is signed with the project
// certificate (the same one that holds the Accessibility permission), its
// checksum matches the release's SHA256SUMS.txt, and it is a newer version of
// this exact app. Nothing is installed without the user's click.

import AppKit
import CryptoKit

/// The code signature every release must have: this app's bundle ID, signed
/// with the project certificate (SHA-1 of the certificate).
let officialRequirement =
    "identifier \"io.github.filippohl785.CodeFillForICloud\" and " +
    "certificate root = H\"18da1194c3afd86efb3e2372a065ce4a41831740\""

private let latestReleaseAPI = URL(string: "https://api.github.com/repos/filippohl785/code-fill-for-icloud/releases/latest")!
private let downloadPathPrefix = "/filippohl785/code-fill-for-icloud/releases/download/"
private let appBundleName = "Code Fill for iCloud.app"
private let checkInterval: TimeInterval = 24 * 3600
private let maxDownloadBytes: Int64 = 50_000_000

struct Release {
    let version: String
    let zipURL: URL
    let sumsURL: URL
    let pageURL: URL
}

enum UpdateError: LocalizedError {
    case network(String), badRelease, checksum, signature, notWritable, unpack
    var errorDescription: String? {
        switch self {
        case .network(let m): return L("Couldn't reach GitHub: ", "Nepodařilo se spojit s GitHubem: ") + m
        case .badRelease: return L("The release on GitHub looks incomplete.", "Vydání na GitHubu vypadá neúplně.")
        case .checksum: return L("The download is damaged (checksum mismatch).", "Stažený soubor je poškozený (nesedí kontrolní součet).")
        case .signature: return L("The download isn't signed by the Code Fill project. It was not installed.",
                                  "Stažená aplikace není podepsaná projektem Code Fill. Nebyla nainstalována.")
        case .notWritable: return L("Code Fill can't replace itself in this folder.", "Code Fill se v této složce nemůže sám nahradit.")
        case .unpack: return L("The download couldn't be unpacked.", "Stažený soubor se nepodařilo rozbalit.")
        }
    }
}

// MARK: - Pure helpers (also used by tests)

/// Compares "1.2.3"-style versions numerically; missing parts count as 0.
func compareVersions(_ a: String, _ b: String) -> ComparisonResult {
    let pa = a.split(separator: ".").map { Int($0) ?? 0 }
    let pb = b.split(separator: ".").map { Int($0) ?? 0 }
    for i in 0..<max(pa.count, pb.count) {
        let x = i < pa.count ? pa[i] : 0, y = i < pb.count ? pb[i] : 0
        if x != y { return x < y ? .orderedAscending : .orderedDescending }
    }
    return .orderedSame
}

/// Only release assets of this repository are ever downloaded.
func isReleaseAssetURL(_ url: URL) -> Bool {
    url.scheme == "https" && url.host == "github.com" && url.path.hasPrefix(downloadPathPrefix)
}

/// True if the app at `url` is a validly signed official release.
func isOfficialApp(at url: URL) -> Bool {
    var code: SecStaticCode?
    var req: SecRequirement?
    guard SecStaticCodeCreateWithPath(url as CFURL, [], &code) == errSecSuccess, let code,
          SecRequirementCreateWithString(officialRequirement as CFString, [], &req) == errSecSuccess, let req
    else { return false }
    let flags = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSStrictValidate | kSecCSCheckNestedCode)
    return SecStaticCodeCheckValidityWithErrors(code, flags, req, nil) == errSecSuccess
}

// MARK: - Network

private let session: URLSession = {
    let c = URLSessionConfiguration.ephemeral          // no cookies, no cache
    c.httpAdditionalHeaders = ["User-Agent": "CodeFillForICloud/\(appVersion)"]
    c.timeoutIntervalForRequest = 30
    return URLSession(configuration: c)
}()

func fetchLatestRelease() async throws -> Release {
    var req = URLRequest(url: latestReleaseAPI)
    req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
    let data: Data, resp: URLResponse
    do { (data, resp) = try await session.data(for: req) } catch { throw UpdateError.network(error.localizedDescription) }
    guard (resp as? HTTPURLResponse)?.statusCode == 200,
          let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let tag = json["tag_name"] as? String, tag.hasPrefix("v"),
          let page = (json["html_url"] as? String).flatMap(URL.init(string:)),
          let assets = json["assets"] as? [[String: Any]]
    else { throw UpdateError.badRelease }
    let version = String(tag.dropFirst())
    guard version.range(of: #"^[0-9]+\.[0-9]+\.[0-9]+$"#, options: .regularExpression) != nil else { throw UpdateError.badRelease }
    func asset(_ name: String) -> URL? {
        assets.first { $0["name"] as? String == name }
            .flatMap { $0["browser_download_url"] as? String }.flatMap(URL.init(string:))
    }
    guard let zip = asset("Code-Fill-for-iCloud-\(tag).zip"), let sums = asset("SHA256SUMS.txt"),
          isReleaseAssetURL(zip), isReleaseAssetURL(sums)
    else { throw UpdateError.badRelease }
    return Release(version: version, zipURL: zip, sumsURL: sums, pageURL: page)
}

private func download(_ url: URL, to dir: URL) async throws -> URL {
    let tmp: URL, resp: URLResponse
    do { (tmp, resp) = try await session.download(from: url) } catch { throw UpdateError.network(error.localizedDescription) }
    guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw UpdateError.network("HTTP error") }
    let size = (try? FileManager.default.attributesOfItem(atPath: tmp.path)[.size] as? Int64) ?? 0
    guard size > 0, size < maxDownloadBytes else { throw UpdateError.badRelease }
    let dest = dir.appendingPathComponent(url.lastPathComponent)
    try FileManager.default.moveItem(at: tmp, to: dest)
    return dest
}

/// Downloads, checks and unpacks the release next to `target` (same volume,
/// so it can be swapped in atomically). Returns the verified new app bundle.
func downloadVerifiedApp(_ r: Release, replacing target: URL) async throws -> URL {
    let fm = FileManager.default
    let work = try fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: target, create: true)
    let zip = try await download(r.zipURL, to: work)
    let sums = try await download(r.sumsURL, to: work)

    let digest = SHA256.hash(data: try Data(contentsOf: zip)).map { String(format: "%02x", $0) }.joined()
    let expected = (try? String(contentsOf: sums, encoding: .utf8))?
        .split(separator: "\n").first { $0.hasSuffix(" " + zip.lastPathComponent) }?
        .split(separator: " ").first.map(String.init)
    guard expected?.lowercased() == digest else { throw UpdateError.checksum }

    let out = work.appendingPathComponent("unpacked")
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
    p.arguments = ["-x", "-k", zip.path, out.path]
    try p.run(); p.waitUntilExit()
    let app = out.appendingPathComponent(appBundleName)
    guard p.terminationStatus == 0, fm.fileExists(atPath: app.path) else { throw UpdateError.unpack }

    let info = Bundle(url: app)?.infoDictionary
    guard info?["CFBundleIdentifier"] as? String == Bundle.main.bundleIdentifier,
          info?["CFBundleShortVersionString"] as? String == r.version,
          isOfficialApp(at: app)
    else { throw UpdateError.signature }
    return app
}

// MARK: - App integration

@MainActor
final class Updater {
    static let shared = Updater()
    private(set) var available: Release?
    private(set) var busy = false
    private var timer: Timer?

    var automaticChecks: Bool {
        get { !UserDefaults.standard.bool(forKey: DefaultsKey.updateChecksDisabled) }
        set {
            UserDefaults.standard.set(!newValue, forKey: DefaultsKey.updateChecksDisabled)
            log("automatic update checks \(newValue ? "on" : "off")")
            schedule()
        }
    }

    /// Where the running app lives, if it may replace itself there.
    var installTarget: URL? {
        let url = Bundle.main.bundleURL
        let fm = FileManager.default
        guard !url.path.contains("/AppTranslocation/"), url.pathExtension == "app",
              fm.isWritableFile(atPath: url.deletingLastPathComponent().path),
              fm.isWritableFile(atPath: url.path) else { return nil }
        return url
    }

    /// One check shortly after launch, then one a day. Nothing else runs.
    func schedule() {
        timer?.invalidate(); timer = nil
        guard automaticChecks else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in
            guard let self, self.automaticChecks else { return }
            Task { await self.check(userInitiated: false) }
        }
        let t = Timer(timeInterval: checkInterval, repeats: true) { [weak self] _ in
            Task { await self?.check(userInitiated: false) }
        }
        t.tolerance = 3600
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func check(userInitiated: Bool) async {
        guard !busy else { return }
        busy = true
        defer { busy = false; Controller.shared.onChange?() }
        do {
            let r = try await fetchLatestRelease()
            if compareVersions(r.version, appVersion) == .orderedDescending {
                available = r
                log("update available: \(r.version)")
                let d = UserDefaults.standard
                if userInitiated || d.string(forKey: DefaultsKey.announcedVersion) != r.version {
                    d.set(r.version, forKey: DefaultsKey.announcedVersion)
                    offer(r)
                }
            } else {
                available = nil
                if userInitiated {
                    alert(L("Code Fill for iCloud is up to date.", "Code Fill for iCloud je aktuální."),
                          L("Version \(appVersion) is the latest.", "Verze \(appVersion) je nejnovější."))
                }
            }
        } catch {
            log("update check failed: \(sanitizeForLog(error.localizedDescription))")
            if userInitiated { alert(L("Couldn't check for updates", "Aktualizace se nepodařilo zkontrolovat"), error.localizedDescription) }
        }
    }

    func offer(_ r: Release) {
        let a = NSAlert()
        a.messageText = L("Code Fill for iCloud \(r.version) is available", "Je dostupná verze \(r.version) aplikace Code Fill for iCloud")
        a.informativeText = L("You have version \(appVersion). The update keeps your settings and the Accessibility permission.",
                              "Máš verzi \(appVersion). Aktualizace zachová nastavení i oprávnění Zpřístupnění.")
        a.addButton(withTitle: L("Update", "Aktualizovat"))
        a.addButton(withTitle: L("Later", "Později"))
        a.addButton(withTitle: L("What's New", "Co je nového"))
        NSApp.activate(ignoringOtherApps: true)
        switch a.runModal() {
        case .alertFirstButtonReturn: Task { await install(r) }
        case .alertThirdButtonReturn: NSWorkspace.shared.open(r.pageURL)
        default: break
        }
    }

    func install(_ r: Release) async {
        guard !busy else { return }
        guard let target = installTarget else {
            log("update: app folder not writable — opening the release page")
            alert(UpdateError.notWritable.localizedDescription,
                  L("Download the new version from the page that opens.", "Stáhni novou verzi ze stránky, která se otevře."))
            NSWorkspace.shared.open(r.pageURL)
            return
        }
        busy = true
        Controller.shared.onChange?()
        do {
            let app = try await downloadVerifiedApp(r, replacing: target)
            _ = try FileManager.default.replaceItemAt(target, withItemAt: app)
            log("updated to \(r.version) — restarting")
            relaunch(target)
        } catch {
            busy = false
            Controller.shared.onChange?()
            log("update failed: \(sanitizeForLog(error.localizedDescription))")
            alert(L("Update failed", "Aktualizace selhala"), error.localizedDescription)
        }
    }

    private func relaunch(_ app: URL) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", "while /bin/kill -0 \"$1\" 2>/dev/null; do /bin/sleep 0.2; done; /usr/bin/open \"$2\"",
                       "sh", String(ProcessInfo.processInfo.processIdentifier), app.path]
        try? p.run()
        NSApp.terminate(nil)
    }

    private func alert(_ title: String, _ text: String) {
        let a = NSAlert()
        a.messageText = title
        a.informativeText = text
        NSApp.activate(ignoringOtherApps: true)
        a.runModal()
    }
}
