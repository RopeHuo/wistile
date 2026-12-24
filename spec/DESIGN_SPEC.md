# Wistile Design Specification (v0.1)

Platform-agnostic visual, layout, and interaction specification for **Wistile** — an open-source UI library for AI-era widgets.

- **v1 Target**: iOS 17+ (`WidgetKit` / SwiftUI), with progressive enhancement (`#available`) for iOS 18 Tinted mode and iOS 26 Clear / Liquid Glass mode.
- **Phase 2 Target**: Android (`Jetpack Glance`), reusing the same token names, layout skeletons, and slot budgets mapped to responsive size breakpoints.
- **Source Tokens**: `../tokens/wistile.tokens.json`

---

## 1. Design Principles

1. **Native Restraint**: Widgets live on the user's home screen beside system apps. Use neutral surfaces, tight typographic hierarchy, and generous whitespace instead of neon gradients, glow effects, or heavy borders.
2. **One Glance, One Job**: Every tile answers a single question in under 2 seconds. Never stack two unrelated modules inside one widget.
3. **Mode-First Rendering**: Every component must look intentional in all four system rendering modes (`fullColor`, `accented` / Tinted, `clear` / Liquid Glass, and `vibrant` / Lock Screen monochrome) without breaking contrast.
4. **Strict Slot Budgets**: AI output is variable-length. Every text slot has an explicit line limit and truncation behavior so real LLM outputs never overflow or clip mid-glyph.
5. **Concentric Geometry**: Inner rounded cards, buttons, and pills align concentrically with the system container (`ContainerRelativeShape` on iOS). Never hardcode a conflicting outer corner radius.

---

## 2. Shared Tile Anatomy

Every Wistile component shares the same three-zone vertical skeleton:

```
┌─────────────────────────────────────┐
│ Header: [StatusDot] Eyebrow   [Meta]│  <- 1 line, 11pt semibold
│                                     │
│ Body:   Title / Metric / Structured │  <- Primary AI content
│         Content / Preview Block     │
│                                     │
│ Footer: Timestamp OR Action Row     │  <- Pinned to bottom via Spacer
└─────────────────────────────────────┘
```

- **Header (`TileHeader`)**:
  - Left: 7pt semantic `StatusDot` + single-line `eyebrow` label (`lineLimit(1)`).
  - Right (optional, Medium/Large only): single compact `Chip` or step counter (`3/5`, `2 pending`). Never put more than one chip in the header.
- **Footer (`TileFooter`)**:
  - Informational tiles (`SummaryTile`, `TaskProgressTile`): muted 11pt single-line timestamp or next-refresh hint (`Updated 2m ago`).
  - Actionable tiles (`ApprovalTile`, `ResultTile`): 32pt-tall action row (1 primary button on Small, max 2 buttons on Medium/Large).

---

## 3. The Four AI Content Layouts

### 3.1 `SummaryTile` (AI Summary / Brief)

**Use case**: Daily digest, inbox/PR/meeting summary, market or news brief.

| Size | Header | Body | Footer |
| --- | --- | --- | --- |
| **Small** (`158×158`) | Dot (`status.summary`) + Eyebrow | Bold headline (`headline`, `lineLimit(2)`) + concise takeaway (`body`, `lineLimit(2)`) | Timestamp (`footnote`, `lineLimit(1)`) |
| **Medium** (`338×158`) | Dot + Eyebrow + optional count chip | Title (`headline`, `lineLimit(1)`) + up to **2** numbered or bulleted items (`body`, `lineLimit(1)` each, 18pt `indexBadge`) | Timestamp (`footnote`) |
| **Large** (`338×354`) | Dot + Eyebrow + count chip | Title (`title`, `lineLimit(2)`) + **3–4** structured summary items (`body`, `lineLimit(2)` each, separated by `10pt` gap) + optional highlighted takeaway block (`surface.subtle`, `radius.innerCard`) | Timestamp + source count |
| **Lock Screen** (`accessoryRectangular`) | Eyebrow (`lineLimit(1)`) | Headline (`lineLimit(2)`) | — |

---

### 3.2 `TaskProgressTile` (In-Progress AI Task)

**Use case**: Deep research run, code agent job, video/audio generation, batch sync.

| Size | Header | Body | Footer |
| --- | --- | --- | --- |
| **Small** (`158×158`) | Dot (`status.running`) + Eyebrow | Current step title (`headline`, `lineLimit(2)`) + tabular percentage or step ratio (`metricSmall`, e.g. `68%`) + 6pt linear progress bar (`status.running` over `track.progress`) | ETA or elapsed time (`footnote`) |
| **Medium** (`338×158`) | Dot + Eyebrow + right-aligned tabular percentage (`68%`) | Task title (`headline`, `lineLimit(1)`) + current active step subtitle (`body`, `lineLimit(1)`) + 6pt linear progress bar | Step ratio (`Step 3 of 5`) + ETA |
| **Large** (`338×354`) | Dot + Eyebrow + status chip (`Running`) | Task title (`title`, `lineLimit(1)`) + 6pt progress bar + vertical checklist of **3–5 steps** (16pt circular indicator: `done` filled check, `active` double-ring blue, `pending` hairline ring; each step `lineLimit(1)`) | Elapsed time + current sub-status |
| **Lock Screen** (`accessoryRectangular` / `accessoryCircular`) | Rectangular: Eyebrow + percent; Circular: compact gauge/ring with tabular `%` | Rectangular: Task title (`lineLimit(1)`) + 4pt progress bar | — |

