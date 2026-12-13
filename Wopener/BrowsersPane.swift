//
//  BrowsersPane.swift
//  Wopener
//
//  Manage default-browser status and the discovered browser list.
//

import AppKit
import Combine
import SwiftUI

struct BrowsersPane: View {
    @State private var manager = BrowserManager.shared
    @State private var isDefault = BrowserManager.shared.isDefaultBrowser()
    @State private var showReport = false
    /// Browsers blocked by macOS privacy protection, copied from ProfileStore on each
    /// scan so the banner is driven by view state, not a static read mid-render.
    @State private var blocked: [String] = []

    private let rowHeight: CGFloat = 36

    // One ScrollView with fixed-height children. A flexible List next to other
    // content in a VStack can leave SwiftUI unable to resolve the layout on macOS,
    // which blanks the whole window (seen with the banner and the old disclosure).
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                statusSection
                if !blocked.isEmpty { privacySection }
                browsersSection
            }
            .padding(24)
        }
        .onAppear { refreshStatus() }
        // Back from System Settings after granting access → rescan (only if needed).
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            if !blocked.isEmpty { refreshStatus() }
        }
    }

    /// Shown when macOS blocks a browser's profile data (e.g. Google Chrome).
    private var privacySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "lock.fill")
                    .foregroundStyle(.orange)
                Text("\(blocked.joined(separator: ", ")) profiles need Full Disk Access")
                    .font(.system(size: 13, weight: .medium))
            }
            Text(FullDiskAccess.isGranted
                 ? "Full Disk Access is on, but macOS applies it after a restart. Quit Wopener from the menu bar and open it again."
                 : "macOS protects this browser's data. Click Open Settings — Wopener will already be in the Full Disk Access list, just switch it on and come back. The list refreshes automatically. Wopener only reads profile names and photos.")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            #if DEBUG
            Text("Debug build: the copy Xcode runs lives in DerivedData and has its own entry. If it isn't listed, use Reveal in Finder and drag it in.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            #endif
            HStack {
                Button("Open Settings") {
                    FullDiskAccess.openSettings()
                }
                .buttonStyle(.glassProminent)
                Button("Reveal Wopener in Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
                }
                .buttonStyle(.glass)
                Button("Rescan") { refreshStatus() }
                    .buttonStyle(.glass)
            }
            .controlSize(.small)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: .rect(cornerRadius: 18))
    }

    private var statusSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: isDefault ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                    .foregroundStyle(isDefault ? .green : .orange)
                Text(isDefault ? "Wopener is your default browser" : "Wopener is not the default browser")
                    .font(.system(size: 13, weight: .medium))
            }
            if !isDefault {
                Text("Set Wopener as default so link clicks show the picker.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                HStack {
                    Button("Set as Default Browser") {
                        manager.makeDefaultBrowser()
                        // Re-check shortly after the system dialog.
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { refreshStatus() }
                    }
                    .buttonStyle(.glassProminent)
                    Button("Open System Settings") {
                        if let url = URL(string: "x-apple.systempreferences:") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    .buttonStyle(.glass)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: .rect(cornerRadius: 18))
    }

    private var browsersSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Browsers")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
            Text("Drag to reorder — order sets the picker's number-key shortcuts. Toggle off to hide a browser from the picker.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            List {
                ForEach(Array(manager.browsers.enumerated()), id: \.element.id) { index, browser in
                    let enabled = manager.isEnabled(browser)
                    HStack(spacing: 10) {
                        Text("\(index + 1)")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(.secondary)
                            .frame(width: 18)
                        Image(nsImage: browser.icon)
                            .resizable()
                            .frame(width: 22, height: 22)
                            .overlay(alignment: .bottomTrailing) {
                                if let profile = browser.profile {
                                    ProfileBadge(profile: profile, size: 12)
                                        .offset(x: 2, y: 2)
                                }
                            }
                            .opacity(enabled ? 1 : 0.4)
                        Text(browser.name)
                            .font(.system(size: 13))
                            .foregroundStyle(enabled ? .primary : .secondary)
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { manager.isEnabled(browser) },
                            set: { manager.setEnabled(browser, $0) }
                        ))
                        .toggleStyle(.switch)
                        .controlSize(.small)
                        .labelsHidden()
                        Image(systemName: "line.3.horizontal")
                            .foregroundStyle(.tertiary)
                    }
                }
                .onMove { manager.move(from: $0, to: $1) }
            }
            .listStyle(.inset)
            .environment(\.defaultMinListRowHeight, rowHeight)
            // Exact height: the outer ScrollView scrolls, the List never competes.
            .frame(height: CGFloat(max(manager.browsers.count, 1)) * rowHeight + 12)
            .scrollDisabled(true)

            profileReport
        }
    }

    /// Why each browser does or doesn't show per-profile tiles. Shown in a fixed-size
    /// popover so it never competes with the List for layout space.
    private var profileReport: some View {
        HStack {
            Spacer()
            Button {
                refreshStatus()
                showReport = true
            } label: {
                Label("Profile detection…", systemImage: "stethoscope")
            }
            .buttonStyle(.glass)
            .controlSize(.small)
            .popover(isPresented: $showReport, arrowEdge: .top) {
                ProfileReportView(onRescan: refreshStatus)
            }
        }
    }

    private func refreshStatus() {
        manager.refresh()
        isDefault = manager.isDefaultBrowser()
        blocked = ProfileStore.blockedByPrivacy
    }
}

/// Per-browser profile detection results, with Rescan and Copy.
private struct ProfileReportView: View {
    let onRescan: () -> Void
    @State private var entries: [(key: String, value: String)] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Profile detection")
                .font(.system(size: 13, weight: .semibold))
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if entries.isEmpty {
                        Text("No browsers found.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(entries, id: \.key) { entry in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.key)
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            Text(entry.value)
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .textSelection(.enabled)
            }
            HStack {
                Button("Rescan") {
                    onRescan()
                    load()
                }
                Spacer()
                Button("Copy Report") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(ProfileStore.reportText, forType: .string)
                }
            }
            .controlSize(.small)
        }
        .padding(14)
        .frame(width: 460, height: 340)
        .onAppear(perform: load)
    }

    private func load() {
        entries = ProfileStore.report.sorted { $0.key < $1.key }.map { (key: $0.key, value: $0.value) }
    }
}

#Preview {
    BrowsersPane()
}
