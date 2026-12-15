Delta: LibKa0s v1.134.0 -> v1.135.0

Recorded before the copy. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.135.0 LibKa0s testkit tools` (tag object 9a7e646f, commit ec4c6d03). The tag is local only: `git -C ../LibKa0s ls-remote --tags origin v1.135.0` prints nothing; it is pushed only at the run's finalize. Run under Ka0sAddonsCommonTasks `docs/2026-12-15-OWNER_FEEDBACK_ROUND8/` (R8B), item R8B-RV1 (branch `feat/2026-12-16-owner-feedback-r8b`), Steps 0 to 4 of `/dev-copilot:wow-revendor-libka0s` 2.31.2, non-interactive: the run's grip brief (`plan-data/grip-brief.md`) decides the adoption, so there is no owner interview and no GitHub write.

## Step 0. Pre-flight (this addon's row)

```
ConsumableMaster  2026-12-15-v1.134.0  base v1.133.0  vendored-before v1.133.0  ok
```

Base correction: none.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `61:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.134.0 (MIT).` The last payload commit's line (`git show $(git log -1 --format=%H -- libs/LibKa0s tests/_kit):CLAUDE.md`) names v1.134.0 too. Before the copy, `diff -rq <v1.134.0 extract>/LibKa0s libs/LibKa0s` lists only the undeclared `media/icons` and `media/sounds` entries and the testkit diff is empty. Base **v1.134.0**.

`git -C ../LibKa0s log --oneline v1.134.0..v1.135.0` -> `c6f27cd2` R8B-LK1 (a locked window hides its resize grip), `07386942` / `ec4c6d03` R8B-LK2 (release). `git -C ../LibKa0s diff --stat v1.134.0 v1.135.0 -- LibKa0s testkit` -> 4 files changed, 103 insertions(+), 41 deletions(-).

## 3b/3c. Minors

| File | old | new |
|---|---|---|
| `Core.lua` | `MINOR = 21` | `MINOR = 22` |
| `Widgets.lua` | `MINOR = 32` | `MINOR = 33` |
| `WidgetsHeader.lua` | `HEADER_MINOR = 6` | `HEADER_MINOR = 7` |
| `OptionsComposeMaster.lua` | `MASTER_MINOR = 3` | `MASTER_MINOR = 4` |

No file added or removed, no major new, no `NEEDS_*` floor rises, no cross-major skew.

## 3d. Diffs

After the copy and before the prune, both content diffs are empty (`diff -r --strip-trailing-cr`). After the prune the only differences are the undeclared `Only in <extract>/LibKa0s/media/icons` and `media/sounds` lines. Nothing `Only in libs/LibKa0s`.

## 3e. Consumption map

Unchanged from v1.134.0's bundle. Of the moved majors this addon consumes Core (`core/CoreSetup.lua`), Widgets (`settings/Category.lua`, `settings/StatPriority.lua`, `modules/MacroBar.lua`) and Options (`settings/OptionsSetup.lua`).

## 3f. Kit revision

`Kit.VERSION` stays 76. Pairing rule met by construction. Re-pins: `grep -rnE 'KIT_VERSION|MODULES\.(Core|Widgets|WidgetsHeader|OptionsComposeMaster)\b|Stop the frame being dragged\.' tests --include='*.lua' | grep -v '/_kit/'` finds only `tests/test_macrobar_display.lua:328` (`KIT_VERSION >= 73`), which still holds. Nothing re-pinned.

## 3g. Contract delta

- **OptionsComposeMaster 4: the plain *Lock frame* tooltip** becomes "Stop the frame being dragged or resized." This addon passes `lockIsPreview = true` (`settings/OptionsSetup.lua`), so its row keeps `LOCK_PREVIEW_TIP`, unchanged. No suite or doc pins the plain sentence.
- **Core 22: `MakeResizable`'s `opts.isLocked`, `grip:Sync()`, `Core.SyncResizeGrips`.** This addon builds no resize grip of its own (`grep -rnE 'MakeResizable|resizeGrip|StartSizing|SetResizable|gripShown|SetGrip|resize *=' --include='*.lua' . | grep -v '^./libs/\|^./tests/_kit/'` finds nothing). The library's own grips (debug console, perf panel) are not lock-bound. Nothing moves for a host that passes no `isLocked`.
- **CoreSetup stubs:** `core/CoreSetup.lua`'s library-absent arm defines `KCM.*` fallbacks only, never a stub of the Core library table, and no suite calls `Kit.assertSurfaceParity` on Core. No `SyncResizeGrips` stub is owed.
- **Widgets 33 / WidgetsHeader 7:** `Footer`'s inset and `Fold`'s locked grip. This addon builds no `W.Footer` with `opts.resize` and no `W.Fold`.

### Blockers

None.

## 3h. Tags vendored and never recorded

None; v1.134.0 is recorded in `../2026-12-15-v1.134.0/`.

## 3i. The icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` -> line 62, directly under the provenance line. Kept unchanged; the release adds no art. The prune kept the same 18 marks and removed every sound (no `LibKa0s sounds:` line).

## 3j. Tests that assume the whole icon folder

Unchanged since v1.134.0. Not a blocker.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` finds nothing.
