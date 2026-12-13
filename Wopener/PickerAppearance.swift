//
//  PickerAppearance.swift
//  Wopener
//
//  Every visual knob of the picker, persisted in UserDefaults (read with @AppStorage
//  in the picker and the Appearance pane), plus one-click presets.
//

import AppKit
import SwiftUI

// MARK: Options

/// The glass variant used by the picker card and URL chip.
enum PickerMaterial: String, CaseIterable, Identifiable {
    case clear      // Liquid Glass `.clear` — maximum see-through
    case frosted    // Liquid Glass `.regular` — frosted, most legible
    case tinted     // `.clear` glass with a colour tint

    var id: String { rawValue }
    var label: String {
        switch self {
        case .clear:   return "Clear"
        case .frosted: return "Frosted"
        case .tinted:  return "Tinted"
        }
    }
    var symbol: String {
        switch self {
        case .clear:   return "circle.dashed"
        case .frosted: return "circle.lefthalf.filled"
        case .tinted:  return "drop.fill"
        }
    }
}

/// The shadow cast over the whole screen while the picker is open.
enum ScreenShadow: String, CaseIterable, Identifiable {
    case none       // screen untouched
    case dim        // even darkening
    case vignette   // dark edges, clear middle
    case spotlight  // dark everywhere except a pool of light around the picker

    var id: String { rawValue }
    var label: String {
        switch self {
        case .none:      return "None"
        case .dim:       return "Dim"
        case .vignette:  return "Vignette"
        case .spotlight: return "Spotlight"
        }
    }
    var symbol: String {
        switch self {
        case .none:      return "rectangle"
        case .dim:       return "rectangle.fill"
        case .vignette:  return "circle.dotted.circle"
        case .spotlight: return "light.max"
        }
    }
    var hint: String {
        switch self {
        case .none:      return "Screen stays as is"
        case .dim:       return "Even shade everywhere"
        case .vignette:  return "Darker towards the edges"
        case .spotlight: return "Light pool on the picker"
        }
    }
}

/// How the highlighted browser tile is marked.
enum PickerSelectionStyle: String, CaseIterable, Identifiable {
    case fill, ring, lift

    var id: String { rawValue }
    var label: String {
        switch self {
        case .fill: return "Fill"
        case .ring: return "Ring"
        case .lift: return "Lift"
        }
    }
}

/// Animation personality for entry and selection.
enum PickerMotion: String, CaseIterable, Identifiable {
    case bouncy, smooth, none

    var id: String { rawValue }
    var label: String {
        switch self {
        case .bouncy: return "Bouncy"
        case .smooth: return "Smooth"
        case .none:   return "None"
        }
    }

    var entry: Animation? {
        switch self {
        case .bouncy: return .spring(response: 0.36, dampingFraction: 0.68)
        case .smooth: return .easeOut(duration: 0.22)
        case .none:   return nil
        }
    }

    var selection: Animation? {
        switch self {
        case .bouncy: return .spring(response: 0.28, dampingFraction: 0.72)
        case .smooth: return .easeInOut(duration: 0.16)
        case .none:   return nil
        }
    }
}

// MARK: Keys & defaults

/// UserDefaults keys and default values. Views use these with @AppStorage so the
/// picker, the preview and the settings controls always agree.
enum Appearance {
    enum Key {
        static let material = "pickerMaterial"
        static let tintHex = "pickerTintHex"
        static let tintStrength = "pickerTintStrength"
        static let backdropDim = "pickerBackdropDim"      // screen-shadow strength
        static let screenShadow = "pickerScreenShadow"
        static let lensHighlight = "pickerLensHighlight"
        static let cornerRadius = "pickerCornerRadius"
        static let iconSize = "pickerIconSize"
        static let tileSpacing = "pickerTileSpacing"
        static let cardPadding = "pickerCardPadding"
        static let tilePadding = "pickerTilePadding"
        static let showBorder = "pickerShowBorder"
        static let borderHex = "pickerBorderHex"
        static let borderWidth = "pickerBorderWidth"
        static let borderOpacity = "pickerBorderOpacity"
        static let selectionStyle = "pickerSelectionStyle"
        static let motion = "pickerMotion"
        static let showURLChip = "pickerShowURLChip"
        static let showNameLabel = "pickerShowNameLabel"
        // Existing keys, kept so current users keep their settings.
        static let showNumberHints = "showNumberHints"
        static let showSaveTile = "showSaveTile"
        static let urlChipBelow = "urlChipBelow"
        static let pickerPosition = "pickerPosition"
    }

    static let material = PickerMaterial.clear.rawValue
    static let tintHex = "#7A5CFF"
    static let tintStrength = 0.35
    static let backdropDim = 0.23
    static let screenShadow = ScreenShadow.dim.rawValue
    static let lensHighlight = 0.5
    static let cornerRadius = 20.0
    static let iconSize = 54.0
    static let tileSpacing = 0.0
    static let cardPadding = 6.0      // glass edge → tiles
    static let tilePadding = 0.0      // around each icon (also sizes the highlight)
    static let showBorder = true
    static let borderHex = "#E5E5EA"
    static let borderWidth = 1.5
    static let borderOpacity = 0.55
    static let selectionStyle = PickerSelectionStyle.lift.rawValue
    static let motion = PickerMotion.smooth.rawValue
    static let showURLChip = true
    static let showNameLabel = true
    static let showNumberHints = false
    static let showSaveTile = false
    static let urlChipBelow = false

