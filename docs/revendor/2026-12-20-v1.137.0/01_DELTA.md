Delta: LibKa0s v1.135.0 -> v1.137.0

Recorded before the copy. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.137.0 LibKa0s testkit tools` (tag object 19be9735, commit 3a37d229). The tag is local only: `git -C ../LibKa0s ls-remote --tags origin v1.137.0` prints nothing; it is pushed only at the run's finalize. Run under Ka0sAddonsCommonTasks `docs/2026-12-19-PERF_LOADS_WINDOWS/` (M4, `M4_REVENDOR_STEP.md`), item PL-RV-ConsumableMaster (branch `feat/2026-12-19-perf-loads-windows`), Steps 0 to 4 of `/dev-copilot:wow-revendor-libka0s` 2.31.2, non-interactive: the run's plan decides adoption (steps 2-3 of the run, `PL-R-ConsumableMaster`), so there is no owner interview and no GitHub write. v1.136.0 was never vendored here; the range below covers it.

Before the copy the whole change (payload, prune, the two suite fixes below) was tried on a scratch clone of the branch under the run's scratch folder, so the blockers below were known before the main tree was touched.

## Step 0. Pre-flight (this addon's row)

```
ConsumableMaster  2026-12-16-v1.135.0  base v1.134.0  vendored-before v1.134.0@99a3864  ok
```

Run for this addon only (the roster rows belong to each addon's own PL-RV item). Base correction: none.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `61:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.135.0 (MIT).` The last payload commit's line names v1.135.0 too. Before the copy, `diff -rq <v1.135.0 extract>/LibKa0s libs/LibKa0s` lists only the undeclared `media/icons` and `media/sounds` entries and `diff -rq <v1.135.0 extract>/testkit tests/_kit` is empty. Base **v1.135.0**.

`git -C ../LibKa0s log --oneline v1.135.0..v1.137.0` -> 41 commits (v1.136.0: the NS-* ForeverDB creature lookups and verdict fixes; v1.137.0: PL-LK-146..152, PL-LK-KIT, PL-LK-X1..X13, PL-LK-R, PL-LK-R2). `git -C ../LibKa0s diff --stat v1.135.0 v1.137.0 -- LibKa0s testkit` -> 33 files changed, 5520 insertions(+), 417 deletions(-).

## 3b/3c. Minors

Every file of the tag's `LibKa0s.xml` whose constant moved (the loop of 3c; every other file unchanged):

| File | old | new |
|---|---|---|
| `Stepper.lua` | (new major) | `MINOR = 1` |
| `ForeverDB.lua` | `MINOR = 6` | `MINOR = 8` |
| `ForeverDBCreatures.lua` | (new) | `CREATURES_MINOR = 2` |
| `ForeverDBLoad.lua` | (new) | `LOAD_MINOR = 1` |
| `VerdictScore.lua` | `SCORE_MINOR = 1` | `SCORE_MINOR = 3` |
| `VerdictGear.lua` | `GEAR_MINOR = 2` | `GEAR_MINOR = 4` |
| `FeedPreview.lua` | `PREVIEW_MINOR = 3` | `PREVIEW_MINOR = 4` |
| `Skin.lua` | `MINOR = 19` | `MINOR = 20` |
| `Widgets.lua` | `MINOR = 33` | `MINOR = 34` |
| `WidgetsSearchBox.lua` | (new) | `SEARCH_MINOR = 1` |
| `WidgetsLoading.lua` | (new) | `LOADING_MINOR = 1` |
| `WidgetsVirtualList.lua` | (new) | `VLIST_MINOR = 1` |
| `DebugLog.lua` | `MINOR = 25` | `MINOR = 26` |
| `DebugLogDiagnostics.lua` | `DIAG_MINOR = 17` | `DIAG_MINOR = 18` |
| `DebugLogTiming.lua` | (new) | `TIMING_MINOR = 1` |
| `Options.lua` | `MINOR = 41` | `MINOR = 42` |
| `OptionsTabbed.lua` | `TABBED_MINOR = 3` | `TABBED_MINOR = 4` |
| `OptionsScroll.lua` | `SCROLL_MINOR = 13` | `SCROLL_MINOR = 14` |
| `OptionsSkinPicker.lua` | `PICKER_MINOR = 14` | `PICKER_MINOR = 15` |
| `OptionsSkinPickerQueue.lua` | `QUEUE_MINOR = 3` | `QUEUE_MINOR = 4` |
| `OptionsMedia.lua` | `MEDIA_MINOR = 5` | `MEDIA_MINOR = 6` |
| `IconBrowserSources.lua` | `MINOR = 1` | `MINOR = 2` |
| `IconBrowser.lua` | `BROWSER_MINOR = 5` | `BROWSER_MINOR = 6` |

Nothing removed upstream, no cross-major skew (the claimed v1.135.0 payload matched the bytes).

## 3d. Diffs

After the copy and before the prune, both content diffs (`diff -r --strip-trailing-cr`) are empty in both payloads. After the prune the only differences are the undeclared `Only in <extract>/LibKa0s/media/icons` and `media/sounds` lines. Nothing `Only in libs/LibKa0s`.

## 3e. Consumption map

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' | grep -v '/libs/' | grep -v '/tests/'`: Compat, Core, Env, Widgets (`core/ConsumableMaster.lua`, `modules/MacroBar.lua`, `settings/MacroBarSlots.lua`, `settings/Category.lua`, `settings/StatPriority.lua`), DebugLog, Skin (`core/Database.lua`, `core/SkinSetup.lua`), Bus, Lifecycle, Item, Tooltip, Media, Launcher, Perf, Role, Schema, Options (`settings/OptionsSetup.lua`), Slash. Unchanged from v1.135.0's bundle. Of the moved majors this addon consumes Skin, Widgets, DebugLog and Options. It looks up none of Stepper, ForeverDB, Verdict, Feed or IconBrowser directly (IconBrowser only through Options' icon chooser).

