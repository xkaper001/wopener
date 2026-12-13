//
//  BrowserPickerView.swift
//  Wopener
//
//  The glass picker. Every visual choice (material, tint, backdrop dim, corner radius,
//  icon size, spacing, selection style, motion, which elements show) comes from the
//  Appearance settings (`PickerAppearance.swift`). The same view renders the live
//  preview in the Appearance pane (`isPreview: true`), so what you see there is
//  exactly what pops up on a link click.
//
//  Liquid Glass notes:
//  • Default material is `.clear` glass with an almost-invisible scrim; `.regular`
//    ("Frosted") and a tinted clear variant are one click away.
//  • No glass stacked on glass — the selection highlight is a plain fill/ring.
//  • Corners stay concentric: tile radius = card radius − card padding.
//

import AppKit
import SwiftUI

/// Full-screen overlay: a dimmed backdrop, a detached URL chip, and the glass
/// picker card. Hosted inside the borderless PickerPanel, or inside the Appearance
/// pane's preview frame.
struct PickerOverlay: View {
    let url: URL
    let browsers: [Browser]
    var isPreview: Bool = false
    let onPick: (Browser) -> Void
    let onSave: () -> Void
    let onCancel: () -> Void

    @State private var appeared = false
    @State private var selected = 0
    @State private var copied = false
    @State private var chipBounce = false
    @State private var copyResetTask: Task<Void, Never>?
    @State private var cardWidth: CGFloat = 0
    @State private var saved = false
    @Namespace private var selectionNS
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var focused: Bool

    // Behaviour / layout
    @AppStorage(Appearance.Key.showNumberHints) private var showNumberHints = Appearance.showNumberHints
    @AppStorage(Appearance.Key.urlChipBelow) private var urlChipBelow = Appearance.urlChipBelow
    @AppStorage(Appearance.Key.pickerPosition) private var pickerPositionRaw = PickerPosition.center.rawValue
    @AppStorage("saveForLaterKey") private var saveForLaterKey = "`"
    @AppStorage(Appearance.Key.showSaveTile) private var showSaveTile = Appearance.showSaveTile
    @AppStorage(Appearance.Key.showURLChip) private var showURLChip = Appearance.showURLChip
    @AppStorage(Appearance.Key.showNameLabel) private var showNameLabel = Appearance.showNameLabel

    // Look
    @AppStorage(Appearance.Key.material) private var materialRaw = Appearance.material
    @AppStorage(Appearance.Key.tintHex) private var tintHex = Appearance.tintHex
    @AppStorage(Appearance.Key.tintStrength) private var tintStrength = Appearance.tintStrength
    @AppStorage(Appearance.Key.backdropDim) private var backdropDim = Appearance.backdropDim
    @AppStorage(Appearance.Key.screenShadow) private var screenShadowRaw = Appearance.screenShadow
    @AppStorage(Appearance.Key.lensHighlight) private var lensHighlight = Appearance.lensHighlight
    @AppStorage(Appearance.Key.cornerRadius) private var cornerRadius = Appearance.cornerRadius
    @AppStorage(Appearance.Key.iconSize) private var iconSizeValue = Appearance.iconSize
    @AppStorage(Appearance.Key.tileSpacing) private var tileSpacing = Appearance.tileSpacing
    @AppStorage(Appearance.Key.cardPadding) private var cardPaddingValue = Appearance.cardPadding
    @AppStorage(Appearance.Key.tilePadding) private var tilePaddingValue = Appearance.tilePadding
    @AppStorage(Appearance.Key.showBorder) private var showBorder = Appearance.showBorder
    @AppStorage(Appearance.Key.borderHex) private var borderHex = Appearance.borderHex
    @AppStorage(Appearance.Key.borderWidth) private var borderWidth = Appearance.borderWidth
    @AppStorage(Appearance.Key.borderOpacity) private var borderOpacity = Appearance.borderOpacity
    @AppStorage(Appearance.Key.selectionStyle) private var selectionRaw = Appearance.selectionStyle
    @AppStorage(Appearance.Key.motion) private var motionRaw = Appearance.motion

    // MARK: Derived appearance

    private var pickerPosition: PickerPosition { PickerPosition(rawValue: pickerPositionRaw) ?? .center }
    private var material: PickerMaterial { PickerMaterial(rawValue: materialRaw) ?? .clear }
    private var selectionStyle: PickerSelectionStyle { PickerSelectionStyle(rawValue: selectionRaw) ?? .fill }
    private var motion: PickerMotion { reduceMotion ? .none : (PickerMotion(rawValue: motionRaw) ?? .bouncy) }
    private var tint: Color { Color(hex: tintHex) }

    private var cardRadius: CGFloat { CGFloat(cornerRadius) }
    private var iconSize: CGFloat { CGFloat(iconSizeValue) }
    /// Space between the glass edge and the tiles.
    private var cardPadding: CGFloat { CGFloat(cardPaddingValue) }
    /// Space around each icon inside its tile (and thus the highlight's size).
    private var tilePadding: CGFloat { CGFloat(tilePaddingValue) }
    /// Concentric with the card; never sharper than 6 pt.
    private var tileRadius: CGFloat { max(6, cardRadius - cardPadding) }
    /// Gap between the tile row and the browser name, shrinking with tight padding.
    private var rowGap: CGFloat { min(6, max(2, cardPadding / 2)) }

