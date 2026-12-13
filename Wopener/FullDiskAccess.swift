//
//  FullDiskAccess.swift
//  Wopener
//
//  macOS never lets an app grant itself Full Disk Access, and there is no API to show
//  a permission prompt for it. What an app *can* do is make itself appear in
//  System Settings ▸ Privacy & Security ▸ Full Disk Access (switched off), so the
//  user only flips a toggle instead of hunting for the app with "+".
//
//  macOS adds an app to that list once it has attempted to read a file protected by
//  Full Disk Access. `register()` makes those read attempts (and immediately
//  discards anything read), then `openSettings()` jumps to the pane.
//

import AppKit

enum FullDiskAccess {
    /// Files only readable with Full Disk Access. Reading one succeeds iff access is
    /// granted; attempting it registers Wopener in the Full Disk Access list.
    private static var probes: [String] {
        let home = NSHomeDirectory()
        return [
            "\(home)/Library/Safari/Bookmarks.plist",
            "\(home)/Library/Safari/CloudTabs.db",
            "/Library/Application Support/com.apple.TCC/TCC.db",
        ]
    }

    /// True when Wopener currently has Full Disk Access.
    static var isGranted: Bool {
        probes.contains { path in
            guard let handle = FileHandle(forReadingAtPath: path) else { return false }
            try? handle.close()
            return true
        }
    }

    /// Attempt the protected reads so macOS lists Wopener in Full Disk Access.
    static func register() {
        for path in probes {
            if let handle = FileHandle(forReadingAtPath: path) { try? handle.close() }
        }
    }

    /// Register, then open the Full Disk Access pane, where Wopener now appears with
    /// a toggle.
    static func openSettings() {
        register()
        NSWorkspace.shared.open(ProfileStore.fullDiskAccessURL)
    }
}
