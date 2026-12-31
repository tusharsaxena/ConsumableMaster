# Consumable Master: debug coverage, fix list (2026-12-31)

One row, for both clients. It is not in the newest audit (`docs/audits/2026-12-30/`). Nothing blocks a release.

## Does not block

| Row | Stable id | Flow | Where | Rule |
|---|---|---|---|---|
| DC-1 | `DEBUG:noise:settings/MacroBarSlots.lua:slotListDebug` | F13 | `settings/MacroBarSlots.lua:415` | debug-logging-§9 |

| Row | Before | After, with an example | Fires | Test |
|---|---|---|---|---|
| DC-1 | While Macro Bar > Buttons is open, each pass adds `[Bar] bound 16 rows, 16 built, boundary=16`: 100 bag updates, 100 lines. The Macros and Stat Priority pages had the same fault and were fixed; this list was missed on 2026-12-30, because that session never opened the tab. | The same line only when it differs from the last one. A drag's lines stay. | on change | 100 unchanged passes with the tab open give no line; a hidden slot gives one |

The fix is small: `KCM.Settings.ListDebug` already does this for the other two lists, and would take the tag as a parameter.

## For LibKa0s

All three are answered and wait for the library. They are still in v1.151.0 and are not asked again.

- `DEBUG:unsafe:LibKa0s/DebugLogTiming.lua:OpenTimer` (`libs/LibKa0s/DebugLogTiming.lua:121`, debug-logging-§4).
- `DEBUG:noise:LibKa0s/OptionsWidgets.lua:throttledCommit` (`libs/LibKa0s/OptionsWidgets.lua:1002`, debug-logging-§9). The addon
  now passes a timer, so it is at most 20 lines a second here.
- `DEBUG:unsafe:LibKa0s/Schema.lua:ResetCounted` (`libs/LibKa0s/Schema.lua:739`, debug-logging-§4).

`libs/LibKa0s/Slash.lua:518` and `libs/LibKa0s/Lifecycle.lua:149` still join their line before the addon's own check, once per
refused verb and once per edge.

## Side findings

- A category that raises is still not counted in the pass's `[Calc]` line: with two raising, it reads
  `rewrote 0/16 (skipped 14)`. The errors have their own lines.
- Switching a part of a combined macro by command still runs two passes for one act, `options_category_setting` and
  `slash_aio_toggle`.
- In the library's color picker, Cancel does not drop a drag step still waiting for its 50 ms timer
  (`libs/LibKa0s/OptionsWidgets.lua:1016`). A Cancel pressed within 50 ms of the last step would be overwritten by that step. Read,
  not seen: a hand is slower than that. DIAG-51 in `docs/smoke-tests.md` asks for a Cancel.
