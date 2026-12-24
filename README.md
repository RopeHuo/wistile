<p align="center">
  <img src="https://raw.githubusercontent.com/RopeHuo/wistile/main/assets/hero-gallery.png" alt="Wistile — AI-native widget UI kit for iOS" width="820" />
</p>

<h1 align="center">Wistile</h1>

<p align="center">
  <strong>Beautiful, AI-native widget UI for iOS — built for developers and AI coding assistants.</strong>
</p>

<p align="center">
  <a href="https://github.com/RopeHuo/wistile/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT License" /></a>
  <img src="https://img.shields.io/badge/platform-iOS%2017%2B-lightgrey.svg" alt="iOS 17+" />
  <img src="https://img.shields.io/badge/Swift%20Package-SPM-orange.svg" alt="Swift Package Manager" />
  <img src="https://img.shields.io/badge/Android-Jetpack%20Glance%20(Roadmap)-green.svg" alt="Android Roadmap" />
</p>

---

## Why Wistile?

Most apps still ship generic calendar and weather-style widgets—or skip widgets altogether because hand-rolling WidgetKit SwiftUI across every size and rendering mode is tedious.

**Wistile** gives you opinionated, high-craft widget components designed specifically for **AI-era content**—summaries, live tasks, pending approvals, and generated outputs—so your app's widgets look native and polished out of the box.

- **4 AI-native layouts**: Summary, In-Progress Task, Pending Approval, and Generated Result.
- **Every size & rendering mode**: `systemSmall`, `systemMedium`, `systemLarge`, tested across Full Color, Tinted, Clear / Liquid Glass (`#available`), and Lock Screen monochrome.
- **Built for AI coding assistants**: Ships with a platform-agnostic `spec/` and `tokens/` system plus an AI usage guide so Cursor, OpenCode, Claude Code, and Copilot generate clean, constraint-safe widgets on the first try.
- **Cross-platform by design**: One repository—platform-agnostic design spec & tokens at the core, iOS Swift Package first, Android Jetpack Glance next.

---

## Layout Gallery

| Layout | Best for | Sizes |
| :--- | :--- | :--- |
| **Summary** | Daily digests, inbox briefings, meeting recaps | S / M / L |
| **In-Progress Task** | Agent runs, research jobs, background generation | S / M / L |
| **Pending Approval** | Human-in-the-loop decisions, tool confirmations | S / M / L |
| **Generated Result** | Drafts, charts, code snippets, quick takeaways | S / M / L |

<p align="center">
  <img src="https://raw.githubusercontent.com/RopeHuo/wistile/main/assets/hero-gallery.png" alt="Wistile layout gallery — Summary, Task Progress, Approval, and Result tiles" width="820" />
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/RopeHuo/wistile/main/assets/rendering-modes.png" alt="Wistile rendering modes — Full Color, Tinted, Clear, and Lock Screen" width="820" />
</p>

---

## Quick Start (Swift Package Manager)

Add Wistile in Xcode (`File → Add Package Dependencies…`) or in your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/RopeHuo/wistile.git", from: "0.1.0")
]
```

Then import `Wistile` in your WidgetKit extension target:

```swift
import SwiftUI
import WidgetKit
import Wistile

struct AgentTaskWidgetView: View {
    let entry: TaskEntry

    var body: some View {
        TaskProgressTile(
            model: TaskProgressTileModel(
                eyebrow: "Deep research",
                title: entry.title,
                currentStepTitle: entry.currentStepTitle,
                steps: entry.steps,
                progress: entry.progress,
                updatedAt: entry.date
            ),
            size: .medium,
            renderingMode: .fullColor
        )
        .wistileContainerBackground(.fullColor)
        // Widget root: opt out of WidgetKit's default content margins
        // so the tile's own token padding is the only inset (see below).
        .contentMarginsDisabled()
    }
}
```

**About `.contentMarginsDisabled()` (avoid double padding):** WidgetKit applies its own default content margins around a widget's root view. Wistile tiles already inset their content with size-token padding (14pt Small, 16–18pt Medium/Large), so with system margins left on, the two insets stack and the tile looks over-padded. Apply `.contentMarginsDisabled()` at the widget root — as above — so the tile padding is authoritative. If you would rather let the system margins (or your own container) own the inset, pass `usesDefaultPadding: false` to the tile instead and leave `.contentMarginsDisabled()` off; a `customPadding: EdgeInsets(...)` argument replaces the default padding entirely.

The other three tiles follow the same `Tile(model:size:renderingMode:)` shape — pass `.small` / `.medium` / `.large` / `.accessoryRectangular` / `.accessoryCircular` and `.fullColor` / `.accented` / `.clear` / `.vibrant`:

```swift
SummaryTile(
    model: SummaryTileModel(
        title: "Morning brief",
        items: ["Design review moved to 11:30", "CI is green on main"],
        updatedAt: Date()
    ),
    size: .medium
)

ApprovalTile(
    model: ApprovalTileModel(
        title: "Send release notes to the beta list?",
        primaryURL: URL(string: "myapp://approvals/1/approve"),
        secondaryURL: URL(string: "myapp://approvals/1/dismiss")
    ),
    size: .medium
)

ResultTile(
    model: ResultTileModel(
        title: "Reply draft ready",
        preview: "Thanks for the detailed feedback — spot on.",
        primaryURL: URL(string: "myapp://results/42/open")
    ),
    size: .medium
)
```

Every model also carries a shared `WistileTileState` (`.normal`, `.empty`, `.stale`, `.error(message:recoveryHint:)`) so empty, stale, and blocked states render cleanly in every size. Action buttons render as WidgetKit-safe `Link`s when the model provides a URL.

---

## Using Wistile with AI Coding Assistants

Point your AI coding assistant (OpenCode, Cursor, Claude Code, Copilot) to [`spec/AI_CODING_GUIDE.md`](spec/AI_CODING_GUIDE.md) when scaffolding widgets. It encodes:

- Which of the 4 layouts fits your data model
- Copy-length budgets for Small / Medium / Large widgets
- Hard WidgetKit constraints (no `ScrollView`, no unsupported animations, timeline-safe views)
- Token names and rendering-mode rules for Tinted, Clear, and Lock Screen monochrome

---

## Repository Structure

```text
wistile/
├── Package.swift    # Swift Package Manager entry point (points to ios/)
├── spec/            # Platform-agnostic design spec, 4 AI layouts & AI assistant guide
├── tokens/          # Design tokens exported for Swift (iOS) & Kotlin (Android)
├── ios/             # SwiftUI WidgetKit library (iOS 17+) + tests
└── android/         # Phase 2: Jetpack Glance library + example app
```

---

## Roadmap

- [x] **v0.1 (In Progress)**: Platform-agnostic `spec/` & `tokens/`, iOS Swift Package (`iOS 17+`), 4 AI-native static UI layouts × 3 sizes × 4 rendering modes, AI coding assistant guide.
- [ ] **v0.2**: Dynamic refresh helpers & Live Activities for in-progress agent tasks and approvals.
- [ ] **Phase 2**: Android Jetpack Glance implementation sharing the same `spec/` & `tokens/`.

---

## License

[MIT](LICENSE)
