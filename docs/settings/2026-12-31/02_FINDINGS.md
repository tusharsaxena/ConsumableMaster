# 02 - Findings (2026-12-31)

Against Ka0s WoW Addon Standard v2.153.1. This review follows `docs/settings/2026-12-30/` and found nothing new to fix
or to ask.

## Coverage now

| | Covered | Cannot apply | Not covered |
|---|---|---|---|
| Elements (28) | 26 | 2 | 0 |
| Knobs (17) | 16 | 1 | 0 |

"Covered" is a setting, a skin token, a library field, a slash option or a row of *Fixed by design* in
`docs/settings-panel.md`. No row of that register has met its *Re-open when*.

## Missing (SC)

None. The stack count (issue #8) and the empty button (issue #9) have their settings now. The rest of issue #8, the
cooldown numbers, is a register row, because the game's own option turns them on and off.

## Misplaced (SL)

None. The new rows sit with what they change: *Empty button opacity* in *Icon*, and the stack count's five rows in
their own section.

## Badly worded (SR)

None. Checked on both clients over every row:

- Every control the panel draws has a tooltip, and every one of the addon's own ends with its default and, where it
  depends on a switch, *Needs* and that switch's label. Rows drawn as lists have no single default to name.
- Each default sentence the addon writes matches the stored default; `tests/test_settings_layout.lua` holds that.
- No label is over 40 characters, and no tab or section is over its ceiling.
- The words of the resets that moved to `settings/CategoryReset.lua` name what they reset and what they keep.

## Upstream items

None new. The border rows that stay live while *Show border* is off were approved on 2026-12-31 for reporting on
LibKa0s, and the main session does that (D-12 of 2026-12-30). *Font size* on the Text tab names its default without a
percent sign, because the library writes that sentence.

## For another part

- `core/ConsumableMaster.lua:672`, the profile handler, measures CCN 16, one over the release limit of 15. The branch
  came with the LibKa0s v1.151.0 re-vendor (`7fdc1a5`), not with a setting. It has to be split before a release.

## Side findings

- The faded bar reads the profile ten times a second, and the swipe reads *Show GCD swipe* on each cooldown event. Both
  rows are older than `options-ui-§29`, and the perf suite holds them inside budget. Carried from 2026-12-30.

## Taste notes

Recorded, never asked. All carried from 2026-12-30.

- *Combat visibility* lists "Only out of combat" before "Only in combat". Kept on 2026-12-09.
- *Icon zoom (%)* is *Icon crop (%)* in KickCD, and the glossary has no entry for it yet.
- The Stat Priority **Defaults** button resets one spec, so it says so instead of using the shared page wording.

## Carried forward

- Ruled and kept: the list in `docs/settings/2026-12-30/02_FINDINGS.md`, *Carried forward*.
- Put off by the owner and still open, each a feature and not a missing setting: #3, #4, #7 and #11.
