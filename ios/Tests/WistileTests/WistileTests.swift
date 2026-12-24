import Foundation
import SwiftUI

#if canImport(XCTest)
import XCTest
#elseif canImport(Testing)
import Testing
#endif

@testable import Wistile

// MARK: - Framework-agnostic check core
//
// All assertions live here so they run unchanged under XCTest (Xcode),
// Swift Testing, or a bare `swiftc` invocation. The wrappers at the bottom
// of this file adapt `runAllChecks()` to whichever framework is available.

final class WistileFailureCollector {
    private(set) var failures: [String] = []

    func check(_ condition: Bool, _ message: String) {
        if !condition { failures.append(message) }
    }

    func expectEqual<T: Equatable>(_ actual: T, _ expected: T, _ message: String) {
        check(actual == expected, "\(message): expected \(expected), got \(actual)")
    }

    func expectClose(_ actual: Double, _ expected: Double, _ message: String, accuracy: Double = 0.001) {
        check(abs(actual - expected) < accuracy, "\(message): expected \(expected), got \(actual)")
    }
}

public enum WistileTestCore {

    public static func runAllChecks() -> [String] {
        let groups: [(String, (WistileFailureCollector) throws -> Void)] = [
            ("colorTokenParity", colorTokenParity),
            ("rgbaParsing", rgbaParsing),
            ("typographyParity", typographyParity),
            ("spacingRadiusComponentParity", spacingRadiusComponentParity),
            ("sizeClassParity", sizeClassParity),
            ("renderingModeRules", renderingModeRules),
            ("paletteModes", paletteModes),
            ("summaryModel", summaryModel),
            ("taskProgressModel", taskProgressModel),
            ("approvalAndResultModels", approvalAndResultModels),
            ("emptyStaleErrorStates", emptyStaleErrorStates),
            ("timeLabels", timeLabels),
            ("componentConstruction", componentConstruction)
        ]
        var all: [String] = []
        for (name, group) in groups {
            let collector = WistileFailureCollector()
            do {
                try group(collector)
            } catch {
                collector.check(false, "\(name) threw: \(error)")
            }
            all.append(contentsOf: collector.failures)
        }
        return all
    }

    // MARK: Token parity helpers

    private static func tokensJSON() throws -> [String: Any] {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // WistileTests.swift -> WistileTests/
            .deletingLastPathComponent() // Tests/
            .deletingLastPathComponent() // ios/
            .deletingLastPathComponent() // repository root
        let url = root.appendingPathComponent("tokens/wistile.tokens.json")
        let data = try Data(contentsOf: url)
        let object = try JSONSerialization.jsonObject(with: data)
        guard let dict = object as? [String: Any] else {
            throw NSError(domain: "WistileTests", code: 1, userInfo: [NSLocalizedDescriptionKey: "tokens JSON root is not a dictionary"])
        }
        return dict
    }

    private static func dict(_ parent: [String: Any], _ key: String) throws -> [String: Any] {
        guard let value = parent[key] as? [String: Any] else {
            throw NSError(domain: "WistileTests", code: 2, userInfo: [NSLocalizedDescriptionKey: "missing object for key \(key)"])
        }
        return value
    }

    private static func valueDict(_ token: [String: Any]) throws -> [String: Any] {
        try dict(token, "$value")
    }

    private static func number(_ dict: [String: Any], _ key: String) throws -> Double {
        guard let value = (dict[key] as? NSNumber)?.doubleValue else {
            throw NSError(domain: "WistileTests", code: 3, userInfo: [NSLocalizedDescriptionKey: "missing number for key \(key)"])
        }
        return value
    }

    private static func assertColorParity(_ c: WistileFailureCollector, path: [String], token: WistileColorToken) throws {
        var current = try tokensJSON()
        for key in path.dropLast() {
            current = try dict(current, key)
        }
        let value = try valueDict(try dict(current, path[path.count - 1]))
        c.expectEqual(value["light"] as? String, token.lightHex, "\(path.joined(separator: ".")).light")
        c.expectEqual(value["dark"] as? String, token.darkHex, "\(path.joined(separator: ".")).dark")
    }

    // MARK: - Test groups

