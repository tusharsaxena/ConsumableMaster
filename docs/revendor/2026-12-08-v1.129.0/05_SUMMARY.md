# 05 Summary

- Tag moved v1.124.1 -> v1.129.0, base taken from the CLAUDE.md provenance line (01_DELTA.md 3a). Kit revision 68 -> 72.
  46 payload files move a minor or are new (01_DELTA.md 3c); six files are new (Recipes, RecipesForever, GatherNodes,
  Export, ExportWindow, IconBrowserLease), none removed, no `NEEDS_*` floor rises. This settles CM-13 (the
  collection split): every file is at the sweep tag's minor.
- Span bundle: none (3h). Base correction: none (Step 0 `ok`).
- Contract blocker: one, Skin minor 19's facade `S.Escape`, caught by `tests/test_skin.lua`'s parity case and fixed
  in the re-vendor commit by adding `S.Escape` to the degraded facade (aa28073).
- `LibKa0s icons:` line kept as written; the prune removed the 362 voice-pack files (no sounds line) and cut
  `media/icons/` to the declaration. README credits unchanged (same icon sets). No provenance split, no dead stub
  mirror.
- Arrived for free: 02_CANDIDATES.md, class A.
- Adopted: DebugLog `unchangedSuffix`, CM-17 (3be22a8); `O.SkinNoticeArm` (8f2e207); `ROW_VSPACER` at the #127
  rows one and two (7a3b9e4); Slash `isPerfHeld` (df43c99).
- Declined (run register, not issues): the #127 row-three numbers, `O.TextRow` for `Helpers.Label`,
  `Kit.flushNotes`, `Skin.Escape`, function tooltips, `Core.PixelStop`, `place.width`, `SetTint`,
  `CreateMediaPicker`, the IconBrowser picker seam, the kit hook recorder and `afterSuite`, Export, Recipes and the
  unconsumed majors' members: 15 rows in Ka0sAddonsCommonTasks
  `docs/2026-12-08-COLLECTION_SWEEP/plan-data/declines/ConsumableMaster.md`.
- Smoke owed (owner): DIAG-46 (the held-pass wording), PRIO-34 (the legend's 4 -> 8 gap), and the SKIN rows for the
  Skin tab's new note gap.
- Gates, each commit: `ka0s-bounded luacheck .` 0 warnings / 0 errors; `ka0s-bounded lua tests/run.lua` green under
  the default and `KA0S_KIT_CLIENT=forever` profiles (1666 at the re-vendor, 1671 passed, 0 failed, 1 skipped at the
  end); `pytest tools/seeds` 34 passed. `tests/perf.lua` after the copy exits 0.
