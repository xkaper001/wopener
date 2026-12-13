//
//  PrivacyPrompt.swift
//  Wopener
//
//  One-time alert when macOS privacy protection (TCC) blocks a browser's profile
//  data — Google Chrome's folder on recent macOS. macOS offers no API for an app to
//  request Full Disk Access itself; `FullDiskAccess` puts Wopener in the list so the
//  user only flips its toggle. Shown at a normal launch only (never on a link click),
//  with "Don't ask again".
//

import AppKit

enum PrivacyPrompt {
    private static let suppressKey = "suppressFullDiskAccessPrompt"

    static func showIfNeeded() {
        _ = BrowserManager.shared            // make sure a scan has run
        let blocked = ProfileStore.blockedByPrivacy
        guard !blocked.isEmpty else { return }
        // Get Wopener into the Full Disk Access list now, even if the user picks
        // "Not Now", so it's there with a toggle whenever they look.
        FullDiskAccess.register()
        guard !UserDefaults.standard.bool(forKey: suppressKey) else { return }

        let names = ListFormatter.localizedString(byJoining: blocked)
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "Allow Wopener to see your \(names) profiles"
        alert.informativeText = """
            macOS protects \(names)'s data, so Wopener can only show it as a single tile. \
            Click Open Settings and switch on Wopener in the Full Disk Access list — it's \
            already there — then relaunch Wopener to get one tile per profile.

            Wopener only reads profile names and account photos.
            """
        alert.addButton(withTitle: "Open Settings")
        alert.addButton(withTitle: "Not Now")
        alert.showsSuppressionButton = true
        alert.suppressionButton?.title = "Don't ask again"

        NSApp.activate(ignoringOtherApps: true)
        let response = alert.runModal()
        if alert.suppressionButton?.state == .on {
            UserDefaults.standard.set(true, forKey: suppressKey)
        }
        if response == .alertFirstButtonReturn {
            FullDiskAccess.openSettings()
        }
    }
}
