Delta: LibKa0s v1.124.1 -> v1.129.0

Written 2026-12-08 by item RV-ConsumableMaster of Ka0sAddonsCommonTasks `docs/2026-12-08-COLLECTION_SWEEP/` (milestone
M6), before the copy. It also settles CM-13 (the collection split: LootHistory and TradeCraft vendored newer minors
than this addon's v1.124.1, which M5 deferred to this re-vendor). Payload taken from the tag, never the sibling tree:
`git -C ../LibKa0s archive v1.129.0 LibKa0s testkit tools` (tag object `a47890cf`, commit `1e8cca11`, pushed:
`git -C ../LibKa0s ls-remote --tags origin v1.129.0` answers it). The adoptions the run mandates are pre-decided by the
run's spec (`01_SPEC.md` §6) and are recorded as decided in `03_DECISIONS.md`.

## Step 0. Pre-flight

The newest single-tag bundle, `2026-12-02-v1.124.1/`, states base v1.124.0. The commit that vendored v1.124.1
(`a2a4668`, RV1241-CM) has a parent whose provenance line names v1.124.0
(`git show a2a4668^:CLAUDE.md | grep -oE 'Bundles \[LibKa0s\]\([^)]*\) v[0-9.]+'`): `ok`, no correction owed. Run for
this addon only; the sibling rows are other executors' business in this run.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` gives `61:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.124.1 (MIT).`
The last payload commit, `git log -1 --format=%h -- libs/LibKa0s tests/_kit` = `a2a4668`, carries the same line, and
`git -C ../LibKa0s archive v1.124.1 LibKa0s testkit` against the payload on disk: `diff -rq` over `tests/_kit` is empty
and over `libs/LibKa0s` only the pruned `media/icons` and `media/sounds` lines appear. The base is **v1.124.1**.

Range: `git -C ../LibKa0s log --oneline v1.124.1..v1.129.0` lists 69 commits over the tags v1.125.0, v1.126.0,
v1.127.0, v1.128.0 and v1.129.0 (none of the first four was vendored here, so none needs a record of its own);
`git -C ../LibKa0s diff --stat v1.124.1 v1.129.0 -- LibKa0s testkit` reports 56 files changed, 3727 insertions(+),
610 deletions(-).

## 3b. Claimed against actual

Line and payload agree (3a): the bytes are v1.124.1 exactly.

## 3c. Per-file minor delta

Command: Step 3c's loop over the tag's `LibKa0s/LibKa0s.xml` (113 files). Every file not listed is unchanged. An empty
v1.124.1 cell is a file new in the range.

| File | Constant | v1.124.1 | v1.129.0 |
|---|---|---|---|
| Core.lua | MINOR | 20 | 21 |
| CorePixel.lua | PIXEL_MINOR | 2 | 3 |
| TooltipBlock.lua | MINOR | 1 | 2 |
| Lifecycle.lua | MINOR | 3 | 4 |
| Bus.lua | MINOR | 2 | 3 |
| Schema.lua | MINOR | 3 | 4 |
| ForeverDB.lua | MINOR | 4 | 6 |
| Recipes.lua | MINOR | | 2 |
| RecipesForever.lua | DATA_MINOR | | 1 |
| GatherNodes.lua | GATHER_MINOR | | 1 |
| Verdict.lua | MINOR | 3 | 4 |
| VerdictSettings.lua | SETTINGS_MINOR | 2 | 3 |
| Toast.lua | MINOR | 4 | 5 |
| Feed.lua | MINOR | 4 | 5 |
| FeedModel.lua | MODEL_MINOR | 6 | 8 |
| FeedRow.lua | ROW_MINOR | 5 | 8 |
| FeedRowFit.lua | FIT_MINOR | 2 | 3 |
| FeedPreview.lua | PREVIEW_MINOR | 2 | 3 |
| CalloutSettings.lua | SETTINGS_MINOR | 6 | 7 |
| Charts.lua | MINOR | 3 | 4 |
| Skin.lua | MINOR | 18 | 19 |
| SkinAce.lua | ACE_MINOR | 9 | 10 |
| Widgets.lua | MINOR | 31 | 32 |
| WidgetsDragHandle.lua | DRAG_MINOR | 18 | 19 |
| WidgetsCopyWindow.lua | COPY_MINOR | 7 | 8 |
| WidgetsHeader.lua | HEADER_MINOR | 3 | 4 |
| WidgetsDragPlace.lua | PLACE_MINOR | 2 | 3 |
| Export.lua | MINOR | | 1 |
| ExportWindow.lua | WINDOW_MINOR | | 1 |
| DebugLog.lua | MINOR | 23 | 24 |
| DebugLogDiagnostics.lua | DIAG_MINOR | 15 | 17 |
| DebugLogGates.lua | GATES_MINOR | 1 | 2 |
| Slash.lua | MINOR | 23 | 24 |
| Launcher.lua | MINOR | 11 | 12 |
| Options.lua | MINOR | 39 | 40 |
| OptionsWidgets.lua | WIDGETS_MINOR | 46 | 47 |
| OptionsAppearance.lua | APPEARANCE_MINOR | 7 | 8 |
| OptionsSkinPickerQueue.lua | QUEUE_MINOR | 1 | 2 |
| OptionsMedia.lua | MEDIA_MINOR | 4 | 5 |
| OptionsIconChooser.lua | CHOOSER_MINOR | 1 | 2 |
| IconBrowser.lua | BROWSER_MINOR | 3 | 4 |
| IconBrowserLease.lua | LEASE_MINOR | | 1 |
| Perf.lua | MINOR | 16 | 17 |
| Sim.lua | MINOR | 6 | 7 |
| SimPanel.lua | SIM_PANEL_MINOR | 11 | 12 |
| SimPanelRender.lua | RENDER_MINOR | 4 | 5 |

Six files are new (Recipes, RecipesForever, GatherNodes: the `LibKa0s-Recipes-1.0` major of v1.127.0; Export and
ExportWindow: the `LibKa0s-Export-1.0` major of v1.129.0; IconBrowserLease, the #128 peel). No file is removed, and no
`NEEDS_*` floor rises (the v1.129.0 CHANGELOG's *Versions in this block* line). No consumer file is ahead of the tag:
no cross-major skew. This is the skew CM-13 named (`ForeverDB.lua` minor 4 here against 5 in LootHistory and
TradeCraft); after the copy every file is at the tag's minor.

## 3d. Both diffs, before the copy

`diff -rq --strip-trailing-cr <scratch>/LibKa0s libs/LibKa0s`, leaving out the pruned `media/icons` and
`media/sounds` lines: 42 files differ and the six new files are `Only in <scratch>/LibKa0s`. Nothing is
`Only in libs/LibKa0s`, so nothing is deleted. `diff -rq --strip-trailing-cr <scratch>/testkit tests/_kit`: 6 files
differ, and `flush_notes.lua` and `mock_recipes.lua` are new. The byte diffs read the same as the content diffs, so
there is no line-ending drift.

## 3e. Consumption map

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0"' . --include='*.lua'` outside `libs/` and `tests/`: Bus, Compat, Core,
DebugLog, Env, Item, Launcher, Lifecycle, Media, Options, Perf, Schema, Skin, Slash, Tooltip and Widgets, the sixteen
CLAUDE.md names, plus IconBrowser reached through `Options`' icon chooser only. Of the majors that moved, these are
consumed: Core (CorePixel), Lifecycle, Bus, Schema, Skin (SkinAce), Widgets (DragHandle, CopyWindow, Header,
DragPlace), DebugLog (Diagnostics, Gates), Slash, Launcher, Options (OptionsWidgets, Appearance, SkinPickerQueue,
Media, IconChooser), IconBrowser (through the chooser) and Perf. `Recipes`, `Export`, `TooltipBlock`, `ForeverDB`,
`Verdict`, `Toast`, `Feed`, `Callout`, `Charts` and `Sim` have no lookup here and ship unused.

## 3f. Kit revision

`grep -n 'Kit.VERSION' <scratch>/testkit/framework.lua tests/_kit/framework.lua`: 72 against 68. Revisions 69 and 70
add the opt-in ForeverDB and recipe fixtures, 71 the per-suite `afterSuite` hook, 72 `Kit.flushNotes`, the
`hooksecurefunc`/`HookScript` recorder (`M.__hooks`, `M.__fireHooks`) and the cheaper `M.__fire`. Both payloads are
copied whole, so the pairing rule holds by construction.

## 3g. Contract delta

Majors both moved (3c) and consumed (3e), each read as
`diff <(git -C ../LibKa0s show v1.124.1:docs/api/<M>/version-<old>-docs.md) <(git -C ../LibKa0s show v1.129.0:docs/api/<M>/version-<new>-docs.md)`:
Core 20.2 -> 21.3, Widgets 31.4.7.18.3.8.8.7.3.2.2 -> 32.4.7.19.3.8.8.8.4.2.3, Options
39.5.46.3.7.2.9.18.3.1.4.21.1.13.7.5.8.7.12.1.1.2.4.1 -> 40.5.47.3.7.2.9.18.3.1.4.21.1.13.7.5.8.8.12.2.1.2.5.2, DebugLog
23.15.1.5 -> 24.17.2.5, Slash 23.2 -> 24.2, Skin 18.1.28.11.20.19.2.1.21.1.4.9 -> 19.1.28.11.20.19.2.1.21.1.4.10,
IconBrowser 1.3.3 -> 1.3.4.1, Perf 16.1.1.14 -> 17.1.1.14, Launcher 11 -> 12, Lifecycle 3 -> 4, Bus 2 -> 3, Schema
3 -> 4. Every *What a consumer owes* paragraph in the new documents reads "nothing unless it opts in" (or "nothing in
code"). The LKA-7 minors (Core, Lifecycle, Bus, Schema, Skin, SkinAce, WidgetsDragHandle, WidgetsCopyWindow,
DebugLog, DebugLogDiagnostics, Slash, Launcher, Options, IconBrowser, Perf) rename unread colon receivers to `_`: "No
member, argument, return value, string or floor moves" (CHANGELOG v1.129.0, *No top-level lint ignore*). Two
contract changes reach this addon's surfaces with no host edit, both read as delivered rather than blockers:
`OptionsIconChooser` minor 2 hands `fileIdOnly = true` in the lease request of a `fileIdOnly` row, which the Macros
page's Empty macro icon row is (`settings/Category.lua`, `UI.IconChooser`'s `fileIdOnly = true`), and
`OptionsAppearance` minor 8 draws one `O.ROW_VSPACER` spacer under the Skin tab's skin note. This addon calls no
`__Attach*` entry point (`grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` is
empty).

**Blockers:** one, found by the gate on the copied payload rather than by the document read, and fixed in the
re-vendor commit. Skin minor 19 adds `S.Escape(token, text)` to the owner facade (LIB-TC-35; `Skin.lua`'s
`lib.Escape` and the facade line `S.Escape = function(token, text) return lib.Escape(token, text, owner) end`), and
`tests/test_skin.lua`'s *the degraded facade answers every name the live facade carries* holds this addon's
library-absent facade in `core/SkinSetup.lua` to the live one key for key, so it went red with "Escape is missing
(live: function)". The degraded arm gains `S.Escape` over the host copy of Ka0s Default (the text alone for a token
it does not carry, as the live one answers), and the case is green again.

## 3h. Unrecorded tags

The standards audit's walk (horizon `2026-08-25`, the store's first bundle): 81 vendored tags, 81 recorded, the
`grep -vxF` prints nothing. No span bundle.

