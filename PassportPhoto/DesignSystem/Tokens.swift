import SwiftUI
import UIKit

/// Design-system namespace. Every colour, size, font and animation used by
/// feature code comes from here — see `docs/DESIGN_SYSTEM.md`.
enum DS {}

// MARK: - Colour

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

extension Color {
    /// A colour that adapts to light / dark appearance.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        })
    }
}

extension DS {
    /// ✏️ REBRAND HERE. These four values drive every accent in the app
    /// (buttons, selection, guides, links). Also update AccentColor in the asset catalog
    /// and the app icon. See docs/CUSTOMIZING.md.
    enum Brand {
        static let accentLight: UInt32 = 0x2F5BEA
        static let accentDark: UInt32 = 0x7090FF
        static let accentSoftLight: UInt32 = 0xEBF0FF
        static let accentSoftDark: UInt32 = 0x1C2550
        /// Solid backgrounds behind white text (primary buttons, badges).
        /// Keep ≥ 4.5:1 contrast with white in both modes.
        static let accentFillLight: UInt32 = 0x2F5BEA
        static let accentFillDark: UInt32 = 0x3B63F0
    }

    /// Semantic colour tokens. Never use raw hex values in feature code.
    enum Palette {
        // Brand
        static let accent = Color(light: Brand.accentLight, dark: Brand.accentDark)
        static let accentSoft = Color(light: Brand.accentSoftLight, dark: Brand.accentSoftDark)
        /// Fill for surfaces that carry `onAccent` text or icons.
        static let accentFill = Color(light: Brand.accentFillLight, dark: Brand.accentFillDark)
        static let onAccent = Color.white

        // Surfaces
        static let background = Color(light: 0xF5F6F8, dark: 0x0A0B0E)
        static let surface = Color(light: 0xFFFFFF, dark: 0x15171C)
        static let surfaceSunken = Color(light: 0xEEF0F3, dark: 0x1D2027)
        static let border = Color(light: 0xE3E6EB, dark: 0x262A33)

        // Text
        static let textPrimary = Color(light: 0x0E1116, dark: 0xF2F4F7)
        static let textSecondary = Color(light: 0x5A6170, dark: 0xA3AAB7)
        static let textTertiary = Color(light: 0x8B92A0, dark: 0x6C7380)

        // Status
        static let success = Color(light: 0x0E9F5E, dark: 0x34D399)
        static let successSoft = Color(light: 0xE3F6EC, dark: 0x0F2E22)
        static let warning = Color(light: 0xD97706, dark: 0xFBBF24)
        static let warningSoft = Color(light: 0xFEF3E2, dark: 0x33260B)
        static let danger = Color(light: 0xDC2626, dark: 0xF87171)
        static let dangerSoft = Color(light: 0xFDE8E8, dark: 0x3A1414)

        // Camera (always dark, independent of appearance)
        static let cameraScrim = Color.black.opacity(0.55)
        static let cameraGuide = Color.white.opacity(0.9)
    }
}

// MARK: - Layout

extension DS {
    /// 4-pt spacing scale.
    enum Spacing {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
    }

    enum Radius {
        static let sm: CGFloat = 8
        static let md: CGFloat = 14
        static let lg: CGFloat = 20
        static let xl: CGFloat = 28
    }

    enum Size {
        static let buttonHeight: CGFloat = 52
        static let iconTile: CGFloat = 44
        static let minTapTarget: CGFloat = 44
        static let shutter: CGFloat = 76
    }
}

// MARK: - Typography

extension DS {
    /// All fonts use Dynamic Type text styles so they scale with user settings.
    enum Typography {
        static let display = Font.system(.largeTitle, design: .rounded).weight(.bold)
        static let title = Font.system(.title2, design: .rounded).weight(.bold)
        static let sectionTitle = Font.system(.title3, design: .rounded).weight(.semibold)
        static let headline = Font.headline
        static let body = Font.body
        static let callout = Font.callout
        static let subheadline = Font.subheadline
        static let caption = Font.caption.weight(.medium)
        static let overline = Font.caption2.weight(.bold)
        static let metric = Font.system(.title3, design: .rounded).weight(.semibold).monospacedDigit()
        static let mono = Font.system(.footnote, design: .monospaced).weight(.medium)
        static let button = Font.system(.body, design: .rounded).weight(.semibold)
    }
}

// MARK: - Motion

extension DS {
    enum Motion {
        /// Press states, toggles, small state changes.
        static let quick = Animation.snappy(duration: 0.18)
        /// Content swaps and layout changes.
        static let standard = Animation.smooth(duration: 0.32)
        /// Elements entering or leaving the screen.
        static let spring = Animation.spring(response: 0.42, dampingFraction: 0.82)
    }
}
