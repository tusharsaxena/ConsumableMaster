Delta: LibKa0s v1.113.0 -> v1.124.0

Written 2026-12-01 by item RV124-CM of Ka0sAddonsCommonTasks `docs/2026-12-01-REVENDOR_LIBKA0S_V1_124/`, before the
copy. Payload taken from the tag, never the sibling tree:
`git -C ../LibKa0s archive v1.124.0 LibKa0s testkit tools` (tag commit `d77d4858`). Steps 5 to 7 (candidates,
interview, adoption) are not run here: that run decided them upfront, and they land in milestone M2.

## Step 0. Pre-flight

The newest single-tag bundle, `2026-11-20-v1.108.0/`, states base v1.107.0. The commit that vendored v1.108.0
(`bcc924e`) has a parent whose provenance line names v1.107.0 (Step 0's `tag_at` walk over `libs/LibKa0s`,
`tests/_kit` and `CLAUDE.md`): `ok`, no correction owed.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` gives `61:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.113.0 (MIT).`
The last payload commit, `git log -1 --format=%H -- libs/LibKa0s tests/_kit` = `a7d7cbe` (GLYPH-01, an icon re-prune),
carries the same line. No `CLAUDE.md` commit since rolls it. The base is **v1.113.0**.

Range: `git -C ../LibKa0s log --oneline v1.113.0..v1.124.0` lists 93 commits;
`git -C ../LibKa0s diff --stat v1.113.0 v1.124.0 -- LibKa0s testkit` reports 46 files changed, 13288 insertions(+),
242 deletions(-).

## 3b. Claimed against actual

`git -C ../LibKa0s archive v1.113.0 LibKa0s testkit` against the payload on disk: `diff -rq` over `tests/_kit` is
empty, and over `libs/LibKa0s` the only lines are the pruned `media/icons` and `media/sounds` entries (no
`LibKa0s sounds:` line means none). The bytes are v1.113.0 exactly; line and payload agree.

## 3c. Per-file minor delta

Command: Step 3c's loop over the tag's `LibKa0s/LibKa0s.xml`. Every file not listed is unchanged.

| File | Constant | v1.113.0 | v1.124.0 |
|---|---|---|---|
| CorePixel.lua | PIXEL_MINOR | 1 | 2 |
| Tooltip.lua | MINOR | 1 | 2 |
| TooltipBlock.lua | MINOR (new major) | | 1 |
| ForeverDB.lua | MINOR (new major) | | 4 |
| Verdict.lua | MINOR (new major) | | 3 |
| VerdictConstants / ClassData / TierTokens / Evaluate / Reads / Collect / Facts / Score | `*_MINOR` (new) | | 1 each |
| VerdictGear.lua, VerdictSettings.lua | GEAR_MINOR, SETTINGS_MINOR (new) | | 2 each |
| Feed.lua | MINOR (new major) | | 3 |
| FeedModel / FeedRow / FeedRowFit / FeedInput / FeedPreview | MODEL 5, ROW 4, FIT 1, INPUT 2, PREVIEW 1 (new) | | as named |
| Media.lua | MINOR | 13 | 14 |
| Widgets.lua | MINOR | 30 | 31 |
| WidgetsDragHandle.lua | DRAG_MINOR | 17 | 18 |
| WidgetsHeader.lua | HEADER_MINOR | 2 | 3 |
| WidgetsDragPlace.lua | PLACE_MINOR (new) | | 1 |
| DebugLogDiagnostics.lua | DIAG_MINOR | 11 | 15 |
| Options.lua | MINOR | 38 | 39 |
| OptionsTabs.lua | TABS_MINOR | 17 | 18 |
| OptionsSwitch.lua | SWITCH_MINOR | 1 | 2 |
| OptionsIconChooser.lua | CHOOSER_MINOR (new) | | 1 |
| IconBrowser.lua | BROWSER_MINOR | 2 | 3 |
| Sim.lua | MINOR | 5 | 6 |

No file is behind: no cross-major skew.

## 3d. Diffs before the copy

`diff -rq --strip-trailing-cr` of the v1.124.0 extract against `libs/LibKa0s` (pruned `media/` apart): 34 files differ
or are new to the addon (13 changed: `LibKa0s.xml` and the 12 Lua files whose minor moved; 21 new Lua files: Feed's
six, ForeverDB, OptionsIconChooser, TooltipBlock, Verdict's eleven and WidgetsDragPlace), and nothing is `Only in`
the addon. Against
`tests/_kit`: `README.md`, `bindings_xml.lua`, `client_globals_forever.lua`, `framework.lua`, `inventory.lua`,
`run-automated-tests.sh` and `vendor_sync.lua` differ; `mock_foreverdb.lua`, `test_toc_paths.lua` and `toc_paths.lua`
are new. No file removed upstream survives here.

## 3e. Consumption map

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0"' . --include='*.lua' --exclude-dir=libs --exclude-dir=tests`:
Bus, Compat, Core, DebugLog, Env, Item, Launcher, Lifecycle, Media, Options, Perf, Schema, Skin, Slash, Tooltip,
Widgets (16 majors). Callout, Charts, IconBrowser, Pool, Sim and WaypointArrow have no lookup in addon code (only the
library's own files name them). The new majors TooltipBlock, ForeverDB, Verdict and Feed have no lookup: unadopted,
and M2 decides them.

## 3f. Kit revision

`grep -n 'Kit.VERSION' testkit/framework.lua tests/_kit/framework.lua`: 60 on disk, **68** at the tag. Both payloads
move together in this commit, so the pairing rule (v1.9.0 or newer takes kit revision 11 or newer in the same
commit) holds by construction.

## 3g. Contract delta (moved majors this addon consumes)

Read against the tag's CHANGELOG blocks v1.114.0 to v1.124.0 and its *Re-vendor notes (REL-01)*.
`grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` finds no host-supplied
member, so no moved call site reaches host code. Every change in range is additive and no `NEEDS_*` floor rises.

### Blockers (fixed in this commit)

1. **Kit 68's inventory**: `tests/_kit/test_toc_paths.lua` is a new kit suite and the inventory fails until it is
   declared. Fix: `{ name = "test_toc_paths", dir = "tests/_kit/" }` in `tests/run.lua`'s suites (LibKa0s
   `testkit/README.md`, REL-01 *The kit suite entry*).
