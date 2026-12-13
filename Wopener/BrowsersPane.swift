//
//  BrowsersPane.swift
//  Wopener
//
//  Manage default-browser status and the discovered browser list.
//

import SwiftUI

struct BrowsersPane: View {
    @State private var manager = BrowserManager.shared
    @State private var isDefault = BrowserManager.shared.isDefaultBrowser()

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            statusSection
            browsersSection
        }
        .padding(24)
        .onAppear { refreshStatus() }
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

            profileReport
        }
    }

    /// Why each Chromium browser does or doesn't show per-profile tiles.
    private var profileReport: some View {
        DisclosureGroup("Profile detection") {
            VStack(alignment: .leading, spacing: 6) {
                let entries = ProfileStore.report.sorted { $0.key < $1.key }
                if entries.isEmpty {
                    Text("No Chromium-based browsers found.")
                        .foregroundStyle(.secondary)
                }
                ForEach(entries, id: \.key) { entry in
                    VStack(alignment: .leading, spacing: 1) {
                        Text(entry.key)
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        Text(entry.value)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                }
                Button("Rescan") { refreshStatus() }
                    .buttonStyle(.glass)
                    .controlSize(.small)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 4)
        }
        .font(.system(size: 12))
    }

    private func refreshStatus() {
        manager.refresh()
        isDefault = manager.isDefaultBrowser()
    }
}

#Preview {
    BrowsersPane()
}
