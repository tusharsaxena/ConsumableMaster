# 03 Decisions (ConsumableMaster): LibKa0s v1.113.0 -> v1.124.0

Pre-decided by Ka0sAddonsCommonTasks `docs/2026-12-01-REVENDOR_LIBKA0S_V1_124/00_PLAN.md` ("Owner rulings",
asked upfront on 2026-12-01, and the lead's detail rulings). No interview, and no issues are filed
(owner rulings of 2026-11-06 and 2026-12-01).

| Candidate | Decision | Ruling | Item | Reason |
|---|---|---|---|---|
| placeor | **Adopted** | Clear-win adoptions: the lead adopts every candidate both discovery passes rated `adopt` | RV124A-CM | `MD.PlaceBody` was the wrapper LK-124A promoted: same branches, same gap, same `"attached"` answer. Re-verified on the v1.124.0 tree; the existing placement cases in `tests/test_macrobar_tooltips.lua` pass unchanged. `PlaceOr`'s body kind adds the library's `PlaceAttached` step before the attach-above, the library's rule. Feature-detected (`type(Tip.PlaceOr) == "function"`); with no minor-2 copy loaded, the bare attach-above stays. |
| followgrowth | **Adopted** | Clear-win adoptions | RV124A-CM | A bar or flyout tooltip for an uncached item refills after `Show` and grows away from the absolute point `PlaceBeside` wrote; near the screen's bottom edge it ran off screen. `MD.PlaceBody` now follows growth for the element it placed for, so both placed paths are covered and the Settings canvas path (no placer) is not. |
| hidefor | **Adopted** | Clear-win adoptions | RV124A-CM | With **Show tooltips** off, the slot and the flyout entry hid a tooltip they did not own. One shared `MD.HideTooltip(owner)` (the library's `HideFor`, a bare hide only without a minor-2 copy) serves the two HUD sites and the four Settings canvas sites, so the feature test lives in one place. |
| placespec | **Adopted** | DragHandle place spec (#120): adopt in all six (AbsorbTracker, AuraMaster, ConsumableMaster, KickCD, RangeMaster, QuickComms) | PS-CM | Owner ruling. Lead detail: `place = { extent = <frame>, grow = <growth> }`, no `onDrop` and no snap, so the addon's own save path keeps saving the point; every host move path calls `handle:Place()`; keep all three strip marks (AF-STRIP-AT); re-pin the strip cases that move. As built: `grow` reads `macroBar.growthV` (the only vertical growth the bar has; Up puts the first row at the bottom, so the strip goes under). The bar has no sim or test strip, so `dock = "anchor"` has nothing to dock. `HANDLE_GAP` (2) equalled the library's `DRAG_HANDLE.GAP` and is retired with the host `SetPoint` and `ApplyWidth`; the bar's `MB.Update` re-places once through `applyLock`, after the layout, so the existing layout-pass fit case needed no re-pin. |
| iconchooser | **Adopted** | New icon settings: adopt ConsumableMaster "Empty macro icon" | IC-CM | Owner ruling. Lead detail: one profile setting on the Macros page with default `KCM.EMPTY_ICON`, read only by the empty-state icon; active macros keep 134400 for `#showtooltip`. |

Declined: none for ConsumableMaster (`plan-data/declined.tsv` lists no ConsumableMaster row). The surfaces in
`02_CANDIDATES.md` → *Checked and not applicable* are not candidates: nothing in the addon to retire.
