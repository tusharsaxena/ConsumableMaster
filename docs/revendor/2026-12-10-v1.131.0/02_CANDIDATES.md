# 02 Candidates

Source: the tag's `CHANGELOG.md` v1.131.0 block and the `Since`/*What changed* sections of `docs/api/Options/`,
`docs/api/Perf/` and `docs/api/TooltipBlock/` at v1.131.0. Base v1.130.1 (01_DELTA 3a).

## Class A, delivered on the copy (not offered)

- **A1. A first-run skin picker closed with no choice leaves the client's default skin** (PF-LK-04; OptionsSkinPicker 13,
  OptionsSkinPickerQueue 3; `CHANGELOG.md` v1.131.0 *A skin picker closed with no choice ...*, *What a consumer owes:
  nothing in code*). This addon's store already answered the client's default (01_DELTA 3g), so the close already left
  Ka0s Default on Retail and WoW Forever on Forever; the settle is now a library guarantee too. Pinned host-side by a new
  case in `tests/test_skin_picker.lua`.
- **A2. `(no bucket fired)` under an empty bucket table** (PF-LK-01; Perf 18). Reaches `/cm perf` reports unmodified.

## Class B, host change

- **B1. TooltipBlock `perfParent`** (PF-LK-02; TooltipBlock 3, `docs/api/TooltipBlock/version-3-docs.md`). Applies only
  to a host that builds a TooltipBlock with `perf`. This addon does not consume TooltipBlock (01_DELTA 3e); adopting it
  would mean replacing its own macro bar tooltip path (`core/MacroDisplay.lua`, `modules/MacroBar.lua`, which already
  use the Tooltip major). Blast radius: replacing. Recommendation: decline (not in this run's scope).

## Class C, whole-module adoption

No major is new in this range. The unconsumed majors listed in `CLAUDE.md` (Pool, Glow, Sim, Toast, Charts, Callout, Role,
WaypointArrow, TooltipBlock, ForeverDB, Verdict, Feed, Recipes, Export) are unchanged in premise by v1.131.0 apart from
TooltipBlock (B1); none is offered.
