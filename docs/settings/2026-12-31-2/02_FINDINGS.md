# 02 - Findings (2026-12-31, second review)

Against Ka0s WoW Addon Standard v2.154.0. This review follows `docs/settings/2026-12-31/` and found nothing new to fix
or to ask.

## Coverage now

| | Covered | Cannot apply | Not covered |
|---|---|---|---|
| Elements (28) | 26 | 2 | 0 |
| Knobs (19) | 16 | 3 | 0 |

The counts are the same on both clients. The two new knobs are the library's drag limit and the length of a debug
report. No row of *Fixed by design* in `docs/settings-panel.md` has met its *Re-open when*, and the fixed values
the addon names there still match the code.

## Missing (SC)

None.

## Misplaced (SL)

None. No row, tab or section moved.

## Badly worded (SR)

None. Every label and tooltip reads as it did at the last review, on both clients.

## The new rule: no save box on a settings page (`options-ui-§36`)

Met. No page builds a `W.SaveBox`, and no call to the retired save box functions is left in the addon's code. The one
text box on the pages, *Add an item or spell*, is the library's add line: it adds an entry and stores no setting.

## Upstream items

None new. The border rows that stay live while *Show border* is off were approved on 2026-12-31 for reporting on
LibKa0s, and the main session does that (D-12 of 2026-12-30).

## Side findings

- The faded bar reads the profile ten times a second, and the swipe reads *Show GCD swipe* on each cooldown event. Both
  rows are older than `options-ui-§29`, and the perf suite holds them inside budget. Carried from 2026-12-30.

## Taste notes

The three in `docs/settings/2026-12-31/02_FINDINGS.md` stand. They are recorded and never asked.

## For another part

None. The profile handler that measured CCN 16 at the last review was split in `a9a1695`. The five perf ceilings raised
for the new settings are the audit's CM-114, not asked again here.

## Carried forward

- Ruled and kept: the list in `docs/settings/2026-12-30/02_FINDINGS.md`, *Carried forward*.
- Put off by the owner and still open, each a feature and not a missing setting: #3, #4, #7 and #11.
