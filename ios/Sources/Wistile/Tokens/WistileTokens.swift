import SwiftUI

#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// A single RGBA color with components in the 0...1 range.
public struct WistileRGBA: Sendable, Equatable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    /// Parses `#RGB`, `#RRGGBB`, and `#RRGGBBAA` hex strings.
    public init?(hex: String) {
        var value = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("#") { value.removeFirst() }
        let digits: [Character]
        switch value.count {
        case 3:
            digits = value.flatMap { [$0, $0] }
        case 6, 8:
            digits = Array(value)
        default:
            return nil
        }
        func byte(_ high: Character, _ low: Character) -> Double? {
            guard let n = UInt8(String([high, low]), radix: 16) else { return nil }
            return Double(n) / 255.0
        }
        guard let r = byte(digits[0], digits[1]),
              let g = byte(digits[2], digits[3]),
              let b = byte(digits[4], digits[5]) else { return nil }
        let a: Double
        if digits.count == 8 {
            guard let parsed = byte(digits[6], digits[7]) else { return nil }
            a = parsed
        } else {
            a = 1
        }
        self.init(red: r, green: g, blue: b, alpha: a)
    }

    /// Parses CSS-style `rgba(r, g, b, a)` strings used by some token values.
    public init?(rgbaString: String) {
        let trimmed = rgbaString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("rgba("), trimmed.hasSuffix(")") else { return nil }
        let inner = trimmed.dropFirst(5).dropLast()
        let parts = inner.split(separator: ",", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard parts.count == 4,
              let r = Double(parts[0]), let g = Double(parts[1]),
              let b = Double(parts[2]), let a = Double(parts[3]) else { return nil }
        self.init(red: r / 255.0, green: g / 255.0, blue: b / 255.0, alpha: a)
    }

    public var swiftUIColor: Color {
        Color(red: red, green: green, blue: blue, opacity: alpha)
    }

    #if os(iOS)
    var uiColor: UIColor { UIColor(red: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue), alpha: CGFloat(alpha)) }
    #elseif os(macOS)
    var nsColor: NSColor { NSColor(red: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue), alpha: CGFloat(alpha)) }
    #endif
}

/// A semantic color token with light and dark values, mirroring
/// `tokens/wistile.tokens.json` exactly (including the canonical hex /
/// rgba strings).
public struct WistileColorToken: Sendable, Equatable {
    public let lightHex: String
    public let darkHex: String
    public let light: WistileRGBA
    public let dark: WistileRGBA

    public init(lightHex: String, darkHex: String) {
        self.lightHex = lightHex
        self.darkHex = darkHex
        self.light = WistileRGBA(hex: lightHex) ?? WistileRGBA(rgbaString: lightHex) ?? WistileRGBA(red: 0, green: 0, blue: 0)
        self.dark = WistileRGBA(hex: darkHex) ?? WistileRGBA(rgbaString: darkHex) ?? WistileRGBA(red: 1, green: 1, blue: 1)
    }

    /// Appearance-adaptive SwiftUI color.
    public var color: Color {
        #if os(iOS)
        let light = self.light
        let dark = self.dark
        return Color(uiColor: UIColor(dynamicProvider: { trait in
            trait.userInterfaceStyle == .dark ? dark.uiColor : light.uiColor
        }))
        #elseif os(macOS)
        let light = self.light
        let dark = self.dark
        return Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return isDark ? dark.nsColor : light.nsColor
        }))
        #else
        return light.swiftUIColor
        #endif
    }
}

/// A typography token mirroring the `typography` section of the tokens file.
public struct WistileTextStyle: Sendable, Equatable {
    public let size: Double
    /// Numeric weight from the tokens file (400/550/600/650/700).
    public let weight: Int
    public let lineHeight: Double
    public let tracking: Double
    public let dynamicTypeName: String?
    public let usesTabularNumbers: Bool

    public init(size: Double, weight: Int, lineHeight: Double, tracking: Double, dynamicTypeName: String? = nil, usesTabularNumbers: Bool = false) {
        self.size = size
        self.weight = weight
        self.lineHeight = lineHeight
        self.tracking = tracking
        self.dynamicTypeName = dynamicTypeName
        self.usesTabularNumbers = usesTabularNumbers
    }

    public var swiftUIFontWeight: Font.Weight {
        switch weight {
        case ..<500: return .regular
        case ..<600: return .medium
        case ..<700: return .semibold
        default: return .bold
        }
    }

    public var font: Font {
        Font.system(size: CGFloat(size), weight: swiftUIFontWeight)
    }

    /// Copy of this style at a SwiftUI font weight (size, tracking, and
    /// tabular-number behavior preserved), for emphasized variants.
    public func withWeight(_ weight: Font.Weight) -> WistileTextStyle {
        let numericWeight: Int
        if weight == .regular {
            numericWeight = 400
        } else if weight == .medium {
            numericWeight = 500
        } else if weight == .semibold {
            numericWeight = 600
        } else if weight == .bold {
            numericWeight = 700
        } else {
            numericWeight = self.weight
        }
        return WistileTextStyle(
            size: size,
            weight: numericWeight,
            lineHeight: lineHeight,
            tracking: tracking,
            dynamicTypeName: dynamicTypeName,
            usesTabularNumbers: usesTabularNumbers
        )
    }
}