    private static func colorTokenParity(_ c: WistileFailureCollector) throws {
        try assertColorParity(c, path: ["color", "surface", "canvas"], token: WistileTokens.Surface.canvas)
        try assertColorParity(c, path: ["color", "surface", "subtle"], token: WistileTokens.Surface.subtle)
        try assertColorParity(c, path: ["color", "surface", "hairline"], token: WistileTokens.Surface.hairline)
        try assertColorParity(c, path: ["color", "text", "primary"], token: WistileTokens.Text.primary)
        try assertColorParity(c, path: ["color", "text", "secondary"], token: WistileTokens.Text.secondary)
        try assertColorParity(c, path: ["color", "text", "tertiary"], token: WistileTokens.Text.tertiary)
        try assertColorParity(c, path: ["color", "text", "muted"], token: WistileTokens.Text.muted)
        try assertColorParity(c, path: ["color", "action", "primaryBackground"], token: WistileTokens.Action.primaryBackground)
        try assertColorParity(c, path: ["color", "action", "primaryForeground"], token: WistileTokens.Action.primaryForeground)
        try assertColorParity(c, path: ["color", "action", "secondaryBackground"], token: WistileTokens.Action.secondaryBackground)
        try assertColorParity(c, path: ["color", "action", "secondaryForeground"], token: WistileTokens.Action.secondaryForeground)
        try assertColorParity(c, path: ["color", "status", "summary"], token: WistileTokens.Status.summary)
        try assertColorParity(c, path: ["color", "status", "running"], token: WistileTokens.Status.running)
        try assertColorParity(c, path: ["color", "status", "pending"], token: WistileTokens.Status.pending)
        try assertColorParity(c, path: ["color", "status", "success"], token: WistileTokens.Status.success)
        try assertColorParity(c, path: ["color", "status", "error"], token: WistileTokens.Status.error)
        try assertColorParity(c, path: ["color", "track", "progress"], token: WistileTokens.Track.progress)
    }

    private static func rgbaParsing(_ c: WistileFailureCollector) {
        let orange = WistileRGBA(hex: "#FF7A1A")
        c.check(orange != nil, "hex #FF7A1A should parse")
        c.expectClose(orange?.red ?? -1, 1, "orange.red")
        c.expectClose(orange?.green ?? -1, 122.0 / 255.0, "orange.green")
        c.expectClose(orange?.blue ?? -1, 26.0 / 255.0, "orange.blue")
        c.expectClose(orange?.alpha ?? -1, 1, "orange.alpha")

        let hairline = WistileRGBA(rgbaString: "rgba(20, 20, 22, 0.08)")
        c.check(hairline != nil, "rgba string should parse")
        c.expectClose(hairline?.red ?? -1, 20.0 / 255.0, "hairline.red")
        c.expectClose(hairline?.alpha ?? -1, 0.08, "hairline.alpha")
    }

    private static func typographyParity(_ c: WistileFailureCollector) throws {
        let typography = try dict(try tokensJSON(), "typography")
        let styles: [(String, WistileTextStyle)] = [
            ("eyebrow", WistileTokens.Typography.eyebrow),
            ("footnote", WistileTokens.Typography.footnote),
            ("chip", WistileTokens.Typography.chip),
            ("body", WistileTokens.Typography.body),
            ("headline", WistileTokens.Typography.headline),
            ("title", WistileTokens.Typography.title),
            ("metricSmall", WistileTokens.Typography.metricSmall),
            ("metricLarge", WistileTokens.Typography.metricLarge)
        ]
        for (name, style) in styles {
            let value = try valueDict(try dict(typography, name))
            c.expectClose(try number(value, "size"), style.size, "\(name).size")
            c.expectEqual((value["weight"] as? NSNumber)?.intValue, style.weight, "\(name).weight")
            c.expectClose(try number(value, "lineHeight"), style.lineHeight, "\(name).lineHeight")
            c.expectClose(try number(value, "tracking"), style.tracking, "\(name).tracking")
        }
        c.check(WistileTokens.Typography.metricSmall.usesTabularNumbers, "metricSmall tabular numbers")
        c.check(WistileTokens.Typography.metricLarge.usesTabularNumbers, "metricLarge tabular numbers")
        c.expectEqual(WistileTokens.Typography.chip.weight, 550, "chip weight")
        c.expectEqual(WistileTokens.Typography.chip.swiftUIFontWeight, .medium, "chip font weight")
        c.expectEqual(WistileTokens.Typography.headline.swiftUIFontWeight, .semibold, "headline font weight")

        // `withWeight` (used for emphasized variants through
        // `wistileTextStyle`) preserves size/tracking/tabular behavior.
        let emphasizedTitle = WistileTokens.Typography.title.withWeight(.bold)
        c.expectEqual(emphasizedTitle.weight, 700, "title.withWeight(.bold) weight")
        c.expectClose(emphasizedTitle.size, WistileTokens.Typography.title.size, "title.withWeight size preserved")
        c.expectClose(emphasizedTitle.tracking, WistileTokens.Typography.title.tracking, "title.withWeight tracking preserved")
        c.expectEqual(WistileTokens.Typography.body.withWeight(.semibold).weight, 600, "body.withWeight(.semibold) weight")
    }