    /// Light rim drawn on top of the glass edge (replaces the dark-looking edge).
    private var borderStyle: Color {
        showBorder ? Color(hex: borderHex).opacity(borderOpacity) : .clear
    }
    private var borderLineWidth: CGFloat { showBorder ? CGFloat(borderWidth) : 0 }

    private var glass: Glass {
        switch material {
        case .clear:   return .clear
        case .frosted: return .regular
        case .tinted:  return .clear.tint(tint.opacity(tintStrength))
        }
    }

    /// Clear glass lets the wallpaper through, so text uses full-strength primary and
    /// a soft shadow; frosted glass handles legibility itself.
    private var labelStyle: HierarchicalShapeStyle { material == .frosted ? .secondary : .primary }
    private var textShadow: Color { material == .frosted ? .clear : .black.opacity(0.25) }

    // MARK: Body

    var body: some View {
        ZStack {
            // Screen shadow (style + strength from Appearance). Click cancels.
            screenShadowLayer
                .opacity(appeared ? 1 : 0)
                .animation(motion == .none ? nil : .easeOut(duration: 0.3), value: appeared)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { if !isPreview { onCancel() } }

            VStack(spacing: 10) {
                if urlChipBelow {
                    cardCluster
                    if showURLChip { urlChip }
                } else {
                    if showURLChip { urlChip }
                    cardCluster
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: pickerPosition.alignment)
            .padding(pickerPosition == .center ? 0 : 48)
            .scaleEffect(appeared || motion == .none ? 1 : 0.92)
            .opacity(appeared ? 1 : 0)
        }
        .focusable(!isPreview)
        .focused($focused)
        .focusEffectDisabled()
        .onAppear {
            withAnimation(motion.entry) { appeared = true }
            if !isPreview { focused = true }
        }
        .onKeyPress(action: { press in isPreview ? .ignored : handleKey(press) })
    }

    // MARK: Screen shadow

    private var screenShadow: ScreenShadow { ScreenShadow(rawValue: screenShadowRaw) ?? .vignette }

    @ViewBuilder
    private var screenShadowLayer: some View {
        let k = backdropDim
        switch screenShadow {
        case .none:
            Color.clear
        case .dim:
            Color.black.opacity(k)
        case .vignette:
            // Light touch in the middle, full strength at the corners.
            EllipticalGradient(
                stops: [
                    .init(color: .black.opacity(k * 0.12), location: 0),
                    .init(color: .black.opacity(k * 0.35), location: 0.45),
                    .init(color: .black.opacity(k), location: 1),
                ],
                center: .center, startRadiusFraction: 0, endRadiusFraction: 0.75)
        case .spotlight:
            // A clear pool around the picker, falling off into shadow.
            EllipticalGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .clear, location: 0.12),
                    .init(color: .black.opacity(k * 0.7), location: 0.4),
                    .init(color: .black.opacity(k), location: 1),
                ],
                center: pickerPosition.unitPoint, startRadiusFraction: 0, endRadiusFraction: 1)
        }
    }

    // MARK: Glass rim (border + lens highlight)

    /// Border plus a lens-style highlight: a light edge that is brighter at the
    /// top-left and a soft glint, stacked on the system glass. SwiftUI exposes no
    /// refraction parameter, so this is how the "depth" of the glass is tuned.
    private func rim<S: InsettableShape>(_ shape: S) -> some View {
        let h = lensHighlight
        return ZStack {
            if h > 0.001 {
                shape
                    .fill(EllipticalGradient(
                        colors: [.white.opacity(0.28 * h), .clear],
                        center: UnitPoint(x: 0.22, y: 0), startRadiusFraction: 0, endRadiusFraction: 0.65))
                    .blendMode(.plusLighter)
                shape
                    .strokeBorder(LinearGradient(
                        colors: [.white.opacity(0.9 * h), .white.opacity(0.08 * h), .white.opacity(0.45 * h)],
                        startPoint: .topLeading, endPoint: .bottomTrailing),
                                  lineWidth: 1 + h)
                    .blendMode(.plusLighter)
            }
            shape.strokeBorder(borderStyle, lineWidth: borderLineWidth)
        }
        .allowsHitTesting(false)
    }

    // MARK: Detached URL chip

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
                .shadow(color: textShadow, radius: 2, y: 0.5)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .glassEffect(glass.interactive(!isPreview), in: .capsule)
            .overlay { rim(Capsule()) }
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
        VStack(spacing: rowGap) {
            HStack(spacing: CGFloat(tileSpacing)) {
                if showSaveTile {
                    saveTile
                    Divider()
                        .frame(height: iconSize - 8)
                        .padding(.horizontal, 4)
                }
                if browsers.isEmpty {
                    Text("No browsers found")
                        .font(.system(size: 13))
                        .foregroundStyle(labelStyle)
                        .padding(.vertical, 6)
                        .padding(.horizontal, 8)
                } else {
                    ForEach(Array(browsers.enumerated()), id: \.element.id) { index, browser in
                        tile(browser, index: index)
                    }
                }
            }
            if showNameLabel { nameLabel }
        }
        .padding(cardPadding)
        .glassEffect(glass, in: .rect(cornerRadius: cardRadius))
        .overlay { rim(RoundedRectangle(cornerRadius: cardRadius, style: .continuous)) }
        .animation(motion.selection, value: selected)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { cardWidth = $0 }
    }

    private var nameLabel: some View {
        Text(browsers.indices.contains(selected) ? browsers[selected].name : " ")
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(labelStyle)
            .shadow(color: textShadow, radius: 2, y: 0.5)
            .lineLimit(1)
            .truncationMode(.middle)
            .frame(height: 16)
            .contentTransition(.opacity)
    }

    /// Leading "Save for later" tile. On save the bookmark morphs into a checkmark,
    /// then the picker dismisses (see `triggerSave`).
    private var saveTile: some View {
        Button {
            triggerSave()
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    RoundedRectangle(cornerRadius: max(4, tileRadius - tilePadding), style: .continuous)
                        .fill(Color.white.opacity(material == .frosted ? 0.08 : 0.16))
                    Image(systemName: saved ? "checkmark" : "bookmark.fill")
                        .font(.system(size: iconSize * 0.4, weight: saved ? .bold : .medium))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(saved ? Color.green : Color.primary)
                        .contentTransition(.symbolEffect(.replace))
                }
                .frame(width: iconSize, height: iconSize)
                if showNumberHints { hint(saveForLaterKey == " " ? "␣" : saveForLaterKey) }
            }
            .padding(tilePadding)
            .contentShape(.rect(cornerRadius: tileRadius))
        }
        .buttonStyle(TilePressStyle())
        .help("Save for later")
    }

    private func tile(_ browser: Browser, index: Int) -> some View {
        let isSelected = selected == index
        let lifted = selectionStyle == .lift && isSelected
        return Button {
            onPick(browser)
        } label: {
            VStack(spacing: 4) {
                Image(nsImage: browser.icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: iconSize, height: iconSize)
                    .overlay(alignment: .bottomTrailing) {
                        if let profile = browser.profile {
                            ProfileBadge(profile: profile, size: max(14, iconSize * 0.36))
                                .offset(x: 3, y: 3)
                        }
                    }
                    .scaleEffect(lifted ? 1.14 : 1)
                    .shadow(color: .black.opacity(lifted ? 0.3 : 0), radius: 6, y: 4)
                if showNumberHints {
                    hint(index < 9 ? "\(index + 1)" : " ")
                }
            }
            .padding(tilePadding)
            .background {
                if isSelected { selectionMark }
            }
            .contentShape(.rect(cornerRadius: tileRadius))
        }
        .buttonStyle(TilePressStyle())
        .onHover { hovering in
            if hovering { selected = index }
        }
        .help(browser.name)
    }

    /// The highlight behind the selected tile; it slides between tiles via matched
    /// geometry. A plain fill or ring on the card's glass — never a second glass layer.
    @ViewBuilder
    private var selectionMark: some View {
        switch selectionStyle {
        case .fill:
            RoundedRectangle(cornerRadius: tileRadius, style: .continuous)
                .fill(selectionFill)
                .matchedGeometryEffect(id: "selection", in: selectionNS)
        case .ring:
            RoundedRectangle(cornerRadius: tileRadius, style: .continuous)
                .strokeBorder(material == .tinted ? tint : Color.white.opacity(0.75), lineWidth: 1.5)
                .matchedGeometryEffect(id: "selection", in: selectionNS)
        case .lift:
            EmptyView()
        }
    }

    private var selectionFill: Color {
        switch material {
        case .tinted:  return tint.opacity(0.28)
        case .frosted: return Color.white.opacity(0.14)
        case .clear:   return Color.white.opacity(0.2)
        }
    }

    private func hint(_ label: String) -> some View {
        Text(label)
            .font(.system(size: 10, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(material == .frosted ? HierarchicalShapeStyle.tertiary : .secondary)
            .frame(height: 12)
    }

    // MARK: Actions

    /// Copy the link. From the keyboard (`C` / `⌘C`) the picker closes right after the
    /// "Copied" confirmation; clicking the chip keeps it open so you can still pick.
    private func copyURL(thenDismiss: Bool = false) {
        if !isPreview {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(url.absoluteString, forType: .string)
        }

        if motion != .none {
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
    /// confirmation has been seen. In the preview it just resets.
    private func triggerSave() {
        guard !saved else { return }
        withAnimation(motion.entry) { saved = true }
        Task {
            try? await Task.sleep(for: .seconds(motion == .none ? 0.2 : 0.6))
            if isPreview {
                withAnimation(.snappy) { saved = false }
            } else {
                onSave()
            }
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
