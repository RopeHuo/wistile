import SwiftUI

#if canImport(WidgetKit)
import WidgetKit
#endif

/// Colors resolved for a `WistileRenderingMode`, implementing the rendering
/// matrix in `spec/DESIGN_SPEC.md` §4 (`tokens/wistile.tokens.json`
/// `renderingMode` rules).
public struct WistilePalette: Sendable, Equatable {
    public let mode: WistileRenderingMode

    public init(mode: WistileRenderingMode) {
        self.mode = mode
    }

    public var isFullColor: Bool { mode == .fullColor }

    /// Outer surface painted inside the widget container. Non-Full-Color
    /// modes stay transparent so the system Tint / Liquid Glass / Lock
    /// Screen material supplied by WidgetKit shows through.
    public var canvasColor: Color {
        switch mode {
        case .fullColor: return WistileTokens.Surface.canvas.color
        case .accented: return Color.clear
        case .clear: return Color.clear
        case .vibrant: return Color.clear
        }
    }

    /// Primary text color. Only Full Color uses the `text.primary` token;
    /// Accented (Tinted), Clear (Liquid Glass), and Vibrant (Lock Screen)
    /// return `Color.primary` so WidgetKit automatically adapts contrast
    /// against dark wallpapers and the Lock Screen material instead
    /// of a fixed light/dark token fighting the system background.
    public var primaryTextColor: Color {
        switch mode {
        case .fullColor: return WistileTokens.Text.primary.color
        case .accented, .clear, .vibrant: return Color.primary
        }
    }

    /// Whether `primaryTextColor` is the system-adaptive `Color.primary`
    /// (every mode except Full Color).
    public var usesSystemPrimaryTextColor: Bool {
        mode != .fullColor
    }

    public var secondaryTextColor: Color {
        switch mode {
        case .fullColor: return WistileTokens.Text.secondary.color
        case .accented: return primaryTextColor.opacity(mode.secondaryTextOpacity)
        case .clear: return primaryTextColor.opacity(mode.secondaryTextOpacity)
        case .vibrant: return Color.secondary
        }
    }

    public var tertiaryTextColor: Color {
        switch mode {
        case .fullColor: return WistileTokens.Text.tertiary.color
        case .accented: return primaryTextColor.opacity(0.72)
        case .clear: return primaryTextColor.opacity(0.78)
        case .vibrant: return Color.secondary
        }
    }

    public var mutedTextColor: Color {
        switch mode {
        case .fullColor: return WistileTokens.Text.muted.color
        case .accented: return primaryTextColor.opacity(mode.mutedTextOpacity)
        case .clear: return primaryTextColor.opacity(mode.mutedTextOpacity)
        case .vibrant: return Color.secondary
        }
    }

    /// Semantic status color in Full Color; primary foreground elsewhere
    /// (accented slots are additionally marked `.widgetAccentable()`).
    public func statusColor(for kind: WistileStatusKind) -> Color {
        guard mode.usesSemanticStatusColors else { return primaryTextColor }
        return kind.colorToken.color
    }

    /// Progress-bar fill.
    public func progressColor(for kind: WistileStatusKind = .running) -> Color {
        statusColor(for: kind)
    }

    /// Progress-bar track.
    public var progressTrackColor: Color {
        switch mode {
        case .fullColor: return WistileTokens.Track.progress.color
        default: return primaryTextColor.opacity(mode.trackOpacity)
        }
    }

    /// Enclosed quote/preview card fill. Opaque subtle fill only in Full
    /// Color; translucent fills (no opaque nested fills) elsewhere.
    public var innerSurfaceColor: Color {
        switch mode {
        case .fullColor: return WistileTokens.Surface.subtle.color
        case .accented: return primaryTextColor.opacity(0.10)
        case .clear: return Color(red: 1, green: 1, blue: 1, opacity: 0.12)
        case .vibrant: return primaryTextColor.opacity(0.12)
        }
    }

    public var hairlineColor: Color {
        switch mode {
        case .clear: return Color(red: 1, green: 1, blue: 1, opacity: 0.35)
        default: return WistileTokens.Surface.hairline.color
        }
    }

