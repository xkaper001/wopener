//
//  ProfileStore.swift
//  Wopener
//
//  Discovers per-profile data for Chromium-family browsers (Chrome, Brave, Edge,
//  Vivaldi, Opera, Chromium, Helium, Thorium, Comet…). Each browser keeps a
//  `Local State` JSON listing its profiles under `profile.info_cache`; a profile is
//  launched by passing `--profile-directory=<dir>` to the browser.
//
//  Known browsers map straight to their data directory. Unknown browsers are probed:
//  if the app bundle ships a Chromium framework, a handful of conventional data-dir
//  locations are checked for a `Local State` file, so new Chromium forks work without
//  a code change.
//
//  Safari has profiles too, but offers no public API/CLI to open a URL in a chosen
//  profile, so it is intentionally not handled here.
//

import Foundation
import os

/// A browser profile: the on-disk directory name and the user-facing display name.
struct BrowserProfile: Hashable {
    let directory: String   // e.g. "Profile 1" — passed as --profile-directory
    let name: String        // e.g. "Work" — shown in the UI
    let avatarURL: URL?     // on-disk Google account photo, if the profile is signed in
}

enum ProfileStore {
    private static let log = Logger(subsystem: "dev.xkaper.Wopener", category: "Profiles")

    /// Bundle ID → data directory relative to `~/Library/Application Support`.
    private static let chromiumDataDirs: [String: String] = [
        "com.google.Chrome": "Google/Chrome",
        "com.google.Chrome.beta": "Google/Chrome Beta",
        "com.google.Chrome.dev": "Google/Chrome Dev",
        "com.google.Chrome.canary": "Google/Chrome Canary",
        "com.google.chrome.for.testing": "Google/Chrome for Testing",
        "org.chromium.Chromium": "Chromium",
        "org.chromium.Thorium": "Thorium",
        "com.brave.Browser": "BraveSoftware/Brave-Browser",
        "com.brave.Browser.beta": "BraveSoftware/Brave-Browser-Beta",
        "com.brave.Browser.nightly": "BraveSoftware/Brave-Browser-Nightly",
        "com.microsoft.edgemac": "Microsoft Edge",
        "com.microsoft.edgemac.Beta": "Microsoft Edge Beta",
        "com.microsoft.edgemac.Dev": "Microsoft Edge Dev",
        "com.microsoft.edgemac.Canary": "Microsoft Edge Canary",
        "com.vivaldi.Vivaldi": "Vivaldi",
        "com.vivaldi.Vivaldi.snapshot": "Vivaldi Snapshot",
        "com.operasoftware.Opera": "com.operasoftware.Opera",
        "com.operasoftware.OperaGX": "com.operasoftware.OperaGX",
        "com.operasoftware.OperaNext": "com.operasoftware.OperaNext",
        "com.operasoftware.OperaDeveloper": "com.operasoftware.OperaDeveloper",
        "net.imput.helium": "net.imput.helium",
        "ai.perplexity.comet": "Comet",
        "ru.yandex.desktop.yandex-browser": "Yandex/YandexBrowser",
        "com.naver.Whale": "Naver/Whale",
        "com.pushplaylabs.sidekick": "Sidekick",
        "com.bookry.wavebox": "WaveboxApp",
    ]

    /// Chromium-based browsers whose "profiles" don't map to `--profile-directory`
    /// (Arc and Dia use their own Spaces model), so per-profile tiles would not work.
    private static let unsupported: Set<String> = [
        "company.thebrowser.Browser",
        "company.thebrowser.dia",
    ]

