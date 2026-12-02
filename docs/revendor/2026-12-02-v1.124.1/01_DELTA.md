Delta: LibKa0s v1.124.0 -> v1.124.1

Written 2026-12-02 by item RV1241-CM of Ka0sAddonsCommonTasks `docs/2026-12-02-LIBKA0S_V1_124_1_HOTFIX/`, before the
copy. Payload taken from the tag, never the sibling tree:
`git -C ../LibKa0s archive v1.124.1 LibKa0s testkit tools` (tag commit `2189d2e0`, pushed:
`git -C ../LibKa0s ls-remote --tags origin v1.124.1` answers it). Steps 5 to 7 (candidates, interview, adoption) are
not run: the release adds no surface, so there is nothing to adopt.

## Step 0. Pre-flight

The newest single-tag bundle, `2026-12-01-v1.124.0/`, states base v1.113.0. The commit that vendored v1.124.0
(`0d4464b`, RV124-CM) has a parent whose provenance line names v1.113.0 (Step 0's `tag_at` walk over `libs/LibKa0s`,
`tests/_kit` and `CLAUDE.md`): `ok`, no correction owed.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` gives `61:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.124.0 (MIT).`
The last payload commit, `git log -1 --format=%H -- libs/LibKa0s tests/_kit` = `82b4ad3` (IC-CM), carries the same
line. The base is **v1.124.0**.

Range: `git -C ../LibKa0s log --oneline v1.124.0..v1.124.1` lists 6 commits (the SD124-LK docs sync and its merge,
then `19b18d98`, `e9592d61`, `b295f4e9` and the merge `2189d2e0`);
`git -C ../LibKa0s diff --stat v1.124.0 v1.124.1 -- LibKa0s testkit` reports 8 files changed, 63 insertions(+),
18 deletions(-), all under `LibKa0s/`.

## 3b. Claimed against actual

`git -C ../LibKa0s archive v1.124.0 LibKa0s testkit` against the payload on disk: `diff -rq` over `tests/_kit` is
empty, and over `libs/LibKa0s` the only lines are the pruned `media/icons` entries and `media/sounds/callout` (no
`LibKa0s sounds:` line means none). The bytes are v1.124.0 exactly; line and payload agree.

## 3c. Per-file minor delta

Command: Step 3c's loop over the tag's `LibKa0s/LibKa0s.xml` (107 files). Every file not listed is unchanged.

| File | Constant | v1.124.0 | v1.124.1 |
|---|---|---|---|
| WidgetsDragPlace.lua | PLACE_MINOR | 1 | 2 |
| Feed.lua | MINOR | 3 | 4 |
| FeedModel.lua | MODEL_MINOR | 5 | 6 |
| FeedRow.lua | ROW_MINOR | 4 | 5 |
| FeedRowFit.lua | FIT_MINOR | 1 | 2 |
| FeedInput.lua | INPUT_MINOR | 2 | 3 |
| FeedPreview.lua | PREVIEW_MINOR | 1 | 2 |
| Callout.lua | MINOR | 6 | 7 |

Version keys: Widgets 31.4.7.18.3.8.8.7.3.2.1 -> 31.4.7.18.3.8.8.7.3.2.2, Feed 3.5.4.1.2.1 -> 4.6.5.2.3.2, Callout
6.1.1.6 -> 7.1.1.6. No file added or removed, no `NEEDS_*` floor rises. No consumer file is behind: no cross-major
skew.

## 3d. Both diffs, before the copy

`diff -rq --strip-trailing-cr <scratch>/LibKa0s libs/LibKa0s`, leaving out the pruned `media/icons` and `media/sounds`
lines: exactly the eight files of 3c differ. `diff -rq --strip-trailing-cr <scratch>/testkit tests/_kit`: empty. The
byte diffs read the same, so there is no line-ending drift.

## 3e. Consumption map

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua'`, outside `libs/` and `tests/`: of the
majors that moved, only `LibKa0s-Widgets-1.0` is looked up (`modules/MacroBar.lua:44`, `settings/Category.lua:80`,
`settings/MacroBarSlots.lua:85`, `settings/StatPriority.lua:153`). The macro bar's drag strip uses the place spec
(PS-CM, `modules/MacroBar.lua`'s `buildBar`), so `WidgetsDragPlace` 2 is code this addon runs. `Feed` and `Callout`
have no lookup here; they ship unused.

## 3f. Kit revision

`grep -n 'Kit.VERSION' <scratch>/testkit/framework.lua tests/_kit/framework.lua`: 68 on both sides. The kit does not
move; both payloads are still copied whole, so the pairing rule holds by construction.

## 3g. Contract delta

Majors both moved (3c) and consumed (3e): Widgets. Read
`diff <(git -C ../LibKa0s show v1.124.0:docs/api/Widgets/version-31.4.7.18.3.8.8.7.3.2.1-docs.md) <(git -C ../LibKa0s show v1.124.1:docs/api/Widgets/version-31.4.7.18.3.8.8.7.3.2.2-docs.md)`:
the header rows, and a new *What changed at this version* section (lines 19-27 of the new document). The private
`finite` reader asks `issecretvalue` before it compares; "No member, field or default changes", and "What a consumer
owes at its re-vendor: nothing in code". ConsumableMaster is named among the six place-spec hosts that re-run their
unlock smoke checks (BAR-49). This addon calls no `__Attach*` entry point
(`grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` is empty).

**Blockers:** none.

## 3h. Unrecorded tags

The standards audit's walk (vendored tags since the store's first bundle, against the tags its bundles record) prints
nothing. No span bundle.

## 3i. Icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` gives line 62, the next non-blank line under the provenance line:
`LibKa0s icons: chevron-down, chevron-up, clear, close, confirm, copy, eye, info, move, ph:question, reset, search,
segment, settings, star, volume-high.` Kept as written; the release moves no icon. No `LibKa0s sounds:` line, so the
prune keeps cutting every sound pack.

## 3j. Whole-folder icon tests

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua'` outside `tests/_kit/`: `tests/test_mediasetup.lua`
reads only declared names and the set licenses, and `tests/test_settingsui.lua:338` opens `info.tga`, which is declared.
Neither assumes the whole catalog. No blocker.

## Pins

No test pins an exact minor or version key of Widgets, WidgetsDragPlace, Feed or Callout. `tests/test_libka0s.lua`
reads each file's minor from the payload, and the "WidgetsDragPlace 1" in the section comment of
`tests/test_macrobar_chrome.lua:783` records the minor PS-CM adopted against, which stays true.