    private static func spacingRadiusComponentParity(_ c: WistileFailureCollector) throws {
        let root = try tokensJSON()

        func dimensionValue(_ object: [String: Any], _ key: String) throws -> Double {
            // Dimension tokens store the number directly under `$value`.
            let token = try dict(object, key)
            guard let raw = (token["$value"] as? NSNumber)?.doubleValue else {
                throw NSError(domain: "WistileTests", code: 4, userInfo: [NSLocalizedDescriptionKey: "missing dimension \(key)"])
            }
            return raw
        }

        let spacing = try dict(root, "spacing")
        c.expectClose(try dimensionValue(spacing, "xxs"), WistileTokens.Spacing.xxs, "spacing.xxs")
        c.expectClose(try dimensionValue(spacing, "xs"), WistileTokens.Spacing.xs, "spacing.xs")
        c.expectClose(try dimensionValue(spacing, "sm"), WistileTokens.Spacing.sm, "spacing.sm")
        c.expectClose(try dimensionValue(spacing, "md"), WistileTokens.Spacing.md, "spacing.md")
        c.expectClose(try dimensionValue(spacing, "lg"), WistileTokens.Spacing.lg, "spacing.lg")
        c.expectClose(try dimensionValue(spacing, "xl"), WistileTokens.Spacing.xl, "spacing.xl")

        let padding = try dict(spacing, "widgetPadding")
        c.expectClose(try dimensionValue(padding, "small"), WistileTokens.Spacing.widgetPaddingSmall, "widgetPadding.small")
        c.expectClose(try dimensionValue(padding, "mediumHorizontal"), WistileTokens.Spacing.widgetPaddingMediumHorizontal, "widgetPadding.mediumHorizontal")
        c.expectClose(try dimensionValue(padding, "mediumVertical"), WistileTokens.Spacing.widgetPaddingMediumVertical, "widgetPadding.mediumVertical")
        c.expectClose(try dimensionValue(padding, "largeHorizontal"), WistileTokens.Spacing.widgetPaddingLargeHorizontal, "widgetPadding.largeHorizontal")
        c.expectClose(try dimensionValue(padding, "largeVertical"), WistileTokens.Spacing.widgetPaddingLargeVertical, "widgetPadding.largeVertical")

        let radius = try dict(root, "radius")
        c.expectClose(try dimensionValue(radius, "badge"), WistileTokens.Radius.badge, "radius.badge")
        c.expectClose(try dimensionValue(radius, "button"), WistileTokens.Radius.button, "radius.button")
        c.expectClose(try dimensionValue(radius, "innerCard"), WistileTokens.Radius.innerCard, "radius.innerCard")
        c.expectClose(try dimensionValue(radius, "widgetOuter"), WistileTokens.Radius.widgetOuter, "radius.widgetOuter")
        c.expectClose(try dimensionValue(radius, "pill"), WistileTokens.Radius.pill, "radius.pill")

        let component = try dict(root, "component")
        c.expectClose(try number(try dict(component, "statusDot"), "size"), WistileTokens.Component.statusDotSize, "component.statusDot.size")
        c.expectClose(try number(try dict(component, "indexBadge"), "size"), WistileTokens.Component.indexBadgeSize, "component.indexBadge.size")
        let progressBar = try dict(component, "progressBar")
        c.expectClose(try number(progressBar, "height"), WistileTokens.Component.progressBarHeight, "component.progressBar.height")
        c.expectClose(try number(progressBar, "lockScreenHeight"), WistileTokens.Component.progressBarLockScreenHeight, "component.progressBar.lockScreenHeight")
        c.expectClose(try number(try dict(component, "button"), "height"), WistileTokens.Component.buttonHeight, "component.button.height")
    }