    public var primaryButtonBackground: Color {
        switch mode {
        case .fullColor: return WistileTokens.Action.primaryBackground.color
        case .accented: return primaryTextColor.opacity(0.16)
        case .clear: return Color(red: 1, green: 1, blue: 1, opacity: 0.18)
        case .vibrant: return WistileTokens.Action.primaryBackground.color
        }
    }

    public var primaryButtonForeground: Color {
        switch mode {
        case .accented, .clear: return primaryTextColor
        default: return WistileTokens.Action.primaryForeground.color
        }
    }

    public var secondaryButtonBackground: Color {
        switch mode {
        case .fullColor: return WistileTokens.Action.secondaryBackground.color
        case .accented: return primaryTextColor.opacity(0.08)
        case .clear: return Color(red: 1, green: 1, blue: 1, opacity: 0.10)
        case .vibrant: return WistileTokens.Action.secondaryBackground.color
        }
    }

    public var secondaryButtonForeground: Color {
        switch mode {
        case .fullColor: return WistileTokens.Action.secondaryForeground.color
        default: return primaryTextColor
        }
    }
}

/// Tile surface for a rendering mode. Developers normally apply this via
/// `View.wistileContainerBackground(_:)` at the widget root; the tile
/// components themselves stay container-agnostic so they preview cleanly.
///
/// - `fullColor`: solid `surface.canvas`.
/// - `accented` (iOS 18+ Tinted): transparent — the system tinted material
///   is the background.
/// - `clear` (iOS 26+ Liquid Glass): transparent outer surface so the
///   system glass shows through; inner cards use translucent fills.
/// - `vibrant`: transparent — the system Lock Screen material shows through.
public struct WistileSurface: View {
    public let mode: WistileRenderingMode

    public init(mode: WistileRenderingMode = .fullColor) {
        self.mode = mode
    }

    public var body: some View {
        Rectangle()
            .fill(WistilePalette(mode: mode).canvasColor)
    }
}

extension View {
    /// Marks accentable slots (status dot, progress fill, primary action,
    /// metric) in Tinted mode on iOS 18+; a no-op everywhere else.
    func wistileAccentable(_ apply: Bool) -> AnyView {
        guard apply else { return AnyView(self) }
        #if os(iOS)
        if #available(iOS 18.0, *) {
            return AnyView(self.widgetAccentable(true))
        }
        #endif
        return AnyView(self)
    }

    /// Clear / Liquid Glass chrome for a primary pill: a hairline stroke
    /// over the palette's translucent fill (the caller applies the fill
    /// as its background). This deliberately avoids the system glass
    /// button style, which is unavailable in the iOS 18 SDK and invalid
    /// on non-Button views (the pills render `Text`/`Link` labels), and
    /// instead composes the same look from a translucent fill + stroke
    /// that builds on every supported SDK.
    func wistileClearGlass(if apply: Bool, palette: WistilePalette) -> AnyView {
        guard apply else { return AnyView(self) }
        return AnyView(
            self.overlay {
                RoundedRectangle(cornerRadius: CGFloat(WistileTokens.Radius.button), style: .continuous)
                    .strokeBorder(palette.hairlineColor, lineWidth: 1)
            }
        )
    }
}

extension View {
    /// Applies the correct WidgetKit container background for a rendering
    /// mode at the widget root (iOS 17+ `.containerBackground`, guarded so
    /// the package also builds and previews cleanly on macOS).
    ///
    /// ```swift
    /// SummaryTile(model: model, size: .small)
    ///     .wistileContainerBackground(.fullColor)
    /// ```
    public func wistileContainerBackground(_ mode: WistileRenderingMode = .fullColor) -> some View {
        #if os(iOS)
        if #available(iOS 17.0, *) {
            return AnyView(
                self.containerBackground(for: .widget) {
                    WistileSurface(mode: mode)
                }
            )
        }
        #endif
        return AnyView(self.background(WistileSurface(mode: mode)))
    }
}
