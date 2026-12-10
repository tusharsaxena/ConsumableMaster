Delta: LibKa0s v1.130.1 -> v1.131.0

Written 2026-12-10 on `feat/2026-12-10-perf-findings` (PF-RV-CM of Ka0sAddonsCommonTasks
`docs/2026-12-10-PERF_FINDINGS_REMEDIATION/`), before the copy. Payload taken from the tag, never the sibling tree:
`git -C ../LibKa0s archive v1.131.0 LibKa0s testkit tools` (tag object `503b26c7`, commit `1eb4f011`). The tag is
**local only**: it was cut on the library's run branch and is pushed at the run's finalize
(`git -C ../LibKa0s ls-remote --tags origin v1.131.0` prints nothing). No owner is present: the run lead decides on the
owner's behalf (`03_DECISIONS.md`), and the run makes no GitHub writes, so anything that would be an issue is recorded
in this bundle instead.

## Step 0. Pre-flight

The newest single-tag bundle, `2026-12-10-v1.130.1/`, states base v1.130.0 on line 1. The commit that vendored v1.130.1
is `23671a3`, and its parent's provenance line names v1.130.0 (`git show 23671a3^:CLAUDE.md | grep -oE 'Bundles
\[LibKa0s\]\([^)]*\) v[0-9.]+[0-9]'`): `ok`, no correction owed. Run for this addon only.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` gave `61:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.130.1 (MIT).`
The last payload commit, `git log -1 --format=%h -- libs/LibKa0s tests/_kit` = `23671a3`, carries the same line. Against
`git -C ../LibKa0s archive v1.130.1 LibKa0s testkit`, `diff -rq` over `tests/_kit` is empty and over `libs/LibKa0s`
only the undeclared `media/icons` paths and `media/sounds/callout` appear. The base is **v1.130.1**.

Range: `git -C ../LibKa0s log --oneline v1.130.1..v1.131.0` lists seven commits (PF-LK-01 `247cee3e`, PF-LK-02
`075790de` and `7b1687f1`, PF-LK-04 `75db4188` and `889da520`, PF-LK-03 `034cfdcb` and `1eb4f011`).
`git -C ../LibKa0s diff --stat v1.130.1 v1.131.0 -- LibKa0s testkit` reports four payload files changed
(`OptionsSkinPicker.lua`, `OptionsSkinPickerQueue.lua`, `Perf.lua`, `TooltipBlock.lua`) and nothing under `testkit/`.

## 3b. Claimed against actual

Line and payload agree (3a): the bytes on disk were v1.130.1 exactly.

## 3c. Per-file minor delta

Step 3c's loop over the tag's `LibKa0s/LibKa0s.xml`, printing only the files whose constant moved:

| File | Old | New |
|---|---|---|
| `TooltipBlock.lua` | `LibKa0s-TooltipBlock-1.0`, 2 | 3 |
| `OptionsSkinPicker.lua` | `PICKER_MINOR = 12` | 13 |
| `OptionsSkinPickerQueue.lua` | `QUEUE_MINOR = 2` | 3 |
| `Perf.lua` | `LibKa0s-Perf-1.0`, 17 | 18 |

No file added or removed, no file behind, no `NEEDS_*` floor raised: no cross-major skew. This matches the tag's
`CHANGELOG.md` v1.131.0 block.

## 3d. Both diffs, before the copy

`diff -rq --strip-trailing-cr` and plain `diff -rq`, scratch extract against the addon, give the same list, so nothing is
a line-ending disagreement:

- `libs/LibKa0s`: the four files above differ; `Only in <scratch>` for the 1644 undeclared `media/icons` paths (the
  declaration working, 3i) and `media/sounds/callout` (no `LibKa0s sounds:` line). No `Only in libs/LibKa0s` line.
- `tests/_kit`: clean.

## 3e. Consumption map

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua'`, outside `libs/` and `tests/`: unchanged
since v1.130.1, sixteen majors (Bus, Compat, Core, DebugLog, Env, Item, Launcher, Lifecycle, Media, Options, Perf,
Schema, Skin, Slash, Tooltip, Widgets). Of the majors that moved, this addon consumes **Options** (the first-run skin
picker, `core/SkinSetup.lua` `KCM.MaybeShowSkinPicker`) and **Perf** (`core/PerfSetup.lua`). **TooltipBlock** ships in
the payload unused (`CLAUDE.md`'s list), so its minor 3 reaches nothing here.

## 3f. Kit revision, and the pairing rule

`grep -n 'Kit.VERSION =' <scratch>/testkit/framework.lua tests/_kit/framework.lua`: 74 against 74. The kit does not move;
both payloads are still copied whole in one commit, so the pairing rule holds by construction.

## 3g. Contract delta

Read for the moved majors this addon consumes, Options and Perf.

- **Options** `version-41.5.48.4.7.2.9.18.3.2.4.22.2.13.7.5.8.8.12.2.1.2.5.2-docs.md` (v1.130.x) gains *Moving to ...*:
  "Take it; nothing to change." The new document's *What changed* (PF-LK-04): every close the player makes settles a
  store whose `spec.get` answers no skin on `Skin:DefaultSkin()`, written through `spec.set`; a stored skin is never
  touched and `O.HideSkinPicker()` settles nothing. Bound to this addon: `KCM.SkinPickerSpec()` hands `get =
  KCM.SkinChoice`, which answers `get("skin.skin") or KCM.DEFAULT_SKIN` (`core/SkinSetup.lua:387-391`), and
  `defaults/Profile.lua:197` stores `KCM.DEFAULT_SKIN` (= `Skin:DefaultSkin()`, `core/SkinSetup.lua:118`). The read
  seam never answers no skin, so the settle always finds one and leaves it; `KCM.HideSkinPicker` (the stand-down and
  profile events) calls `O.HideSkinPicker`, which settles nothing, as before. `spec.onClose` (`pickerClosed`, marking
  `skin.pickerSeen`) still runs after the settle. No member's call site or return shape moved: **no blocker**.
- **Perf** `version-17.1.1.14-docs.md` -> `version-18.1.1.14-docs.md`: `P.FormatReport` prints `(no bucket fired)` under
  the bucket header when a record has no bucket. No member, argument or record field moves. `grep -rnE 'FormatReport|no
  bucket' tests --include='*.lua' | grep -v /_kit/` finds no suite pinning an empty report's line count: **no blocker**.
- `grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=Libs --exclude-dir=_kit` finds no
  host call. `grep -rnE 'OptionsSkinPicker|MODULES\.' tests --include='*.lua' | grep -v /_kit/` finds only
  `tests/test_libka0s.lua`'s live comparison of `MODULES` against each file's shell minor, which follows the bytes; no
  suite pins OptionsSkinPicker 12, OptionsSkinPickerQueue 2, Perf 17 or TooltipBlock 2.

## 3h. Unrecorded tags

The audit walk plus the "rolled here" `CLAUDE.md` walk, against the store's recorded tags: empty. No span bundle.

## 3i. The icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` -> `62:LibKa0s icons: chevron-down, chevron-up, clear, close, confirm, copy, eye, info,
move, ph:question, reset, search, segment, settings, star, volume-high.`, the next non-blank line after the provenance
line. Kept unchanged: v1.131.0 draws no new library icon (its `CHANGELOG.md` *What a consumer owes* lists no icon). No
provenance split owed. Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup
`tests/test_mediasetup.lua:19`); the owner's in-client smoke is the backstop for a forgotten name.

## 3j. Tests that assume the whole icon folder

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'`: no whole-catalog loop and no
assertion on an undeclared icon (unchanged since v1.130.1). No blocker.

## Blockers

None.
