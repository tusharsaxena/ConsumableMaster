Delta: LibKa0s v1.131.1 -> v1.132.0

Recorded before the copy. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.132.0 LibKa0s testkit tools` (tag object 438b3a2b, commit 0c70eaf4). The tag is local only: `git -C ../LibKa0s ls-remote --tags origin v1.132.0` prints nothing, and it is pushed only at the run's finalize. Run under Ka0sAddonsCommonTasks `docs/2026-12-13-ISSUE_BATCH/` item RV-CM (branch `feat/2026-12-13-issue-batch`), Steps 0 to 8 of `/dev-copilot:wow-revendor-libka0s` 2.30.0, non-interactive: the run's brief decides adoption (no owner interview) and records declines in this bundle. This run makes no GitHub writes, so no decline is filed as an issue.

## Step 0. Pre-flight (this addon's row)

```
ConsumableMaster  2026-12-10-v1.131.0  base v1.130.1  vendored-before v1.130.1@3ca9d42  ok
```

`head -1 docs/revendor/2026-12-10-v1.131.0/01_DELTA.md` -> `Delta: LibKa0s v1.130.1 -> v1.131.0`; the provenance line at `3ca9d42^` names v1.130.1. Base correction: none. The other roster rows were not run: this item is one repo of a sweep, and each sibling's re-vendor records its own row.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `61:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.131.1 (MIT).` The last commit touching either payload, `git log -1 --format=%h -- libs/LibKa0s tests/_kit` -> `b8d2bbb` (RV-1311), leaves the line at v1.131.1. The payload matched the v1.131.1 extract (`diff -rq --strip-trailing-cr <v1.131.1>/LibKa0s libs/LibKa0s` lists only the undeclared icons and the pruned `media/sounds/callout`; `diff -rq <v1.131.1>/testkit tests/_kit` is empty). Base **v1.131.1**.

`git -C ../LibKa0s log --oneline v1.131.1..v1.132.0` -> 10 commits: `173ca1e1` LK-138, `a5e713a3` LK-137, `b517dfd6` LK-136, `3f6c5604` LK-135, `8a432870` LK-FP, `534096c5` LK-TABS, `05ef2fc2` LK-EUI, `af5e44a2` LK-REV, `9371f3da` LK-TAG (v1.132.0), `0c70eaf4` the release record. `git -C ../LibKa0s diff --stat v1.131.1 v1.132.0 | tail -1` -> 63 files changed, 55913 insertions(+), 101 deletions(-).

## 3b/3c. Minors

3b (`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR *= *("[^"]+", *)?[0-9]+' libs/LibKa0s/*.lua`): the vendored minors were v1.131.1's, file for file.