    private static func sizeClassParity(_ c: WistileFailureCollector) throws {
        let ios = try dict(try dict(try tokensJSON(), "sizeClass"), "ios")

        func intValue(_ dict: [String: Any], _ key: String) throws -> Int {
            guard let value = (dict[key] as? NSNumber)?.intValue else {
                throw NSError(domain: "WistileTests", code: 5, userInfo: [NSLocalizedDescriptionKey: "missing int \(key)"])
            }
            return value
        }
        func check(_ name: String, _ size: WistileWidgetSize) throws {
            let value = try dict(ios, name)
            c.expectEqual(try intValue(value, "width"), Int(size.width), "\(name).width")
            c.expectEqual(try intValue(value, "height"), Int(size.height), "\(name).height")
        }

        let small = try dict(ios, "systemSmall")
        try check("systemSmall", .small)
        c.expectEqual(try intValue(small, "maxBullets"), WistileWidgetSize.small.maxBullets, "systemSmall.maxBullets")
        c.expectEqual(try intValue(small, "maxActions"), WistileWidgetSize.small.maxActions, "systemSmall.maxActions")

        let medium = try dict(ios, "systemMedium")
        try check("systemMedium", .medium)
        c.expectEqual(try intValue(medium, "maxBullets"), WistileWidgetSize.medium.maxBullets, "systemMedium.maxBullets")
        c.expectEqual(try intValue(medium, "maxActions"), WistileWidgetSize.medium.maxActions, "systemMedium.maxActions")

        let large = try dict(ios, "systemLarge")
        try check("systemLarge", .large)
        c.expectEqual(try intValue(large, "maxBullets"), WistileWidgetSize.large.maxBullets, "systemLarge.maxBullets")
        c.expectEqual(try intValue(large, "maxActions"), WistileWidgetSize.large.maxActions, "systemLarge.maxActions")

        let rect = try dict(ios, "accessoryRectangular")
        try check("accessoryRectangular", .accessoryRectangular)
        c.expectEqual(try intValue(rect, "maxLines"), WistileWidgetSize.accessoryRectangular.accessoryMaxLines, "accessoryRectangular.maxLines")

        let circ = try dict(ios, "accessoryCircular")
        try check("accessoryCircular", .accessoryCircular)
        c.expectEqual(try intValue(circ, "maxLines"), WistileWidgetSize.accessoryCircular.accessoryMaxLines, "accessoryCircular.maxLines")

        c.expectClose(WistileWidgetSize.small.horizontalPadding, WistileTokens.Spacing.widgetPaddingSmall, "small.horizontalPadding")
        c.expectClose(WistileWidgetSize.medium.horizontalPadding, WistileTokens.Spacing.widgetPaddingMediumHorizontal, "medium.horizontalPadding")
        c.expectClose(WistileWidgetSize.large.verticalPadding, WistileTokens.Spacing.widgetPaddingLargeVertical, "large.verticalPadding")
    }

    private static func renderingModeRules(_ c: WistileFailureCollector) throws {
        let modes = try dict(try tokensJSON(), "renderingMode")

        let full = try dict(modes, "fullColor")
        c.expectEqual(full["usesSemanticStatusColors"] as? Bool, true, "fullColor.usesSemanticStatusColors")
        c.check(WistileRenderingMode.fullColor.usesSemanticStatusColors, "fullColor semantic colors")
        c.check(WistileRenderingMode.fullColor.usesSolidActionFill, "fullColor solid action fill")
        c.check(WistileRenderingMode.fullColor.usesInnerSolidFills, "fullColor inner solid fills")

        let accented = try dict(modes, "accented")
        c.expectClose(try number(accented, "secondaryOpacity"), WistileRenderingMode.accented.secondaryOpacity, "accented.secondaryOpacity")
        c.expectClose(try number(accented, "trackOpacity"), WistileRenderingMode.accented.trackOpacity, "accented.trackOpacity")
        c.check(!WistileRenderingMode.accented.usesSemanticStatusColors, "accented semantic colors off")
        c.check(!WistileRenderingMode.accented.usesInnerSolidFills, "accented inner fills off")
        c.check(WistileRenderingMode.accented.usesWidgetAccentable, "accented widgetAccentable")

        let clear = try dict(modes, "clear")
        c.expectEqual(clear["usesInnerSolidFills"] as? Bool, false, "clear.usesInnerSolidFills")
        c.check(!WistileRenderingMode.clear.usesSemanticStatusColors, "clear semantic colors off")
        c.check(!WistileRenderingMode.clear.usesSolidActionFill, "clear solid action fill off")
        c.check(!WistileRenderingMode.clear.usesInnerSolidFills, "clear inner fills off")
        c.expectClose(WistileRenderingMode.clear.trackOpacity, 0.25, "clear.trackOpacity")
        c.expectClose(WistileRenderingMode.clear.secondaryTextOpacity, 0.85, "clear.secondaryTextOpacity")

        let vibrant = try dict(modes, "vibrant")
        c.expectClose(try number(vibrant, "progressBarHeight"), WistileRenderingMode.vibrant.progressBarHeight, "vibrant.progressBarHeight")
        c.expectClose(WistileRenderingMode.vibrant.progressBarHeight, 4, "vibrant bar height is 4")
        c.expectClose(WistileRenderingMode.fullColor.progressBarHeight, 6, "fullColor bar height is 6")
        c.expectClose(WistileRenderingMode.accented.secondaryTextOpacity, 0.78, "accented.secondaryTextOpacity")
        c.expectClose(WistileRenderingMode.accented.mutedTextOpacity, 0.62, "accented.mutedTextOpacity")
    }

