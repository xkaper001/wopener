//
//  AppearancePane.swift
//  Wopener
//
//  Customise every visual aspect of the picker with a live preview on top. The
//  preview renders the real `PickerOverlay` (isPreview: true) on a scaled-down
//  "screen", over your wallpaper or a test backdrop, so changes show instantly.
//

import AppKit
import SwiftUI

struct AppearancePane: View {
    // Look
    @AppStorage(Appearance.Key.material) private var materialRaw = Appearance.material
    @AppStorage(Appearance.Key.tintHex) private var tintHex = Appearance.tintHex
    @AppStorage(Appearance.Key.tintStrength) private var tintStrength = Appearance.tintStrength
    @AppStorage(Appearance.Key.backdropDim) private var backdropDim = Appearance.backdropDim
    @AppStorage(Appearance.Key.screenShadow) private var screenShadowRaw = Appearance.screenShadow
    @AppStorage(Appearance.Key.lensHighlight) private var lensHighlight = Appearance.lensHighlight
    @AppStorage(Appearance.Key.cornerRadius) private var cornerRadius = Appearance.cornerRadius
    @AppStorage(Appearance.Key.iconSize) private var iconSize = Appearance.iconSize
    @AppStorage(Appearance.Key.tileSpacing) private var tileSpacing = Appearance.tileSpacing
    @AppStorage(Appearance.Key.cardPadding) private var cardPadding = Appearance.cardPadding
    @AppStorage(Appearance.Key.tilePadding) private var tilePadding = Appearance.tilePadding
    @AppStorage(Appearance.Key.showBorder) private var showBorder = Appearance.showBorder
    @AppStorage(Appearance.Key.borderHex) private var borderHex = Appearance.borderHex
    @AppStorage(Appearance.Key.borderWidth) private var borderWidth = Appearance.borderWidth
    @AppStorage(Appearance.Key.borderOpacity) private var borderOpacity = Appearance.borderOpacity
    @AppStorage(Appearance.Key.selectionStyle) private var selectionRaw = Appearance.selectionStyle
    @AppStorage(Appearance.Key.motion) private var motionRaw = Appearance.motion
    // Layout & elements
    @AppStorage(Appearance.Key.pickerPosition) private var pickerPositionRaw = PickerPosition.center.rawValue
    @AppStorage(Appearance.Key.urlChipBelow) private var urlChipBelow = Appearance.urlChipBelow
    @AppStorage(Appearance.Key.showURLChip) private var showURLChip = Appearance.showURLChip
    @AppStorage(Appearance.Key.showNameLabel) private var showNameLabel = Appearance.showNameLabel
    @AppStorage(Appearance.Key.showNumberHints) private var showNumberHints = Appearance.showNumberHints
    @AppStorage(Appearance.Key.showSaveTile) private var showSaveTile = Appearance.showSaveTile

    @State private var stage: PreviewStage = .wallpaper
    @State private var wallpaper: NSImage?
    @State private var replayID = UUID()

    private var material: PickerMaterial { PickerMaterial(rawValue: materialRaw) ?? .clear }

