# 02 Candidates

Source: the tag's `CHANGELOG.md` v1.134.0 block and the run's host brief (Ka0sAddonsCommonTasks `docs/2026-12-15-FADE_AND_FOLDED_MARKER/plan-data/api-brief.md`). Base v1.133.0 (01_DELTA 3a).

## Class A, delivered on the copy (not offered)

- **A1. Library windows fade.** The debug console, its copy window, the perf panel and the icon browser and skin picker (fade in only) route through the fader. They read this addon's config once FF-2 registers it, the defaults until then. Escape still hides at once.

## Class B, host change

- **B1. The Window tab and the config (LibKa0s#98, calls C1, C2).** `O.FadeRows{ base = "general" }` on the General page's new *Window* tab, `general = { fade, fadeIn, fadeOut }` in `defaults/Profile.lua`, `W.RegisterFade(addonName, ...)` in `OnInitialize`. Owed by the standard (options-ui-§24) from this re-vendor.
- **B2. The macro bar through the fader (C3, C4, C8).** The bar is this addon's one HUD display. Owed by the standard (standalone-windows, *Fading in and out*).
- **B3. The fold's marker (C6).** Not applicable: this addon builds no folded window and no hand-built mode word (no test mode; the unlocked bar is the preview).

## Class C, whole-module adoption

No major is new.