2. **Options 39 registers `MODULES.OptionsIconChooser`** (LibKa0s `LibKa0s/OptionsIconChooser.lua:55-61`), so
   `tests/test_libka0s.lua`'s "no file registers under a major it does not belong to" case reads it as a stray until
   the Options row names it. Fix: `"OptionsIconChooser"` joins the row's `files`, and
   `{ file = "OptionsIconChooser", minor = "__chooserMinor", shell = "__chooserShellMinor" }` its `paired`, each right
   after `OptionsMedia` (LibKa0s.xml order: `OptionsMedia.lua` line 96, `OptionsIconChooser.lua` line 97). Widgets,
   Tooltip and TooltipBlock have no row there, so `WidgetsDragPlace` and `TooltipBlock` owe nothing.

Checked and not owed: `tests/test_surface_parity.lua`'s Options case projects the members this addon calls
(`OPTIONS_SEAM`), not every instance member, so the five `O.IconChooser*` names need no entry; no suite pins a moved
minor exactly; no test uses `Kit.keybindThroughTab`; the TOC's comment paths resolve (the new kit gate is the proof,
run in this commit's gate); the library load list in `tests/run.lua` derives from `LibKa0s.xml`.

## 3h. Tags vendored and never recorded

Step 3h's listing (horizon 2026-08-25) prints **v1.109.0, v1.111.0, v1.112.0, v1.113.0**. One span bundle,
`docs/revendor/2026-12-01-v1.109.0-v1.113.0/`, is written in this commit.

## 3i. The icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md`: line 62, the next non-blank line after the provenance line. Kept as written:
`chevron-down, chevron-up, clear, close, confirm, copy, eye, info, move, ph:question, reset, segment, settings, star,
volume-high.` The tag's `docs/releasing.md` library-drawn table gains only `close` for the icon chooser row's clear,
already declared. Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup
`tests/test_mediasetup.lua:19`); the owner's in-client smoke is the backstop, since a pruned icon draws blank.

## 3j. Tests that assume the whole icon folder

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'`: `tests/test_mediasetup.lua`
(147-181) and `tests/test_settingsui.lua` (326-339) are already narrowed to declared names and their sets. Not
blockers.
