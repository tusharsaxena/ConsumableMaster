Delta: LibKa0s v1.137.0 -> v1.138.0

Recorded before the copy. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.138.0 LibKa0s testkit tools` (tag object 7faae3b1, commit 7ad5fbc1). The tag is local only: `git -C ../LibKa0s ls-remote --tags origin v1.138.0` prints nothing; it is pushed only at the run's finalize. Run under Ka0sAddonsCommonTasks `docs/2026-12-21-IS_REDESIGN_LK140/` (M3), item IR-RV-ConsumableMaster (branch `feat/2026-12-21-is-redesign-lk140`), Steps 0 to 4 of `/dev-copilot:wow-revendor-libka0s` 2.31.2, non-interactive: the run's plan decides adoption (`IR-R-ConsumableMaster`), so there is no owner interview and no GitHub write. The skill predates the v1.138.0 Forever data opt-in (plugin 2.32.0 applies it); the opt-in was applied by hand from the tag's `CHANGELOG.md` and `library-stack-§7` (standard v2.137.0).

## Step 0. Pre-flight (this addon's row)

```
ConsumableMaster  2026-12-20-v1.137.0  base v1.135.0  vendored-before v1.135.0@0d1b007  ok
```

Run for this addon only (the roster rows belong to each addon's own IR-RV item). Base correction: none.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `61:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.137.0 (MIT).` The last payload commit (`git log -1 -- libs/LibKa0s tests/_kit` -> 0d1b007) carries v1.137.0 too. Before the copy, `diff -rq --strip-trailing-cr <v1.137.0 extract>/LibKa0s libs/LibKa0s` lists only the undeclared `media/icons` and `media/sounds` entries, and the kit diff is empty. Base **v1.137.0**.

`git -C ../LibKa0s log --oneline v1.137.0..v1.138.0` -> 22 commits (IR-LK-ICON, IR-LK-140..143, IR-LK-153..162, IR-LK-REV). `git -C ../LibKa0s diff --stat v1.137.0 v1.138.0 -- LibKa0s testkit` -> 42 files changed, 4992 insertions(+), 1255 deletions(-).

## 3b/3c. Minors

The 3c loop over the tag's `LibKa0s.xml` and `LibKa0sForever.xml` (every file not listed is unchanged):

| File | old | new |
|---|---|---|
| `CoreIcon.lua` | (new) | `ICON_MINOR = 1` |
| `TooltipBlock.lua` | `MINOR = 3` | `MINOR = 4` |
| `TooltipBlockRoles.lua` | (new) | `ROLES_MINOR = 1` |
| `FeedModel.lua` | `MODEL_MINOR = 8` | `MODEL_MINOR = 9` |
| `FeedRow.lua` | `ROW_MINOR = 8` | `ROW_MINOR = 9` |
| `WaypointArrowProvider.lua` | (new) | `PROVIDER_MINOR = 1` |
| `SkinPaintExtras.lua` | `EXTRAS_MINOR = 19` | `EXTRAS_MINOR = 20` |
| `SkinPaintTitle.lua` | (new) | `TITLE_MINOR = 1` |
| `SkinPaintControls.lua` | `CONTROLS_MINOR = 21` | `CONTROLS_MINOR = 22` |
| `SkinEUI.lua` | `EUI_MINOR = 5` | `EUI_MINOR = 6` |
| `Widgets.lua` | `MINOR = 34` | `MINOR = 35` |
| `WidgetsReorder.lua` | `REORDER_MINOR = 7` | `REORDER_MINOR = 8` |
| `WidgetsAutocomplete.lua` | `AUTOCOMPLETE_MINOR = 8` | `AUTOCOMPLETE_MINOR = 9` |
| `WidgetsHeader.lua` | `HEADER_MINOR = 7` | `HEADER_MINOR = 8` |
| `WidgetsReorderPool.lua` | (new) | `POOL_MINOR = 1` |
| `WidgetsVirtualBand.lua` | (new) | `BAND_MINOR = 1` |
| `Export.lua` | `MINOR = 1` | `MINOR = 2` |
| `ExportWindow.lua` | `WINDOW_MINOR = 2` | `WINDOW_MINOR = 3` |
| `DebugLog.lua` | `MINOR = 26` | `MINOR = 27` |
| `DebugLogDiagnostics.lua` | `DIAG_MINOR = 18` | `DIAG_MINOR = 19` |
| `Options.lua` | `MINOR = 42` | `MINOR = 43` |
| `OptionsFlow.lua` | `FLOW_MINOR = 4` | `FLOW_MINOR = 5` |
| `OptionsIdSuggest.lua` | `SUGGEST_MINOR = 2` | `SUGGEST_MINOR = 3` |
| `OptionsIdList.lua` | `IDLIST_MINOR = 9` | `IDLIST_MINOR = 10` |
| `OptionsTabbed.lua` | `TABBED_MINOR = 4` | `TABBED_MINOR = 5` |
| `OptionsScroll.lua` | `SCROLL_MINOR = 14` | `SCROLL_MINOR = 15` |
| `OptionsNav.lua` | `NAV_MINOR = 7` | `NAV_MINOR = 8` |
| `OptionsIconChooser.lua` | `CHOOSER_MINOR = 2` | `CHOOSER_MINOR = 3` |
| `IconBrowserWindow.lua` | `WINDOW_MINOR = 3` | `WINDOW_MINOR = 4` |
| `ForeverDB.lua` | `MINOR = 8` | `MINOR = 10` (pruned, see 3k) |
| `ForeverDBCreatures.lua` | `CREATURES_MINOR = 2` | `CREATURES_MINOR = 3` (pruned) |
| `ForeverDBLoad.lua` | `LOAD_MINOR = 1` | `LOAD_MINOR = 2` (pruned) |
| `Recipes.lua` | `MINOR = 2` | `MINOR = 3` (pruned) |
| `RecipesForever.lua` | `DATA_MINOR = 1` | `DATA_MINOR = 2` (pruned) |

No cross-major skew (the claimed v1.137.0 payload matched the bytes). Nothing removed upstream; `LibKa0sForever.xml` is new and `LibKa0s.xml` stops listing the six Forever data files.

## 3d. Diffs

After the copy and before the prune, both content diffs (`diff -rq --strip-trailing-cr`) are empty in both payloads. After the prune the only differences are the undeclared `Only in <extract>/LibKa0s/media/icons` and `media/sounds` lines and the pruned Forever data (`LibKa0sForever.xml` and its six files). Nothing `Only in libs/LibKa0s`.

## 3e. Consumption map

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' core modules settings --include='*.lua'`: Bus, Compat, Core (`core/CoreSetup.lua`), DebugLog, Env, Item, Launcher, Lifecycle, Media, Options (`settings/OptionsSetup.lua`), Perf, Role (`core/SpecHelper.lua`), Schema (`settings/Panel.lua`, `settings/SchemaStub.lua`), Skin (`core/Database.lua`, `core/SkinSetup.lua`), Slash, Stepper (`settings/Category.lua`), Tooltip (`core/MacroDisplay.lua`, `modules/MacroBar.lua`), Widgets (`core/ConsumableMaster.lua`, `modules/MacroBar.lua`, `settings/Category.lua`, `settings/MacroBarSlots.lua`, `settings/StatPriority.lua`). Of the moved majors this addon consumes Core, Skin, Widgets, DebugLog and Options. It looks up none of TooltipBlock, Feed, WaypointArrow, Export, ForeverDB or Recipes, and IconBrowser only through Options' icon chooser.