3c (the loop over the tag's `LibKa0s/LibKa0s.xml`), the files that move:

| File | old | new |
|---|---|---|
| `SkinEUI.lua` | `EUI_MINOR = 4` | `EUI_MINOR = 5` |
| `WidgetsHeader.lua` | `HEADER_MINOR = 4` | `HEADER_MINOR = 5` |
| `WidgetsFramePick.lua` | (new) | `FRAMEPICK_MINOR = 1` |
| `OptionsTabs.lua` | `TABS_MINOR = 18` | `TABS_MINOR = 19` |
| `OptionsComposeMaster.lua` | `MASTER_MINOR = 2` | `MASTER_MINOR = 3` |
| `Perf.lua` | `MINOR = 18` | `MINOR = 19` |
| `Sim.lua` | `MINOR = 8` | `MINOR = 9` |

One file is new (`WidgetsFramePick.lua`, after `WidgetsDragPlace.lua` in `LibKa0s.xml`), none is removed, no `NEEDS_*` floor rises, no file is behind: no cross-major skew. `tests/run.lua` derives its load list from `libs/LibKa0s/LibKa0s.xml` (`Loader.xmlFiles`, `tests/run.lua:161`), and `tests/test_libka0s.lua`'s `MAJORS` inventory does not list the Widgets major, so the new file needed no list edit.

## 3d. Diffs

Before the copy (against the v1.132.0 extract): content differs in exactly the seven files above plus `LibKa0s.xml`, and `Only in <extract>/LibKa0s: WidgetsFramePick.lua`; otherwise only `Only in <extract>/LibKa0s/media/icons...` and `media/sounds` (undeclared). Nothing `Only in libs/LibKa0s`: nothing removed upstream. `testkit` against `tests/_kit`: `README.md` and `framework.lua` differ, `Only in <extract>/testkit: real_name.lua`.

After the copy, before the prune: `diff -r --strip-trailing-cr` and `diff -r` are empty for both payloads (no line-ending drift). After the prune, `diff -rq` lists only `Only in <extract>/LibKa0s/media/icons...` and `media/sounds/callout`.

## 3e. Consumption map

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' | grep -v '/libs/' | grep -v '/tests/'`: DebugLog (`core/DebugLogSetup.lua:59`), Env (`core/EnvSetup.lua:57`), Core (`core/CoreSetup.lua:64`), Compat (`core/Compat.lua:34`), Skin (`core/Database.lua:133`, `:210`, `core/SkinSetup.lua:108`), Lifecycle (`core/LifecycleSetup.lua:49`), Bus (`core/Bus.lua:53`), Perf (`core/PerfSetup.lua:39`), Item (`core/ItemSetup.lua:53`), Media (`core/MediaSetup.lua:61`), Launcher (`core/LauncherSetup.lua:98`), Tooltip (`core/MacroDisplay.lua:187`, `modules/MacroBar.lua:190`), Widgets (`modules/MacroBar.lua:44`, `settings/MacroBarSlots.lua:85`, `settings/Category.lua:86`, `settings/StatPriority.lua:155`), Options (`settings/OptionsSetup.lua:164`), Schema (`settings/Panel.lua:194`, `settings/SchemaStub.lua:4`), Slash (`settings/Slash.lua:502`). Unchanged from v1.131.1. Of the moved majors, Options, Widgets, Skin and Perf are consumed here; Sim is not.

## 3f. Kit revision

`grep -n 'Kit.VERSION' <extract>/testkit/framework.lua tests/_kit/framework.lua` -> 75 and 74. The pairing rule (LibKa0s v1.9.0 or newer travels with kit revision 11 or newer in one commit) is met by construction, both payloads copied whole. Re-pins (m1-adoption-notes "Every addon"): no suite pins `KIT_VERSION` to 74 or any moved minor by number (`grep -rnE 'KIT_VERSION|TABS_MINOR|MASTER_MINOR|HEADER_MINOR|EUI_MINOR' tests --include='*.lua' | grep -v '/_kit/'` finds only `tests/test_macrobar_display.lua:328`, `h.KIT_VERSION >= 73`, a floor that holds at 75). No suite stubs the Widgets or Sim table by name, counts a Perf report's context lines, matches a Forever `who:` line, or quotes the Lock frame sentence. Nothing re-pinned.

## 3g. Contract delta

Read for the consumed moved majors:

- **Options, OptionsComposeMaster 2 -> 3**: the `lockIsPreview` *Lock frame* tooltip (`LibKa0s/OptionsComposeMaster.lua:52` at v1.132.0) adds "or your own content". This addon passes `lockIsPreview = true` (`settings/General.lua:212`), so its Lock frame tooltip changes words. No suite here pins the sentence (`grep -rn 'seen and placed' tests` finds nothing); smoke PANEL-33 quoted it and is amended in the re-vendor commit, with RVCM-2 checking the new words. Not a blocker.
- **Options, OptionsTabs 18 -> 19**: `muted = true` on a tab spec is opt-in; nothing here passes it.
- **Widgets, WidgetsHeader 4 -> 5 and WidgetsFramePick 1 (new)**: `HeaderButtons`' `spec.minimize`, `W.Fold` and `W.FramePick` are opt-in; this addon builds no `HeaderButtons` (`grep -rn HeaderButtons --include='*.lua' core modules settings` finds nothing).
- **Skin, SkinEUI 4 -> 5**: `S.Checkbox` under `eui` passes `borderInset` and `hover` through. This addon calls no `S.Checkbox` (`grep -rn 'borderInset\|S.Checkbox' --include='*.lua' core modules settings` finds nothing).
- **Perf 18 -> 19**: the record's `context.client`, and `ContextLines` leads with a `client:` line. No suite here counts those lines; both kit profiles stay green.

`grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=Libs --exclude-dir=_kit` finds nothing.

### Blockers

None.

## 3h. Tags vendored and never recorded

The listing (store horizon `2026-08-25`, both payload paths plus the `CLAUDE.md` rolls) against the bundles' tags: `grep -vxF -f recorded.txt vendored.txt` -> `v1.131.1` (vendored by `b8d2bbb`, RV-1311, with no bundle). Back-filled as `../2026-12-13-v1.131.1-v1.131.1/`.

## 3i. The icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` -> `62:LibKa0s icons: chevron-down, chevron-up, clear, close, confirm, copy, eye, info, move, ph:question, reset, search, segment, settings, star, volume-high.`, the next non-blank line after the provenance line. Kept, decided by this run (no owner interview): the tag's `docs/releasing.md` table *Library-drawn icons are the host's to declare* adds no row this addon reaches, and the v1.132.0 `CHANGELOG.md` names only `minimise` and `expand`, which `HeaderButtons` draws for a host passing `spec.minimize` (none here). No `LibKa0s sounds:` line, so the prune removes every voice pack, as before. Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`); the owner's in-client smoke is the backstop.

## 3j. Tests that assume the whole icon folder

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'`: unchanged since v1.131.0, every file assertion names declared icons. Not a blocker.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` finds nothing.
