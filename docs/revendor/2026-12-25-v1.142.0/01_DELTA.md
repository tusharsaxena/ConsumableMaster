Delta: LibKa0s v1.141.0 -> v1.142.0

Item PRR2-LK of the pre-release remediation round 2 (Ka0sAddonsCommonTasks
`docs/2026-12-24-SETTINGS_RELEASE/`): a payload-only re-vendor. The release is the library's settings
coverage pass: opacity, sound-channel and tag-size settings on the call-out, waypoint arrow, toast and
feed. ConsumableMaster looks up none of those four majors, so nothing it draws changes. A
non-interactive run; the owner pre-approved taking the check's remediations, and the brief rules out
adopting any new surface and filing GitHub issues.

## Step 0: the newest bundle's base

`docs/revendor/2026-12-24-v1.141.0/01_DELTA.md` line 1 states `v1.140.1 -> v1.141.0`; the provenance
line before that re-vendor (`git show 482e2a3^:CLAUDE.md`) names v1.140.1. `ok`, no base correction.

## 3a. Claimed version, and the base

    grep -n '[Bb]undles' CLAUDE.md
    -> 61:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.141.0 (MIT).
    git log -1 --format=%h -- libs/LibKa0s tests/_kit   -> 482e2a3 (PRR-LK: re-vendor LibKa0s v1.141.0)

The two agree. `diff -rq` of both payloads against `git -C ../LibKa0s archive v1.141.0 LibKa0s testkit`
showed only extract-side `Only in` lines (the pruned Forever files, undeclared icons, sound packs).
Base: **v1.141.0**.

    git -C ../LibKa0s log --oneline v1.141.0..v1.142.0      -> 19 commits, PIL-COV-LK and PIL-BLD-LK
    git -C ../LibKa0s diff --stat v1.141.0 v1.142.0 -- LibKa0s testkit
    -> Callout.lua 53, CalloutSettings.lua 22, Feed.lua 8, FeedInput.lua 12, FeedModel.lua 7,
       Toast.lua 59, WaypointArrow.lua 25, WaypointArrowSettings.lua 17 (177+, 26-); nothing under testkit/

`v1.142.0` is pushed (`git ls-remote --tags origin v1.142.0` -> `fbbd6953`); every comparison used
`git archive v1.142.0`, never the working tree.

## 3b / 3c. Per-file minor delta

| File | old | new |
|---|---|---|
| `Callout.lua` | `MINOR = 8` | `MINOR = 9` |
| `CalloutSettings.lua` | `SETTINGS_MINOR = 7` | `SETTINGS_MINOR = 8` |
| `Feed.lua` | `MINOR = 5` | `MINOR = 6` |
| `FeedInput.lua` | `INPUT_MINOR = 3` | `INPUT_MINOR = 4` |
| `FeedModel.lua` | `MODEL_MINOR = 9` | `MODEL_MINOR = 10` |
| `Toast.lua` | `MINOR = 5` | `MINOR = 6` |
| `WaypointArrow.lua` | `MINOR = 5` | `MINOR = 6` |
| `WaypointArrowSettings.lua` | `SETTINGS_MINOR = 3` | `SETTINGS_MINOR = 4` |

Every other file is unchanged. No cross-major skew.

## 3d. Diffs

After the copy and the prune, `diff -r --strip-trailing-cr` and `diff -rq` (bytes) of both payloads
against the extract show no `differ` line and no `Only in libs/...` line; the only lines are extract-side
`Only in` for the pruned paths (8 Forever paths, 1642 undeclared icon files under `media/icons`, the
`media/sounds` packs). `git status` shows the eight files above and `CLAUDE.md` modified.

## 3e. Consumption

    grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' --include='*.lua' --exclude-dir=libs --exclude-dir=tests .

Bus, Compat, Core, DebugLog, Env, Item, Launcher, Lifecycle, Media, Options, Perf, Role, Schema (2),
Skin (3), Slash, Tooltip (2), Widgets (7). No lookup of Callout, Feed, Toast or WaypointArrow; no
suite under `tests/` names them.

## 3f. Kit revision

81 at both tags; the kit is byte-identical. The payloads still move together.

## 3g. Contract delta

Every major that moved is unconsumed here, and no suite pins their minors. The CHANGELOG's *What a
consumer owes* items (new default keys, re-pins) apply only to adopters and pinning suites.
**Blockers: none.**

## 3h. Unrecorded tags

None: every vendored tag since the store's horizon has a bundle.

## 3i / 3j / 3k. Declarations

- `LibKa0s icons:` kept (18 names). The prune kept 21 icon files (18 marks plus license texts) and
  removed the rest of the catalog and 362 sound files (no `LibKa0s sounds:` line). 3j: unchanged; the
  one whole-catalog reference (`tests/test_mediasetup.lua:148`) reads `Media.ICONS` names, not files.
- `LibKa0s forever: no.` kept: no addon read of ForeverDB, Recipes or GatherNodes (the hits are seed
  evidence comments in `defaults/Defaults_*.lua` and `tests/run.lua:651`). The tag's
  `tools/prune-icons.lua` removed the 8 Forever paths: ForeverDB.lua, ForeverDBCreatures.lua,
  ForeverDBLoad.lua, ForeverDBSpots.lua, GatherNodes.lua, Recipes.lua, RecipesForever.lua,
  LibKa0sForever.xml.
- `ConsumableMaster.toc:56` lists `libs\LibKa0s\LibKa0s.xml` and no `LibKa0sForever.xml`, correct under
  `no`. Unchanged.
