import Foundation

/// Widget size families, mirroring `sizeClass.ios` in
/// `tokens/wistile.tokens.json`.
public enum WistileWidgetSize: String, Sendable, Equatable, CaseIterable {
    case small
    case medium
    case large
    case accessoryRectangular
    case accessoryCircular

    /// Reference width in points (WidgetKit families / Lock Screen accessories).
    public var width: Double {
        switch self {
        case .small: return 158
        case .medium, .large: return 338
        case .accessoryRectangular: return 172
        case .accessoryCircular: return 72
        }
    }

    public var height: Double {
        switch self {
        case .small, .medium: return 158
        case .large: return 354
        case .accessoryRectangular: return 76
        case .accessoryCircular: return 72
        }
    }

    /// Maximum list bullets/items rendered at this size (Small and Lock
    /// Screen accessory sizes never render bullet lists).
    public var maxBullets: Int {
        switch self {
        case .small, .accessoryRectangular, .accessoryCircular: return 0
        case .medium: return 2
        case .large: return 4
        }
    }

    /// Maximum action controls rendered at this size.
    public var maxActions: Int {
        switch self {
        case .small: return 1
        case .medium, .large: return 2
        case .accessoryRectangular, .accessoryCircular: return 0
        }
    }

    /// Maximum total text lines for Lock Screen accessories (0 elsewhere).
    public var accessoryMaxLines: Int {
        switch self {
        case .accessoryRectangular: return 3
        case .accessoryCircular: return 2
        default: return 0
        }
    }

    public var isAccessory: Bool {
        self == .accessoryRectangular || self == .accessoryCircular
    }

    /// Horizontal inner padding from `spacing.widgetPadding`. Accessory
    /// sizes have no token entry and use a compact inset instead.
    public var horizontalPadding: Double {
        switch self {
        case .small: return WistileTokens.Spacing.widgetPaddingSmall
        case .medium: return WistileTokens.Spacing.widgetPaddingMediumHorizontal
        case .large: return WistileTokens.Spacing.widgetPaddingLargeHorizontal
        case .accessoryRectangular: return 12
        case .accessoryCircular: return 8
        }
    }

    public var verticalPadding: Double {
        switch self {
        case .small: return WistileTokens.Spacing.widgetPaddingSmall
        case .medium: return WistileTokens.Spacing.widgetPaddingMediumVertical
        case .large: return WistileTokens.Spacing.widgetPaddingLargeVertical
        case .accessoryRectangular: return 8
        case .accessoryCircular: return 8
        }
    }

    /// Items clamped to this size's bullet budget.
    public func clampedItems<T>(_ items: [T]) -> [T] {
        Array(items.prefix(maxBullets))
    }
}

/// System widget rendering modes (`renderingMode` in the tokens file and
/// §4 of `spec/DESIGN_SPEC.md`).
public enum WistileRenderingMode: String, Sendable, Equatable, CaseIterable {
    /// Full Color (`systemSmall`/`systemMedium`/`systemLarge` default).
    case fullColor
    /// Tinted / Accented (iOS 18+).
    case accented
    /// Clear UI / Liquid Glass (iOS 26+ progressive enhancement).
    case clear
    /// Vibrant monochrome (Lock Screen / StandBy).
    case vibrant

    /// Whether semantic status colors (summary/running/pending/success/error)
    /// are used. Only Full Color keeps them.
    public var usesSemanticStatusColors: Bool {
        self == .fullColor
    }

    /// Solid action-button fills (Full Color only).
    public var usesSolidActionFill: Bool {
        self == .fullColor
    }

    /// Opaque inner fills on quote/preview cards. False for accented,
    /// clear, and vibrant per the rendering-mode matrix.
    public var usesInnerSolidFills: Bool {
        self == .fullColor
    }

    /// Token `renderingMode.accented.secondaryOpacity`.
    public var secondaryOpacity: Double {
        switch self {
        case .accented: return 0.72
        default: return 1
        }
    }