## 3f. Kit revision

`grep -n 'Kit.VERSION' <extract>/testkit/framework.lua tests/_kit/framework.lua` -> 81 and 78. The kit moves to 81 in the same commit as the library (the pairing rule: both payloads are copied whole together). `tests/test_macrobar_display.lua:328` asserts `KIT_VERSION >= 73` and stays green.

## 3g. Contract delta

No `__Attach*` call in the addon (`grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` is empty), so no host-supplied member's call site can have moved. Three test-side blockers, each red on the copy and fixed in the re-vendor commit:

- **Blocker 1. Options 43 / OptionsTabbed 5 / OptionsFlow 5: a schema tab draws through the flow cursor.** `docs/api/Options/version-43.5.48.5.7.3.10.19.5.2.4.22.4.15.8.5.8.9.15.4.1.2.6.3-docs.md:29` (the stepped first visit; the tab draws through `O.__FlowCursor`, OptionsFlow `O.__FlowCursor` at `LibKa0s/OptionsFlow.lua:475`) against the v1.137.0 document, where `RenderTabbedSchema` called `O.RenderRows` for the tab. `tests/test_settingsui.lua`'s `renderPageTab` counted rows by wrapping `UI.RenderRows` only, so "the Master controls tab draws the page's canonical rows" saw 0 passes. Fix: the helper records the outermost call of either entry, and holds its depth across the cursor's `run` so a nested block is not counted. No host code change; the rows and hooks are the same.
- **Blocker 2. DebugLogDiagnostics 19: `RunDiagnostics` steps on an opted-in console.** `docs/api/DebugLog/version-27.19.2.6.1-docs.md` (the stepped report; "a host suite that reads the console straight after a long diagnostics report on an opted-in console drains first"). This addon sets `stepReports = true` (`core/DebugLogSetup.lua:221`), so `tests/test_debuglog.lua`'s "RunDiagnostics forwards to the library instance" read 225 of 445 lines. Fix: the case drains through `instance.__flushReport()` after each run, as the kit's diagnostics contract does.
- **Blocker 3. Core and Skin gain paired files.** `tests/test_libka0s.lua`'s `MAJORS` table owns each major's files; `CoreIcon` (Core, `__iconMinor` / `__iconShellMinor`) and `SkinPaintTitle` (Skin, `__titleMinor` / `__titleShellMinor`) are added with their pairings.