---

### 3.3 `ApprovalTile` (Pending Confirmation / Human-in-the-Loop)

**Use case**: Agent asking to send an email, merge a PR, approve a spend, or publish a draft.

| Size | Header | Body | Footer |
| --- | --- | --- | --- |
| **Small** (`158×158`) | Dot (`status.pending`) + Eyebrow | Action summary (`headline`, `lineLimit(2)`) + target metadata (`footnote`, `lineLimit(1)`) | Single full-width primary button (`Approve` / `Review`, 32pt height) or deep-link tap |
| **Medium** (`338×158`) | Dot + Eyebrow + queue count chip (`1 of 3`) | Action title (`headline`, `lineLimit(1)`) + key impact detail (`body`, `lineLimit(1)`, e.g. recipient/amount/repo) | Two equal-width 32pt buttons: Secondary (`Dismiss` / `Later`, `action.secondary*`) + Primary (`Approve`, `action.primary*`) |
| **Large** (`338×354`) | Dot + Eyebrow + queue count chip | Action title (`title`, `lineLimit(2)`) + preview quote/diff card (`surface.subtle`, `radius.innerCard`, 12pt padding, `body`, `lineLimit(5)`) + impact metadata row | Two equal-width 32pt buttons (`Reject` / `Approve`) wired to iOS 17+ `AppIntent` |
| **Lock Screen** (`accessoryRectangular`) | Eyebrow (`Pending`) | Action title (`lineLimit(2)`) | Deep-links into app review screen |

**Interaction rule**: On iOS 17+, buttons bind to `AppIntent` (`Button(intent:)`). When `intent` is omitted, the tile falls back to `widgetURL` deep-linking so developers can adopt static layouts first.

---

### 3.4 `ResultTile` (Generated Result / Output Preview)

**Use case**: Drafted reply, generated image/artifact, SQL/code snippet, completed report ready to copy or open.

| Size | Header | Body | Footer |
| --- | --- | --- | --- |
| **Small** (`158×158`) | Dot (`status.success`) + Eyebrow | Result title (`headline`, `lineLimit(1)`) + 2-line preview excerpt (`body`, `lineLimit(2)`) or thumbnail preview (`radius.innerCard`) | Timestamp or `Open` label |
| **Medium** (`338×158`) | Dot + Eyebrow + artifact type chip (`Draft`, `Code`, `Image`) | Preview container (`surface.subtle`, `radius.innerCard`, `lineLimit(2)` text or left thumbnail + right 2-line summary) | Timestamp on left + compact `Copy` / `Open` action on right |
| **Large** (`338×354`) | Dot + Eyebrow + artifact type chip | Result title (`title`, `lineLimit(1)`) + generous preview container (`surface.subtle`, `radius.innerCard`, up to 6 lines of formatted text/monospace snippet or 16:9 media preview) | Two compact actions (`Copy`, `Open`) or metadata + primary `Open` |
| **Lock Screen** (`accessoryRectangular`) | Eyebrow (`Ready`) | Result title (`lineLimit(1)`) + 1-line snippet (`lineLimit(1)`) | — |

---

## 4. Rendering Mode Matrix

Developers must never hardcode light-only colors or opaque inner fills without checking `widgetRenderingMode`:

| Element | Full Color (`fullColor`) | Tinted (`accented`, iOS 18+) | Clear / Liquid Glass (`clear`, iOS 26+) | Lock Screen (`vibrant`) |
| --- | --- | --- | --- | --- |
| Outer background | `surface.canvas` via `.containerBackground` | System tinted material | System Liquid Glass (`#available`) | System Lock Screen material |
| Status dot | Semantic status color | `.widgetAccentable()` | White / primary foreground | Primary foreground |
| Progress bar fill | `status.running` | `.widgetAccentable()` | Primary foreground | Primary foreground (4pt height) |
| Progress bar track | `track.progress` | Primary at `0.28` opacity | Primary at `0.25` opacity | Primary at `0.28` opacity |
| Inner quote / preview card | `surface.subtle` | Primary at `0.10` opacity + hairline border | `rgba(255,255,255,0.12)` + hairline border (no opaque fill) | Hairline border or subtle `0.12` fill |
| Primary button | `action.primaryBackground` + `primaryForeground` | `.widgetAccentable()` fill or capsule outline | Translucent glass pill with high-contrast label | Not shown (deep-link only) |
| Secondary text | `text.secondary` / `text.muted` | Primary at `0.78` / `0.62` opacity | Primary at `0.85` / `0.68` opacity | `.secondary` foreground style |

---

## 5. Required Edge States (QA Baseline)

Every layout must implement all four states cleanly:

1. **Empty State**: Eyebrow remains visible; body shows a single calm 1–2 line message (`No pending approvals`, `All caught up`) in `text.tertiary` with no loud illustrations.
2. **Placeholder / Redacted State**: Respects SwiftUI `.redacted(reason: .placeholder)` without collapsing vertical spacing or shifting the footer.
3. **Stale Data State**: When `updatedAt` exceeds the developer's freshness threshold, the footer shows a subtle `Stale · 2h ago` label in `text.muted` (never a jarring red banner).
4. **Error / Blocked State**: Status dot switches to `status.error`; body shows a 1-line cause + 1-line recovery hint (`Sync paused · Open app to reconnect`).
5. **Text Overflow & Mixed CJK/Latin**: Test every slot with both long English strings and dense Chinese/Japanese strings at default and +1 Dynamic Type sizes; verify zero mid-character vertical clipping.
