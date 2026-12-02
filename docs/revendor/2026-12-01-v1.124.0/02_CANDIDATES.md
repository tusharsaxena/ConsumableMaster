# 02 Candidates (ConsumableMaster): LibKa0s v1.113.0 -> v1.124.0

Source: Ka0sAddonsCommonTasks `docs/2026-12-01-REVENDOR_LIBKA0S_V1_124/inputs/discovery.json`, entry
`"addon": "ConsumableMaster"` (one scan, then one skeptic pass that refuted, corrected and added). Line
numbers below were re-verified against the tree after the re-vendor commit (RV124-CM), before the
adoptions moved them.

## placeor: Tooltip minor 2 `PlaceOr` replaces `MD.PlaceBody`'s place-or-attach-above wrapper

- **Library:** LibKa0s-Tooltip-1.0 minor 2 (v1.123.0, LK-124A). `lib.PlaceOr(tip, el, kind, group, opts)`:
  kind nil or `"body"` runs `PlaceBeside(tip, el, group, opts) or PlaceAttached(tip, el, opts)`, and what
  places nothing falls back to `ClearAllPoints` + `SetPoint("BOTTOM", el, "TOP", 0, TIP_GAP)`, answering
  `"attached"`. Remembered as one call, so `Replace` re-runs the whole chain. Docs:
  `LibKa0s/docs/api/Tooltip/version-2-docs.md:24` and the member row at :193.
