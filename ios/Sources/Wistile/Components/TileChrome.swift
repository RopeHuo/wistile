import SwiftUI

// MARK: - Shared tile scaffold

/// Three-zone tile skeleton (header / body / pinned footer) shared by all
/// four Wistile components. Inner padding follows `size` by default.
///
/// Padding is configurable to avoid double padding with WidgetKit's own
/// default content margins: when the widget root applies
/// `.contentMarginsDisabled()` (recommended — see README), the size
/// padding below is the only inset. Set `usesDefaultPadding = false` to
/// drop it entirely (the host then owns all insets), or pass
/// `customPadding` to replace it with explicit `EdgeInsets`. A non-nil
/// `customPadding` takes precedence over `usesDefaultPadding`.
struct WistileTileContainer<Content: View>: View {
    let size: WistileWidgetSize
    var usesDefaultPadding: Bool = true
    var customPadding: EdgeInsets? = nil
    @ViewBuilder let content: () -> Content

    var body: some View {
        paddedContent
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private var paddedContent: some View {
        if let customPadding {
            stacked.padding(customPadding)
        } else if usesDefaultPadding {
            stacked
                .padding(.horizontal, CGFloat(size.horizontalPadding))
                .padding(.vertical, CGFloat(size.verticalPadding))
        } else {
            stacked
        }
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: CGFloat(WistileTokens.Spacing.md)) {
            content()
        }
    }
}

