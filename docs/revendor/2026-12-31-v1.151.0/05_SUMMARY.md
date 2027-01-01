# Summary: LibKa0s v1.150.0 -> v1.151.0

- **Base:** v1.150.0, from the provenance line. `Options.lua` 43 -> 44, `OptionsWidgets.lua` 49 -> 50, and two new files,
  `OptionsSaveBox.lua` 1 and `WidgetsSaveBox.lua` 1. Test kit still 84. No span bundle and no base correction were owed.
- **Blockers, both fixed with the payload:**
  - The profile handler (`core/ConsumableMaster.lua`) now calls `O.DropSaveDrafts()` on a switch, a copy and a reset, after
    the migrations. `settings/OptionsSetup.lua`'s stub carries a no-op for it. A new case in `tests/test_profiles.lua`
    holds it, and fails without the call.
  - `tests/test_libka0s.lua` lists `OptionsSaveBox`.
- **Declarations:** the icons and forever lines are kept. The prune kept 21 icon files (18 declared marks and their
  licenses) and removed 5821, with 362 sound files and the Forever set: `LibKa0sForever.xml`, `ForeverDB.lua`,
  `ForeverDBCreatures.lua`, `ForeverDBLoad.lua`, `ForeverDBSources.lua`, `ForeverDBSpots.lua`, `ForeverDBStore.lua`,
  `GatherNodes.lua`, `Recipes.lua` and `RecipesForever.lua`. No TOC line, README credit or stub mirror changed.
- **Adopted, declined, unreached:** nothing, because there was no candidate.
- **Owed in game:** nothing new. The changelog asks for a smoke row for a consumer's text rows, and this addon has none.
- **Gate:** `lua5.1 tests/run.lua` 1768 passed, 0 failed, 1 skipped, plain and with `--jobs 4`, on Retail and on WoW
  Forever. `luacheck` 0 warnings, 0 errors in 176 files. `tools/seeds`: 34 passed.
