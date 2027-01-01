# Consumable Master: debug coverage, fix list (2026-12-30)

Rows are for both clients except DC-11, which is Retail only. None is in the newest audit (`docs/audits/2026-12-30/`).

## Blocks a release

| Row | Stable id | Flow | Where | Rule |
|---|---|---|---|---|
| DC-1 | `DEBUG:unsafe:core/Bus.lua:StandUp` | F20 | `core/Bus.lua:117` | debug-logging-§4 |
| DC-2 | `DEBUG:unsafe:settings/Panel.lua:TraceCaught` | F21 | `settings/Panel.lua:221` | debug-logging-§4 |
| DC-3 | `DEBUG:missing:core/Database.lua:reportMigrations` | F1 | `core/Database.lua:379` | debug-logging-§8 |
| DC-4 | `DEBUG:missing:modules/Selector.lua:reportSweep` | F2 | `modules/Selector.lua:696` | debug-logging-§8 |
| DC-5 | `DEBUG:missing:modules/MacroManager.lua:commitMacro` | F5, F6 | `modules/MacroManager.lua:572` | debug-logging-§8 |
| DC-6 | `DEBUG:missing:modules/MacroBar.lua:applyVisibility` | F12 | `modules/MacroBar.lua:513` | debug-logging-§8 |
| DC-7 | `DEBUG:missing:core/ConsumableMaster.lua:OnProfileDeleted` | F19 | `core/ConsumableMaster.lua:714` | debug-logging-§8, §10 |

| Row | Before | After, with an example | Fires | Test |
|---|---|---|---|---|
| DC-1 | Turning the addon back on joins the names of refused messages into text, logging on or off. | Nothing is built while logging is off. The same line while it is on: `[Bus] rejected on stand-up: KCM_X, KCM_Y` | per stand-up with a refusal | logging off, a stand-up with a refused message joins nothing; on, one line |
| DC-2 | When a settings button or a setting's follow-up raises, the place's name is built for the log, logging on or off (`settings/Panel.lua:221`, `:461`, `:655`, `settings/Category.lua:471`). | The parts are passed on and joined only when the line is written. The log reads the same: `[Cmd] onChange:scale failed: <error>` | per caught error | logging off, a raising button builds no log text; on, one line per distinct error |
| DC-3 | The upgrade runs at login, when logging is always off, so its line can never be seen. | The line waits and appears when logging is turned on: `[DB] migrated profile 'Default' schema v7 -> v8` | once per login that upgrades | an old profile upgraded with logging off, then on: the line is there once; a current profile holds nothing |
| DC-4 | The sweep at login removes items not seen for 30 days, and logging is always off then, so nothing says so. Only `/cm gc` leaves a line. | The line waits and appears when logging is turned on: `[GC] swept 3 entries across 2 categories` | once per login that removes something | a stale entry swept with logging off, then on: one line; nothing swept, nothing held |
| DC-5 | `[Macro] KCM_FOOD edited item=nil icon=7704166` while a food is in the bags, with no reason. A combined macro such as AIO Health always reads `item=nil`, even when it works. | `[Calc] FOOD passed over: 900002 (level 80 < 90)`, and `[Macro] KCM_HP_AIO edited picks=HS:5512 FOOD:900003 icon=134400`; two hands read `picks=16:<item> 17:<item>` | on change, per category; no cost while logging is off | a food above the player's level, a blocked one and a weapon oil of the wrong kind each give their reason once; 100 more passes give nothing; a combined macro names its picks |
| DC-6 | Nothing. The bar can be off, hidden by the visibility setting, limited to combat, or down with the addon, and the log does not tell which. | `[Bar] hidden: visibility never`, `[Bar] shown: always, 16 slots`, `[Bar] by combat: show in combat, 16 slots`, `[Bar] hidden: macroBar.enabled is off` | on change | each reason played gives its line; 100 updates more give nothing |
| DC-7 | Nothing. Switching, copying and resetting a profile each leave a line; deleting one does not. | `[Set] deleted profile 'Alt'` | per deletion | a deletion through the database: one line |

DC-1 and DC-2 cost something only when the client refuses a message or a handler raises. They are listed as blocking because
an unsafe line always is. DC-3 and DC-4 use the hold the launcher's line already uses, `KCM.DebugAtEnable`.

DC-3 has a second half. A new or reset profile logs `migrated profile 'Alt' schema v1 -> v8`, though nothing old was
upgraded. The line should be left out for a profile that has just been made.

## Does not block