## 3i. Icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` gives line 62, the next non-blank line under the provenance line:
`LibKa0s icons: chevron-down, chevron-up, clear, close, confirm, copy, eye, info, move, ph:question, reset, search,
segment, settings, star, volume-high.` Kept as written. The tag's `docs/releasing.md` table under *Library-drawn icons
are the host's to declare* adds no name this addon's surfaces draw; Export's `spreadsheet` mark is drawn only by a
host that builds an export window, which this addon does not. No `LibKa0s sounds:` line, so the prune keeps cutting
every sound pack.

## 3j. Whole-folder icon tests

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua'` outside `tests/_kit/`: `tests/test_mediasetup.lua`
reads only declared names and the set licenses, and `tests/test_settingsui.lua:338` opens `info.tga`, which is
declared. Neither assumes the whole catalog. No blocker.

## Pins

`grep -rnE 'KIT_VERSION|Kit\.VERSION|MODULES\.|_MINOR' tests --include='*.lua'` outside `tests/_kit/`: no suite pins
an exact minor, version key or kit revision. `tests/test_libka0s.lua` reads each file's minor from the payload and
derives the load list from `LibKa0s.xml`, so the six new files need no hand-typed list here (the m3 hand-off's
`IconBrowserLease.lua`, `Export.lua` and `ExportWindow.lua` list edits do not apply to this harness). Docs that named
the old kit revision or the unused majors move with the bytes: `docs/testing.md` (kit revision 72), `CLAUDE.md` and
`docs/ARCHITECTURE.md` (`Recipes` and `Export` ship unused). The comments that name an older minor record when a
surface was adopted, so they stay.
