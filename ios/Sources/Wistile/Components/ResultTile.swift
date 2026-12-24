import SwiftUI

/// Generated result / output preview tile (生成结果). See
/// `spec/DESIGN_SPEC.md` §3.4. Actions render as `Link`s when the model
/// provides URLs; otherwise they are visual affordances.
public struct ResultTile: View {
    public let model: ResultTileModel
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

    public init(model: ResultTileModel, size: WistileWidgetSize = .medium, renderingMode: WistileRenderingMode = .fullColor, usesDefaultPadding: Bool = true, customPadding: EdgeInsets? = nil) {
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
                meta: (size == .medium || size == .large) ? model.artifactTypeChip : nil
            )
            TileStateContainer(state: model.state, size: size, palette: palette, emptyMessage: model.emptyMessage) {
                normalBody
            }
            if !size.isAccessory {
                Spacer(minLength: CGFloat(WistileTokens.Spacing.xxs))
                footer
            }
        }
    }

    @ViewBuilder
    private var footer: some View {
        if canShowActions {
            switch size {
            case .small:
                HStack(spacing: CGFloat(WistileTokens.Spacing.sm)) {
                    if let label = model.footerLabel() {
                        inlineTimestamp(label)
                    }
                    Spacer(minLength: CGFloat(WistileTokens.Spacing.sm))
                    TileActionPill(title: model.primaryActionTitle, role: .primary, url: model.primaryURL, palette: palette)
                }
            case .medium, .large:
                HStack(spacing: CGFloat(WistileTokens.Spacing.sm)) {
                    if let label = model.footerLabel() {
                        inlineTimestamp(label)
                    }
                    Spacer(minLength: CGFloat(WistileTokens.Spacing.sm))
                    if let secondary = model.secondaryActionTitle {
                        TileActionPill(title: secondary, role: .secondary, url: model.secondaryURL, palette: palette)
                    }
                    TileActionPill(title: model.primaryActionTitle, role: .primary, url: model.primaryURL, palette: palette)
                }
            case .accessoryRectangular, .accessoryCircular:
                EmptyView()
            }
        } else if let label = model.footerLabel() {
            TileFooterLabel(text: label, palette: palette)
        }
    }

    private func inlineTimestamp(_ label: String) -> some View {
        Text(label)
            .wistileTextStyle(WistileTokens.Typography.footnote)
            .foregroundStyle(palette.mutedTextColor)
            .monospacedDigit()
            .lineLimit(1)
            .truncationMode(.tail)
    }

    @ViewBuilder
    private var normalBody: some View {
        switch size {
        case .small:
            VStack(alignment: .leading, spacing: CGFloat(WistileTokens.Spacing.xs)) {
                Text(model.title)
                    .wistileTextStyle(WistileTokens.Typography.headline)
                    .foregroundStyle(palette.primaryTextColor)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let preview = model.preview {
                    Text(preview)
                        .wistileTextStyle(WistileTokens.Typography.body)
                        .foregroundStyle(palette.secondaryTextColor)
                        .lineLimit(2)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        case .medium:
            if let preview = model.preview {
                TilePreviewCard(text: preview, palette: palette, lineLimit: 2)
            } else {
                Text(model.title)
                    .wistileTextStyle(WistileTokens.Typography.headline)
                    .foregroundStyle(palette.primaryTextColor)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        case .large:
            VStack(alignment: .leading, spacing: CGFloat(WistileTokens.Spacing.md)) {
                Text(model.title)
                    .wistileTextStyle(WistileTokens.Typography.title)
                    .foregroundStyle(palette.primaryTextColor)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let preview = model.preview {
                    TilePreviewCard(text: preview, palette: palette, lineLimit: 6)
                }
            }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: CGFloat(WistileTokens.Spacing.xxs)) {
                Text(model.title)
                    .wistileTextStyle(WistileTokens.Typography.headline)
                    .foregroundStyle(palette.primaryTextColor)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let preview = model.preview {
                    Text(preview)
                        .wistileTextStyle(WistileTokens.Typography.body)
                        .foregroundStyle(palette.secondaryTextColor)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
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
private let resultPreviewModel = ResultTileModel(
    eyebrow: "Draft ready",
    title: "Reply to the design review thread",
    preview: "Thanks for the detailed feedback — we've adopted the tighter spacing scale and refreshed the Lock Screen previews for the next build.",
    artifactTypeChip: "Draft",
    primaryURL: URL(string: "wistile://results/42/open"),
    secondaryURL: URL(string: "wistile://results/42/copy"),
    updatedAt: Date(timeIntervalSinceNow: -180)
)

#Preview("Result · Small") {
    ResultTile(model: resultPreviewModel, size: .small)
        .frame(width: 158, height: 158)
        .wistileContainerBackground(.fullColor)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Result · Medium") {
    ResultTile(model: resultPreviewModel, size: .medium)
        .frame(width: 338, height: 158)
        .wistileContainerBackground(.fullColor)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Result · Large") {
    ResultTile(model: resultPreviewModel, size: .large)
        .frame(width: 338, height: 354)
        .wistileContainerBackground(.fullColor)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Result · Medium Clear") {
    ResultTile(model: resultPreviewModel, size: .medium, renderingMode: .clear)
        .frame(width: 338, height: 158)
        .wistileContainerBackground(.clear)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Result · Lock Screen") {
    ResultTile(
        model: ResultTileModel(eyebrow: "Ready", title: resultPreviewModel.title, preview: resultPreviewModel.preview),
        size: .accessoryRectangular,
        renderingMode: .vibrant
    )
    .frame(width: 172, height: 76)
    .wistileContainerBackground(.vibrant)
    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Result · Empty") {
    ResultTile(
        model: ResultTileModel(title: "", state: .empty),
        size: .medium
    )
    .frame(width: 338, height: 158)
    .wistileContainerBackground(.fullColor)
    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Result · Error") {
    ResultTile(
        model: ResultTileModel(
            title: "Reply draft",
            state: .error(message: "Generation failed", recoveryHint: "Tap to retry in app")
        ),
        size: .medium
    )
    .frame(width: 338, height: 158)
    .wistileContainerBackground(.fullColor)
    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}
#endif
