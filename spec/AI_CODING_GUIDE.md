# Wistile AI Coding Guide

Drop this file into your AI coding assistant context (Cursor, OpenCode, Claude Code, Copilot) when generating or modifying widgets with **Wistile**.

## Rules

1. **Pick one of the four canonical tiles first** before writing custom SwiftUI:
   - `SummaryTile` — digests, briefs, bulleted takeaways
   - `TaskProgressTile` — active agent/AI jobs with progress and steps
   - `ApprovalTile` — human-in-the-loop confirmations with `AppIntent` actions
   - `ResultTile` — generated text, code, or media previews ready to copy/open
2. **Always use `.containerBackground(for: .widget)`** — never wrap the root view in a `ZStack` with a hardcoded `RoundedRectangle` background.
3. **Respect slot line limits** (`DESIGN_SPEC.md` §3). AI-generated text is unpredictable; every `Text` must have an explicit `.lineLimit(...)` and `.truncationMode(.tail)`.
4. **Use semantic Wistile tokens, never raw hex colors**, so Light, Dark, Tinted (`accented`), Clear / Liquid Glass (`clear`), and Lock Screen (`vibrant`) modes stay legible automatically.
5. **Guard newer OS rendering APIs with `#available`**:
   - Base deployment target: **iOS 17.0+** (supports interactive `Button(intent:)` and `.containerBackground`).
   - Use `#available(iOS 18.0, *)` for Tinted / `.widgetAccentable()` refinements where needed.
   - Use `#available(iOS 26.0, *)` for Liquid Glass / Clear mode progressive enhancements.
6. **Use tabular numbers** (`.monospacedDigit()`) for percentages, step counts (`3/5`), timers, and metrics so updates never jitter horizontally.
7. **Always provide `placeholder` and `empty` previews** alongside populated `systemSmall`, `systemMedium`, and `systemLarge` previews.
8. **Apply `.contentMarginsDisabled()` at the widget root** (see the integration snippet below) so WidgetKit's default content margins don't stack on top of the tile's token padding ("double padding"). Only skip it when you pass `usesDefaultPadding: false` (or `customPadding: EdgeInsets(...)`) to the tile and let the system/host margins own the inset.

## WidgetKit Integration

```swift
import SwiftUI
import WidgetKit
import Wistile

struct AgentTaskWidgetView: View {
    let entry: TaskEntry

    var body: some View {
        TaskProgressTile(model: model, size: .medium, renderingMode: .fullColor)
            .wistileContainerBackground(.fullColor) // iOS 17+ `.containerBackground`
            // Opt out of WidgetKit's default content margins: Wistile
            // tiles already apply size-token padding (14pt Small,
            // 16–18pt Medium/Large), so system margins would double it.
            .contentMarginsDisabled()
    }
}
```

Use `usesDefaultPadding: false` / `customPadding: EdgeInsets(...)` on the tile only when the surrounding container should own the insets instead; don't combine that with `.contentMarginsDisabled()` on the same root unless the container supplies its own padding.

## Anti-Patterns to Reject

- Hardcoding `cornerRadius(24)` on the outer widget container instead of relying on system container geometry.
- Putting more than 2 buttons in a widget footer or any button inside `accessoryRectangular`.
- Using opaque light/dark backgrounds on inner cards when `widgetRenderingMode != .fullColor`.
- Cramming 5+ bullets into `systemMedium` or any bullet list into `systemSmall`.
- Adding decorative gradients, neon glows, or drop shadows inside widget content.
- Stacking WidgetKit's default content margins on top of tile padding (double padding) — always `.contentMarginsDisabled()` at the widget root unless tile padding is disabled/customized.