- **Evidence (before):** `core/MacroDisplay.lua:170` (`local TIP_GAP = 2`, a copy of the library's
  constant), :180-184 (`tipLib` feature-detecting `PlaceBeside`), :199-206 (`MD.PlaceBody`: `PlaceBeside`,
  else `ClearAllPoints` + `SetPoint("BOTTOM", element, "TOP", 0, TIP_GAP)`, answering `"attached"`).
  Callers: `modules/MacroBarButton.lua:656-657` (the slot's `OnEnter` passes `MD.PlaceBody` to
  `MD.SetTooltip`) and `core/MacroDisplay.lua:221` (`MD.SetTooltipForID`, a flyout entry's).
- **Change:** `MD.PlaceBody` returns `Tip.PlaceOr(tip, element, "body")`; `tipLib` feature-detects
  `PlaceOr`. A bare attach-above (and `TIP_GAP`) is kept only for no minor-2 copy at all.
- **User visible:** no. **Effort:** S. **Risk:** low. **Both passes:** adopt.

## followgrowth: Tooltip minor 2 `FollowGrowth` for the bar's and flyout's item and spell tooltips

- **Library:** `lib.FollowGrowth(tip, el)`: `Replace(tip)` on each `OnSizeChanged` while `el` owns the
  shown tooltip, plus one next-frame pass; two `HookScript`s per tooltip, ever; another owner, a hidden
  tooltip or `OnHide` ends it. Docs: `version-2-docs.md:25`, member row :194, test recipe at :228.
- **Evidence (before):** `core/MacroDisplay.lua:211-222` (`MD.SetTooltipForID`: fill, `Show`, one
  placement) and :297-308 (`MD.SetTooltip` with a placer: own at `ANCHOR_NONE`, fill, `Show`, place once).
  `PlaceBeside` writes one absolute point from the tooltip's size at that moment, so an uncached item
  that refills after `Show` grows away from it and can run off the screen near an edge.
- **Change:** `MD.PlaceBody` calls `Tip.FollowGrowth(tip, element)` after placing, feature-detected. Both
  placed paths go through `MD.PlaceBody`; the Settings canvas path (no placer, `ANCHOR_RIGHT`) is left
  alone.
- **User visible:** yes (a late-filling tooltip stays on screen). **Effort:** S. **Risk:** low.
  **Both passes:** adopt.

## hidefor: Tooltip minor 2 `HideFor` on the bar's and flyout's `OnLeave`

- **Library:** `lib.HideFor(tip, owner)`: hides `tip` only while `owner` still owns it, answering `true`
  when it hid it. Docs: `version-2-docs.md:26`, member row :195.
- **Evidence (before):** `modules/MacroBarButton.lua:653-662` (`OnEnter` returns early when
  `cfg.tooltips == false`, `OnLeave` always `GameTooltip:Hide()`), `modules/MacroBarFlyout.lua:233-238`
  (the same). The canvas sites of the same shape: `modules/KCMItemRow.lua:399-412` (`OnEnter` returns
  when `widget.itemID` is nil, `OnLeave` hides anyway), `modules/KCMMacroDragIcon.lua:151`,
  `settings/MacroBarSlots.lua:261`, `settings/StatPriority.lua:553`.
- **Change:** every `OnLeave` goes through `MD.HideTooltip(self)` (`core/MacroDisplay.lua`), which calls
  `Tip.HideFor(GameTooltip, owner)` and hides bare only when no minor-2 copy is loaded. The four canvas
  sites follow in the same commit, as discovery suggested.
- **User visible:** no (only when bar tooltips are off, or a tooltip of another frame is up).
  **Effort:** S. **Risk:** very low. **Both passes:** adopt.

## placespec: DragHandle place spec (#120) for the macro bar's unlock strip

- **Library:** WidgetsDragHandle 18 / WidgetsDragPlace 1 (v1.123.0): `place = { extent, grow, side,
  onDrop, snap }`, the strip under a display growing up, else on top, its width
  `max(extent, Measure)`, re-placed on show, hide and extent resize.
- **Evidence:** `modules/MacroBar.lua:56` (`HANDLE_GAP = 2`), :354-357 (`handle:SetPoint("BOTTOM", frame,
  "TOP", 0, HANDLE_GAP)`, always on top), :441-446 (`applyLock`: `handle:ApplyWidth(bar:GetWidth())` and
  `SetShown`), :108-123 (the save and apply of the bar's point). `growthV` mirrors only the slot grid
  (`core/MacroBarLayout.lua:17-18, :50, :91`); the default layout is one row (`defaults/Profile.lua:240-243`).
  Skeptic correction: `openSettings` adds no right-click here, `settings = openBarSettings` already
  answers it since WidgetsDragHandle 17.
- **Change:** `place = { extent = frame, grow = cfg.growthV }`; delete the host `SetPoint` and
  `ApplyWidth`. **Both passes:** owner (per-display adoption, medium risk beside secure buttons).

## iconchooser: `O.IconChooser` row (fileIdOnly) for a player-chosen empty-macro icon

- **Library:** OptionsIconChooser 1 / IconBrowser 3 (v1.123.0). The CHANGELOG v1.123.0 LK-123 Consumers
  line names Consumable Master's macro icons (fileIdOnly).
- **Evidence:** `modules/MacroManager.lua:21-31` (empty macros use `DEFAULT_ICON = KCM.EMPTY_ICON` per
  client; active macros use 134400 so `#showtooltip` resolves the item icon) and :349-358 (`CreateMacro` /
  `EditMacro`). No icon setting, chooser or SavedVariables key exists.
- **Change:** a profile setting on the Macros page, default `KCM.EMPTY_ICON`, read only by the
  empty-state icon. **Both passes:** owner (a new feature, not a retirement).

## Checked and not applicable

From the discovery entry's `notApplicable`, re-read on this tree:

- `Core.PixelSize`: no `__PixelSize` read.
- TooltipBlock: the addon writes no content into tooltips it does not own and has no
  `TooltipDataProcessor` hook.
- Tooltip `ShowLines`: the only plain-line tooltips are the Settings canvas ticks
  (`settings/MacroBarSlots.lua`, `settings/StatPriority.lua`), which stay at `ANCHOR_RIGHT` on purpose,
  outside the placement rule; `ShowLines` runs `PlaceOr`, so it is not a drop-in.
- Header mark badge / crop / shown state: no titled window with header marks.
- `shownWhen { all = ... }`: no `shownWhen` rows.
- Feed changes, the `dock = "anchor"` test strip, the fourth PageBanner act: no feed, no toast, no test
  strip, and the Stat Priority banner passes no acts.
- `openSettings` on DragHandle: folded into placespec as a rename only.
- ForeverDB, Verdict, Media's dash icon, kit revisions 62-67: no runtime use; the kit revisions arrive
  with the copy. Kit 68's `test_toc_paths` entry was a blocker, fixed in RV124-CM.
