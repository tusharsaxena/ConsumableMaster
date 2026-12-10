Delta: LibKa0s v1.130.0 -> v1.130.1

Written 2026-12-10 on `feat/2026-12-10-side-findings`, before the copy. Payload taken from the tag, never the sibling
tree: `git -C ../LibKa0s archive v1.130.1 LibKa0s testkit tools` (tag object `871239e8`, commit `0fb3ee3e`, pushed:
`git -C ../LibKa0s ls-remote --tags origin v1.130.1` answers `871239e8... refs/tags/v1.130.1`). No owner is present:
the run lead decides on the owner's behalf (`03_DECISIONS.md`), and the run makes no GitHub writes, so anything that
would be an issue is recorded in this bundle instead.

## Step 0. Pre-flight

The newest single-tag bundle, `2026-12-09-v1.130.0/`, states base v1.129.0 on line 1. The commit that vendored v1.130.0
is `32c665b`, and its parent's provenance line names v1.129.0 (Step 0's `tag_at` walk over
`git log --format=%H -- libs/LibKa0s tests/_kit CLAUDE.md`, printing `vendored-before v1.129.0 @ 32c665b`): `ok`, no
correction owed. Run for this addon only.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` gives `61:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.130.0 (MIT).`
The last payload commit, `git log -1 --format=%H -- libs/LibKa0s tests/_kit` = `32c665b`, carries the same line
(`git show 32c665b:CLAUDE.md | grep -oE 'Bundles \[LibKa0s\]\([^)]*\) v[0-9.]+'`), and no `CLAUDE.md` commit since
rolls it (`git log --format='%h %s' 32c665b..HEAD -- CLAUDE.md` is empty). Against
`git -C ../LibKa0s archive v1.130.0 LibKa0s testkit`, `diff -rq` over `tests/_kit` is empty (`kit-matches`) and over
`libs/LibKa0s` only the 1644 pruned `media/icons` paths and the undeclared `media/sounds/callout` appear. The base is
**v1.130.0**.

Range: `git -C ../LibKa0s log --oneline v1.130.0..v1.130.1` lists three commits on the one tag, `67f4cb8f` (kit revision
74), `8fbfb952` (v1.130.1) and `0fb3ee3e` (its release record). `git -C ../LibKa0s diff --stat v1.130.0 v1.130.1 --
LibKa0s testkit` reports 3 files changed, 36 insertions(+), 14 deletions(-), all under `testkit/`.

## 3b. Claimed against actual

Line and payload agree (3a): the bytes on disk are v1.130.0 exactly. 113 `MINOR` constants read by
`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR *= *("[^"]+", *)?[0-9]+' libs/LibKa0s/*.lua`.

## 3c. Per-file minor delta

Command: Step 3c's loop over the tag's `LibKa0s/LibKa0s.xml` (113 files), printing only the files whose constant moved.
It prints nothing. No LibStub minor moves, no file is added or removed, no file is behind: no cross-major skew. This is
what the tag's `CHANGELOG.md` v1.130.1 block states ("every file at its v1.130.0 minor ... No payload file changes, no
major is new, and no `NEEDS_*` floor rises").

## 3d. Both diffs, before the copy

`diff -rq --strip-trailing-cr` and plain `diff -rq`, scratch extract against the addon, give the same list for each
payload, so nothing is a line-ending disagreement (`git check-attr eol` = `crlf` on both payloads):

- `libs/LibKa0s`: no file differs. `Only in <scratch>` for 1644 undeclared `media/icons` paths (the declaration working,
  3i) and for `media/sounds/callout` (no `LibKa0s sounds:` line, so none ship). No `Only in libs/LibKa0s` line.
- `tests/_kit`: `README.md`, `framework.lua` and `run-automated-tests.sh` differ, the three files of revision 74.

## 3e. Consumption map

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua'`, outside `libs/` and `tests/`: Bus, Compat,
Core, DebugLog, Env, Item, Launcher, Lifecycle, Media, Options, Perf, Schema, Skin, Slash, Tooltip, Widgets (sixteen, the
set `CLAUDE.md` names). No major moved, so none of them is read under 3g.

## 3f. Kit revision, and the pairing rule

`grep -n 'Kit.VERSION' <scratch>/testkit/framework.lua tests/_kit/framework.lua`: 74 against 73. Both payloads are copied
whole in one commit, so the pairing rule (a consumer of v1.9.0 or newer takes kit revision 11 or newer with it) holds by
construction. `grep -rnE 'KIT_VERSION|MODULES\.' tests --include='*.lua' | grep -v /_kit/` finds
`tests/test_macrobar_display.lua:328` (`h.KIT_VERSION >= 73`, a floor, which 74 meets) and `tests/test_libka0s.lua:235`'s
live comparison of `MODULES` against `lib.MINOR`. No suite pins revision 73 exactly, so no re-pin is owed.
`docs/testing.md:165` states the revision the repo holds ("this repo holds kit revision 73") and moves to 74 with the
bytes; `docs/testing.md:285` ("from kit revision 73") dates when `Kit.expose` arrived and stays.

## 3g. Contract delta

No LibStub major moved (3c), so no `docs/api/<Major>/` document is read. The one versioned surface that moved is the kit:
`docs/api/testkit/version-73-docs.md` (v1.130.0) against `docs/api/testkit/version-74-docs.md` (v1.130.1). The
version-74 header and *What changed* say: one file changes, `run-automated-tests.sh`; "No file is added or removed, no
kit suite is added, removed or renamed, and no public member moves." The perf suite's row predicate widens from exactly
five fields to five, or six and more with every field from the third on a number, and "A five-column table renders byte
for byte as it did through revision 73." The version-73 document gains only its *Superseded* header rows and a
*Moving to revision 74* section repeating that.

Bound to this addon: `tests/perf.lua:329` prints a five-column header (`scenario`, `iters`, `ms/iter`, `total ms`,
`bytes/iter`), and `docs/automated-tests/RESULTS.md`'s `## Perf` records 5 scenarios. Its count and table are unchanged
under revision 74. `grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=Libs
--exclude-dir=_kit` finds no host call.

### Blockers

None. No minor moved, no kit member moved, and no suite pins revision 73.

## 3h. Tags vendored and never recorded

Step 3h's listing (horizon `2026-08-25`, the store's first bundle): `grep -vxF -f recorded.txt vendored.txt` prints
nothing (exit 1). No span bundle is owed.

## 3i. The icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` gives line 62, the next non-blank line after the provenance line (61), which ends its
own line: no split owed. Kept as it stands:
`chevron-down, chevron-up, clear, close, confirm, copy, eye, info, move, ph:question, reset, search, segment, settings, star, volume-high.`
v1.130.1 adds no library-drawn mark (its `docs/releasing.md` entry and `CHANGELOG.md` block name none, and no payload
file changed). Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup
`tests/test_mediasetup.lua:19`); the owner's in-client smoke is the backstop, since a pruned icon still resolves to a path
and draws blank.

## 3j. Tests that assume the whole icon folder

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'`: `tests/test_mediasetup.lua:147-181`
reads the declared names and the declared sets only, and `tests/test_settingsui.lua:338` opens `info.tga`, which is
declared. No blocker.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit`: no hit. v1.130.1 removes no `__`
member.

## Luacheck scope

`.luacheckrc` `exclude_files` holds `libs/`, `docs/audits/`, `docs/reviews/`, `tests/_kit/`. This run touches no Lua
outside the payloads.
