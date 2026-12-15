Delta: LibKa0s v1.133.0 -> v1.134.0

Recorded before the copy. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.134.0 LibKa0s testkit tools` (tag object e977ef52, commit a7d4b3a8). The tag is local only: `git -C ../LibKa0s ls-remote --tags origin v1.134.0` prints nothing, and it is pushed only at the run's finalize. Run under Ka0sAddonsCommonTasks `docs/2026-12-15-FADE_AND_FOLDED_MARKER/00_PLAN.md`, item FF-1 (branch `feat/2026-12-15-fade-fold-marker`), Steps 0 to 8 of `/dev-copilot:wow-revendor-libka0s` 2.30.0, non-interactive: the run's plan (calls C1 to C8) and host brief (`plan-data/api-brief.md`) decide the adoption, so there is no owner interview, and this run makes no GitHub writes.

## Step 0. Pre-flight (this addon's row)

```
ConsumableMaster  2026-12-14-v1.133.0  base v1.132.0  vendored-before v1.132.0  ok
```

`head -1 docs/revendor/2026-12-14-v1.133.0/01_DELTA.md` -> `Delta: LibKa0s v1.132.0 -> v1.133.0`. Base correction: none.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `61:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.133.0 (MIT).` Before the copy, `diff -rq --strip-trailing-cr <v1.133.0 extract>/LibKa0s libs/LibKa0s` lists only the undeclared `media/icons` and `media/sounds` entries and the testkit diff is empty: the payload is v1.133.0's. Base **v1.133.0**.

`git -C ../LibKa0s log --oneline v1.133.0..v1.134.0` -> 7 commits: `dae90103` LK-139 releasing.md, `c0f12ea0` the issue-batch merge, `dad7f028` LK-FOLD, `0605e005` LK-FADE, `c3d7a6a8` LK-REV, `fda63234` / `c80e28ef` / `a7d4b3a8` LK-REL. `git -C ../LibKa0s diff --stat v1.133.0 v1.134.0 -- LibKa0s testkit` -> 15 files changed, 932 insertions(+), 44 deletions(-).

## 3b/3c. Minors

| File | old | new |
|---|---|---|
| `WidgetsCopyWindow.lua` | `COPY_MINOR = 8` | `COPY_MINOR = 9` |
| `WidgetsHeader.lua` | `HEADER_MINOR = 5` | `HEADER_MINOR = 6` |
| `WidgetsFade.lua` | (new) | `FADE_MINOR = 1` |
| `OptionsAppearance.lua` | `APPEARANCE_MINOR = 8` | `APPEARANCE_MINOR = 9` |
| `OptionsSkinPicker.lua` | `PICKER_MINOR = 13` | `PICKER_MINOR = 14` |
| `DebugLog.lua` | `MINOR = 24` | `MINOR = 25` |
| `ExportWindow.lua` | `WINDOW_MINOR = 1` | `WINDOW_MINOR = 2` |
| `PerfPanel.lua` | `PANEL_MINOR = 14` | `PANEL_MINOR = 15` |
| `SimPanelRender.lua` | `RENDER_MINOR = 7` | `RENDER_MINOR = 8` |
| `IconBrowser.lua` | `BROWSER_MINOR = 4` | `BROWSER_MINOR = 5` |
| `WaypointArrow.lua` | `MINOR = 4` | `MINOR = 5` |

One file added (`WidgetsFade.lua`, loaded by `LibKa0s.xml` after `WidgetsFramePick.lua`). No file removed, no major new, no `NEEDS_*` floor rises, no cross-major skew.

## 3d. Diffs

After the copy and before the prune, both content diffs are empty. After the prune the only differences are the undeclared `Only in <extract>/LibKa0s/media/icons` and `media/sounds` lines. Nothing `Only in libs/LibKa0s`.

## 3e. Consumption map

Unchanged from v1.133.0's bundle. The moved majors this addon consumes: Widgets (`settings/Category.lua`, `settings/StatPriority.lua`, `modules/MacroBar.lua`), Options (`settings/OptionsSetup.lua`), DebugLog (`core/DebugLogSetup.lua`), Perf (`core/PerfSetup.lua`) and IconBrowser (through Options' icon chooser). Export, Sim and WaypointArrow ship unused.

## 3f. Kit revision

`Kit.VERSION` 75 -> 76 (`mock_base.lua` sets `LIBKA0S_FADE_MODE = "instant"`). Pairing rule met by construction (both payloads copied whole). Re-pins: `grep -rnE 'KIT_VERSION|MODULES\.(WidgetsCopyWindow|WidgetsHeader|WidgetsFade|OptionsAppearance|OptionsSkinPicker|DebugLog|ExportWindow|PerfPanel|SimPanelRender|IconBrowser|WaypointArrow)' tests --include='*.lua' | grep -v '/_kit/'` finds only `tests/test_macrobar_display.lua:328` (`KIT_VERSION >= 73`), which still holds. Nothing re-pinned.

## 3g. Contract delta

- **DebugLog 24 -> 25: `D:IsShown()` is logical and reads the frame through the fader.** The fader (`WidgetsFade.lua`, `shown()`) asks `frame:IsShown() == true`. Not a blocker in shipped code: the client answers a boolean. **It is a blocker in this addon's own mock:** `tests/wow_mock.lua`'s `makeStub` answered every capitalized method with the chaining no-op, so `IsShown()` returned the frame (truthy, never `true`) and the console read hidden after a show. `tests/test_slash_report.lua` ("a hidden console is revealed") went red on the copy. Fixed in the re-vendor commit: `makeStub` tracks `Show` / `Hide` / `SetShown` / `IsShown` / `IsVisible` (shown at creation, as the client and the kit's `stubFrame` are), resolved through the metatable so a suite's own override still wins.
- The other routed library windows (copy window, export modal, perf panel, sim step panel, waypoint arrow, icon browser, skin picker) fade with this addon's config or the defaults; no host call moves. The only host read of a library window's state is `DL.IsWindowShown()` (`core/DebugLogSetup.lua`), the General page's *Debug console* row `get`, which wants the logical answer.

### Blockers

The mock's chained `IsShown`, fixed in the same commit.

## 3h. Tags vendored and never recorded

None; v1.133.0 is recorded in `../2026-12-14-v1.133.0/`.

## 3i. The icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` -> line 62, directly under the provenance line. Kept unchanged: the fade draws no art and this addon adopts no fold (it has no folded window). The prune kept the same 18 marks.

## 3j. Tests that assume the whole icon folder

Unchanged since v1.133.0. Not a blocker.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` finds nothing.
