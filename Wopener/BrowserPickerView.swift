//
//  BrowserPickerView.swift
//  Wopener
//
//  The picker follows Apple's Liquid Glass guidance (HIG ▸ Materials, WWDC25
//  "Meet Liquid Glass" / "Build a SwiftUI app with the new design"):
//  • `.regular` glass for floating controls. `.clear` is reserved for controls over
//    rich media and loses legibility over arbitrary windows, so it isn't used here.
//  • Glass lives on the navigation layer only — no glass stacked on glass. The
//    selection highlight is a vibrant fill inside the card, not another glass layer.
//  • No custom shadows, white strokes or opaque fills on top of glass; the material
//    supplies its own edge lighting, shadow and light/dark adaptation.
//  • Concentric corners: tile radius = card radius − card padding.
//  • All text sits on glass (never on the dimmed backdrop), using hierarchical
//    styles (`.primary` / `.secondary`) so it picks up glass vibrancy.
//  • `.interactive()` only on the elements that respond to clicks.
//

import AppKit
import SwiftUI

/// Full-screen overlay: a dimmed backdrop, a detached URL chip, and the glass
/// picker card. Hosted inside the borderless PickerPanel.
struct PickerOverlay: View {
    let url: URL
    let browsers: [Browser]
    let onPick: (Browser) -> Void
    let onSave: () -> Void
    let onCancel: () -> Void

    // Geometry — kept concentric.
    private let cardRadius: CGFloat = 28
    private let cardPadding: CGFloat = 12
    private var tileRadius: CGFloat { cardRadius - cardPadding }
    private let iconSize: CGFloat = 56

    @State private var appeared = false
    @State private var selected = 0
    @State private var copied = false
    @State private var chipBounce = false
    @State private var copyResetTask: Task<Void, Never>?
    @State private var cardWidth: CGFloat = 0
    @State private var saved = false
    @Namespace private var selectionNS
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("showNumberHints") private var showNumberHints = true
    @AppStorage("urlChipBelow") private var urlChipBelow = false
    @AppStorage("pickerPosition") private var pickerPositionRaw = PickerPosition.center.rawValue
    @AppStorage("saveForLaterKey") private var saveForLaterKey = "`"
    @AppStorage("showSaveTile") private var showSaveTile = true
    @FocusState private var focused: Bool

    private var pickerPosition: PickerPosition {
        PickerPosition(rawValue: pickerPositionRaw) ?? .center
    }

