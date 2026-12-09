Delta: LibKa0s v1.129.0 -> v1.130.0

Written 2026-12-09 by the ConsumableMaster re-vendor of Ka0sAddonsCommonTasks `docs/2026-12-09-ADDON_POLISH/` (its P4
follow-up), before the copy. Payload taken from the tag, never the sibling tree:
`git -C ../LibKa0s archive v1.130.0 LibKa0s testkit tools` (tag object `aef8b29e`, commit `b59690cd`, pushed:
`git -C ../LibKa0s ls-remote --tags origin v1.130.0` answers `aef8b29e... refs/tags/v1.130.0`). No owner is present:
the run lead's rulings decide the adoptions (`03_DECISIONS.md`), and a decline or follow-up is a row in that run's
`plan-data/side-findings/ConsumableMaster.md`, not a GitHub issue.

## Step 0. Pre-flight

The newest single-tag bundle, `2026-12-08-v1.129.0/`, states base v1.124.1 on line 1. The commit that vendored v1.129.0
is `aa28073`, and its parent's provenance line names v1.124.1 (Step 0's `tag_at` walk over
`git log --format=%H -- libs/LibKa0s tests/_kit CLAUDE.md`, printing `vendored-before v1.124.1 @ aa28073`): `ok`, no
correction owed. Run for this addon only.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` gives `61:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.129.0 (MIT).`
The last payload commit, `git log -1 --format=%H -- libs/LibKa0s tests/_kit` = `aa28073`, carries the same line
(`git show aa28073:CLAUDE.md | grep -oE 'Bundles \[LibKa0s\]\([^)]*\) v[0-9.]+'`), and no `CLAUDE.md` commit since
rolls it (`git log --format='%h %s' aa28073..HEAD -- CLAUDE.md` is empty). Against
`git -C ../LibKa0s archive v1.129.0 LibKa0s testkit`, `diff -rq` over `tests/_kit` is empty and over `libs/LibKa0s` only
the pruned `media/icons` names and the undeclared `media/sounds/callout` appear. The base is **v1.129.0**.

Range: `git -C ../LibKa0s log --oneline v1.129.0..v1.130.0` lists 23 commits, `LG-01` to `LG-13` and `LG-REL`, on the
one tag v1.130.0; `git -C ../LibKa0s diff --stat v1.129.0 v1.130.0 -- LibKa0s testkit` reports 18 files changed, 506
insertions(+), 82 deletions(-).

## 3b. Claimed against actual

Line and payload agree (3a): the bytes on disk are v1.129.0 exactly.

## 3c. Per-file minor delta

Command: Step 3c's loop over the tag's `LibKa0s/LibKa0s.xml`. Every file not listed is unchanged; no file is new.

| File | Constant | v1.129.0 | v1.130.0 |
|---|---|---|---|
| Callout.lua | MINOR | 7 | 8 |
| WaypointArrow.lua | MINOR | 3 | 4 |
| Options.lua | MINOR | 40 | 41 |
| OptionsWidgets.lua | WIDGETS_MINOR | 47 | 48 |
| OptionsFlow.lua | FLOW_MINOR | 3 | 4 |
| OptionsHeader.lua | HEADER_MINOR | 1 | 2 |
| OptionsCompose.lua | COMPOSE_MINOR | 21 | 22 |
| OptionsComposeMaster.lua | MASTER_MINOR | 1 | 2 |
| Sim.lua | MINOR | 7 | 8 |
| SimPanel.lua | SIM_PANEL_MINOR | 12 | 13 |
| SimPanelRender.lua | RENDER_MINOR | 5 | 6 |

`Schema.lua` and `SimTimeline.lua` change in comments only, so their minors stay put (CHANGELOG v1.130.0, LG-03 and
LG-01). No file is behind: no cross-major skew.

## 3d. Both diffs, before the copy

`diff -rq --strip-trailing-cr` and plain `diff -rq`, scratch extract against the addon, give the same list for each
payload, so nothing is a line-ending disagreement (the working tree is CRLF, `git check-attr eol` = `crlf`, and the
extract is CRLF too):

- `libs/LibKa0s`: the 13 changed files above plus `Schema.lua` and `SimTimeline.lua` differ; `Only in <scratch>` for
  1644 undeclared `media/icons` paths (the declaration working, 3i) and for `media/sounds/callout` (no `LibKa0s sounds:`
  line, so none ship). No `Only in libs/LibKa0s` line: nothing was removed upstream.
- `tests/_kit`: `README.md`, `framework.lua`, `prose_lists.lua`, `prose_selftests.lua`, `secrets.lua` differ.

## 3e. Consumption map

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' | grep -v '/libs/' | grep -v '/tests/'`:
Bus, Compat, Core, DebugLog, Env, Item, Launcher, Lifecycle, Media, Options, Perf, Schema, Skin, Slash, Tooltip, Widgets
(sixteen, the set `CLAUDE.md` names). Of the four majors whose keys moved, only `Options` is consumed
(`settings/OptionsSetup.lua`). `Sim`, `Callout` and `WaypointArrow` ship unused, as before.