Perf, not a contract: four byte ceilings in `tests/perf.lua` went over by 0.4 to 2 % on the copy (both profiles where the check exists), the library's allocations having moved. They are re-pinned in this commit with the figures in `docs/performance.md`; no widget, API or frame count moved.

## 3h. Unrecorded tags

`vendored.txt` minus `recorded.txt` (the skill's 3h walk from the store's horizon) is empty: every tag this addon vendored has a bundle. No span bundle.

## 3i. Icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` -> line 62, directly under the provenance line. Kept as is (18 names). No provenance split. The prune (`lua <extract>/tools/prune-icons.lua .`) printed: `18 icon(s) declared; kept 21 file(s), removed 5821`; `sounds none (no LibKa0s sounds: line); kept 0 file(s), removed 362`.

## 3j. Whole-catalog tests

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'` finds `tests/test_mediasetup.lua:148`, which reads `Media.ICONS` names only (no file opened per name), and a comment. Nothing to fix.

## 3k. The Forever data opt-in (new in v1.138.0)

The addon reads neither `LibKa0s-ForeverDB-1.0` nor `LibKa0s-Recipes-1.0` (3e), so it declares `LibKa0s forever: no.` directly under its icons line (it has no sounds line). The prune printed `forever no; kept 0 file(s), removed 7` (`LibKa0sForever.xml`, `ForeverDB.lua`, `ForeverDBCreatures.lua`, `ForeverDBLoad.lua`, `Recipes.lua`, `RecipesForever.lua`, `GatherNodes.lua`). `grep -n 'LibKa0sForever' ConsumableMaster.toc` is empty, as the kit's `vendor_sync` requires under `no`. No test loader here names the six files.
