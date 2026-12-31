# Test and sim mode re-look 2026-12-31, second — 01 Inventory (Ka0s Consumable Master)

Phase 1 of `/dev-copilot:wow-test-sim-mode-data release` (dev-copilot 3.2.0), run by the pre-release
chain on `feat/2026-12-30-pre-release` at `a1740ad`. The last bundle is `docs/test-sim/2026-12-31/`
(`4a1cc9f`); `prerelease.py holds` found it outdated by `ffa5d75`. The whole-addon matrix is in
`docs/test-sim/2026-12-09/`, and the later bundles hold what was added since.

**The shape of this addon's preview, unchanged.** There is no test-mode data set and no simulator. The
one positionable display is the macro bar, and its test mode is the **unlocked live bar** (preview-mode's
test-mode *Exception*; `docs/macro-bar.md`, *The unlocked bar is this addon's test mode*).

## What changed since the last bundle

Read as `git diff 4a1cc9f..HEAD` over `core/ modules/ settings/ defaults/ locales/ libs/` and the TOC.
Nothing under `modules/`, `defaults/` or `locales/` changed, and neither did the TOC.

| Change | What the player meets | Reaches the preview? |
|---|---|---|
| Macro Bar → Buttons logs its slot list only when it changes (`ffa5d75`; `KCM.Settings.ListDebug`, `settings/CategoryPools.lua:130`, used at `settings/MacroBarSlots.lua:445`) | Fewer `[Bar] bound` lines in the debug console | No. It is a log line on a settings page |
| The profile handler no longer forgets unsaved settings text (`a9a1695`, `bc0a206`; `core/ConsumableMaster.lua:728`) | Nothing: no settings row is a text box | No. The migrations still run at the same place, and the bar is re-applied after them |
| LibKa0s v1.152.0: settings text boxes are AceGUI's own again, and the save box is for an addon's own windows | Nothing: this addon uses neither | No. `WidgetsDragHandle`, `WidgetsFade` and the skin files did not move |

## Sources

- **Standard:** v2.154.0 (2026-12-31), from the sibling `../WowAddonStandards` checkout, clean and at its
  remote's commit (`e0d5927`). `preview-mode` has not changed since v2.153.1, the version the last bundle
  names. What v2.154.0 adds is the save box, which does not touch a preview.
- **Library:** LibKa0s v1.152.0. No Sim document applies, because the addon ships no simulator.
- **Clients:** `retail+forever` (`scripts/roster_clients.py ConsumableMaster`).

## 1.1 What the addon draws, new rows

None. No surface, rendering option, state or event-driven feature was added, changed or removed.

## 1.2 The inventory

- **A. Test mode:** the unlock, `MB.SetLocked` and `MB.ApplyLock` (`modules/MacroBar.lua:785`, `:761`), and
  the visibility it feeds (`:542`). No data set and no state word.
- **B. The unlock preview:** the live bar with its gold wash and drag strip.
- **C. The simulator:** none. The discovery grep finds no `LibKa0s-Sim-1.0` or strip outside comments in
  `tests/test_sample_names.lua`.
- **D. One-shot previews:** the skin picker's eye, the same unlock (`core/SkinSetup.lua:524`).
- **E. Sample people:** none drawn. `tests/test_sample_names.lua` keeps it that way.
- **F. Suites:** those of the last bundle, unchanged. The one new case (`tests/test_debugcoverage.lua`) is
  about the log. The case that left (`tests/test_profiles.lua`) was about unsaved settings text.
- **G. Smoke rows:** the one new row, DIAG-53, is about the log. BAR-54 to BAR-63 are unchanged and blank.
- **H. Docs:** `docs/macro-bar.md`, `docs/scope.md`. Both still describe the preview correctly.

## 1.4 The client split

The same on both clients. The preview names no game content of its own.

## 1.5 Secret values and combat

No path that runs in combat changed. The older secret-value cases stand.

## 1.7 The baseline

Run on 2026-12-31 at `a1740ad`, with output in the session scratchpad.

| Gate | Result |
|---|---|
| `ka0s-bounded luacheck .` | 0 warnings / 0 errors in 178 files |
| `lua5.1 tests/run.lua --jobs 1`, Retail and WoW Forever | 1803 passed, 0 failed, 1 skipped, 1804 total on each |
| `--jobs 4`, Retail and WoW Forever | The same counts on each |
| `python3 -m pytest -q tools/seeds` | 34 passed |
