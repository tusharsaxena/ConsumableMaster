# Summary: LibKa0s v1.149.0 -> v1.150.0

- **Base:** v1.149.0, from the provenance line. The only minor that moved is `ForeverDBCreatures.lua` 5 -> 6, which this
  addon does not ship. Test kit 83 -> 84. No span bundle and no base correction were owed.
- **What changed on disk:** `tests/_kit/framework.lua`, `tests/_kit/degradation.lua` and `CLAUDE.md`. `libs/LibKa0s/` is
  the same as before after the prunes.
- **Blockers:** none.
- **Declarations:** the icons and forever lines are kept. The prune kept 21 icon files (18 declared marks and their
  licenses) and removed 5821, with 362 sound files and the Forever set: `LibKa0sForever.xml`, `ForeverDB.lua`,
  `ForeverDBCreatures.lua`, `ForeverDBLoad.lua`, `ForeverDBSources.lua`, `ForeverDBSpots.lua`, `ForeverDBStore.lua`,
  `GatherNodes.lua`, `Recipes.lua` and `RecipesForever.lua`. No TOC line, README credit or stub mirror changed.
- **Corrected in passing:** `CLAUDE.md` said `LibKa0sForever.xml` lists seven files. It lists nine.
- **Adopted, declined, unreached:** nothing, because there was no candidate.
- **Owed in game:** nothing. No file the client loads has changed.
- **Gate:** `lua5.1 tests/run.lua` 1767 passed, 0 failed, 1 skipped, plain and with `--jobs auto`, on Retail and on WoW
  Forever. `luacheck` 0 warnings, 0 errors in 176 files. `tools/seeds`: 34 passed.
