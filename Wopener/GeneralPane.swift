//
//  GeneralPane.swift
//  Wopener
//
//  App configuration — system integration and picker keys. Visual options live
//  in AppearancePane.
//

import AppKit
import SwiftUI

struct GeneralPane: View {
    @AppStorage("saveForLaterKey") private var saveForLaterKey = "`"
    @AppStorage("showMenuBarIcon") private var showMenuBarIcon = true

    @State private var listening = false
    @State private var keyMonitor: Any?
    @State private var openAtLogin = LoginItem.isEnabled

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("System")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 6) {
                Toggle(isOn: $openAtLogin) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Open at login")
                            .font(.system(size: 13, weight: .medium))
                        Text("Keep Wopener running in the background so the picker appears instantly.")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                }
                .toggleStyle(.switch)
                .controlSize(.small)
                .onChange(of: openAtLogin) { _, on in LoginItem.setEnabled(on) }

                Divider()
                    .padding(.vertical, 4)

                Toggle(isOn: $showMenuBarIcon) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Show menu bar icon")
                            .font(.system(size: 13, weight: .medium))
                        Text("Hide the Wopener icon from the menu bar. The picker still appears on link clicks.")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                }
                .toggleStyle(.switch)
                .controlSize(.small)
                .onChange(of: showMenuBarIcon) { _, _ in
                    NotificationCenter.default.post(name: .wopenerMenuBarVisibilityChanged, object: nil)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: .rect(cornerRadius: 18))

            Text("Picker")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 6) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Save key")
                        .font(.system(size: 13, weight: .medium))
                    HStack(spacing: 8) {
                        Button {
                            listening ? stopListening() : startListening()
                        } label: {
                            Text(listening ? "Press a key…" : displayKey)
                                .font(.system(size: 12, weight: .medium, design: .monospaced))
                                .frame(minWidth: 90)
                        }
                        .buttonStyle(.glass)
                        .controlSize(.small)
                        if saveForLaterKey != "`" {
                            Button("Reset to `") { saveForLaterKey = "`" }
                                .buttonStyle(.glass)
                                .controlSize(.small)
                        }
                    }
                    Text("Press this key in the picker to save the link instead of opening it.")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }

                Divider()
                    .padding(.vertical, 4)

                Label("Look, size, location and which elements show now live in Appearance.",
                      systemImage: "paintpalette")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: .rect(cornerRadius: 18))

            Spacer()
        }
        .padding(24)
        .onAppear { openAtLogin = LoginItem.isEnabled }
        .onDisappear { stopListening() }
    }

    /// Human-readable label for the current save key (space shows as "Space").
    private var displayKey: String {
        saveForLaterKey == " " ? "Space" : saveForLaterKey
    }

    /// Capture the next keystroke as the save key via a local event monitor.
    private func startListening() {
        listening = true
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            // Esc cancels without rebinding.
            if event.keyCode != 53, let chars = event.charactersIgnoringModifiers, !chars.isEmpty {
                saveForLaterKey = chars
            }
            stopListening()
            return nil  // swallow the event so it doesn't reach other UI
        }
    }

    private func stopListening() {
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
            keyMonitor = nil
        }
        listening = false
    }
}

#Preview {
    GeneralPane()
}
