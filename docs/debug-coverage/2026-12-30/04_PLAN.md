# Consumable Master: debug coverage, plan (2026-12-30)

Status: awaiting rulings

Fifteen rows and three library reports wait for the owner. They are saved for the pre-release check in
`docs/pre-release-checklist/attempt.json`, under the same ids. Nothing in the addon's code has changed.

## The ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:unsafe:core/Bus.lua:StandUp` | yes, 2026-12-31 | a stand-up with refused messages… | - | the `DC-1 + … + DC-15` commit |
| DC-2 | `DEBUG:unsafe:settings/Panel.lua:TraceCaught` | yes, 2026-12-31 | a caught settings error builds its site text… | - | the `DC-1 + … + DC-15` commit |
| DC-3 | `DEBUG:missing:core/Database.lua:reportMigrations` | yes, 2026-12-31 | an upgrade at login lands…; a profile just made… | DIAG-47 | the `DC-1 + … + DC-15` commit |
| DC-4 | `DEBUG:missing:modules/Selector.lua:reportSweep` | yes, 2026-12-31 | the login sweep's line lands… | DIAG-47 | the `DC-1 + … + DC-15` commit |
| DC-5 | `DEBUG:missing:modules/MacroManager.lua:commitMacro` | yes, 2026-12-31 | an owned item the pick passed over…; a combined macro's line names its picks… | DIAG-48 | the `DC-1 + … + DC-15` commit |
| DC-6 | `DEBUG:missing:modules/MacroBar.lua:applyVisibility` | yes, 2026-12-31 | the macro bar says whether it shows… | DIAG-49 | the `DC-1 + … + DC-15` commit |
| DC-7 | `DEBUG:missing:core/ConsumableMaster.lua:OnProfileDeleted` | yes, 2026-12-31 | a deleted profile is one [Set] line… | DIAG-50 | the `DC-1 + … + DC-15` commit |
| DC-8 | `DEBUG:missing:core/SlashCommands.lua:say` | yes, 2026-12-31 | a refused priority, stat, aio or bar command… | - | the `DC-1 + … + DC-15` commit |
| DC-9 | `DEBUG:missing:diagnostics:categories` | yes, 2026-12-31 | an owned item the pick passes over says why…; at most ten owned items… | DIAG-48 | the `DC-1 + … + DC-15` commit |
| DC-10 | `DEBUG:missing:diagnostics:macro bar` | yes, 2026-12-31 | the macro bar's section says whether the bar shows… | DIAG-49 | the `DC-1 + … + DC-15` commit |
| DC-11 | `DEBUG:missing:modules/Poison.lua:recomputeSpells` | yes, 2026-12-31 | applied poisons that cannot be read… | DIAG-52 | the `DC-1 + … + DC-15` commit |
| DC-12 | `DEBUG:missing:core/SkinSetup.lua:MaybeShowSkinPicker` | yes, 2026-12-31 | the first-run skin picker held by combat… | - | the `DC-1 + … + DC-15` commit |
| DC-13 | `DEBUG:noise:settings/CategoryPools.lua:listDebug` | yes, 2026-12-31 | a list's bound line is written when it changes… | - | the `DC-1 + … + DC-15` commit |
| DC-14 | `DEBUG:noise:core/ConsumableMaster.lua:traceCalc` | yes, 2026-12-31 | bag updates and item-info events taking turns… | - | the `DC-1 + … + DC-15` commit |
| DC-15 | `DEBUG:noise:settings/OptionsSetup.lua:scheduleTimer` | yes, 2026-12-31 | a color drag saves at most once per 50 ms…; a stand-down in the middle of a color drag… | DIAG-51 | the `DC-1 + … + DC-15` commit |
| L-1 | `DEBUG:unsafe:LibKa0s/DebugLogTiming.lua:OpenTimer` | yes, 2026-12-31 | - | - | for LibKa0s, nothing changes here |
| L-2 | `DEBUG:noise:LibKa0s/OptionsWidgets.lua:throttledCommit` | yes, 2026-12-31 | - | - | for LibKa0s, nothing changes here |
| L-3 | `DEBUG:unsafe:LibKa0s/Schema.lua:ResetCounted` | yes, 2026-12-31 | - | - | for LibKa0s, nothing changes here |
