# 02 Candidates

Sources: `git -C ../LibKa0s log --oneline v1.137.0..v1.138.0`, the tag's `CHANGELOG.md` v1.138.0 block (each section's *What a consumer owes* and *To adopt*), and the `docs/api/` documents of the moved majors. The run's plan (Ka0sAddonsCommonTasks `docs/2026-12-21-IS_REDESIGN_LK140/04_EXECUTION_PLAN.md`, M3 adoption matrix, ConsumableMaster row: "#161 (five sites). #154: drop its deviation."; owner ruling R18 for the icon crop) pre-decides adoption, so 03 records decisions without an interview.

## A. Delivered on the copy (no host change)

- **A1. The 0.08 icon crop inside the library** (CoreIcon 1, SkinPaintControls 22, Widgets 35, WidgetsAutocomplete 9, OptionsIdSuggest 3, OptionsIdList 10, OptionsIconChooser 3, IconBrowserWindow 4): the icon chooser, the icon browser and `S.IconBorder` crop game icon art at 0.08.
- **A2. Header titles bounded against their controls** (SkinPaintTitle 1, SkinPaintExtras 20, WidgetsHeader 8, LibKa0s#140): every `S.Header` title, this addon's settings window and console included.
- **A3. `S.Font` role and the fold's mode word in the title's font** (SkinPaintExtras 20, SkinEUI 6, LibKa0s#143).
- **A4. Kept tab bodies across every switch, and a first visit drawn above the fold then stepped** (Options 43, OptionsFlow 5, OptionsTabbed 5, OptionsScroll 15, OptionsNav 8, LibKa0s#160): every schema tab of this addon's settings.
- **A5. The diagnostics report fills a step a frame** (DebugLog 27, DebugLogDiagnostics 19, LibKa0s#154): this console already sets `stepReports = true` (`core/DebugLogSetup.lua:221`), so `/cm diagnostics` now steps.
- **A6. Kit revisions 79-81** (mask textures, the Forever declaration gate, the diagnostics contract's drain).

## B. Host change required

| Id | Candidate | Evidence | Files here | Blast radius | Recommendation |
|---|---|---|---|---|---|
| B1 | Hand-written crops of game icon art move to `Core.CropIcon` / `Core.SetIcon`, a player zoom read through `Core.IconFloor` (R18, R11) | CHANGELOG v1.138.0 *The icon crop at 0.08*, "To adopt"; `docs/api/Core/version-22.3.1-docs.md` | `core/SkinSetup.lua:342` (`ICON_CROP`), `modules/MacroBarButton.lua:556` (zoom `z`), `modules/KCMIconButton.lua`, `modules/KCMScoreButton.lua` | replaces host code | adopt: this run (IR-R-ConsumableMaster step 1) |
| B2 | `ReorderList` sites move to `ReorderPool` (LibKa0s#161) | CHANGELOG *A pooled reorder list, and `IsDragging()`*, "To adopt"; `docs/api/Widgets/` v35 | `settings/Category.lua:898`, `settings/CategoryComposite.lua:152`, `settings/CategoryPoison.lua:214`, `settings/StatPriority.lua`, the fifth site per the plan | replaces host code | adopt: this run (IR-R-ConsumableMaster step 2) |
| B3 | Drop the `docs/performance.md` deviation "RunDiagnostics not stepped" (LibKa0s#154) | CHANGELOG *The diagnostics report fills a step a frame*, "To adopt" names ConsumableMaster | `docs/performance.md` | docs only | adopt: this run (IR-R-ConsumableMaster step 2) |
| B4 | `Export.Job` where an export passes the row budget (LibKa0s#159) | CHANGELOG *The stepped export job*, "To adopt" | none: the addon looks up no Export major (01_DELTA 3e) | additive | deferred, out of scope (no export here) |
| B5 | Tooltip line roles, `Rule` and `Band` (LibKa0s#142) | CHANGELOG *Several rules per tooltip* | none: the plan names the four tooltip addons only | additive | deferred, out of scope |
| B6 | Waypoint provider adapter (LibKa0s#141) | CHANGELOG *Who shows a waypoint* | none: no waypoints | additive | deferred, out of scope |
| B7 | `W.VirtualBand` (LibKa0s#162) | CHANGELOG *A virtual band* | none named by the plan | additive | deferred, out of scope |
| B8 | `Skin:RelayTitle` for a title changed after `S.Header`; `S.Font(fs, "title")` | CHANGELOG #140 / #143 "To adopt" | none found: no host title rewrite or title-sized `S.Font` | additive | deferred, out of scope |

## C. Whole-module adoption

TooltipBlock, Feed, WaypointArrow, Export, Verdict, Callout, Charts, Sim, Pool, Glow, Toast ship unused (CLAUDE.md). No module adoption is offered by this release for this addon. ForeverDB and Recipes no longer ship (`LibKa0s forever: no.`).
