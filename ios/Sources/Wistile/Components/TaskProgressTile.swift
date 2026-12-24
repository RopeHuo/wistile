import SwiftUI

/// In-progress AI task tile (进行中的任务). See `spec/DESIGN_SPEC.md` §3.2.
public struct TaskProgressTile: View {
    public let model: TaskProgressTileModel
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

    public init(model: TaskProgressTileModel, size: WistileWidgetSize = .medium, renderingMode: WistileRenderingMode = .fullColor, usesDefaultPadding: Bool = true, customPadding: EdgeInsets? = nil) {
        self.model = model
        self.size = size
        self.renderingMode = renderingMode
        self.usesDefaultPadding = usesDefaultPadding
        self.customPadding = customPadding
    }

    private var palette: WistilePalette { WistilePalette(mode: renderingMode) }

    private var showsCircularGauge: Bool {
        size == .accessoryCircular && model.state != .empty && !model.state.isError
    }

    public var body: some View {
        WistileTileContainer(size: size, usesDefaultPadding: usesDefaultPadding, customPadding: customPadding) {
            if showsCircularGauge {
                circularGauge
            } else {
                TileHeader(
                    eyebrow: model.eyebrow,
                    statusKind: model.effectiveStatusKind,
                    palette: palette,
                    showsDot: !size.isAccessory,
                    meta: headerMeta,
                    metaIsChip: size == .large,
                    metaEmphasized: size != .large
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
    }

    private var headerMeta: String? {
        switch size {
        case .small, .accessoryCircular: return nil
        case .large: return model.statusChip ?? "Running"
        case .medium, .accessoryRectangular: return model.percentLabel
        }
    }

    private var footerText: String? {
        if model.state.isStale { return model.footerLabel() }
        switch size {
        case .large: return model.largeFooterLabel()
        case .medium: return model.mediumFooterLabel()
        default: return model.smallFooterLabel()
        }
    }

    private var progressBar: some View {
        TileProgressBar(progress: model.progress, palette: palette, height: renderingMode.progressBarHeight)
    }

    @ViewBuilder
    private var normalBody: some View {
        switch size {
        case .small:
            VStack(alignment: .leading, spacing: CGFloat(WistileTokens.Spacing.sm)) {
                Text(model.currentStep?.title ?? model.title)
                    .wistileTextStyle(WistileTokens.Typography.headline)
                    .foregroundStyle(palette.primaryTextColor)
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(model.percentLabel)
                    .wistileTextStyle(WistileTokens.Typography.metricSmall)
                    .foregroundStyle(palette.primaryTextColor)
                    .monospacedDigit()
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .wistileAccentable(renderingMode.usesWidgetAccentable)
                progressBar
            }
        case .medium:
            VStack(alignment: .leading, spacing: CGFloat(WistileTokens.Spacing.xs)) {
                Text(model.title)
                    .wistileTextStyle(WistileTokens.Typography.headline)
                    .foregroundStyle(palette.primaryTextColor)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let subtitle = model.currentStep?.title {
                    Text(subtitle)
                        .wistileTextStyle(WistileTokens.Typography.body)
                        .foregroundStyle(palette.secondaryTextColor)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                progressBar
            }
        case .large:
            VStack(alignment: .leading, spacing: CGFloat(WistileTokens.Spacing.md)) {
                Text(model.title)
                    .wistileTextStyle(WistileTokens.Typography.title)
                    .foregroundStyle(palette.primaryTextColor)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                progressBar
                if model.resolvedSteps.isEmpty {
                    if let subtitle = model.currentStep?.title {
                        Text(subtitle)
                            .wistileTextStyle(WistileTokens.Typography.body)
                            .foregroundStyle(palette.secondaryTextColor)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    VStack(alignment: .leading, spacing: CGFloat(WistileTokens.Spacing.sm)) {
                        ForEach(Array(model.resolvedSteps.enumerated()), id: \.offset) { _, step in
                            stepRow(step)
                        }
                    }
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
                progressBar
            }
        case .accessoryCircular:
            circularGauge
        }
    }

    private func stepRow(_ step: WistileTaskStep) -> some View {
        HStack(spacing: CGFloat(WistileTokens.Spacing.sm)) {
            TileStepIndicator(stepState: step.state, palette: palette)
            Text(step.title)
                .wistileTextStyle(step.state == .active ? WistileTokens.Typography.body.withWeight(.semibold) : WistileTokens.Typography.body)
                .foregroundStyle(step.state == .pending ? palette.tertiaryTextColor : palette.secondaryTextColor)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var circularGauge: some View {
        ZStack {
            Circle()
                .strokeBorder(palette.progressTrackColor, lineWidth: 4)
            Circle()
                .trim(from: 0, to: min(1, max(0, model.progress)))
                .stroke(palette.progressColor(), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .wistileAccentable(renderingMode.usesWidgetAccentable)
            Text(model.percentLabel)
                .wistileTextStyle(WistileTokens.Typography.footnote.withWeight(.semibold))
                .foregroundStyle(palette.primaryTextColor)
                .monospacedDigit()
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .frame(width: 52, height: 52)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityValue(Text(model.percentLabel))
    }
}

// MARK: - Previews

#if canImport(PreviewsMacros)
private let taskPreviewModel = TaskProgressTileModel(
    eyebrow: "Deep research",
    title: "Competitor pricing survey",
    currentStepTitle: "Reading pricing pages",
    steps: [
        WistileTaskStep(title: "Collect competitor list", state: .done),
        WistileTaskStep(title: "Read pricing pages", state: .active),
        WistileTaskStep(title: "Normalize currencies", state: .pending),
        WistileTaskStep(title: "Draft comparison table", state: .pending),
        WistileTaskStep(title: "Summarize findings", state: .pending)
    ],
    progress: 0.68,
    etaLabel: "~2 min left",
    elapsedLabel: "3m elapsed",
    updatedAt: Date(timeIntervalSinceNow: -60)
)

#Preview("Task · Small") {
    TaskProgressTile(model: taskPreviewModel, size: .small)
        .frame(width: 158, height: 158)
        .wistileContainerBackground(.fullColor)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Task · Medium") {
    TaskProgressTile(model: taskPreviewModel, size: .medium)
        .frame(width: 338, height: 158)
        .wistileContainerBackground(.fullColor)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Task · Large") {
    TaskProgressTile(model: taskPreviewModel, size: .large)
        .frame(width: 338, height: 354)
        .wistileContainerBackground(.fullColor)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Task · Medium Clear") {
    TaskProgressTile(model: taskPreviewModel, size: .medium, renderingMode: .clear)
        .frame(width: 338, height: 158)
        .wistileContainerBackground(.clear)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Task · Lock Screen Rectangular") {
    TaskProgressTile(model: taskPreviewModel, size: .accessoryRectangular, renderingMode: .vibrant)
        .frame(width: 172, height: 76)
        .wistileContainerBackground(.vibrant)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Task · Lock Screen Circular") {
    TaskProgressTile(model: taskPreviewModel, size: .accessoryCircular, renderingMode: .vibrant)
        .frame(width: 72, height: 72)
        .wistileContainerBackground(.vibrant)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Task · Stale") {
    TaskProgressTile(
        model: TaskProgressTileModel(
            title: "Competitor pricing survey",
            currentStepTitle: "Reading pricing pages",
            progress: 0.68,
            updatedAt: Date(timeIntervalSinceNow: -7200),
            state: .stale
        ),
        size: .medium
    )
    .frame(width: 338, height: 158)
    .wistileContainerBackground(.fullColor)
    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}

#Preview("Task · Empty") {
    TaskProgressTile(
        model: TaskProgressTileModel(title: "", progress: 0, state: .empty),
        size: .medium
    )
    .frame(width: 338, height: 158)
    .wistileContainerBackground(.fullColor)
    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
}
#endif