    private static func paletteModes(_ c: WistileFailureCollector) {
        c.check(WistilePalette(mode: .fullColor).isFullColor, "fullColor palette")
        c.check(!WistilePalette(mode: .clear).isFullColor, "clear palette is not fullColor")
        c.expectEqual(WistilePalette(mode: .accented).mode, .accented, "accented palette mode")

        // Primary text: the `text.primary` token only in Full Color.
        // Accented / Clear / Vibrant must be the system-adaptive
        // `Color.primary` so WidgetKit adapts contrast on dark
        // wallpapers and the Lock Screen. (`Color.primary == Color.primary`
        // holds, while the token's dynamic color is a distinct instance,
        // so equality against `Color.primary` discriminates the modes.)
        let fullColor = WistilePalette(mode: .fullColor)
        c.check(!fullColor.usesSystemPrimaryTextColor, "fullColor primary text is token, not system")
        c.check(fullColor.primaryTextColor != Color.primary, "fullColor primary text != Color.primary")
        for mode in [WistileRenderingMode.accented, .clear, .vibrant] {
            let palette = WistilePalette(mode: mode)
            c.check(palette.usesSystemPrimaryTextColor, "\(mode.rawValue) primary text is system")
            c.expectEqual(palette.primaryTextColor, Color.primary, "\(mode.rawValue) primary text == Color.primary")
        }
    }

    private static func summaryModel(_ c: WistileFailureCollector) {
        let base = Date(timeIntervalSince1970: 1_700_000_000)
        let model = SummaryTileModel(
            title: "Daily digest",
            takeaway: "Short version.",
            items: ["one", "two", "three", "four", "five"],
            highlight: "Key takeaway.",
            updatedAt: base
        )
        c.expectEqual(model.resolvedItems(for: .small), [], "summary small items")
        c.expectEqual(model.resolvedItems(for: .medium), ["one", "two"], "summary medium items")
        c.expectEqual(model.resolvedItems(for: .large), ["one", "two", "three", "four"], "summary large items")
        c.expectEqual(model.resolvedItems(for: .accessoryRectangular), [], "summary accessory items")
        c.expectEqual(model.smallBodyText, "Short version.", "summary smallBodyText")
        c.expectEqual(model.effectiveStatusKind, .summary, "summary status kind")
        c.expectEqual(model.footerLabel(now: base.addingTimeInterval(120)), "Updated 2m ago", "summary footer label")
        c.expectEqual(model.largeFooterLabel(now: base.addingTimeInterval(7200)), "Updated 2h ago", "summary large footer label")
    }

