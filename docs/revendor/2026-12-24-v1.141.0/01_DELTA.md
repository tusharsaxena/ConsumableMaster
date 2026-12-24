Delta: LibKa0s v1.140.1 -> v1.141.0

Item PRR-LK of Ka0sAddonsCommonTasks `docs/2026-12-24-SETTINGS_RELEASE/` (pre-release remediation): a
re-vendor. The release adds `ForeverDB.IsToy` and peels `WorldToMap` and `Spots` into the new
`ForeverDBSpots.lua`. Every one of those files is Forever-only and ConsumableMaster declares
`forever: no`, so the pruned payload it ships is byte-identical to v1.140.1's. A non-interactive run
with the owner unreachable; the owner pre-approved taking the command's own recommendations. No
GitHub issue filed (the run's brief forbids GitHub writes).

## Step 0: the newest bundle's base

The pre-flight ran over all 21 roster addons and returned `ok` for every one. For ConsumableMaster,
`docs/revendor/2026-12-23-v1.140.1/01_DELTA.md` line 1 states `v1.140.0 -> v1.140.1`, and the
provenance line before the v1.140.1 re-vendor (`c299666`^) names v1.140.0. No base correction.

## 3a. Claimed version, and the base

    grep -n '[Bb]undles' CLAUDE.md
    -> 61:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.140.1 (MIT).
    c=$(git log -1 --format=%H -- libs/LibKa0s tests/_kit)   -> c299666
    git show "$c:CLAUDE.md" | grep -oE 'Bundles \[LibKa0s\]...'  -> v1.140.1

The two agree. `diff -rq` of both payloads against `git -C ../LibKa0s archive v1.140.1 LibKa0s testkit`
showed only extract-side `Only in` lines for paths the declarations prune (the Forever files,
undeclared icons, the sound packs). Base: **v1.140.1**.

    git -C ../LibKa0s log --oneline v1.140.1..v1.141.0
    -> 93ce128f LK-TOY-REC, e26471e9 LK-TOY-REL: v1.141.0, efb3c099 LK-TOY-1, df4c0da9 (merge)
    git -C ../LibKa0s diff --stat v1.140.1 v1.141.0 -- LibKa0s testkit
    -> LibKa0s/ForeverDB.lua 313 +-, LibKa0s/ForeverDBSpots.lua 324 + (new),
       LibKa0s/LibKa0sForever.xml 1 +   (nothing under testkit/)

`v1.141.0` is pushed (`git ls-remote --tags origin v1.141.0` -> `10822a12`); every comparison used
`git archive v1.141.0`, never the working tree.

## 3b. Actual version

123 `MINOR` constants across `libs/LibKa0s/*.lua`, all v1.140.1's before the copy. Line and bytes agree.

## 3c. Per-file minor delta

Every file the tag's `LibKa0s.xml` loads has the same minor at both tags. The two files that moved load
only through `LibKa0sForever.xml`:

| File | old | new |
|---|---|---|
| `ForeverDB.lua` | `MINOR = 10` | `MINOR = 11` |
| `ForeverDBSpots.lua` | (new) | `SPOTS_MINOR = 1` |

ConsumableMaster ships neither (`forever: no`). No cross-major skew.

## 3d. Diffs

After the copy and before the prune, `diff -r --strip-trailing-cr` and `diff -r` (bytes) of both
payloads against the extract: both empty. After the prunes `git status` shows `CLAUDE.md` alone
modified: the shipped tree is unchanged.

## 3e. Consumption

No addon file looks up `LibKa0s-ForeverDB-1.0`. The `ForeverDB` hits outside `libs/` are seed-evidence
comments in `defaults/Defaults_*.lua` and a comment at `tests/run.lua:651`.

## 3f. Kit revision

81 at both tags (`grep -n 'Kit.VERSION'`); the kit is byte-identical. The payloads still move together.

## 3g. Contract delta

Only ForeverDB (and ForeverDBSpots on its shell) moved, neither consumed. The CHANGELOG's *What a
consumer owes* (loading library files by name, pinning ForeverDB 10, stubbing ForeverDB) does not apply:
no suite pins or stubs ForeverDB. **Blockers: none.**

## 3h. Unrecorded tags

None: the walk from the store's horizon found every vendored tag recorded.

## 3i / 3j / 3k. Declarations

- `LibKa0s icons:` kept (18 names); 18 icons ship, the prune removed the rest and 362 sound files (no
  `LibKa0s sounds:` line). 3j: unchanged from v1.140.1, no whole-folder test.
- `LibKa0s forever: no.` kept: no consumer read of ForeverDB/Recipes/GatherNodes. The tag's
  `tools/prune-icons.lua` removed the 7 files `LibKa0sForever.xml` lists plus the XML (8 paths):
  ForeverDB.lua, ForeverDBCreatures.lua, ForeverDBLoad.lua, ForeverDBSpots.lua, GatherNodes.lua,
  Recipes.lua, RecipesForever.lua, LibKa0sForever.xml.
- `ConsumableMaster.toc:56` lists `libs\LibKa0s\LibKa0s.xml` and no `LibKa0sForever.xml` line, correct
  under `no`. Unchanged.
- `CLAUDE.md`'s library paragraph said `LibKa0sForever.xml` lists six files; the tag lists seven, so the
  count is corrected in the re-vendor commit.
