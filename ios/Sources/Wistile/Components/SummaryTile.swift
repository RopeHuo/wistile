import SwiftUI

/// AI summary / brief tile (摘要). See `spec/DESIGN_SPEC.md` §3.1 for the
/// slot budgets per size.
public struct SummaryTile: View {
    public let model: SummaryTileModel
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

    public init(model: SummaryTileModel, size: WistileWidgetSize = .medium, renderingMode: WistileRenderingMode = .fullColor, usesDefaultPadding: Bool = true, customPadding: EdgeInsets? = nil) {
        self.model = model
        self.size = size
        self.renderingMode = renderingMode
        self.usesDefaultPadding = usesDefaultPadding
        self.customPadding = customPadding
    }

    private var palette: WistilePalette { WistilePalette(mode: renderingMode) }

    private var headerMeta: String? {
        switch size {
        case .medium, .large: return model.countChip
        case .small, .accessoryRectangular, .accessoryCircular: return nil
        }
    }

    public var body: some View {
        WistileTileContainer(size: size, usesDefaultPadding: usesDefaultPadding, customPadding: customPadding) {
            TileHeader(
                eyebrow: model.eyebrow,
                statusKind: model.effectiveStatusKind,
                palette: palette,
                showsDot: !size.isAccessory,
                meta: headerMeta
            )
            TileStateContainer(state: model.state, size: size, palette: palette, emptyMessage: model.emptyMessage) {
                normalBody
            }
            if !size.isAccessory {
                Spacer(minLength: CGFloat(WistileTokens.Spacing.xxs))
                if let footer = footerText {
                    TileFooterLabel(text: footer, palette: palette)
                }
            }
        }
    }

    private var footerText: String? {
        size == .large ? model.largeFooterLabel() : model.footerLabel()
    }

    @ViewBuilder
    private var normalBody: some View {
        switch size {
        case .small:
            VStack(alignment: .leading, spacing: CGFloat(WistileTokens.Spacing.sm)) {
                Text(model.title)
                    .wistileTextStyle(WistileTokens.Typography.headline)
                    .foregroundStyle(palette.primaryTextColor)
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let takeaway = model.smallBodyText {
                    Text(takeaway)
                        .wistileTextStyle(WistileTokens.Typography.body)
                        .foregroundStyle(palette.secondaryTextColor)
                        .lineLimit(2)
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
                ForEach(Array(model.resolvedItems(for: .medium).enumerated()), id: \.offset) { index, item in
                    itemRow(item, index: index, lineLimit: 1)
                }
            }
        case .large:
            VStack(alignment: .leading, spacing: CGFloat(WistileTokens.Spacing.xs)) {
                Text(model.title)
                    .wistileTextStyle(WistileTokens.Typography.title)
                    .foregroundStyle(palette.primaryTextColor)
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(model.resolvedItems(for: .large).enumerated()), id: \.offset) { index, item in
                        itemRow(item, index: index, lineLimit: 2)
                    }
                }
                if let highlight = model.highlight {
                    TilePreviewCard(text: highlight, palette: palette, lineLimit: 2)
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

    private func itemRow(_ text: String, index: Int, lineLimit: Int) -> some View {
        HStack(alignment: .top, spacing: CGFloat(WistileTokens.Spacing.sm)) {
            TileIndexBadge(index: index, palette: palette)
            Text(text)
                .wistileTextStyle(WistileTokens.Typography.body)
                .foregroundStyle(palette.secondaryTextColor)
                .lineLimit(lineLimit)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Previews

#if canImport(PreviewsMacros)
private let summaryPreviewModel = SummaryTileModel(
    eyebrow: "Morning brief",
    title: "Inbox zero is within reach today",
    takeaway: "Three threads need a reply before standup; the rest can wait.",
    items: [
        "Design review moved to 11:30 — deck is ready",
        "CI is green on main after the cache fix",
        "Two PRs from Maya are waiting on your review",
        "Customer call notes were summarized by the agent"
    ],
    highlight: "Focus first on the two review requests — they unblock the release train.",
    countChip: "3 updates",
    sourceCountLabel: "4 sources",
    updatedAt: Date(timeIntervalSinceNow: -120)
)

#Preview("Summary · Small") {
    SummaryTile(model: summaryPreviewModel, size: .small)
        .frame(width: 158, height: 158)
        .wistileContainerBackground(.fullColor)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Summary · Medium") {
    SummaryTile(model: summaryPreviewModel, size: .medium)
        .frame(width: 338, height: 158)
        .wistileContainerBackground(.fullColor)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Summary · Large") {
    SummaryTile(model: summaryPreviewModel, size: .large)
        .frame(width: 338, height: 354)
        .wistileContainerBackground(.fullColor)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Summary · Large Accented") {
    SummaryTile(model: summaryPreviewModel, size: .large, renderingMode: .accented)
        .frame(width: 338, height: 354)
        .wistileContainerBackground(.accented)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Summary · Lock Screen") {
    SummaryTile(model: summaryPreviewModel, size: .accessoryRectangular, renderingMode: .vibrant)
        .frame(width: 172, height: 76)
        .wistileContainerBackground(.vibrant)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Summary · Empty") {
    SummaryTile(
        model: SummaryTileModel(title: "", updatedAt: Date(timeIntervalSinceNow: -300), state: .empty),
        size: .medium
    )
    .frame(width: 338, height: 158)
    .wistileContainerBackground(.fullColor)
    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Summary · Error") {
    SummaryTile(
        model: SummaryTileModel(
            title: "Morning brief",
            state: .error(message: "Sync paused", recoveryHint: "Open app to reconnect")
        ),
        size: .medium
    )
    .frame(width: 338, height: 158)
    .wistileContainerBackground(.fullColor)
    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}
#endif
