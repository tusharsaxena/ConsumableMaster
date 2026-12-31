# Test and sim mode re-look 2026-12-31, third — 01 Inventory (Ka0s Consumable Master)

Phase 1 of `/dev-copilot:wow-test-sim-mode-data release` (dev-copilot 3.2.0), run by the pre-release
chain on `feat/2026-12-30-pre-release` at `7de925d`. The last bundle is `docs/test-sim/2026-12-31-2/`
(`a169b91`); `prerelease.py holds` found it outdated by `48cb560`. The whole-addon matrix is in
`docs/test-sim/2026-12-09/`, and the later bundles hold what was added since. This run read what
changed since the last bundle and repeated the discovery greps; it did not rebuild the whole matrix.

**The shape of this addon's preview, unchanged.** There is no test-mode data set and no simulator. The
one positionable display is the macro bar, and its test mode is the **unlocked live bar** (preview-mode's
test-mode *Exception*; `docs/macro-bar.md`, *The unlocked bar is this addon's test mode*).

## What changed since the last bundle

Read as `git diff a169b91..HEAD` over `core/ modules/ settings/ defaults/ locales/ libs/` and the TOC.
One file changed.

| Change | What the player meets | Reaches the preview? |
|---|---|---|
| The Macros page's `[TIMING]` line is written for the first draw and each tab change, not for every redraw (`48cb560`; `renderMacros`, `settings/Category.lua:1107`) | Fewer lines in the debug console | No. It is a log line on a settings page, and what the page draws is the same |

## Sources

- **Standard:** v2.154.0 (2026-12-31), from the sibling `../WowAddonStandards` checkout, clean and at its
  remote's commit (`e0d5927`), the same commit the last bundle read.
- **Library:** LibKa0s v1.152.0. No Sim document applies, because the addon ships no simulator.
- **Clients:** `retail+forever` (`scripts/roster_clients.py ConsumableMaster`).

## 1.1 What the addon draws, new rows

None. No surface, rendering option, state or event-driven feature was added, changed or removed.

## 1.2 The inventory

- **A. Test mode:** the unlock, `MB.SetLocked` and `MB.ApplyLock` (`modules/MacroBar.lua:785`, `:761`). No
  data set and no state word.
- **B. The unlock preview:** the live bar with its gold wash and drag strip.
- **C. The simulator:** none. The discovery grep finds `LibKa0s-Sim-1.0` only in comments in
  `tests/test_sample_names.lua`.
- **D. One-shot previews:** the skin picker's eye, the same unlock (`core/SkinSetup.lua:534`).
- **E. Sample people:** none drawn. `tests/test_sample_names.lua` keeps it that way.
- **F. Suites:** those of the last bundle. The one new case (`tests/test_debugcoverage.lua`) and the one
  renamed case (`tests/test_macros_list.lua`) are about the log.
- **G. Smoke rows:** the one new row, DIAG-54, is about the log. No macro bar row changed.
- **H. Docs:** `docs/macro-bar.md` and `docs/scope.md`, unchanged since the last bundle.

## 1.4 The client split

The same on both clients. The preview names no game content of its own.

## 1.5 Secret values and combat

No path that draws the bar in combat changed. The older secret-value cases stand.

## 1.7 The baseline

Run on 2026-12-31 at `7de925d`, with output in the session scratchpad.

| Gate | Result |
|---|---|
| `ka0s-bounded luacheck .` | 0 warnings / 0 errors in 178 files |
| `lua5.1 tests/run.lua --jobs 1`, Retail and WoW Forever | 1804 passed, 0 failed, 1 skipped, 1805 total on each |
| `--jobs 4`, Retail and WoW Forever | The same counts on each |
| `python3 -m pytest -q tools/seeds` | 34 passed |
