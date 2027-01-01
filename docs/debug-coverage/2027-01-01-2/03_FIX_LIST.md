# Consumable Master: debug coverage, fix list (2027-01-01, second check)

Nothing to fix.

## For LibKa0s

All three are answered and wait for the library. They are still in v1.152.0 and are not asked again.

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
  (`libs/LibKa0s/OptionsWidgets.lua:1011`). A Cancel pressed within 50 ms of the last step would be overwritten by that step. Read,
  not seen: a hand is slower than that. DIAG-51 in `docs/smoke-tests.md` asks for a Cancel.