    /// Token `renderingMode.accented.trackOpacity`.
    public var trackOpacity: Double {
        switch self {
        case .accented: return 0.28
        case .clear: return 0.25
        case .vibrant: return 0.28
        case .fullColor: return 1
        }
    }

    /// Primary-text opacity for secondary text in non-Full-Color modes
    /// (DESIGN_SPEC §4: accented 0.78, clear 0.85).
    public var secondaryTextOpacity: Double {
        switch self {
        case .fullColor, .vibrant: return 1
        case .accented: return 0.78
        case .clear: return 0.85
        }
    }

    /// Primary-text opacity for muted text in non-Full-Color modes
    /// (DESIGN_SPEC §4: accented 0.62, clear 0.68).
    public var mutedTextOpacity: Double {
        switch self {
        case .fullColor, .vibrant: return 1
        case .accented: return 0.62
        case .clear: return 0.68
        }
    }

    /// Progress-bar height in points (4pt on Lock Screen / vibrant).
    public var progressBarHeight: Double {
        switch self {
        case .vibrant: return WistileTokens.Component.progressBarLockScreenHeight
        default: return WistileTokens.Component.progressBarHeight
        }
    }

    /// Whether accentable slots (`statusDot`, `progressBarFill`,
    /// `primaryAction`, `metric`) should use `.widgetAccentable()` (iOS 18+).
    public var usesWidgetAccentable: Bool {
        self == .accented
    }
}

/// Semantic status kinds behind the colored header dot.
public enum WistileStatusKind: String, Sendable, Equatable, CaseIterable {
    case summary
    case running
    case pending
    case success
    case error

    /// The `status.*` token for this kind.
    public var colorToken: WistileColorToken {
        switch self {
        case .summary: return WistileTokens.Status.summary
        case .running: return WistileTokens.Status.running
        case .pending: return WistileTokens.Status.pending
        case .success: return WistileTokens.Status.success
        case .error: return WistileTokens.Status.error
        }
    }
}

/// Shared content state for every tile (DESIGN_SPEC §5).
public enum WistileTileState: Sendable, Equatable {
    case normal
    case empty
    /// Data exists but is older than the developer's freshness threshold.
    case stale
    case error(message: String, recoveryHint: String? = nil)

    public var isNormal: Bool { self == .normal }
    public var isEmpty: Bool { self == .empty }
    public var isStale: Bool { self == .stale }
    public var isError: Bool {
        if case .error = self { return true }
        return false
    }

    public var errorMessage: String? {
        if case .error(let message, _) = self { return message }
        return nil
    }

    public var errorRecoveryHint: String? {
        if case .error(_, let hint) = self { return hint }
        return nil
    }
}

/// Deterministic, locale-independent relative-time labels used in tile
/// footers ("Updated 2m ago", "Stale · 2h ago").
public enum WistileTimeLabel {
    /// `just now`, `2m ago`, `3h ago`, `2d ago` (future dates clamp to `just now`).
    public static func relative(_ date: Date, now: Date) -> String {
        let seconds = max(0, Int(now.timeIntervalSince(date)))
        if seconds < 60 { return "just now" }
        let minutes = seconds / 60
        if minutes < 60 { return "\(minutes)m ago" }
        let hours = minutes / 60
        if hours < 24 { return "\(hours)h ago" }
        return "\(hours / 24)d ago"
    }

    public static func updatedLabel(updatedAt: Date?, now: Date = Date()) -> String? {
        guard let updatedAt else { return nil }
        return "Updated \(relative(updatedAt, now: now))"
    }

    public static func staleLabel(updatedAt: Date?, now: Date = Date()) -> String {
        guard let updatedAt else { return "Stale" }
        return "Stale · \(relative(updatedAt, now: now))"
    }

    /// A date is stale when explicitly marked `.stale`, or when older than
    /// `threshold` seconds relative to `now`.
    public static func isStale(state: WistileTileState, updatedAt: Date?, threshold: TimeInterval, now: Date = Date()) -> Bool {
        if state.isStale { return true }
        guard let updatedAt, threshold > 0 else { return false }
        return now.timeIntervalSince(updatedAt) > threshold
    }
}
