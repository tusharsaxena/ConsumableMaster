# Consumable Master: debug coverage, fix list (2026-12-31, second check)

One row, for both clients. It is not in the newest audit (`docs/audits/2026-12-31/`). Nothing blocks a release.

## Does not block

| Row | Stable id | Flow | Where | Rule |
|---|---|---|---|---|
| DC-1 | `DEBUG:noise:settings/Category.lua:renderMacros` | F21 | `settings/Category.lua:1107` | debug-logging-§9 |

| Row | Before | After, with an example | Fires | Test |
|---|---|---|---|---|
| DC-1 | While Macros > Poison, AIO Health or AIO Mana is open, each pass redraws the tab and adds `[TIMING] macros:HP_AIO: 0.0 ms heap +0.1 MB`: 100 bag updates, 100 lines. The other tabs repaint in place and are quiet. The earlier checks missed it, because they opened Food alone. | The page's first draw and each change of tab give one line, as now: `[TIMING] macros:HP_AIO (first): 12.4 ms heap +0.8 MB`. A redraw of the tab already on screen gives none. | per open and per tab change | 100 unchanged passes with AIO Health open give no line; a tab change gives one |

The cost of the fix: a redraw after the player's own edit is no longer timed, and it leaves the count in the report's `TIMING`
section too. The frame-budget rule names a page's first draw and a tab change (performance-§13), and both stay timed. That these
three tabs redraw whole on every pass is a matter of cost and not of the log; it is not changed here.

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
