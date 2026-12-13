# 02 Candidates

Source: the tag's `CHANGELOG.md` v1.132.0 block and the `Since` markers in `docs/api/` for the moved majors at v1.132.0, read against the consumer notes in Ka0sAddonsCommonTasks `docs/2026-12-13-ISSUE_BATCH/plan-data/m1-adoption-notes.md`. Base v1.131.1 (01_DELTA 3a).

## Class A, delivered on the copy (not offered)

- **A1. The Lock frame preview sentence names the player's own content** (LK-135, OptionsComposeMaster minor 3). This addon passes `lockIsPreview = true` (`settings/General.lua:212`), so the tooltip changes words with no host edit. Its unlocked bar shows the player's own consumable picks, so the new "or your own content" clause fits it. Smoke PANEL-33 amended, RVCM-2 checks it.
- **A2. A perf capture names its client** (LK-136, Perf minor 19). `/cm perf` reports gain a leading `client:` line with no host change.
- **A3. Kit revision 75** (`Kit.guardRealName`, `Kit.assertNoRealName`, `Kit.REAL_NAME`), delivered with the whole-folder `tests/_kit/` copy.

## Class B, host change

- **B1. LibKa0s#138, the sample "you"** (Sim minor 9: `SAMPLE_YOU`, `SampleYou`, `SampleYouAs`; kit 75's `assertNoRealName`). Applies where test or sim draws the player's name. This addon has no simulator (it consumes no Sim major, 01_DELTA 3e), and its test mode, the unlocked macro bar, draws consumable icons, counts and its own labels only. `grep -rnE 'UnitName\("player"\)|UnitFullName|GetRealmName|GetNormalizedRealmName|CharacterKey|RealmKey' --include='*.lua' . | grep -v '/libs/\|/_kit/'` finds no host read (only `tests/test_surface_parity.lua`'s list of Compat member names); the one `UnitName` read is `core/SeedProbe.lua:280`, `UnitName("npc")`, a merchant's name in a developer probe report, not the player and not test or sim. Nothing draws the player, so there is nothing to swap and no fixture to wrap. Recommendation: nothing to adopt.
- **B2. `W.Fold` and the stock minimize mark** (LK-137, WidgetsHeader minor 5). For a titled window with `HeaderButtons`; this addon has none. Recommendation: decline.
- **B3. `W.FramePick`** (LK-FP, WidgetsFramePick minor 1). A frame picker for anchoring to another frame; the macro bar anchors to UIParent through its drag strip and has no anchor-to-frame setting. Recommendation: decline.
- **B4. `muted` tabs** (LK-TABS, OptionsTabs minor 19). For a tab whose section is switched off; no tab here maps to an on/off section (the Macros tabs are categories, each always live). Recommendation: decline.
- **B5. SkinEUI checkbox `borderInset`/`hover`** (LK-EUI, SkinEUI minor 5). For a host painting its own checkbox through `S.Checkbox`; none here. Recommendation: decline.

## Class C, whole-module adoption

No major is new in this range. The unconsumed majors listed in `CLAUDE.md` (Pool, Glow, Sim, Toast, Charts, Callout, Role, WaypointArrow, TooltipBlock, ForeverDB, Verdict, Feed, Recipes, Export) are unchanged in premise by v1.132.0; Sim's new sample "you" is B1, which has nothing to reach here. None is offered.