    /// True when running inside the App Sandbox (the Mac App Store build).
    static var isSandboxed: Bool {
        ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] != nil
    }

    /// The user's real home folder. In a sandbox `homeDirectoryForCurrentUser` points at
    /// the app container, which never holds another browser's data.
    private static var realHome: URL {
        if let pw = getpwuid(getuid()), let dir = pw.pointee.pw_dir {
            return URL(fileURLWithPath: String(cString: dir), isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser
    }

    private static var appSupport: URL {
        realHome.appendingPathComponent("Library/Application Support", isDirectory: true)
    }

    /// Last detection result per bundle ID, shown in the Browsers pane so missing
    /// profiles can be explained without a debugger.
    private(set) static var report: [String: String] = [:]

    /// Profiles for the given browser. Empty unless the browser is Chromium-based and
    /// has more than one profile (a single profile needs no picker entry of its own —
    /// the plain browser entry already launches it).
    ///
    /// Two sources are merged: `Local State` → `profile.info_cache` (names + photos),
    /// and a scan of the data folder for `Default` / `Profile N` folders, each read
    /// from its own `Preferences`. The scan keeps profiles visible when `Local State`
    /// can't be read or parsed.
    static func profiles(forBundleID id: String, appURL: URL) -> [BrowserProfile] {
        currentApp = appURL.path
        guard !unsupported.contains(id) else {
            note(id, "Profiles not supported (uses its own Spaces model)")
            return []
        }
        let chromium = chromiumDataDirs[id] != nil || isChromiumBased(appURL)
        guard chromium else {
            note(id, "Not Chromium-based — no profile tiles")
            return []
        }
        if isSandboxed {
            if chromium {
                note(id, "App Sandbox is on (Wopener-MAS / Release-AppStore). Use the Wopener scheme for profiles.")
            }
            return []
        }
        guard let base = dataDirectory(forBundleID: id, appURL: appURL) else {
            if chromium { note(id, "No data folder found in ~/Library/Application Support") }
            return []
        }

        var byDir: [String: BrowserProfile] = [:]
        var problems: [String] = []
        var permissionDenied = false

        // 1. Local State
        let localState = base.appendingPathComponent("Local State")
        do {
            let data = try Data(contentsOf: localState)
            let json = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
            if let profile = (json as? [String: Any])?["profile"] as? [String: Any],
               let cache = profile["info_cache"] as? [String: Any] {
                for (directory, value) in cache {
                    // Skip stale cache entries whose folder no longer exists.
                    guard FileManager.default.fileExists(
                        atPath: base.appendingPathComponent(directory).path) else { continue }
                    let info = value as? [String: Any]
                    let name = (info?["name"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? directory
                    byDir[directory] = BrowserProfile(directory: directory, name: name,
                                                      avatarURL: avatarURL(base, directory, info))
                }
            } else {
                problems.append("Local State has no profile list")
            }
        } catch {
            if isPermissionError(error) { permissionDenied = true }
            problems.append("Local State unreadable: \(error.localizedDescription)")
        }

        // 2. Folder scan (fills gaps / works when Local State failed)
        let items: [String]?
        do {
            items = try FileManager.default.contentsOfDirectory(atPath: base.path)
        } catch {
            if isPermissionError(error) { permissionDenied = true }
            items = nil
        }
        if let items {
            for directory in items where byDir[directory] == nil
                && (directory == "Default" || directory.hasPrefix("Profile ")) {
                let prefs = base.appendingPathComponent(directory).appendingPathComponent("Preferences")
                guard FileManager.default.fileExists(atPath: prefs.path) else { continue }
                var name = directory
                if let data = try? Data(contentsOf: prefs),
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let profile = json["profile"] as? [String: Any],
                   let n = profile["name"] as? String, !n.isEmpty {
                    name = n
                }
                byDir[directory] = BrowserProfile(directory: directory, name: name, avatarURL: nil)
            }
        } else {
            problems.append("Can't list \(base.path)")
        }

        if permissionDenied && byDir.isEmpty {
            let name = FileManager.default.displayName(atPath: appURL.path)
                .replacingOccurrences(of: ".app", with: "")
            blockedByPrivacy.append(name)
            note(id, "macOS privacy protection blocks reading \(base.path). Give Wopener Full Disk Access (System Settings ▸ Privacy & Security ▸ Full Disk Access), then Rescan.", error: true)
            return []
        }

        var result = Array(byDir.values)
        let summary = "\(result.count) profile(s) in \(base.path)"
            + (problems.isEmpty ? "" : " — " + problems.joined(separator: "; "))
        guard result.count > 1 else {
            note(id, result.count == 1 ? "Only one profile — shown as a single tile. \(summary)" : summary)
            return []
        }
        note(id, summary, error: !problems.isEmpty)

        // "Default" first, then alphabetical by display name.
        result.sort {
            if $0.directory == "Default" { return true }
            if $1.directory == "Default" { return false }
            return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
        return result
    }

    /// The Google account photo, when signed in, lives inside the profile folder under
    /// `gaia_picture_file_name`. Built-in chrome://theme avatars aren't reachable, so
    /// those profiles fall back to the monogram.
    private static func avatarURL(_ base: URL, _ directory: String, _ info: [String: Any]?) -> URL? {
        guard let file = info?["gaia_picture_file_name"] as? String, !file.isEmpty else { return nil }
        let candidate = base.appendingPathComponent(directory).appendingPathComponent(file)
        return FileManager.default.fileExists(atPath: candidate.path) ? candidate : nil
    }

    /// Browsers whose data folder macOS privacy protection (TCC) refused to let us
    /// read — Google Chrome's folder is protected on recent macOS. Granting Wopener
    /// Full Disk Access lifts this. Display names, for the Browsers-pane banner.
    private(set) static var blockedByPrivacy: [String] = []

    static let fullDiskAccessURL =
        URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")!

    private static func isPermissionError(_ error: Error) -> Bool {
        let ns = error as NSError
        if ns.domain == NSCocoaErrorDomain && ns.code == NSFileReadNoPermissionError { return true }
        let posix = (ns.userInfo[NSUnderlyingErrorKey] as? NSError) ?? ns
        return posix.domain == NSPOSIXErrorDomain && (posix.code == Int(EPERM) || posix.code == Int(EACCES))
    }

    /// App path of the browser being inspected, included in each report line.
    private static var currentApp = ""

    /// Clear the report before a fresh scan.
    static func resetReport() {
        report = [:]
        blockedByPrivacy = []
    }

    /// The whole report as plain text, for the Copy button and the console.
    static var reportText: String {
        report.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value)" }.joined(separator: "\n")
    }

    private static func note(_ id: String, _ message: String, error: Bool = false) {
        let line = "\(message)\n    app: \(currentApp)"
        report[id] = line
        if error { log.error("\(id, privacy: .public): \(line, privacy: .public)") }
        else { log.notice("\(id, privacy: .public): \(line, privacy: .public)") }
    }

    // MARK: Data-directory resolution

    /// The browser's user-data directory: from the known table, else probed for a
    /// Chromium-based app.
    private static func dataDirectory(forBundleID id: String, appURL: URL) -> URL? {
        if let relative = chromiumDataDirs[id] {
            let dir = appSupport.appendingPathComponent(relative, isDirectory: true)
            if FileManager.default.fileExists(atPath: dir.path) { return dir }
            // Known browser but not where expected (renamed/relocated) — probe below.
        }
        guard chromiumDataDirs[id] != nil || isChromiumBased(appURL) else { return nil }

        let bundle = Bundle(url: appURL)
        let names = [
            bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String,
            bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String,
            appURL.deletingPathExtension().lastPathComponent,
        ].compactMap { $0 }

        var candidates: [String] = [id]
        for name in names {
            candidates += [name, "\(name)/User Data"]
        }
        // Vendor-prefixed layouts, e.g. "com.vendor.Name" → "Vendor/Name".
        let parts = id.split(separator: ".")
        if parts.count >= 3, let product = names.first {
            candidates.append("\(parts[1].capitalized)/\(product)")
        }

        for relative in candidates {
            let dir = appSupport.appendingPathComponent(relative, isDirectory: true)
            if FileManager.default.fileExists(atPath: dir.appendingPathComponent("Local State").path) {
                log.debug("\(id, privacy: .public): probed data dir \(dir.path, privacy: .public)")
                return dir
            }
        }
        return nil
    }

    /// Chromium apps ship their engine as `Contents/Frameworks/<Name> Framework.framework`
    /// (e.g. "Google Chrome Framework.framework"), a cheap and reliable signal.
    private static func isChromiumBased(_ appURL: URL) -> Bool {
        let frameworks = appURL.appendingPathComponent("Contents/Frameworks", isDirectory: true)
        guard let items = try? FileManager.default.contentsOfDirectory(atPath: frameworks.path)
        else { return false }
        return items.contains { $0.hasSuffix(" Framework.framework") }
    }
}