    private static func taskProgressModel(_ c: WistileFailureCollector) {
        let base = Date(timeIntervalSince1970: 1_700_000_000)
        var model = TaskProgressTileModel(
            title: "Research run",
            currentStepTitle: "Reading sources",
            steps: [
                WistileTaskStep(title: "Plan", state: .done),
                WistileTaskStep(title: "Read", state: .active),
                WistileTaskStep(title: "Write", state: .pending)
            ],
            progress: 0.68,
            etaLabel: "~2 min left",
            elapsedLabel: "3m elapsed",
            updatedAt: base
        )
        c.expectEqual(model.percentValue, 68, "task percentValue")
        c.expectEqual(model.percentLabel, "68%", "task percentLabel")
        c.expectEqual(model.currentStepNumber, 2, "task currentStepNumber")
        c.expectEqual(model.stepRatioLabel, "Step 2 of 3", "task stepRatioLabel")
        c.expectEqual(model.compactStepLabel, "2/3", "task compactStepLabel")
        c.expectEqual(model.mediumFooterLabel(now: base), "Step 2 of 3 · ~2 min left", "task medium footer")
        c.expectEqual(model.largeFooterLabel(now: base), "3m elapsed · Reading sources", "task large footer")
        c.expectEqual(model.smallFooterLabel(now: base), "~2 min left", "task small footer")
        c.expectEqual(model.effectiveStatusKind, .running, "task status kind")

        model.progress = 1.4
        c.expectClose(model.progress, 1, "task progress clamps high")
        model.progress = -0.5
        c.expectClose(model.progress, 0, "task progress clamps low")

        let clamped = TaskProgressTileModel(title: "T", steps: [
            WistileTaskStep(title: "a", state: .done),
            WistileTaskStep(title: "b", state: .done),
            WistileTaskStep(title: "c", state: .done),
            WistileTaskStep(title: "d", state: .done),
            WistileTaskStep(title: "e", state: .pending),
            WistileTaskStep(title: "f", state: .pending)
        ], progress: 2)
        c.expectClose(clamped.progress, 1, "task init progress clamps")
        c.expectEqual(clamped.resolvedSteps.count, 5, "task resolvedSteps clamped to 5")
        c.expectEqual(clamped.currentStepNumber, 4, "task all-done currentStepNumber")
    }

    private static func approvalAndResultModels(_ c: WistileFailureCollector) {
        let approval = ApprovalTileModel(
            title: "Publish draft?",
            subtitle: "To the launch list",
            impactLabel: "Sends to 128 beta testers",
            queueChip: "1 of 3"
        )
        c.expectEqual(approval.effectiveStatusKind, .pending, "approval status kind")
        c.expectEqual(approval.resolvedActionTitles(for: .small), ["Approve"], "approval small actions")
        c.expectEqual(approval.resolvedActionTitles(for: .medium), ["Dismiss", "Approve"], "approval medium actions")
        c.expectEqual(approval.resolvedActionTitles(for: .large), ["Dismiss", "Approve"], "approval large actions")
        c.expectEqual(approval.resolvedActionTitles(for: .accessoryRectangular), [], "approval accessory actions")
        c.expectEqual(approval.resolvedImpactLabel, "Sends to 128 beta testers", "approval impact")

        let result = ResultTileModel(
            title: "Reply draft",
            preview: "Thanks!",
            artifactTypeChip: "Draft"
        )
        c.expectEqual(result.effectiveStatusKind, .success, "result status kind")
        c.expectEqual(result.resolvedActionTitles(for: .small), ["Open"], "result small actions")
        c.expectEqual(result.resolvedActionTitles(for: .medium), ["Copy", "Open"], "result medium actions")
        c.expectEqual(result.resolvedActionTitles(for: .accessoryRectangular), [], "result accessory actions")
    }

    private static func emptyStaleErrorStates(_ c: WistileFailureCollector) {
        let base = Date(timeIntervalSince1970: 1_700_000_000)
        let now = base.addingTimeInterval(7200)

        let emptySummary = SummaryTileModel(title: "", state: .empty)
        c.check(emptySummary.state.isEmpty, "empty state flag")
        c.expectEqual(emptySummary.emptyMessage, "All caught up", "empty message")
        c.expectEqual(emptySummary.effectiveStatusKind, .summary, "empty status kind")

        let staleTask = TaskProgressTileModel(title: "T", progress: 0.5, updatedAt: base, state: .stale)
        c.check(staleTask.state.isStale, "stale state flag")
        c.expectEqual(staleTask.footerLabel(now: now), "Stale · 2h ago", "stale footer label")
        c.check(staleTask.isStale(now: now, threshold: 3600), "staleTask isStale by threshold")

        let freshTask = TaskProgressTileModel(title: "T", progress: 0.5, updatedAt: base)
        c.check(!freshTask.isStale(now: base.addingTimeInterval(1800), threshold: 3600), "freshTask not stale yet")
        c.check(freshTask.isStale(now: now, threshold: 3600), "freshTask stale after threshold")

        let errorApproval = ApprovalTileModel(
            title: "Publish?",
            state: .error(message: "Sync paused", recoveryHint: "Open app to reconnect")
        )
        c.check(errorApproval.state.isError, "error state flag")
        c.expectEqual(errorApproval.state.errorMessage, "Sync paused", "error message")
        c.expectEqual(errorApproval.state.errorRecoveryHint, "Open app to reconnect", "error recovery hint")
        c.expectEqual(errorApproval.effectiveStatusKind, .error, "error status kind overrides dot")

        let errorResult = ResultTileModel(
            title: "Draft",
            state: .error(message: "Generation failed", recoveryHint: nil)
        )
        c.expectEqual(errorResult.effectiveStatusKind, .error, "result error status kind")
        c.expectEqual(errorResult.state.errorRecoveryHint, nil, "result error hint nil")
    }

