# 04 Execution plan (ConsumableMaster): LibKa0s v1.113.0 -> v1.124.0

Run: Ka0sAddonsCommonTasks `docs/2026-12-01-REVENDOR_LIBKA0S_V1_124/`, branch
`feat/2026-12-01-revendor-libka0s-v1-124`. Git is the state: an item is done when a commit whose
subject starts `<ID>: ` exists on the branch.

| Order | Item | Milestone | What | Depends on | Smoke |
|---|---|---|---|---|---|
| 1 | RV124-CM | M1 | Re-vendor LibKa0s v1.113.0 -> v1.124.0 (blockers: kit suite `test_toc_paths`, `OptionsIconChooser` in `tests/test_libka0s.lua`'s Options row) | - | SM-01 |
| 2 | RV124A-CM | M2 | Clear-win adoptions `placeor`, `followgrowth`, `hidefor`: the bar's tooltips on Tooltip minor 2 `PlaceOr` / `FollowGrowth` / `HideFor`, `MD.PlaceBody`'s own chain retired; this bundle's 02-05 land with it | RV124-CM | BAR-47, BAR-48 |
| 3 | PS-CM | M2 | DragHandle place spec on the macro bar's unlock strip (#120), per the lead's PS-* detail rulings | RV124A-CM | SM-PS |
| 4 | IC-CM | M2 | "Empty macro icon" profile setting with an `O.IconChooser` row (fileIdOnly) on the Macros page, read only by the empty-state icon | RV124A-CM | SM-IC |
| 5 | SD124-CM | M3 | Comprehensive sync-docs | M2 | - |

Each item: characterization tests first (asserting what is drawn or stored), then the new-behaviour
test, then the adoption. Gate per commit: `ka0s-bounded luacheck .` 0/0, `ka0s-bounded lua
tests/run.lua` and `KA0S_KIT_CLIENT=forever` both 0 failed, `python3 -m pytest -q tools/seeds`, the
1500-line cap; `tests/perf.lua` is recorded (it gates the tag, not the commit). `docs/test-cases.md`
regenerated and the README badge in step. A newly drawn catalog icon is declared on the CLAUDE.md
`LibKa0s icons:` line and pruned in the same commit.