| Row | Stable id | Flow | Where | Rule |
|---|---|---|---|---|
| DC-8 | `DEBUG:missing:core/SlashCommands.lua:say` | F16 | `core/SlashCommands.lua:409` | debug-logging-§8 |
| DC-9 | `DEBUG:missing:diagnostics:categories` | F5, F6 | `core/Diagnostics.lua:252` | debug-logging-§14 |
| DC-10 | `DEBUG:missing:diagnostics:macro bar` | F12 | `core/Diagnostics.lua:441` | debug-logging-§14 |
| DC-11 | `DEBUG:missing:modules/Poison.lua:recomputeSpells` | F11 | `modules/Poison.lua:254` | debug-logging-§8 |
| DC-12 | `DEBUG:missing:core/SkinSetup.lua:MaybeShowSkinPicker` | F22 | `core/SkinSetup.lua:601` | debug-logging-§8 |
| DC-13 | `DEBUG:noise:settings/CategoryPools.lua:listDebug` | F21 | `settings/CategoryPools.lua:127` | debug-logging-§9 |
| DC-14 | `DEBUG:noise:core/ConsumableMaster.lua:traceCalc` | F6 | `core/ConsumableMaster.lua:265` | debug-logging-§9 |
| DC-15 | `DEBUG:noise:settings/OptionsSetup.lua:scheduleTimer` | F17 | `settings/OptionsSetup.lua:202` | debug-logging-§9 |

| Row | Before | After, with an example | Fires | Test |
|---|---|---|---|---|
| DC-8 | The log holds the typed command alone; the reason is in chat only (`core/SlashCommands.lua:409` to `:1071`). | `[Cmd] refused priority food add: not an item or spell id`, `[Cmd] refused stat reset: no override` | per refusal | each guard played gives one line; an accepted command gives none |
| DC-9 | `2. 900002 score=500.0 owned=yes`, with no reason. Owned items below the fifth place are not listed, a combined macro's pick reads `-`, and a spell the addon rules out can still read as known. | `2. 900002 score=500.0 owned=yes skipped=level 80 < 90`; owned items below the fifth place listed too, up to ten; `picks now: HS=5512 FOOD=900003` for a combined macro | per report | each reason in the report; the report stays under its cap |
| DC-10 | `bar enabled: shown when its visibility allows`, then the settings one by one. | `visibility result: hidden (visibility never)`, or `visibility result: by combat ([combat] show; hide)` | per report | each result in the report |
| DC-11 | Nothing, and the macro stays as it was. | `[Macro] KCM_POISON left as it was: applied poisons unreadable` | on change | an unreadable buff gives one line in 100 passes; readable again arms it |
| DC-12 | Nothing. | `[Skin] picker held: in combat` | once per hold | the picker asked for in combat: one line |
| DC-13 | While the Macros or Stat Priority page is open, each pass adds `[Prio] bound 12 rows, 12 built, boundary=0`: 100 bag updates, 100 lines (also `settings/StatPriority.lua:763`). | The same line only when it differs from the last one for that list. | on change | 100 unchanged passes with the page open give no line; an added item gives one |
| DC-14 | Bag updates and item-info events taking turns, as when looting, write a line each: 200 passes, 200 `[Calc] ... rewrote 0/16` lines. | One line per cause, then nothing until the outcome changes. | on change, per cause | 100 pairs of passes give two lines |
| DC-15 | The addon does not hand the settings library a timer, so its limit of 20 a second is off. Dragging in a color picker saves and logs `[Set]` at every step. | The timer is passed in. A drag saves and logs at most 20 times a second, and the final color always. | per step while dragging | 60 steps in one second give at most 21 writes; the last color is stored |

**Better left untraced** (to go in `docs/debug.md` with the ruling): the cooldown repaint, the bar's fade and the flyout's
idle poll. `docs/debug.md` already says they log nothing, but not under a `## Not traced on purpose` heading.

## For LibKa0s

- **L-1** `DEBUG:unsafe:LibKa0s/DebugLogTiming.lua:OpenTimer` (`libs/LibKa0s/DebugLogTiming.lua:121`, debug-logging-§4): A timed page open formats its parts, heap and total before the console checks whether logging is on. This addon times the Macros page and the skin picker. Low severity.
- **L-2** `DEBUG:noise:LibKa0s/OptionsWidgets.lua:throttledCommit` (`libs/LibKa0s/OptionsWidgets.lua:1008`, debug-logging-§9): Dragging in a color picker writes one `[Set]` line per step, up to 20 a second with a timer, and more without one (DC-15). Low severity.
- **L-3** `DEBUG:unsafe:LibKa0s/Schema.lua:ResetCounted` (`libs/LibKa0s/Schema.lua:740`, debug-logging-§4): A full reset reads every setting to count the changed ones, for a log line, logging on or off. Low severity; it runs once per reset.
- `libs/LibKa0s/Slash.lua:518` and `libs/LibKa0s/Lifecycle.lua:149` join their line before the addon's own check, once per
  refused verb and once per edge. Named for the same report, not a row.

## Side findings

- `docs/debug.md` says `item=nil` in a `[Macro]` line is the empty macro. It is also what every combined macro prints. DC-5
  makes this true again; without it the sentence needs a correction.
- `docs/debug.md` says `[Init]` reports the state a login upgrade left. It gives the version now, not the one before.
- A category that raises is not counted in the pass's `[Calc]` line: with two raising, it read `rewrote 0/16 (skipped 14)`.
  The errors have their own lines.
- Switching a part of a combined macro by command runs two passes for one act, `options_category_setting` and
  `slash_aio_toggle`.
