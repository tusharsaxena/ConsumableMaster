# 04. Technical design: Ka0s Consumable Master (2026-12-31)

## CM-114: record the raised ceilings

**Before:** three Macro Bar tabs and two chat reports have higher perf ceilings than before the settings review.
Only a comment in `tests/perf.lua` says so.

**After:** `docs/ARCHITECTURE.md` `## Documented deviations` has one more row:

| Cell | Text |
|---|---|
| Rule | `options-ui-§29` |
| What differs | The 2026-12-30 settings review raised the ceilings of `macroBarPageTabButtonappearance`, `macroBarPageTabText`, `macroBarPageTabFlyout`, `reportList` and `reportDumpEvents`, on both clients. |
| Why | Five new rows and the grayed-out states draw more widgets and print more lines. These are settings pages and typed commands, never a combat path. No time budget moved and the bar's own costs did not. |
| Decided | The date of the owner's answer to this question |
| Re-check trigger | One of those rows needs another raise, or the standard limits the rule to hot paths |

`docs/performance.md` gets a short paragraph beside the seed validation's, with the old and new figures. No code
and no ceiling changes.

**The other way:** lower the ceilings by dropping rows. That undoes settings the owner asked for, so it is not
recommended.

## CM-106: hub size

**Before:** 490 lines. **After:** near 400, by moving *LibKa0s adoption*, *Reorder lists* and the longer part of
*The disabled state is total* into topic docs. The owner said "not now" on 2026-12-31.

## CM-95

No change of its own. The next release run writes the record.