    /// Restore every appearance setting to its default.
    static func reset() {
        let d = UserDefaults.standard
        [Key.material, Key.tintHex, Key.tintStrength, Key.backdropDim, Key.screenShadow,
         Key.lensHighlight, Key.cornerRadius,
         Key.iconSize, Key.tileSpacing, Key.cardPadding, Key.tilePadding, Key.showBorder,
         Key.borderHex, Key.borderWidth, Key.borderOpacity, Key.selectionStyle, Key.motion, Key.showURLChip,
         Key.showNameLabel, Key.showNumberHints, Key.showSaveTile, Key.urlChipBelow,
         Key.pickerPosition].forEach { d.removeObject(forKey: $0) }
    }
}

// MARK: Presets

/// A named bundle of appearance values, applied in one click.
struct AppearancePreset: Identifiable {
    let id: String
    let name: String
    let material: PickerMaterial
    let tintHex: String
    let tintStrength: Double
    let backdropDim: Double
    let cornerRadius: Double
    let iconSize: Double
    let tileSpacing: Double
    let selection: PickerSelectionStyle
    let motion: PickerMotion

    static let all: [AppearancePreset] = [
        .init(id: "crystal", name: "Crystal", material: .clear, tintHex: Appearance.tintHex,
              tintStrength: 0.35, backdropDim: 0.25, cornerRadius: 28, iconSize: 56,
              tileSpacing: 4, selection: .fill, motion: .bouncy),
        .init(id: "frost", name: "Frost", material: .frosted, tintHex: Appearance.tintHex,
              tintStrength: 0.35, backdropDim: 0.35, cornerRadius: 26, iconSize: 56,
              tileSpacing: 4, selection: .fill, motion: .smooth),
        .init(id: "aurora", name: "Aurora", material: .tinted, tintHex: "#7A5CFF",
              tintStrength: 0.4, backdropDim: 0.45, cornerRadius: 32, iconSize: 60,
              tileSpacing: 6, selection: .ring, motion: .bouncy),
        .init(id: "sunset", name: "Sunset", material: .tinted, tintHex: "#FF7A45",
              tintStrength: 0.35, backdropDim: 0.4, cornerRadius: 30, iconSize: 56,
              tileSpacing: 4, selection: .lift, motion: .bouncy),
        .init(id: "compact", name: "Compact", material: .clear, tintHex: Appearance.tintHex,
              tintStrength: 0.35, backdropDim: 0.2, cornerRadius: 20, iconSize: 42,
              tileSpacing: 2, selection: .fill, motion: .smooth),
        .init(id: "bold", name: "Bold", material: .frosted, tintHex: Appearance.tintHex,
              tintStrength: 0.35, backdropDim: 0.55, cornerRadius: 36, iconSize: 72,
              tileSpacing: 8, selection: .lift, motion: .bouncy),
    ]

    func apply() {
        let d = UserDefaults.standard
        d.set(material.rawValue, forKey: Appearance.Key.material)
        d.set(tintHex, forKey: Appearance.Key.tintHex)
        d.set(tintStrength, forKey: Appearance.Key.tintStrength)
        d.set(backdropDim, forKey: Appearance.Key.backdropDim)
        d.set(cornerRadius, forKey: Appearance.Key.cornerRadius)
        d.set(iconSize, forKey: Appearance.Key.iconSize)
        d.set(tileSpacing, forKey: Appearance.Key.tileSpacing)
        d.set(selection.rawValue, forKey: Appearance.Key.selectionStyle)
        d.set(motion.rawValue, forKey: Appearance.Key.motion)
    }

    /// True when the current settings equal this preset (used to mark it selected).
    func matches(material m: String, tintHex t: String, tintStrength s: Double,
                 backdropDim b: Double, cornerRadius r: Double, iconSize i: Double,
                 tileSpacing g: Double, selection sel: String, motion mo: String) -> Bool {
        m == material.rawValue && r == cornerRadius && i == iconSize && g == tileSpacing
            && sel == selection.rawValue && mo == motion.rawValue
            && abs(b - backdropDim) < 0.005
            && (material != .tinted || (t.caseInsensitiveCompare(tintHex) == .orderedSame
                                        && abs(s - tintStrength) < 0.005))
    }
}

// MARK: Colour ↔ hex

extension Color {
    /// `#RRGGBB` → Color. Falls back to the default tint for malformed input.
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        let value = UInt32(s, radix: 16) ?? 0x7A5CFF
        self.init(.sRGB,
                  red: Double((value >> 16) & 0xFF) / 255,
                  green: Double((value >> 8) & 0xFF) / 255,
                  blue: Double(value & 0xFF) / 255)
    }

    /// Color → `#RRGGBB` (sRGB).
    var hexString: String {
        guard let c = NSColor(self).usingColorSpace(.sRGB) else { return Appearance.tintHex }
        let r = Int((c.redComponent * 255).rounded())
        let g = Int((c.greenComponent * 255).rounded())
        let b = Int((c.blueComponent * 255).rounded())
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}
