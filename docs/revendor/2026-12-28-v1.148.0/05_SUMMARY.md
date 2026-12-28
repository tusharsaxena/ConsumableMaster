# Summary: LibKa0s v1.145.0 -> v1.148.0

- **Base:** v1.145.0, from the provenance line. Per-file minors are in `01_DELTA.md`. Test kit 82 -> 83.
- **For free:** composed rows say their default at the hover.
- **Blockers:** none.
- **Declarations:** icons and forever lines kept. The prune removed the undeclared icons and sounds and the ten Forever
  files (ForeverDB, ForeverDBCreatures, ForeverDBLoad, ForeverDBSources, ForeverDBSpots, ForeverDBStore, GatherNodes,
  Recipes, RecipesForever and `LibKa0sForever.xml`). No TOC line and no README credit changed.
- **Adopted:** Tool window scale (`general.toolScale`), in the re-vendor's own commit.
- **Later items:** none. Nothing declined, so no issue was filed.
- **Owed in game:** FADE-13 and FADE-14, not run yet.
- **Gate:** `lua tests/run.lua` 1766 passed, 0 failed, 1 skipped on Retail; the same on WoW Forever; the same with `--jobs`.
  `luacheck` 0/0. Complexity: 0 over CCN 15 (max 15). `tools/seeds`: 34 passed.
- **Offline perf** (recorded, not a commit gate): 54 checks on Retail and 58 on WoW Forever. Six byte ceilings moved in `tests/perf.lua`: `generalTabWindow` for the
  fourth row, the other five for the library's default sentence. After that, all are within.