/// Conditional `.monospacedDigit()` used by `View.wistileTextStyle(_:)`.
private struct WistileTabularNumbersModifier: ViewModifier {
    let enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            AnyView(content.monospacedDigit())
        } else {
            AnyView(content)
        }
    }
}

extension View {
    /// Applies a `WistileTextStyle` token to a view (typically `Text`):
    /// font, `tracking`, and tabular numbers where the token declares
    /// them. Use this instead of `.font(token.font)` alone so the
    /// token's `tracking` is actually rendered.
    public func wistileTextStyle(_ style: WistileTextStyle) -> some View {
        self.font(style.font)
            .tracking(CGFloat(style.tracking))
            .modifier(WistileTabularNumbersModifier(enabled: style.usesTabularNumbers))
    }
}

/// Strict Swift implementation of `tokens/wistile.tokens.json` (v0.1.0).
public enum WistileTokens {

    public enum Surface {
        public static let canvas = WistileColorToken(lightHex: "#FFFFFF", darkHex: "#161618")
        public static let subtle = WistileColorToken(lightHex: "#F4F4F6", darkHex: "#232327")
        public static let hairline = WistileColorToken(lightHex: "rgba(20, 20, 22, 0.08)", darkHex: "rgba(255, 255, 255, 0.10)")
    }

    public enum Text {
        public static let primary = WistileColorToken(lightHex: "#111113", darkHex: "#F4F4F5")
        public static let secondary = WistileColorToken(lightHex: "#3F3F46", darkHex: "#C4C4CC")
        public static let tertiary = WistileColorToken(lightHex: "#6B6B73", darkHex: "#8E8E98")
        public static let muted = WistileColorToken(lightHex: "#8A8A93", darkHex: "#6E6E78")
    }

    public enum Action {
        public static let primaryBackground = WistileColorToken(lightHex: "#18181B", darkHex: "#F4F4F5")
        public static let primaryForeground = WistileColorToken(lightHex: "#FFFFFF", darkHex: "#111113")
        public static let secondaryBackground = WistileColorToken(lightHex: "#F1F1F3", darkHex: "#27272B")
        public static let secondaryForeground = WistileColorToken(lightHex: "#27272A", darkHex: "#E4E4E7")
    }

    public enum Status {
        public static let summary = WistileColorToken(lightHex: "#FF7A1A", darkHex: "#FF8C38")
        public static let running = WistileColorToken(lightHex: "#2563EB", darkHex: "#60A5FA")
        public static let pending = WistileColorToken(lightHex: "#D97706", darkHex: "#FBBF24")
        public static let success = WistileColorToken(lightHex: "#16A34A", darkHex: "#4ADE80")
        public static let error = WistileColorToken(lightHex: "#DC2626", darkHex: "#F87171")
    }

    public enum Track {
        public static let progress = WistileColorToken(lightHex: "#ECECF0", darkHex: "#2C2C32")
    }

    public enum Typography {
        public static let eyebrow = WistileTextStyle(size: 11, weight: 600, lineHeight: 14, tracking: 0.2, dynamicTypeName: "caption2")
        public static let footnote = WistileTextStyle(size: 11, weight: 400, lineHeight: 14, tracking: 0, dynamicTypeName: "caption2")
        public static let chip = WistileTextStyle(size: 11, weight: 550, lineHeight: 14, tracking: 0, dynamicTypeName: "caption2")
        public static let body = WistileTextStyle(size: 13, weight: 400, lineHeight: 18.5, tracking: 0, dynamicTypeName: "footnote")
        public static let headline = WistileTextStyle(size: 15, weight: 650, lineHeight: 20, tracking: -0.25, dynamicTypeName: "subheadline")
        public static let title = WistileTextStyle(size: 17, weight: 650, lineHeight: 22, tracking: -0.35, dynamicTypeName: "headline")
        public static let metricSmall = WistileTextStyle(size: 22, weight: 650, lineHeight: 26, tracking: -0.5, usesTabularNumbers: true)
        public static let metricLarge = WistileTextStyle(size: 28, weight: 700, lineHeight: 32, tracking: -0.7, usesTabularNumbers: true)
    }

    public enum Spacing {
        public static let xxs: Double = 4
        public static let xs: Double = 6
        public static let sm: Double = 8
        public static let md: Double = 12
        public static let lg: Double = 16
        public static let xl: Double = 20

        // widgetPadding
        public static let widgetPaddingSmall: Double = 14
        public static let widgetPaddingMediumHorizontal: Double = 18
        public static let widgetPaddingMediumVertical: Double = 16
        public static let widgetPaddingLargeHorizontal: Double = 18
        public static let widgetPaddingLargeVertical: Double = 18
    }

    public enum Radius {
        public static let badge: Double = 6
        public static let button: Double = 10
        public static let innerCard: Double = 14
        /// Reference outer radius; on iOS rely on system `ContainerRelativeShape`.
        public static let widgetOuter: Double = 24
        public static let pill: Double = 999
    }

    public enum Component {
        public static let statusDotSize: Double = 7
        public static let indexBadgeSize: Double = 18
        public static let stepIndicatorSize: Double = 16
        public static let stepIndicatorStroke: Double = 1.5
        public static let progressBarHeight: Double = 6
        public static let progressBarLockScreenHeight: Double = 4
        public static let chipHeight: Double = 22
        public static let chipPaddingHorizontal: Double = 8
        public static let buttonHeight: Double = 32
        public static let buttonMinTapTarget: Double = 32
    }
}
