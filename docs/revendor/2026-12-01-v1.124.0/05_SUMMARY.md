# 05 Summary

Written 2026-12-01 by item RV124-CM (the re-vendor) and extended by each M2 item. `02_CANDIDATES.md`,
`03_DECISIONS.md` and `04_EXECUTION_PLAN.md` landed with RV124A-CM, the repo's first M2 item.

- Tag moved v1.113.0 -> v1.124.0, base taken from the CLAUDE.md provenance line (it agrees with the last payload
  commit, `a7d7cbe`). Kit revision 60 -> 68. 33 files moved a minor or are new (01_DELTA.md 3c), among them the new
  majors TooltipBlock, ForeverDB, Verdict and Feed, none consumed here.
- Both content diffs against the tag were empty before the prune, and both byte diffs as well.
- Span bundle: `2026-12-01-v1.109.0-v1.113.0/` (v1.109.0, v1.111.0, v1.112.0, v1.113.0). Base correction: none.
- Blockers fixed in the re-vendor commit: the `test_toc_paths` kit suite entry in `tests/run.lua`, and
  `OptionsIconChooser` added to `tests/test_libka0s.lua`'s Options row (files and paired), after `OptionsMedia` as in
  `LibKa0s.xml`. Not owed: the surface-parity case projects only the members this addon calls, so the five
  `O.IconChooser*` names need nothing; no exact-minor pin; TOC comment paths resolve.
- LibKa0s icons: line kept as written. Prune: icons unchanged (the new non-icon `media/icons/CREDITS.txt` ships with
  the folder), the tag's 362 sound files pruned from the copy (no `LibKa0s sounds:` line means none; none was
  vendored before). README credits unchanged (Open Iconic, Phosphor). Dead stub mirrors: none.
- `docs/test-cases.md` regenerated and the README Tests badge moved 1597 -> 1599 (kit suite test_toc_paths, 2 cases).
- Gate: `ka0s-bounded lua tests/run.lua` 1599 passed, 0 failed, 1 skipped (1600) under the default profile and under
  `KA0S_KIT_CLIENT=forever`; `ka0s-bounded luacheck .` 0 warnings / 0 errors in 167 files; `python3 -m pytest -q
  tools/seeds` 34 passed; nothing addon-owned over 1500 lines (the kit's layout-cap gate passes).
- **Adopted / declined / unreached:** the run decided these upfront (`03_DECISIONS.md`). Adopted: `placeor`,
  `followgrowth` and `hidefor` (RV124A-CM), `placespec` (PS-CM, owner ruling) and `iconchooser` (IC-CM, owner
  ruling). Declined: none. Every other new surface is recorded as not applicable in `02_CANDIDATES.md`.

## M2

- **RV124A-CM (placeor, followgrowth, hidefor).** `MD.PlaceBody` (`core/MacroDisplay.lua`) now places through
  `Tip.PlaceOr(tip, element, "body")` and then `Tip.FollowGrowth(tip, element)`, so a bar or flyout tooltip
  the client refills after `Show` is placed again at its new size; `tipLib` feature-detects `PlaceOr`.
  Retired: `MD.PlaceBody`'s own `PlaceBeside`-else-`SetPoint` chain; the bare attach-above and `TIP_GAP` stay
  only for no minor-2 copy at all. New `MD.HideTooltip(owner)` (the library's `HideFor`, a bare hide only
  without a minor-2 copy) serves every `OnLeave` that hid `GameTooltip`: the slot
  (`modules/MacroBarButton.lua`), the flyout entry (`modules/MacroBarFlyout.lua`) and the four Settings canvas
  rows (`modules/KCMItemRow.lua`, `modules/KCMMacroDragIcon.lua`, `settings/MacroBarSlots.lua`,
  `settings/StatPriority.lua`); `KCMMacroDragIcon.lua`'s now-unused `GameTooltip` upvalue is dropped. No icon
  drawn, so the `LibKa0s icons:` line and the prune are unchanged. Tests: the twelve existing cases in
  `tests/test_macrobar_tooltips.lua` pass unchanged; ten cases added (two characterizations that pass before
  and after: PlaceBody's answers and a slot hiding its own tooltip; then PlaceOr remembered as one call, growth
  re-placement for a slot and a flyout entry, the follow ending on another owner, the canvas path not followed,
  HideFor for a slot and for a built flyout entry, and a source guard that no own file outside
  `core/MacroDisplay.lua` hides `GameTooltip` bare). Docs: `docs/ARCHITECTURE.md` *Tooltip placement* and the
  Tooltip-1.0 adoption line. Smoke: BAR-47, BAR-48. Gate: luacheck 0 warnings / 0 errors in 167 files; Retail
  1609 passed, 0 failed, 1 skipped (1610); Forever 1609 passed, 0 failed, 1 skipped (1610); seeds 34 passed;
  largest touched authored file 864 lines. `tests/perf.lua` records two allocation ceilings over
  (`recompute` 275885 bytes/iter against 252000, `dormant` 6400 against 6144), byte-identical on `master` and
  on RV124-CM's head, so neither this item nor the re-vendor moved them; perf gates the tag, not the commit.
  `docs/test-cases.md` regenerated and the README badge set to 1609/1609.
- **PS-CM (placespec).** Pending; this summary is extended with its commit.
- **IC-CM (iconchooser).** New profile setting `emptyMacroIcon` (`defaults/Profile.lua`, default `KCM.EMPTY_ICON`, no
  migration) and its `macros` schema row (`settings/Category.lua`; FileDataID-only `validate`, recompute on apply).
  `MacroManager.EmptyIcon` reads it for every empty-state write (`iconFor`, the composite's empty sentinel); active
  macros keep 134400. `MacroDisplay.Texture`'s never-written fallback follows it. Every Macros tab (single,
  composite, Retail poison) draws `O.IconChooser` (`fileIdOnly`, `db = KCM.db`) under the drag icon, feature-detected.
  `search` (the icon browser's search glyph) declared on the `LibKa0s icons:` line and the tag's `prune-icons.lua`
  re-run (19 files kept). Tests: new `tests/test_empty_macro_icon.lua` (four characterization cases of today's icons
  first, then eight for the setting, its row, the CLI refusal, the bar fallback and the chooser's pick, path refusal
  and reset); `tests/test_schema.lua`'s row count 101 -> 102 and its stored-row guard gain the row. Docs:
  `docs/schema.md`, `docs/settings-panel.md`, the IconBrowser line in `CLAUDE.md` and `docs/ARCHITECTURE.md`. Smoke:
  MACRO-24, MACRO-25. Gate: luacheck 0 warnings / 0 errors in 168 files; Retail 1627 passed, 0 failed, 1 skipped
  (1628); Forever 1627 passed, 0 failed, 1 skipped (1628); seeds 34 passed; largest touched authored file 1131 lines
  (`settings/Category.lua`). `tests/perf.lua`'s two allocation ceilings stay over by the same bytes as before
  (`recompute` 275885, `dormant` 6400), so this item did not move them. `docs/test-cases.md` regenerated and the README
  badge set to 1627/1627.