/// Renders the empty/error bodies for a tile state, otherwise the normal
/// `content`. Placeholder (redacted) rendering is inherited from SwiftUI:
/// every slot keeps its line limit, so spacing never collapses.
struct TileStateContainer<Content: View>: View {
    let state: WistileTileState
    let size: WistileWidgetSize
    let palette: WistilePalette
    let emptyMessage: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        switch state {
        case .empty:
            Text(emptyMessage)
                .wistileTextStyle(WistileTokens.Typography.body)
                .foregroundStyle(palette.tertiaryTextColor)
                .lineLimit(size.isAccessory ? 2 : 2)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
        case .error(let message, let recoveryHint):
            VStack(alignment: .leading, spacing: CGFloat(WistileTokens.Spacing.xxs)) {
                Text(message)
                    .wistileTextStyle(WistileTokens.Typography.headline)
                    .foregroundStyle(palette.primaryTextColor)
                    .lineLimit(size == .small ? 2 : 1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let recoveryHint {
                    Text(recoveryHint)
                        .wistileTextStyle(WistileTokens.Typography.footnote)
                        .foregroundStyle(palette.tertiaryTextColor)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        case .normal, .stale:
            content()
        }
    }
}

// MARK: - Header

struct TileHeader: View {
    let eyebrow: String
    let statusKind: WistileStatusKind
    let palette: WistilePalette
    let showsDot: Bool
    /// Right-side meta text; rendered as a chip unless `metaIsChip == false`.
    var meta: String? = nil
    var metaIsChip: Bool = true
    /// Tabular metric emphasis for non-chip meta (e.g. task percentage).
    var metaEmphasized: Bool = false

    var body: some View {
        HStack(spacing: CGFloat(WistileTokens.Spacing.sm)) {
            if showsDot {
                Circle()
                    .fill(palette.statusColor(for: statusKind))
                    .frame(width: CGFloat(WistileTokens.Component.statusDotSize), height: CGFloat(WistileTokens.Component.statusDotSize))
                    .wistileAccentable(palette.mode.usesWidgetAccentable)
            }
            Text(eyebrow)
                .wistileTextStyle(WistileTokens.Typography.eyebrow)
                .foregroundStyle(metaEmphasized ? palette.primaryTextColor : palette.tertiaryTextColor)
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: CGFloat(WistileTokens.Spacing.md))
            if let meta {
                if metaIsChip {
                    WistileChip(text: meta, palette: palette)
                } else {
                    Text(meta)
                        .wistileTextStyle(metaEmphasized ? WistileTokens.Typography.body.withWeight(.semibold) : WistileTokens.Typography.footnote)
                        .foregroundStyle(metaEmphasized ? palette.primaryTextColor : palette.tertiaryTextColor)
                        .monospacedDigit()
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct WistileChip: View {
    let text: String
    let palette: WistilePalette

    var body: some View {
        Text(text)
            .wistileTextStyle(WistileTokens.Typography.chip)
            .foregroundStyle(palette.secondaryTextColor)
            .monospacedDigit()
            .lineLimit(1)
            .truncationMode(.tail)
            .padding(.horizontal, CGFloat(WistileTokens.Component.chipPaddingHorizontal))
            .frame(height: CGFloat(WistileTokens.Component.chipHeight))
            .background(palette.innerSurfaceColor)
            .clipShape(RoundedRectangle(cornerRadius: CGFloat(WistileTokens.Radius.badge), style: .continuous))
    }
}

// MARK: - Footer timestamp

struct TileFooterLabel: View {
    let text: String
    let palette: WistilePalette

    var body: some View {
        Text(text)
            .wistileTextStyle(WistileTokens.Typography.footnote)
            .foregroundStyle(palette.mutedTextColor)
            .monospacedDigit()
            .lineLimit(1)
            .truncationMode(.tail)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Enclosed preview / quote card

struct TilePreviewCard: View {
    let text: String
    let palette: WistilePalette
    let lineLimit: Int

    var body: some View {
        Text(text)
            .wistileTextStyle(WistileTokens.Typography.body)
            .foregroundStyle(palette.secondaryTextColor)
            .lineLimit(lineLimit)
            .truncationMode(.tail)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(CGFloat(WistileTokens.Spacing.md))
            .background(palette.innerSurfaceColor)
            .clipShape(RoundedRectangle(cornerRadius: CGFloat(WistileTokens.Radius.innerCard), style: .continuous))
            .overlay {
                if !palette.mode.usesInnerSolidFills {
                    RoundedRectangle(cornerRadius: CGFloat(WistileTokens.Radius.innerCard), style: .continuous)
                        .strokeBorder(palette.hairlineColor, lineWidth: 1)
                }
            }
    }
}

// MARK: - Progress bar

struct TileProgressBar: View {
    let progress: Double
    let palette: WistilePalette
    let height: Double

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(palette.progressTrackColor)
                Capsule()
                    .fill(palette.progressColor())
                    .frame(width: geometry.size.width * min(1, max(0, progress)))
                    .wistileAccentable(palette.mode.usesWidgetAccentable)
            }
        }
        .frame(height: CGFloat(height))
        .frame(maxWidth: .infinity)
        .accessibilityValue(Text("\(Int((min(1, max(0, progress)) * 100).rounded()))%"))
    }
}

// MARK: - Numbered badge

struct TileIndexBadge: View {
    let index: Int
    let palette: WistilePalette

    var body: some View {
        Text("\(index + 1)")
            .wistileTextStyle(WistileTokens.Typography.chip)
            .foregroundStyle(palette.secondaryTextColor)
            .monospacedDigit()
            .lineLimit(1)
            .truncationMode(.tail)
            .frame(width: CGFloat(WistileTokens.Component.indexBadgeSize), height: CGFloat(WistileTokens.Component.indexBadgeSize))
            .background(palette.innerSurfaceColor)
            .clipShape(RoundedRectangle(cornerRadius: CGFloat(WistileTokens.Radius.badge), style: .continuous))
    }
}

// MARK: - Step indicator (TaskProgressTile Large checklist)

struct TileStepIndicator: View {
    let stepState: WistileStepState
    let palette: WistilePalette

    var body: some View {
        ZStack {
            switch stepState {
            case .done:
                Circle()
                    .fill(palette.statusColor(for: .success))
                    .frame(width: CGFloat(WistileTokens.Component.stepIndicatorSize), height: CGFloat(WistileTokens.Component.stepIndicatorSize))
                Image(systemName: "checkmark")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(checkColor)
            case .active:
                Circle()
                    .strokeBorder(palette.statusColor(for: .running), lineWidth: CGFloat(WistileTokens.Component.stepIndicatorStroke))
                    .frame(width: CGFloat(WistileTokens.Component.stepIndicatorSize), height: CGFloat(WistileTokens.Component.stepIndicatorSize))
                Circle()
                    .fill(palette.statusColor(for: .running))
                    .frame(width: 5, height: 5)
            case .pending:
                Circle()
                    .strokeBorder(palette.tertiaryTextColor, lineWidth: CGFloat(WistileTokens.Component.stepIndicatorStroke))
                    .frame(width: CGFloat(WistileTokens.Component.stepIndicatorSize), height: CGFloat(WistileTokens.Component.stepIndicatorSize))
            }
        }
        .frame(width: CGFloat(WistileTokens.Component.stepIndicatorSize), height: CGFloat(WistileTokens.Component.stepIndicatorSize))
    }

    private var checkColor: Color {
        palette.isFullColor ? Color.white : WistileTokens.Surface.canvas.color
    }
}

// MARK: - Action pill

enum TileActionRole {
    case primary
    case secondary
}

/// A 32pt action pill. Renders a WidgetKit-safe `Link` when a URL is
/// provided, otherwise a visual affordance with identical chrome.
struct TileActionPill: View {
    let title: String
    let role: TileActionRole
    let url: URL?
    let palette: WistilePalette
    var fullWidth: Bool = false

    private var background: Color {
        role == .primary ? palette.primaryButtonBackground : palette.secondaryButtonBackground
    }

    private var foreground: Color {
        role == .primary ? palette.primaryButtonForeground : palette.secondaryButtonForeground
    }

    var body: some View {
        Group {
            if let url {
                Link(destination: url) { label }
            } else {
                label
            }
        }
    }

    private var label: some View {
        Text(title)
            .font(.system(.subheadline, design: .default).weight(.semibold))
            .foregroundStyle(foreground)
            .lineLimit(1)
            .truncationMode(.tail)
            .padding(.horizontal, CGFloat(WistileTokens.Spacing.md))
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .frame(height: CGFloat(WistileTokens.Component.buttonHeight))
            // In Clear mode `background` is the palette's translucent
            // glass fill; `wistileClearGlass` adds its hairline stroke.
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: CGFloat(WistileTokens.Radius.button), style: .continuous))
            .wistileAccentable(role == .primary && palette.mode.usesWidgetAccentable)
            .wistileClearGlass(if: role == .primary && palette.mode == .clear, palette: palette)
    }
}

/// Convenience for the standard footer action row (secondary left, primary
/// right, equal width) used by Approval (Medium/Large) and Result (Large).
struct TileActionRow: View {
    let secondaryTitle: String?
    let primaryTitle: String
    let secondaryURL: URL?
    let primaryURL: URL?
    let palette: WistilePalette

    var body: some View {
        HStack(spacing: CGFloat(WistileTokens.Spacing.sm)) {
            if let secondaryTitle {
                TileActionPill(title: secondaryTitle, role: .secondary, url: secondaryURL, palette: palette, fullWidth: true)
            }
            TileActionPill(title: primaryTitle, role: .primary, url: primaryURL, palette: palette, fullWidth: true)
        }
        .frame(maxWidth: .infinity)
    }
}
