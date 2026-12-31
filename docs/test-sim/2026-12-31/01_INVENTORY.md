# Test and sim mode re-look 2026-12-31 — 01 Inventory (Ka0s Consumable Master)

Phase 1 of `/dev-copilot:wow-test-sim-mode-data release` (dev-copilot 3.1.1), run by the pre-release
chain on `feat/2026-12-30-pre-release` at `abe1b32`. The last bundle is `docs/test-sim/2026-12-30/`
(`b785d10`); `prerelease.py holds` found it outdated by `ad2ebe9`. The whole-addon matrix is in
`docs/test-sim/2026-12-09/`, and the later bundles hold what was added since.

**The shape of this addon's preview, unchanged.** There is no test-mode data set and no simulator. The
one positionable display is the macro bar, and its test mode is the **unlocked live bar** (preview-mode's
test-mode *Exception*; `docs/macro-bar.md`, *The unlocked bar is this addon's test mode*).

## What changed since the last bundle

Read as `git diff b785d10..HEAD` over `core/ modules/ settings/ defaults/ locales/` and the TOC.

| Change | What the player meets | Reaches the preview? |
|---|---|---|
| The stack count's size, anchor point and offsets (`8523c35`; `BB.ApplyCount`, `modules/MacroBarButton.lua:276`) | Four new rows on Macro Bar → Button appearance | **Yes**, on every slot and flyout entry that has a count |
| *Empty button opacity* (`51c5711`; `BB.FadeEmpty`, `modules/MacroBarButton.lua:347`; `MB.RefreshEmpty`, `modules/MacroBar.lua:619`) | An empty slot's icon can be faded; asked again as a fight starts and ends | **Yes** |
| The flyout arrow is the catalog's chevron (`0833c0d`) | A new mark on each slot's band | **Yes**, same place and tint |
| Rows go gray below a switch that is off; plainer words (`9ec877b` to `8270170`) | Settings pages | No |
| Debug and report lines, among them why the bar shows (`ad2ebe9`; `BM.VisibilityResult`, `core/MacroBarModel.lua:175`) | The console and `/cm diagnostics` | No. The line does name the unlock when the unlock is what shows the bar |
| Seed lists, the third SavedVariables global, the resets' own file, LibKa0s v1.151.0 | Lists, storage, layout of code | No |

`ResolveVisibility`, `applyLock` and the unlock's fade did not change. `applyVisibility`'s callers only
gained a debug line.

## Sources

- **Standard:** v2.153.1 (2026-12-30), from the sibling `../WowAddonStandards` checkout, clean and at its
  remote's commit (`2a41941`). It is the version the last bundle names, so `preview-mode` has not moved.
- **Library:** LibKa0s v1.151.0. No Sim document applies, because the addon ships no simulator.
- **Clients:** `retail+forever` (`scripts/roster_clients.py ConsumableMaster`).

## 1.1 What the addon draws, new rows

- **The stack count:** size 0 (the game's), 1 to 7 (drawn as 8), typical, 32; nine anchor points; offsets
  -20 to 20; on a slot and on a flyout entry; on a 16 px button.
- **An empty slot's icon:** 100% (the default, nothing set), a middle value, 10%; a plain macro and an AIO
  macro, whose two halves differ in and out of combat.
- **The flyout arrow:** the chevron on four sides, and Blizzard's triangle with no library.

**Event-driven, in the player's words:** one new feature, "an AIO button fades or returns as a fight
starts and ends" (`PLAYER_REGEN_DISABLED` and `PLAYER_REGEN_ENABLED`).

## 1.2 The inventory

- **A. Test mode:** the unlock, `MB.SetLocked`, `MB.ApplyLock` and `applyVisibility`
  (`modules/MacroBar.lua`). No data set and no state word.
- **B. The unlock preview:** the live bar with its gold wash and drag strip, shown out of combat whatever
  the stored visibility says.
- **C. The simulator:** none.
- **D. One-shot previews:** the skin picker's eye, the same unlock (`core/SkinSetup.lua`, `PREVIEW`).
- **E. Sample people:** none drawn. `tests/test_sample_names.lua` keeps it that way.
- **F. Suites:** the cases the last bundle lists, plus `tests/test_macrobar_count.lua` (12 cases for the two
  new settings) and `tests/test_macrobar_flyout.lua:139` (the chevron). The empty-button cases drew slots
  by hand, and the combat one replaced `MB.RefreshEmpty` with a recorder, so no case ran that function.
- **G. Smoke rows:** BAR-54 (the chevron), BAR-55 (the count) and BAR-56 (the empty button) are new and
  blank. None of them unlocks the bar, and none sets the count's largest size or the 10% opacity.
- **H. Docs:** `docs/macro-bar.md`, `docs/scope.md`.

## 1.4 The client split

The same on both clients. The preview names no game content of its own.

## 1.5 Secret values and combat

The new combat path, `MB.RefreshEmpty`, reads this addon's own stored picks, and sets the opacity of an
icon texture, never of the secure button. It reads no value the client can hand over as a secret. The
count comes from `C_Item.GetItemCount`, as before. The older secret-value cases stand.

## 1.7 The baseline

Run on 2026-12-31 at `abe1b32`, with output in the session scratchpad.

| Gate | Result |
|---|---|
| `ka0s-bounded luacheck .` | 0 warnings / 0 errors in 178 files |
| `lua5.1 tests/run.lua --jobs 1`, Retail and WoW Forever | 1802 passed, 0 failed, 1 skipped, 1803 total on each |
| `--jobs 4`, Retail and WoW Forever | The same counts on each |
| `python3 -m pytest -q tools/seeds` | 34 passed |