    var body: some View {
        VStack(spacing: 0) {
            previewStage
                .padding([.horizontal, .top], 24)
                .padding(.bottom, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    presetsSection
                    materialSection
                    screenShadowSection
                    shapeSection
                    borderSection
                    behaviourSection
                    layoutSection
                    HStack {
                        Spacer()
                        Button("Reset to Defaults", role: .destructive) {
                            Appearance.reset()
                            replay()
                        }
                        .buttonStyle(.glass)
                        .controlSize(.small)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .onAppear(perform: loadWallpaper)
        // Entry animation replays when the "feel" of the picker changes.
        .onChange(of: motionRaw) { _, _ in replay() }
        .onChange(of: pickerPositionRaw) { _, _ in replay() }
    }

    private func replay() { replayID = UUID() }

    // MARK: Live preview

    /// A virtual 16:10 "screen" the real overlay is rendered into, then scaled to fit.
    private let canvas = CGSize(width: 960, height: 600)

    private var previewStage: some View {
        VStack(spacing: 10) {
            GeometryReader { geo in
                let scale = geo.size.width / canvas.width
                ZStack {
                    stageBackground
                    PickerOverlay(
                        url: URL(string: "https://wopener.com/blog/liquid-glass")!,
                        browsers: Array(BrowserManager.shared.enabledBrowsers.prefix(5)),
                        isPreview: true,
                        onPick: { _ in },
                        onSave: {},
                        onCancel: {}
                    )
                    .id(replayID)
                }
                .frame(width: canvas.width, height: canvas.height)
                .scaleEffect(scale, anchor: .topLeading)
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            }
            .aspectRatio(canvas.width / canvas.height, contentMode: .fit)
            .frame(maxHeight: 280)
            .clipShape(.rect(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(.separator, lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.15), radius: 10, y: 4)

            HStack(spacing: 8) {
                Picker("Backdrop", selection: $stage) {
                    ForEach(PreviewStage.allCases) { s in
                        Label(s.label, systemImage: s.symbol).tag(s)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .controlSize(.small)
                .fixedSize()
                .help("Check how the glass reads over different backgrounds")

                Spacer()

                Button {
                    replay()
                } label: {
                    Label("Replay", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(.glass)
                .controlSize(.small)

                Button {
                    PickerWindowController.shared.presentDemo()
                } label: {
                    Label("Try on Screen", systemImage: "rectangle.on.rectangle")
                }
                .buttonStyle(.glassProminent)
                .controlSize(.small)
                .help("Show the real picker over your screen. Nothing opens.")
            }
        }
    }

    @ViewBuilder
    private var stageBackground: some View {
        switch stage {
        case .wallpaper:
            if let wallpaper {
                Image(nsImage: wallpaper)
                    .resizable()
                    .scaledToFill()
                    .frame(width: canvas.width, height: canvas.height)
                    .clipped()
            } else {
                PreviewStage.vivid.gradient
            }
        default:
            stage.gradient
        }
    }

    private func loadWallpaper() {
        guard let screen = NSScreen.main,
              let url = NSWorkspace.shared.desktopImageURL(for: screen),
              let image = NSImage(contentsOf: url) else { return }
        wallpaper = image
    }

    // MARK: Presets

    private var presetsSection: some View {
        section("Presets") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(AppearancePreset.all) { preset in
                        presetButton(preset)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func presetButton(_ preset: AppearancePreset) -> some View {
        let active = preset.matches(material: materialRaw, tintHex: tintHex, tintStrength: tintStrength,
                                    backdropDim: backdropDim, cornerRadius: cornerRadius,
                                    iconSize: iconSize, tileSpacing: tileSpacing,
                                    selection: selectionRaw, motion: motionRaw)
        return Button {
            withAnimation(.snappy) { preset.apply() }
            replay()
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    LinearGradient(colors: [.indigo, .pink, .orange],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    RoundedRectangle(cornerRadius: preset.cornerRadius / 3, style: .continuous)
                        .fill(.clear)
                        .frame(width: 44, height: 22)
                        .glassEffect(presetGlass(preset),
                                     in: .rect(cornerRadius: preset.cornerRadius / 3))
                }
                .frame(width: 72, height: 44)
                .clipShape(.rect(cornerRadius: 10))
                Text(preset.name)
                    .font(.system(size: 11, weight: active ? .semibold : .regular))
                    .foregroundStyle(active ? .primary : .secondary)
            }
            .padding(6)
            .background {
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(active ? Color.accentColor : .clear, lineWidth: 2)
            }
        }
        .buttonStyle(.plain)
    }

    private func presetGlass(_ preset: AppearancePreset) -> Glass {
        switch preset.material {
        case .clear:   return .clear
        case .frosted: return .regular
        case .tinted:  return .clear.tint(Color(hex: preset.tintHex).opacity(preset.tintStrength))
        }
    }

    // MARK: Material & backdrop

    private static let swatches = ["#7A5CFF", "#0A84FF", "#30D158", "#FFD60A", "#FF7A45", "#FF375F", "#8E8E93"]

    private var materialSection: some View {
        section("Glass") {
            HStack(spacing: 10) {
                ForEach(PickerMaterial.allCases) { m in
                    materialCard(m)
                }
            }

            if material == .tinted {
                Divider().padding(.vertical, 4)
                HStack(spacing: 8) {
                    Text("Tint")
                        .font(.system(size: 13, weight: .medium))
                        .frame(width: 90, alignment: .leading)
                    ForEach(Self.swatches, id: \.self) { hex in
                        Button {
                            tintHex = hex
                        } label: {
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 18, height: 18)
                                .overlay {
                                    Circle().strokeBorder(.white, lineWidth: tintHex == hex ? 2 : 0)
                                }
                                .shadow(color: .black.opacity(0.2), radius: 1, y: 0.5)
                        }
                        .buttonStyle(.plain)
                    }
                    ColorPicker("Custom tint", selection: tintBinding, supportsOpacity: false)
                        .labelsHidden()
                    Spacer()
                }
                sliderRow("Strength", value: $tintStrength, in: 0.05...0.8, step: 0.05,
                          display: "\(Int(tintStrength * 100))%")
            }

            Divider().padding(.vertical, 4)

            sliderRow("Lens highlight", value: $lensHighlight, in: 0...1, step: 0.05,
                      display: lensHighlight < 0.005 ? "Off" : "\(Int((lensHighlight * 100).rounded()))%")
            caption("Adds depth with a bright, curved edge and a top-left glint. macOS bends the light through the glass itself and doesn't let apps change that, so this highlight is how you tune the depth.")
        }
    }

    // MARK: Screen shadow

    private var screenShadow: ScreenShadow { ScreenShadow(rawValue: screenShadowRaw) ?? .vignette }

    private var screenShadowSection: some View {
        section("Screen Shadow") {
            HStack(spacing: 10) {
                ForEach(ScreenShadow.allCases) { s in
                    optionCard(symbol: s.symbol, label: s.label, hint: s.hint,
                               active: screenShadow == s) {
                        withAnimation(.snappy) { screenShadowRaw = s.rawValue }
                        replay()
                    }
                }
            }
            if screenShadow != .none {
                Divider().padding(.vertical, 4)
                sliderRow("Strength", value: $backdropDim, in: 0.05...0.8, step: 0.01,
                          display: "\(Int((backdropDim * 100).rounded()))%")
            }
            caption("Shades your screen behind the picker while it's open. Click anywhere in the shade to cancel.")
        }
    }

    /// A selectable card with an icon, title and one-line hint.
    private func optionCard(symbol: String, label: String, hint: String, active: Bool,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 18))
                    .foregroundStyle(active ? Color.accentColor : .secondary)
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                Text(hint)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2, reservesSpace: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .padding(.horizontal, 6)
            .background {
                RoundedRectangle(cornerRadius: 12)
                    .fill(active ? Color.accentColor.opacity(0.12) : Color.primary.opacity(0.04))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(active ? Color.accentColor : .clear, lineWidth: 1.5)
            }
            .contentShape(.rect(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private var tintBinding: Binding<Color> {
        Binding(get: { Color(hex: tintHex) }, set: { tintHex = $0.hexString })
    }

    private func materialCard(_ m: PickerMaterial) -> some View {
        optionCard(symbol: m.symbol, label: m.label, hint: materialHint(m), active: material == m) {
            withAnimation(.snappy) { materialRaw = m.rawValue }
        }
    }

    private func materialHint(_ m: PickerMaterial) -> String {
        switch m {
        case .clear:   return "See-through Liquid Glass"
        case .frosted: return "Blurred, most legible"
        case .tinted:  return "Clear glass with colour"
        }
    }

    // MARK: Shape & size

    private var shapeSection: some View {
        section("Shape & Size") {
            sliderRow("Corner radius", value: $cornerRadius, in: 12...40, step: 1,
                      display: "\(Int(cornerRadius)) pt")
            sliderRow("Icon size", value: $iconSize, in: 36...88, step: 2,
                      display: "\(Int(iconSize)) pt")
            sliderRow("Icon gap", value: $tileSpacing, in: 0...16, step: 1,
                      display: "\(Int(tileSpacing)) pt")
            sliderRow("Edge padding", value: $cardPadding, in: 2...24, step: 1,
                      display: "\(Int(cardPadding)) pt")
            sliderRow("Tile padding", value: $tilePadding, in: 0...12, step: 1,
                      display: "\(Int(tilePadding)) pt")
            caption("Icon gap is the space between icons. Edge padding is the space between the icons and the edge of the glass. Tile padding is the space around each icon, which also sets the size of the highlight.")
        }
    }

    // MARK: Border

    private static let borderSwatches = ["#FFFFFF", "#E5E5EA", "#000000", "#7A5CFF", "#0A84FF", "#FF7A45"]

    private var borderSection: some View {
        section("Border") {
            toggleRow("Show border", isOn: $showBorder)
            if showBorder {
                Divider().padding(.vertical, 4)
                HStack(spacing: 8) {
                    Text("Colour")
                        .font(.system(size: 13, weight: .medium))
                        .frame(width: 110, alignment: .leading)
                    ForEach(Self.borderSwatches, id: \.self) { hex in
                        Button {
                            borderHex = hex
                        } label: {
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 18, height: 18)
                                .overlay {
                                    Circle().strokeBorder(Color.accentColor,
                                                          lineWidth: borderHex.caseInsensitiveCompare(hex) == .orderedSame ? 2 : 0)
                                }
                                .overlay { Circle().strokeBorder(.separator, lineWidth: 0.5) }
                        }
                        .buttonStyle(.plain)
                    }
                    ColorPicker("Custom border colour", selection: borderColorBinding, supportsOpacity: false)
                        .labelsHidden()
                    Spacer()
                }
                sliderRow("Width", value: $borderWidth, in: 0.5...4, step: 0.5,
                          display: String(format: "%.1f pt", borderWidth))
                sliderRow("Opacity", value: $borderOpacity, in: 0.1...1, step: 0.05,
                          display: "\(Int((borderOpacity * 100).rounded()))%")
            }
            caption("A rim drawn on the edge of the card and the link chip. White reads as a crisp glass edge on any background.")
        }
    }

    private var borderColorBinding: Binding<Color> {
        Binding(get: { Color(hex: borderHex) }, set: { borderHex = $0.hexString })
    }

    // MARK: Selection & motion

    private var behaviourSection: some View {
        section("Selection & Motion") {
            segmentedRow("Highlight", selection: $selectionRaw,
                         options: PickerSelectionStyle.allCases.map { ($0.rawValue, $0.label) })
            caption("Fill shades the tile, Ring outlines it, Lift raises the icon.")
            Divider().padding(.vertical, 4)
            segmentedRow("Motion", selection: $motionRaw,
                         options: PickerMotion.allCases.map { ($0.rawValue, $0.label) })
            caption("Entry and selection animation. Reduce Motion in System Settings always wins.")
        }
    }

    // MARK: Layout & elements

    private var layoutSection: some View {
        section("Layout") {
            HStack(alignment: .top, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Location")
                        .font(.system(size: 13, weight: .medium))
                    positionGrid
                    Text((PickerPosition(rawValue: pickerPositionRaw) ?? .center).label)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 8) {
                    segmentedRow("Link chip", selection: $urlChipBelow,
                                 options: [(false, "Above"), (true, "Below")])
                        .disabled(!showURLChip)
                    toggleRow("Show link chip", isOn: $showURLChip)
                    toggleRow("Show browser name", isOn: $showNameLabel)
                    toggleRow("Show number hints", isOn: $showNumberHints)
                    toggleRow("Show Save tile", isOn: $showSaveTile)
                }
            }
            caption("Number keys and the save key work even when their hints or tile are hidden.")
        }
    }

    /// A tiny "screen" with nine clickable anchor points.
    private var positionGrid: some View {
        let rows: [[PickerPosition]] = [
            [.topLeading, .top, .topTrailing],
            [.leading, .center, .trailing],
            [.bottomLeading, .bottom, .bottomTrailing],
        ]
        return VStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { r in
                HStack(spacing: 4) {
                    ForEach(rows[r]) { pos in
                        let active = pos.rawValue == pickerPositionRaw
                        Button {
                            withAnimation(.snappy) { pickerPositionRaw = pos.rawValue }
                        } label: {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(active ? Color.accentColor : Color.primary.opacity(0.08))
                                .frame(width: 34, height: 22)
                                .overlay {
                                    if active {
                                        Capsule().fill(.white).frame(width: 16, height: 5)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                        .help(pos.label)
                    }
                }
            }
        }
        .padding(6)
        .background {
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(.separator, lineWidth: 1)
        }
    }

    // MARK: Building blocks

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 6) { content() }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassEffect(.regular, in: .rect(cornerRadius: 18))
        }
    }

    private func sliderRow(_ title: String, value: Binding<Double>, in range: ClosedRange<Double>,
                           step: Double, display: String) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .frame(width: 110, alignment: .leading)
            Slider(value: value, in: range, step: step)
                .controlSize(.small)
            Text(display)
                .font(.system(size: 11, weight: .medium).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 44, alignment: .trailing)
        }
    }

    private func segmentedRow<T: Hashable>(_ title: String, selection: Binding<T>,
                                           options: [(T, String)]) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .frame(width: 110, alignment: .leading)
            Picker(title, selection: selection) {
                ForEach(options, id: \.0) { option in
                    Text(option.1).tag(option.0)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .controlSize(.small)
            .fixedSize()
        }
    }

    private func toggleRow(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(title, isOn: isOn)
            .font(.system(size: 13))
            .toggleStyle(.switch)
            .controlSize(.mini)
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: Preview backdrops

/// Backgrounds for the preview stage — test legibility over light, dark and busy content.
enum PreviewStage: String, CaseIterable, Identifiable {
    case wallpaper, light, dark, vivid

    var id: String { rawValue }

    var label: String {
        switch self {
        case .wallpaper: return "Desktop"
        case .light:     return "Light"
        case .dark:      return "Dark"
        case .vivid:     return "Vivid"
        }
    }

    var symbol: String {
        switch self {
        case .wallpaper: return "photo"
        case .light:     return "sun.max"
        case .dark:      return "moon"
        case .vivid:     return "paintpalette"
        }
    }

    var gradient: LinearGradient {
        switch self {
        case .light:
            return LinearGradient(colors: [Color(white: 0.97), Color(white: 0.86)],
                                  startPoint: .top, endPoint: .bottom)
        case .dark:
            return LinearGradient(colors: [Color(white: 0.18), Color(white: 0.05)],
                                  startPoint: .top, endPoint: .bottom)
        case .wallpaper, .vivid:
            return LinearGradient(colors: [.indigo, .purple, .pink, .orange],
                                  startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

#Preview {
    AppearancePane()
        .frame(width: 640, height: 720)
}
