//
//  PrivacyPrompt.swift
//  Wopener
//
//  One-time alert when macOS privacy protection (TCC) blocks a browser's profile
//  data — Google Chrome's folder on recent macOS. macOS offers no API for an app to
//  request Full Disk Access itself, so the best an app can do is explain and open
//  the right Settings page. Shown at a normal launch only (never on a link click),
//  with "Don't ask again".
//

import AppKit

enum PrivacyPrompt {
    private static let suppressKey = "suppressFullDiskAccessPrompt"

    static func showIfNeeded() {
        _ = BrowserManager.shared            // make sure a scan has run
        let blocked = ProfileStore.blockedByPrivacy
        guard !blocked.isEmpty, !UserDefaults.standard.bool(forKey: suppressKey) else { return }

        let names = ListFormatter.localizedString(byJoining: blocked)
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "Allow Wopener to see your \(names) profiles"
        alert.informativeText = """
            macOS protects \(names)'s data, so Wopener can only show it as a single tile. \
            To get one tile per profile, turn on Wopener in System Settings ▸ Privacy & \
            Security ▸ Full Disk Access, then relaunch Wopener.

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
            NSWorkspace.shared.open(ProfileStore.fullDiskAccessURL)
        }
    }
}
