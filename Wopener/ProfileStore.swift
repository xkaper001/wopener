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

    /// Profiles for the given browser. Empty unless the browser is Chromium-based and
    /// has more than one profile (a single profile needs no picker entry of its own —
    /// the plain browser entry already launches it).
    static func profiles(forBundleID id: String, appURL: URL) -> [BrowserProfile] {
        guard !unsupported.contains(id), let base = dataDirectory(forBundleID: id, appURL: appURL)
        else { return [] }

        let localState = base.appendingPathComponent("Local State")
        guard let data = try? Data(contentsOf: localState) else {
            if isSandboxed {
                log.notice("\(id, privacy: .public): can't read Local State — App Sandbox is on (Release-AppStore / Wopener-MAS scheme). Profiles need the unsandboxed Wopener scheme.")
            } else {
                log.notice("\(id, privacy: .public): no Local State at \(localState.path, privacy: .public)")
            }
            return []
        }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let profile = json["profile"] as? [String: Any],
              let cache = profile["info_cache"] as? [String: Any]
        else {
            log.notice("\(id, privacy: .public): Local State has no profile.info_cache")
            return []
        }

        var result: [BrowserProfile] = []
        for (directory, value) in cache {
            // Skip stale cache entries whose directory no longer exists on disk.
            guard FileManager.default.fileExists(
                atPath: base.appendingPathComponent(directory).path) else { continue }
            let info = value as? [String: Any]
            let name = (info?["name"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? directory

            // The Google account photo, when signed in, lives on disk inside the
            // profile dir under the name in `gaia_picture_file_name`. The built-in
            // `avatar_icon` (chrome://theme/IDR_PROFILE_AVATAR_NN) is baked into the
            // browser's resources.pak and not reachable, so it's left to the monogram.
            var avatarURL: URL?
            if let file = info?["gaia_picture_file_name"] as? String, !file.isEmpty {
                let candidate = base.appendingPathComponent(directory).appendingPathComponent(file)
                if FileManager.default.fileExists(atPath: candidate.path) { avatarURL = candidate }
            }
            result.append(BrowserProfile(directory: directory, name: name, avatarURL: avatarURL))
        }

        log.debug("\(id, privacy: .public): \(result.count) profile(s) in \(base.path, privacy: .public)")
        guard result.count > 1 else { return [] }

        // "Default" first, then alphabetical by display name.
        result.sort {
            if $0.directory == "Default" { return true }
            if $1.directory == "Default" { return false }
            return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
        return result
    }

    // MARK: Data-directory resolution

    /// The browser's user-data directory: from the known table, else probed for a
    /// Chromium-based app.
    private static func dataDirectory(forBundleID id: String, appURL: URL) -> URL? {
        if let relative = chromiumDataDirs[id] {
            return appSupport.appendingPathComponent(relative, isDirectory: true)
        }
        guard isChromiumBased(appURL) else { return nil }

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