## 3f. Kit revision, and the pairing rule

`grep -n 'Kit.VERSION' <scratch>/testkit/framework.lua tests/_kit/framework.lua`: 73 against 72. Both payloads are copied
whole in one commit, so the pairing rule (a consumer of v1.9.0 or newer takes kit revision 11 or newer with it) holds by
construction. No suite here pins `KIT_VERSION` or a `MODULES` minor by number
(`grep -rnE 'KIT_VERSION|MODULES\.' tests --include='*.lua' | grep -v /_kit/` finds only `tests/test_libka0s.lua`'s
live comparison of `MODULES` against `lib.MINOR`), so no re-pin is owed.

## 3g. Contract delta

Read: `Options` (moved, consumed). Documents:
`docs/api/Options/version-40.5.47.3.7.2.9.18.3.1.4.21.1.13.7.5.8.8.12.2.1.2.5.2-docs.md` (v1.129.0) against
`docs/api/Options/version-41.5.48.4.7.2.9.18.3.2.4.22.2.13.7.5.8.8.12.2.1.2.5.2-docs.md` (v1.130.0), with the v1.130.0
`CHANGELOG.md` block. `grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` finds no
host call: this addon hands the library no member through an `__Attach*` seam.

Changes under surfaces that kept their signature, each checked against what this addon hands over:

| Change | This addon | Verdict |
|---|---|---|
| OptionsComposeMaster 2: the composed *Test mode* row declares `default = false`, so *Reset all settings* ends test mode (LG-03) | `settings/General.lua:183` passes no `testModePath` (its preview is the unlocked bar, `lockIsPreview = true`), so no Test mode row is emitted | not affected |
| OptionsCompose 22: the skin tooltips read *the General page > Skin* (LG-05) | No test or smoke row quotes the old tooltip words (`grep -rn "Font outline setting\|addon's Skin tab"` over the addon's own files: no hit; the labels *Use the skin's font* / *texture* are unchanged) | delivered (class A) |
| OptionsFlow 4: a row with no `subgroup` after a subsection in the same group is reported through `geterrorhandler` (LG-09) | The kit's mock defines no `geterrorhandler`, so the suites cannot see the report. Checked directly in a scratch copy carrying the v1.130.0 payload: a throwaway case walked `KCM.Settings.Schema` in declaration order per page and group, rendered rows only, and printed every no-subgroup row after a subgrouped one. Both profiles printed `LG09: none` | not affected |
| Options 41 / OptionsHeader 2 / OptionsWidgets 48 / OptionsCompose 22 `needs`: new optional fields and one alias | Additive; without them every surface is byte-identical (each item's *What a consumer owes*: "nothing unless it adopts") | candidates (Step 5) |

The same scratch copy ran the whole suite on the v1.130.0 payload: Retail 1680 passed, 1 failed (the eol case, reading an
icon file the scratch index still tracked before the prune: an artifact of the scratch copy, not of the payload), Forever
1681 passed, 0 failed.

### Blockers

None. No host-supplied member's call site moved, no suite pins a moved minor or the kit revision, and no Skin facade
member moved (the tag's `docs/releasing.md` v1.130.0 entry: "No Skin facade or lib-level member moves on any other
major").

## 3h. Tags vendored and never recorded

Step 3h's listing (horizon `2026-08-25`, the store's first bundle): `grep -vxF -f recorded.txt vendored.txt` prints
nothing. No span bundle is owed.

## 3i. The icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` gives line 62, the next non-blank line after the provenance line (61), which ends its
own line: no split owed. Kept as it stands:
`chevron-down, chevron-up, clear, close, confirm, copy, eye, info, move, ph:question, reset, search, segment, settings, star, volume-high.`
v1.130.0 adds no library-drawn mark (its `docs/releasing.md` entry and `CHANGELOG.md` block name none), and no candidate
below draws a new catalog name. Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup
`tests/test_mediasetup.lua:19`); the owner's in-client smoke is the backstop, since a pruned icon still resolves to a path
and draws blank.

## 3j. Tests that assume the whole icon folder

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'`: `tests/test_mediasetup.lua:147-181`
reads the declared names and the declared sets only, and `tests/test_settingsui.lua:338` opens `info.tga`, which is
declared. Both were narrowed at v1.75.0. No blocker.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit`: no hit. v1.130.0 removes no `__`
member.

## Luacheck scope

`.luacheckrc` `exclude_files` holds `libs/`, `docs/audits/`, `docs/reviews/`, `tests/_kit/`. Every file a candidate
touches (`settings/`, `tests/test_*.lua`) is inside the checked set.
