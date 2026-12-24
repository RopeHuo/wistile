# Wistile for Android (Stage 2 — planned)

Android support for Wistile is planned for **Stage 2** using Jetpack Glance.

The platform-agnostic sources already in this repository are designed to be
reused directly:

- `../tokens/wistile.tokens.json` — semantic colors (light/dark), type scale,
  spacing, radii, and rendering-mode rules shared with iOS.
- `../spec/DESIGN_SPEC.md` — the four AI layouts (`Summary`, `TaskProgress`,
  `Approval`, `Result`) with slot budgets that map to Glance size breakpoints
  (`compact` → Small, `wide` → Medium, `expanded` → Large; see
  `sizeClass.androidPlanned` in the tokens file).
- `../spec/AI_CODING_GUIDE.md` — constraints for humans and AI assistants
  generating widgets with Wistile.

No Android code ships in v0.1.0 (iOS 17+ only). When Stage 2 lands, the Glance
implementation will expose the same four component names and the same token
names so app teams can share copies, budgets, and state handling across
platforms.
