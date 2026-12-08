# 02 Candidates

Range `v1.124.1..v1.129.0` (base from 3a). Sources, in the command's order:
`git -C ../LibKa0s log --oneline v1.124.1..v1.129.0`, the CHANGELOG blocks v1.125.0 to v1.129.0 at the tag, and the
*What a consumer owes* paragraphs of every moved consumed major's new `docs/api/` document (01_DELTA.md 3g).

## A. Delivered on the copy (not offered)

- The Empty macro icon row's lease request now carries `fileIdOnly = true` (OptionsIconChooser minor 2; CHANGELOG
  v1.129.0, *The icon browser: a FileDataID-only request*). The row already declared `fileIdOnly = true`
  (`settings/Category.lua:506`).
- One `O.ROW_VSPACER` spacer under the Skin tab's skin note (OptionsAppearance minor 8; CHANGELOG v1.129.0, *A note's
  gap below it*). Visible on this addon's Skin tab (SKIN rows, owner smoke).
- The diagnostics report's `LibKa0s running:` line names Recipes and Export (DebugLogDiagnostics minors 16 and 17).
- The LKA-7 minors: unread colon receivers renamed `_`, no member, argument, string or floor moved.
- Kit revision 72's cheaper `M.__fire`; `tests/perf.lua` after the copy: recompute 1.65 ms / 145052 B per pass, under
  its ceilings (exit 0).

## B. Host change required

| # | Surface | Evidence | Files here | Blast radius | Recommendation |
|---|---|---|---|---|---|
| 1 | DebugLog `unchangedSuffix` (DebugLogGates minor 2, LIB-CM-17) | CHANGELOG v1.129.0 *The change gate counts what it held back*; `docs/api/DebugLog/version-24.17.2.5-docs.md` | `core/DebugLogSetup.lua`, `core/ConsumableMaster.lua`, `modules/MacroManager.lua` | Replaces `KCM.DebugQuiet` | Adopt (mandated, CM-17) |
| 2 | `O.SkinNoticeArm` (OptionsSkinPickerQueue minor 2, LIB-PCS-25) | CHANGELOG v1.129.0 *The skin notice's combat retry* | `core/SkinSetup.lua` | Replaces `NOTICE_RETRY` | Adopt (mandated) |
| 3 | `O.ROW_VSPACER` / `TextRow{gapBelow}` at the #127 sites | CHANGELOG v1.129.0 *A note's gap below it*; inputs/issue-LK-127.md Tier C | `settings/MacroBar.lua`, `settings/StatPriority.lua`, `settings/Category.lua`, `settings/CategoryComposite.lua`, `settings/CategoryPoison.lua` | Replaces copied numbers | Adopt rows one and two (mandated); row three owner-ruled, decline |
| 4 | Slash `isPerfHeld` (Slash minor 24, LIB-ABT-6) | CHANGELOG v1.129.0 *The perf-hold refusal*; `docs/api/Slash/version-24.2-docs.md` | `settings/Slash.lua` | Replaces `holdRefusal` and its row wrap (CM-5's interim) | Adopt: retires host code, same line, testable |
| 5 | `O.TextRow` for `Helpers.Label` | inputs/issue-LK-127.md, *Adjacent* | `settings/Panel.lua` + 17 call sites | Replaces a skin-acquired label | Decline (skin paint at risk) |
| 6 | `Kit.flushNotes` | kit revision 72 docs | tests | Additive | Decline (retires nothing; Tier C sites invisible to it) |
| 7 | `Skin.Escape` / `S.Escape` | CHANGELOG v1.129.0 *A color token's inline escape* | `core/SkinSetup.lua` callers | Reshapes every caller | Decline (prefix-only contract here) |
| 8 | Function tooltips (#133) | CHANGELOG v1.129.0 *Function tooltips* | settings rows | Additive | Decline (no state-dependent tooltip) |
| 9 | `Core.PixelStop`, `Footer{pixelStopAt}` (#132) | CHANGELOG v1.129.0 *The pixel watch stops* | none | Additive | Decline (no non-owned parent) |
| 10 | `place.width` (#131) | CHANGELOG v1.129.0 *The width a placed handle takes* | `modules/MacroBar.lua` | Additive | Decline (plain geometry) |
| 11 | WidgetsHeader `SetTint` | CHANGELOG v1.126.0 | none | Additive | Decline (no header owned) |
| 12 | `lib.CreateMediaPicker` | CHANGELOG v1.129.0 *A public media picker* | none | Additive | Decline (no private picker) |
| 13 | IconBrowser `onPickerOpen`/`onPickerClose` | CHANGELOG v1.129.0 *The icon browser* | none | Additive | Decline (chooser row only, class A) |
| 14 | Kit `M.__hooks` / `M.__fireHooks`, `afterSuite` | kit revisions 71 and 72 | tests | Additive | Decline (retire nothing) |

## C. Whole-module

| Major | Recorded reason | Recommendation |
|---|---|---|
| `LibKa0s-Export-1.0` (new, v1.129.0) | none recorded; no table view to export | Decline |
| `LibKa0s-Recipes-1.0` (new, v1.127.0) | none recorded; no recipe use | Decline |
| Sim, TooltipBlock, ForeverDB, Feed, Toast members of the range | settled: ship unused (`CLAUDE.md`) | Decline |