## 3f. Kit revision

`Kit.VERSION` 76 -> 78. Pairing rule met by construction (both payloads copied whole). The one kit pin, `tests/test_macrobar_display.lua:328` (`KIT_VERSION >= 73`), still holds.

## 3g. Contract delta

Read against the changelog's "What a consumer owes" lines for v1.136.0 and v1.137.0, bound to what this addon hands over:

- **Kit 78: `tests/_kit/test_foreverdb_loads.lua` must be declared in `tests/run.lua`.** The suite inventory (`tests/_kit/inventory.lua`) refuses the run otherwise. This addon reads no ForeverDB, so the suite passes with no allowlist row. **Blocker, fixed in this commit:** the row `{ name = "test_foreverdb_loads", dir = "tests/_kit/" }` and its comment line in `tests/run.lua`.
- **DebugLog 26: a new secondary file `DebugLogTiming.lua` registers under `LibKa0s-DebugLog-1.0`.** `tests/test_libka0s.lua`'s "no file registers under a major it does not belong to" failed with `LibKa0s-DebugLog-1.0 reports DebugLogTiming`. **Blocker, fixed in this commit:** `DebugLogTiming` joins the DebugLog row's `files` and its `paired` list (`__timingMinor` / `__timingShellMinor`, `libs/LibKa0s/DebugLogTiming.lua:46-49`).
- **SearchBox debounce (WidgetsSearchBox 1, PL-LK-X2):** this addon builds no `W.SearchBox` (`grep -rn SearchBox --include='*.lua' --exclude-dir=libs --exclude-dir=_kit .` finds nothing). Nothing owed.
- **Skin 20: `Skin:Repaint` paints only shown frames.** `tests/test_skin_surfaces.lua:588` calls `Skin:Repaint(OWNER)` on shown frames; it stays green. Nothing owed.
- **Options 42 stub parity (`ViewSwitch`, `ForgetTabs`) and the DebugLog stub's `CancelReport`:** the addon's surface-parity cases (`tests/test_surface_parity.lua`) stay green; no stub change owed.
- **OptionsScroll 14 / OptionsMedia 6 / OptionsSkinPicker 15:** nothing in code without the opt-ins (`fontPreload`, `skinPickerWarm`); no suite here reads faces or picker rows in the show frame.
- **ForeverDB, Verdict, Feed, IconBrowser minors:** not consumed directly.

### Blockers

Two, both test-side and both fixed in the re-vendor commit (above). No host code change.

## 3h. Tags vendored and never recorded

None (the 3h listing is empty).

## 3i. The icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` -> line 62, directly under the provenance line. Kept unchanged: the new clear mark draws `close`, already declared. The prune kept the same 18 marks and removed every sound (no `LibKa0s sounds:` line; `kept 0 file(s), removed 362` for sounds).

## 3j. Tests that assume the whole icon folder

`tests/test_mediasetup.lua` and `tests/test_settingsui.lua:338` assert declared names only. Not a blocker.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` finds nothing.
