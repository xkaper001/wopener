//
//  PickerWindowController.swift
//  Wopener
//

import AppKit
import SwiftUI

/// Borderless panel that can take key focus so the picker receives keystrokes.
final class PickerPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

@MainActor
final class PickerWindowController {
    static let shared = PickerWindowController()

    private var panel: PickerPanel?
    /// Further URLs waiting for their turn (several .html files opened at once).
    private var pending: [URL] = []

    /// Show the picker for each URL in turn: the next appears after a pick or save;
    /// cancelling (Esc / backdrop click) drops the rest.
    func present(queue urls: [URL]) {
        guard let first = urls.first else { return }
        pending = Array(urls.dropFirst())
        present(for: first, keepQueue: true)
    }

    /// Show the picker for `url`, centered on the screen under the cursor.
    func present(for url: URL) {
        present(for: url, keepQueue: false)
    }

    /// Show the real full-screen picker with a sample link, from the Appearance pane.
    /// Picking or saving does nothing except close it.
    func presentDemo() {
        present(for: URL(string: "https://wopener.com/preview")!, keepQueue: false, demo: true)
    }

    private func present(for url: URL, keepQueue: Bool, demo: Bool = false) {
        if !keepQueue { pending = [] }
        dismiss()

        // Re-scan so profiles added/removed since launch (or since the last link)
        // show up without restarting Wopener. Reads a few small JSON files.
        BrowserManager.shared.refresh()

        let screen = screenUnderCursor()
        let panel = PickerPanel(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        panel.level = .popUpMenu
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.isMovable = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]

        let overlay = PickerOverlay(
            url: url,
            browsers: BrowserManager.shared.enabledBrowsers,
            onPick: { [weak self] browser in
                if !demo { BrowserManager.shared.open(url, in: browser) }
                self?.advance()
            },
            onSave: { [weak self] in
                if !demo { SavedLinksStore.shared.add(url) }
                self?.advance()
            },
            onCancel: { [weak self] in
                self?.pending = []
                self?.dismiss()
            }
        )

        let hosting = NSHostingView(rootView: overlay)
        hosting.frame = screen.frame
        panel.contentView = hosting
        panel.setFrame(screen.frame, display: true)

        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        self.panel = panel
    }

    /// Dismiss, then show the next queued URL if any.
    private func advance() {
        dismiss()
        guard !pending.isEmpty else { return }
        let next = pending.removeFirst()
        present(for: next, keepQueue: true)
    }

    func dismiss() {
        panel?.orderOut(nil)
        panel = nil
    }

    private func screenUnderCursor() -> NSScreen {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) }
            ?? NSScreen.main
            ?? NSScreen.screens[0]
    }
}