    private static func timeLabels(_ c: WistileFailureCollector) {
        let base = Date(timeIntervalSince1970: 1_700_000_000)
        c.expectEqual(WistileTimeLabel.relative(base, now: base.addingTimeInterval(30)), "just now", "relative just now")
        c.expectEqual(WistileTimeLabel.relative(base, now: base.addingTimeInterval(120)), "2m ago", "relative minutes")
        c.expectEqual(WistileTimeLabel.relative(base, now: base.addingTimeInterval(7200)), "2h ago", "relative hours")
        c.expectEqual(WistileTimeLabel.relative(base, now: base.addingTimeInterval(172_800)), "2d ago", "relative days")
        c.expectEqual(WistileTimeLabel.relative(base, now: base.addingTimeInterval(-10)), "just now", "relative future clamps")
        c.expectEqual(WistileTimeLabel.staleLabel(updatedAt: nil, now: base), "Stale", "stale label without date")
        c.expectEqual(WistileTimeLabel.updatedLabel(updatedAt: nil, now: base), nil, "updated label without date")
    }

    private static func componentConstruction(_ c: WistileFailureCollector) {
        let summary = SummaryTile(model: SummaryTileModel(title: "S"), size: .small, renderingMode: .accented)
        c.expectEqual(summary.size, .small, "summary tile size")
        c.expectEqual(summary.renderingMode, .accented, "summary tile mode")
        c.expectEqual(summary.model.title, "S", "summary tile model title")

        let task = TaskProgressTile(model: TaskProgressTileModel(title: "T", progress: 0.5), size: .large, renderingMode: .clear)
        c.expectEqual(task.size, .large, "task tile size")
        c.expectEqual(task.renderingMode, .clear, "task tile mode")

        let approval = ApprovalTile(model: ApprovalTileModel(title: "A"), size: .accessoryRectangular, renderingMode: .vibrant)
        c.expectEqual(approval.size, .accessoryRectangular, "approval tile size")
        c.expectEqual(approval.renderingMode, .vibrant, "approval tile mode")

        let result = ResultTile(model: ResultTileModel(title: "R"), size: .medium)
        c.expectEqual(result.size, .medium, "result tile size")
        c.expectEqual(result.renderingMode, .fullColor, "result tile default mode")

        // Padding configuration defaults to the size-token padding and
        // can be disabled or replaced (WidgetKit double-padding opt-out).
        c.check(summary.usesDefaultPadding, "summary tile default padding on")
        c.expectEqual(summary.customPadding, nil, "summary tile custom padding nil by default")
        let unpadded = SummaryTile(model: SummaryTileModel(title: "S"), size: .small, usesDefaultPadding: false)
        c.check(!unpadded.usesDefaultPadding, "summary tile padding can be disabled")
        let customInsets = EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8)
        let customPadded = TaskProgressTile(model: TaskProgressTileModel(title: "T", progress: 0.5), size: .large, customPadding: customInsets)
        c.expectEqual(customPadded.customPadding, customInsets, "task tile custom padding stored")
        c.check(customPadded.usesDefaultPadding, "task tile custom padding keeps default flag")
    }
}

// MARK: - Framework wrappers

#if canImport(XCTest)
final class WistileTests: XCTestCase {
    func testAllWistileChecks() {
        for failure in WistileTestCore.runAllChecks() {
            XCTFail(failure)
        }
    }
}
#elseif canImport(Testing)
struct WistileTests {
    @Test func allWistileChecks() {
        for failure in WistileTestCore.runAllChecks() {
            Issue.record("\(failure)")
        }
    }
}
#endif
