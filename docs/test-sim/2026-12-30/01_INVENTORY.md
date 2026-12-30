# Test and sim mode re-look 2026-12-30 — 01 Inventory (Ka0s Consumable Master)

Phase 1 of `/dev-copilot:wow-test-sim-mode-data release` (dev-copilot 3.1.0), run by the pre-release
chain on `feat/2026-12-30-pre-release` at `1506f6e`. The last bundle is `docs/test-sim/2026-12-26/`,
read at `70cf5d5`; `prerelease.py holds` found it outdated by `a8b9d15`. The older rows stay where they
were written: `docs/test-sim/2026-12-09/` holds the whole-addon matrix, and 2026-12-14, 2026-12-16 and
2026-12-26 the features added since.

**The shape of this addon's preview, unchanged.** Consumable Master has no test-mode data set and no
simulator. Its one positionable display is the macro bar, and its test mode is the **unlocked live
bar** (preview-mode's test-mode *Exception*: *Lock frame* is the switch, and there is no `test` verb and
no *Test mode* row; `docs/macro-bar.md`, *The unlocked bar is this addon's test mode*).

## What changed since the last bundle

Read as `git diff 70cf5d5..HEAD` over `core/ modules/ settings/ defaults/ locales/` and the TOC.
`modules/` and `locales/` did not change at all.

| Change | What the player meets | Reaches the preview? |
|---|---|---|
| *Tool window scale* (`settings/General.lua`, `defaults/Profile.lua`; LibKa0s#167) and the tooltip naming this addon's windows (`a8b9d15`, LibKa0s#179) | A fourth row on General → Window that sizes the library's own windows | No: it does not size the macro bar. It does size the skin picker, whose eye enters the unlock; the eye's route is the same |
| Complexity splits in `core/LifecycleSetup.lua`, `settings/Category.lua`, `settings/MacroBarSlots.lua` (`c5700b4`) | Nothing | No |
| Re-vendors, LibKa0s v1.142.0 to v1.150.0 | The composed rows' tooltips name their default | No: `WidgetsFade.lua` and the drag handle did not move; `OptionsSkinPicker.lua` minor 16 only places the picker at the tool scale |
| Versions 2.1.1 and 2.2.0; seed research, docs and README | Nothing drawn | No: no shipped seed list changed |

## Sources

- **Standard:** v2.153.1 (2026-12-30), from the sibling `../WowAddonStandards` checkout, clean and at the
  same commit as its remote (`2a41941`). `preview-mode` was read against v2.142.0, the version the last
  bundle names: the only edits are in *Kept current at every release* (when the re-look runs and which
  command records it). Its three counts are the same.
- **Library:** LibKa0s v1.150.0. No Sim document applies, because the addon ships no simulator.
- **Clients:** `retail+forever` (`scripts/roster_clients.py ConsumableMaster`).

## 1.1 What the addon draws

No new surface, state, display mode or event-driven feature on the bar or its flyout. The 55 rows of
2026-12-09 and the rows added by the three later bundles stand.

## 1.2 The inventory

- **A. Test mode:** the unlock, `MB.SetLocked` (`modules/MacroBar.lua:760`), `MB.ApplyLock` (`:737`) and
  `applyVisibility` (`:513`). No data set and no state word.
- **B. The unlock preview:** the live bar with its gold wash and drag strip, shown out of combat
  whatever the stored visibility says.
- **C. The simulator:** none.
- **D. One-shot previews:** the skin picker's eye, the same unlock (`core/SkinSetup.lua:534`).
- **E. Sample people:** none drawn. `tests/test_sample_names.lua` keeps it that way.
- **F. Suites:** the preview's cases in `tests/test_macrobar.lua`, `test_macrobar_chrome.lua`,
  `test_macrobar_display.lua`, `test_macrobar_layers.lua`, `test_skin_picker.lua` and `test_fade.lua`
  (`:301` and `:331` drive the unlock under the live fader). All still in `docs/test-cases.md`.
- **G. Smoke rows:** BAR-51 to BAR-53, FOREVER-27, CM51-8, CM51-9, FADE-12 and IRRCM-3 are the rows
  earlier re-looks added or relied on. All of them carry the owner's pass. FADE-15, the
  tool scale's tooltip, is still blank; it checks a settings row, not the preview.
- **H. Docs:** `docs/macro-bar.md` (the unlocked bar, the fade), `docs/scope.md`.

## 1.4 The client split

The same on both clients. The preview names no game content of its own: it draws the player's items and
spells, plus the per-client empty-state icon that `tests/test_forever.lua` pins.

## 1.5 Secret values and combat

No combat path changed. The secret cooldown and GCD-curve paths keep their cases under the kit's secret
simulator (2026-12-09 TS-3), and the in-combat talent read keeps its own (2026-12-14 TS-4).

## 1.7 The baseline

Run on 2026-12-30 at `1506f6e`, with output in the session scratchpad.

| Gate | Result |
|---|---|
| `ka0s-bounded luacheck .` | 0 warnings / 0 errors in 176 files |
| `lua5.1 tests/run.lua`, Retail | 1767 passed, 0 failed, 1 skipped, 1768 total |
| The same as WoW Forever | 1767 passed, 0 failed, 1 skipped, 1768 total |
| `--jobs auto`, Retail and WoW Forever | The same counts on each |
| `python3 -m pytest -q tools/seeds` | **33 passed, 1 failed**: `test_the_newest_bundle_of_each_flavor_is_fully_ruled` |

The seed failure predates this step. It waits on the owner's rulings for the 8 new candidates in the
2026-12-30 seed bundles and touches nothing the preview draws.
