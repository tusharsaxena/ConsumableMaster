Delta: LibKa0s v1.132.0 -> v1.133.0

Recorded before the copy. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.133.0 LibKa0s testkit tools` (tag object 3607ab4c, commit 07813e50). The tag is local only: `git -C ../LibKa0s ls-remote --tags origin v1.133.0` prints nothing, and it is pushed only at the run's finalize. Run under Ka0sAddonsCommonTasks `docs/2026-12-13-ISSUE_BATCH/M6_MINIMIZE_ROLLOUT.md`, item RV133-CM (branch `feat/2026-12-13-issue-batch`), Steps 0 to 8 of `/dev-copilot:wow-revendor-libka0s` 2.30.0, non-interactive: the run's brief decides everything (no owner interview) and this run makes no GitHub writes.

## Step 0. Pre-flight (this addon's row)

```
ConsumableMaster  2026-12-13-v1.132.0  base v1.131.1  vendored-before v1.131.1@dd5afb4  ok
```

`head -1 docs/revendor/2026-12-13-v1.132.0/01_DELTA.md` -> `Delta: LibKa0s v1.131.1 -> v1.132.0`; the provenance line at `dd5afb4^` names v1.131.1. Base correction: none. The other roster rows are each sibling's own re-vendor.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `61:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.132.0 (MIT).` The last commit touching either payload, `git log -1 --format=%h -- libs/LibKa0s tests/_kit` -> `dd5afb4` (RV-CM: re-vendor LibKa0s v1.132.0), leaves the line at v1.132.0. Base **v1.132.0**.

`git -C ../LibKa0s log --oneline v1.132.0..v1.133.0` -> 4 commits: `183b1cdf` LK-139 characterization, `cd765532` LK-139 the console fold (DebugLogWindow minor 6), `39231f1e` LK-139 v1.133.0, `07813e50` the release record. `git -C ../LibKa0s diff --stat v1.132.0 v1.133.0 | tail -1` -> 21 files changed, 37447 insertions(+), 58 deletions(-); the payload part is `LibKa0s/DebugLogWindow.lua` alone.

## 3b/3c. Minors

| File | old | new |
|---|---|---|
| `DebugLogWindow.lua` | `WINDOW_MINOR = 5` | `WINDOW_MINOR = 6` |

`LibKa0s-DebugLog-1.0` key moves to 24.17.2.6. No file added or removed, no major new, no `NEEDS_*` floor rises, no cross-major skew.

## 3d. Diffs

Before the copy, `diff -rq --strip-trailing-cr <extract>/LibKa0s libs/LibKa0s` lists only `DebugLogWindow.lua` beyond the undeclared `media/icons` and `media/sounds` entries; `diff -rq --strip-trailing-cr <extract>/testkit tests/_kit` is empty. Nothing `Only in libs/LibKa0s`.

## 3e. Consumption map

Unchanged from v1.132.0's bundle. The moved major, DebugLog, is consumed here (`core/DebugLogSetup.lua:59`): the addon wires the console, so the console's new mark reaches it with no host change.

## 3f. Kit revision

`Kit.VERSION = 75` on both sides; the kit does not move. Pairing rule met by construction (both payloads copied whole).

Re-pins (the v1.133.0 `CHANGELOG.md` *What a consumer owes*): `grep -rnE 'titleBarOffsets|DebugLogWindow|WINDOW_MINOR|24\.17\.2' tests --include='*.lua' | grep -v '/_kit/'` finds only `tests/test_libka0s.lua:57-64`, which reads the window minor through `__windowMinor` paired on the shell, not by number. No suite here pins the console's title-bar order, offsets or minimum width. Nothing re-pinned.

## 3g. Contract delta

- **DebugLog, DebugLogWindow 5 -> 6** (LK-139, LibKa0s#139, ruling D9): the console's title bar passes `HeaderButtons` the stock `spec.minimize` and one `W.Fold`; the marks read Copy, Clear, minimize, settings, close, and the window folds to its title bar for the session. The console keeps no saved state, so nothing reaches this addon's profile. Not a blocker for code: no host call moves.
- **The mark's art is the host's to declare.** `HeaderButton` resolves `minimise` (expanded) and `expand` (folded) through `Media.Icon(owner, name)` (`LibKa0s/WidgetsHeader.lua:155-159` and `:489` at v1.133.0), and the console's owner is this addon's folder (`core/DebugLogSetup.lua` passes `addonName`). A pruned icon still answers a path and draws blank, and the kit's `VendorSync.LIBRARY_MARKS` does not list either name, so the gate cannot see it. Fixed in the re-vendor commit: the declaration gains `expand` and `minimise` (3i).

### Blockers

None in code. The declaration gap above is fixed in the same commit.

## 3h. Tags vendored and never recorded

Every tag carried since the store's horizon has a bundle; v1.132.0 is recorded in `../2026-12-13-v1.132.0/`. No span bundle.

## 3i. The icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` -> line 62, directly under the provenance line. Updated by this run (no owner interview): `expand` and `minimise` added for the debug console's minimize mark (3g). The new line is `chevron-down, chevron-up, clear, close, confirm, copy, expand, eye, info, minimise, move, ph:question, reset, search, segment, settings, star, volume-high` (18 names). Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`); the owner's in-client smoke (RV133CM-1) is the backstop.

## 3j. Tests that assume the whole icon folder

Unchanged since v1.132.0; `tests/test_mediasetup.lua`'s `DRAWN` list and `tests/test_debuglog.lua`'s console-mark check gain the two names. Not a blocker.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` finds nothing.