    private var selectionAnimation: Animation? {
        reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.82)
    }

    var body: some View {
        ZStack {
            // Light scrim — focuses attention without muddying the glass. Click cancels.
            Color.black
                .opacity(appeared ? 0.18 : 0)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { onCancel() }

            VStack(spacing: 10) {
                if urlChipBelow {
                    cardCluster
                    urlChip
                } else {
                    urlChip
                    cardCluster
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: pickerPosition.alignment)
            .padding(pickerPosition == .center ? 0 : 48)
            .scaleEffect(appeared || reduceMotion ? 1 : 0.94)
            .opacity(appeared ? 1 : 0)
        }
        .focusable()
        .focused($focused)
        .focusEffectDisabled()
        .onAppear {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) { appeared = true }
            focused = true
        }
        .onKeyPress(action: handleKey)
    }

    // MARK: Detached URL chip

    /// Its own glass container so it never melts into the card when they sit close.
    private var urlChip: some View {
        GlassEffectContainer(spacing: 12) {
            Button {
                copyURL()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: copied ? "checkmark" : (url.isFileURL ? "doc" : "link"))
                        .font(.system(size: 11, weight: .semibold))
                        .contentTransition(.symbolEffect(.replace))
                        .foregroundStyle(copied ? Color.green : Color.secondary)
                    Text(copied ? "Copied" : displayURL)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .frame(maxWidth: cardWidth > 0 ? cardWidth - 40 : 280)
                        .fixedSize(horizontal: true, vertical: false)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: .capsule)
        }
        .fixedSize()
        .scaleEffect(chipBounce ? 0.92 : 1)
        .help("Click or press C to copy the link")
    }

    private var displayURL: String {
        if url.isFileURL {
            return (url.path as NSString).abbreviatingWithTildeInPath
        }
        if let host = url.host {
            let path = url.path
            return path.isEmpty || path == "/" ? host : host + path
        }
        return url.absoluteString
    }

    // MARK: Picker card

    private var cardCluster: some View {
        GlassEffectContainer(spacing: 12) { card }
    }

    private var card: some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                if showSaveTile {
                    saveTile
                    Divider()
                        .frame(height: iconSize - 8)
                        .padding(.horizontal, 4)
                }
                if browsers.isEmpty {
                    Text("No browsers found")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 6)
                        .padding(.horizontal, 8)
                } else {
                    ForEach(Array(browsers.enumerated()), id: \.element.id) { index, browser in
                        tile(browser, index: index)
                    }
                }
            }
            nameLabel
        }
        .padding(cardPadding)
        .glassEffect(.regular, in: .rect(cornerRadius: cardRadius))
        .animation(selectionAnimation, value: selected)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { cardWidth = $0 }
    }

    /// Name of the selected browser, on the glass so it stays legible. Fixed height so
    /// the card never jumps as the selection changes.
    private var nameLabel: some View {
        Text(browsers.indices.contains(selected) ? browsers[selected].name : " ")
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .truncationMode(.middle)
            .frame(height: 16)
            .contentTransition(.opacity)
    }

    /// Leading "Save for later" tile. On save the bookmark morphs into a checkmark
    /// (SF Symbol replace transition), then the picker dismisses (see `triggerSave`).
    private var saveTile: some View {
        Button {
            triggerSave()
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    RoundedRectangle(cornerRadius: tileRadius - 4, style: .continuous)
                        .fill(Color.primary.opacity(0.07))
                    Image(systemName: saved ? "checkmark" : "bookmark.fill")
                        .font(.system(size: 22, weight: saved ? .bold : .medium))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(saved ? Color.green : Color.primary)
                        .contentTransition(.symbolEffect(.replace))
                }
                .frame(width: iconSize, height: iconSize)
                if showNumberHints { hint(saveForLaterKey == " " ? "␣" : saveForLaterKey) }
            }
            .padding(6)
            .contentShape(.rect(cornerRadius: tileRadius))
        }
        .buttonStyle(TilePressStyle())
        .help("Save for later")
    }

    private func tile(_ browser: Browser, index: Int) -> some View {
        Button {
            onPick(browser)
        } label: {
            VStack(spacing: 4) {
                Image(nsImage: browser.icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: iconSize, height: iconSize)
                    .overlay(alignment: .bottomTrailing) {
                        if let profile = browser.profile {
                            ProfileBadge(profile: profile, size: 20)
                                .offset(x: 3, y: 3)
                        }
                    }
                if showNumberHints {
                    hint(index < 9 ? "\(index + 1)" : " ")
                }
            }
            .padding(6)
            .background {
                // One highlight that slides between tiles (matched geometry), drawn as
                // a vibrant fill on the card's glass — not a second glass layer.
                if selected == index {
                    RoundedRectangle(cornerRadius: tileRadius, style: .continuous)
                        .fill(.quaternary)
                        .matchedGeometryEffect(id: "selection", in: selectionNS)
                }
            }
            .contentShape(.rect(cornerRadius: tileRadius))
        }
        .buttonStyle(TilePressStyle())
        .onHover { hovering in
            if hovering { selected = index }
        }
        .help(browser.name)
    }

    private func hint(_ label: String) -> some View {
        Text(label)
            .font(.system(size: 10, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(.tertiary)
            .frame(height: 12)
    }

    // MARK: Actions

    /// Copy the link. From the keyboard (`C` / `⌘C`) the picker closes right after the
    /// "Copied" confirmation; clicking the chip keeps it open so you can still pick.
    private func copyURL(thenDismiss: Bool = false) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(url.absoluteString, forType: .string)

        if !reduceMotion {
            withAnimation(.spring(response: 0.18, dampingFraction: 0.45)) { chipBounce = true }
            withAnimation(.spring(response: 0.32, dampingFraction: 0.5).delay(0.1)) { chipBounce = false }
        }

        withAnimation(.snappy) { copied = true }
        copyResetTask?.cancel()
        copyResetTask = Task {
            try? await Task.sleep(for: .seconds(thenDismiss ? 0.45 : 2))
            guard !Task.isCancelled else { return }
            if thenDismiss { onCancel() } else { withAnimation(.snappy) { copied = false } }
        }
    }

    /// Morph the bookmark into a checkmark, then hand off (caller dismisses) once the
    /// confirmation has been seen.
    private func triggerSave() {
        guard !saved else { return }
        if reduceMotion {
            saved = true
        } else {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { saved = true }
        }
        Task {
            try? await Task.sleep(for: .seconds(reduceMotion ? 0.2 : 0.6))
            onSave()
        }
    }

    private func handleKey(_ press: KeyPress) -> KeyPress.Result {
        // The configured save key fires before everything else.
        if !saveForLaterKey.isEmpty, press.characters == saveForLaterKey {
            triggerSave(); return .handled
        }
        // C or ⌘C copies the link.
        if press.characters.lowercased() == "c",
           press.modifiers.isEmpty || press.modifiers == .command {
            copyURL(thenDismiss: true); return .handled
        }
        switch press.key {
        case .escape:
            onCancel(); return .handled
        case .return:
            if browsers.indices.contains(selected) { onPick(browsers[selected]) }
            return .handled
        case .leftArrow:
            move(-1); return .handled
        case .rightArrow:
            move(1); return .handled
        default:
            if let digit = press.characters.first?.wholeNumberValue,
               digit >= 1, digit <= browsers.count {
                onPick(browsers[digit - 1]); return .handled
            }
            return .ignored
        }
    }

    private func move(_ delta: Int) {
        guard !browsers.isEmpty else { return }
        selected = (selected + delta + browsers.count) % browsers.count
    }
}

/// Subtle press feedback for tiles — scales the content, never the glass.
private struct TilePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
