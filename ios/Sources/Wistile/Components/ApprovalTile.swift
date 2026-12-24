import SwiftUI

/// Pending confirmation / human-in-the-loop tile (待确认事项).
/// See `spec/DESIGN_SPEC.md` §3.3. Actions render as `Link`s when the model
/// provides URLs; the tile never renders more than 2 actions, and none on
/// Lock Screen accessories.
public struct ApprovalTile: View {
    public let model: ApprovalTileModel
    public let size: WistileWidgetSize
    public let renderingMode: WistileRenderingMode
    /// Whether the tile applies its size-token padding (default). Set
    /// `false` when the host owns all insets; pair with no
    /// `.contentMarginsDisabled()` if WidgetKit system margins should
    /// provide the inset instead. See `WistileTileContainer`.
    public let usesDefaultPadding: Bool
    /// Explicit replacement padding; takes precedence over
    /// `usesDefaultPadding` when non-nil.
    public let customPadding: EdgeInsets?

    public init(model: ApprovalTileModel, size: WistileWidgetSize = .medium, renderingMode: WistileRenderingMode = .fullColor, usesDefaultPadding: Bool = true, customPadding: EdgeInsets? = nil) {
        self.model = model
        self.size = size
        self.renderingMode = renderingMode
        self.usesDefaultPadding = usesDefaultPadding
        self.customPadding = customPadding
    }

    private var palette: WistilePalette { WistilePalette(mode: renderingMode) }

    private var canShowActions: Bool {
        !size.isAccessory && (model.state.isNormal || model.state.isStale)
    }

    public var body: some View {
        WistileTileContainer(size: size, usesDefaultPadding: usesDefaultPadding, customPadding: customPadding) {
            TileHeader(
                eyebrow: model.eyebrow,
                statusKind: model.effectiveStatusKind,
                palette: palette,
                showsDot: !size.isAccessory,
                meta: (size == .medium || size == .large) ? model.queueChip : nil
            )
            TileStateContainer(state: model.state, size: size, palette: palette, emptyMessage: model.emptyMessage) {
                normalBody
            }
            if !size.isAccessory {
                Spacer(minLength: CGFloat(WistileTokens.Spacing.xxs))
                if canShowActions {
                    footer
                } else if let footer = model.footerLabel() {
                    TileFooterLabel(text: footer, palette: palette)
                }
            }
        }
    }

    @ViewBuilder
    private var footer: some View {
        VStack(alignment: .leading, spacing: CGFloat(WistileTokens.Spacing.sm)) {
            if model.state.isStale, let label = model.footerLabel() {
                TileFooterLabel(text: label, palette: palette)
            }
            switch size {
            case .small:
                TileActionPill(
                    title: model.primaryActionTitle,
                    role: .primary,
                    url: model.primaryURL,
                    palette: palette,
                    fullWidth: true
                )
            case .medium, .large, .accessoryRectangular, .accessoryCircular:
                TileActionRow(
                    secondaryTitle: model.resolvedActionTitles(for: size).count > 1 ? model.secondaryActionTitle : nil,
                    primaryTitle: model.primaryActionTitle,
                    secondaryURL: model.secondaryURL,
                    primaryURL: model.primaryURL,
                    palette: palette
                )
            }
        }
    }

    @ViewBuilder
    private var normalBody: some View {
        switch size {
        case .small:
            VStack(alignment: .leading, spacing: CGFloat(WistileTokens.Spacing.xxs)) {
                Text(model.title)
                    .wistileTextStyle(WistileTokens.Typography.headline)
                    .foregroundStyle(palette.primaryTextColor)
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let subtitle = model.subtitle {
                    Text(subtitle)
                        .wistileTextStyle(WistileTokens.Typography.footnote)
                        .foregroundStyle(palette.tertiaryTextColor)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        case .medium:
            VStack(alignment: .leading, spacing: CGFloat(WistileTokens.Spacing.xs)) {
                Text(model.title)
                    .wistileTextStyle(WistileTokens.Typography.headline)
                    .foregroundStyle(palette.primaryTextColor)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let impact = model.resolvedImpactLabel {
                    Text(impact)
                        .wistileTextStyle(WistileTokens.Typography.body)
                        .foregroundStyle(palette.secondaryTextColor)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        case .large:
            VStack(alignment: .leading, spacing: CGFloat(WistileTokens.Spacing.md)) {
                Text(model.title)
                    .wistileTextStyle(WistileTokens.Typography.title)
                    .foregroundStyle(palette.primaryTextColor)
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let preview = model.resolvedPreview {
                    TilePreviewCard(text: preview, palette: palette, lineLimit: 5)
                }
                if let subtitle = model.subtitle {
                    Text(subtitle)
                        .wistileTextStyle(WistileTokens.Typography.footnote)
                        .foregroundStyle(palette.tertiaryTextColor)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        case .accessoryRectangular:
            Text(model.title)
                .wistileTextStyle(WistileTokens.Typography.headline)
                .foregroundStyle(palette.primaryTextColor)
                .lineLimit(2)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
        case .accessoryCircular:
            Text(model.title)
                .wistileTextStyle(WistileTokens.Typography.headline)
                .foregroundStyle(palette.primaryTextColor)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Previews

#if canImport(PreviewsMacros)
private let approvalPreviewModel = ApprovalTileModel(
    eyebrow: "Approval needed",
    title: "Send release notes to the beta list?",
    subtitle: "To 128 beta testers · 2 attachments",
    impactLabel: "Sends to 128 beta testers with 2 attachments",
    preview: "\"Hi all — v0.1.0 adds summary, task, approval and result widgets. Please try the new Lock Screen sizes and tell us what breaks.\"",
    queueChip: "1 of 3",
    primaryURL: URL(string: "wistile://approvals/1/approve"),
    secondaryURL: URL(string: "wistile://approvals/1/dismiss"),
    updatedAt: Date(timeIntervalSinceNow: -240)
)

#Preview("Approval · Small") {
    ApprovalTile(model: approvalPreviewModel, size: .small)
        .frame(width: 158, height: 158)
        .wistileContainerBackground(.fullColor)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Approval · Medium") {
    ApprovalTile(model: approvalPreviewModel, size: .medium)
        .frame(width: 338, height: 158)
        .wistileContainerBackground(.fullColor)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Approval · Large") {
    ApprovalTile(model: approvalPreviewModel, size: .large)
        .frame(width: 338, height: 354)
        .wistileContainerBackground(.fullColor)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Approval · Large Accented") {
    ApprovalTile(model: approvalPreviewModel, size: .large, renderingMode: .accented)
        .frame(width: 338, height: 354)
        .wistileContainerBackground(.accented)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Approval · Lock Screen") {
    ApprovalTile(
        model: ApprovalTileModel(eyebrow: "Pending", title: approvalPreviewModel.title),
        size: .accessoryRectangular,
        renderingMode: .vibrant
    )
    .frame(width: 172, height: 76)
    .wistileContainerBackground(.vibrant)
    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Approval · Empty") {
    ApprovalTile(
        model: ApprovalTileModel(title: "", state: .empty),
        size: .medium
    )
    .frame(width: 338, height: 158)
    .wistileContainerBackground(.fullColor)
    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Approval · Error") {
    ApprovalTile(
        model: ApprovalTileModel(
            title: "Send release notes?",
            state: .error(message: "Approval blocked", recoveryHint: "Open app to review")
        ),
        size: .medium
    )
    .frame(width: 338, height: 158)
    .wistileContainerBackground(.fullColor)
    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}
#endif
