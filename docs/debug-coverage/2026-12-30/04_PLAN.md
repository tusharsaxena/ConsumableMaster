# Consumable Master: debug coverage, plan (2026-12-30)

Status: awaiting rulings

Fifteen rows and three library reports wait for the owner. They are saved for the pre-release check in
`docs/pre-release-checklist/attempt.json`, under the same ids. Nothing in the addon's code has changed.

## The ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:unsafe:core/Bus.lua:StandUp` | | | | |
| DC-2 | `DEBUG:unsafe:settings/Panel.lua:TraceCaught` | | | | |
| DC-3 | `DEBUG:missing:core/Database.lua:reportMigrations` | | | | |
| DC-4 | `DEBUG:missing:modules/Selector.lua:reportSweep` | | | | |
| DC-5 | `DEBUG:missing:modules/MacroManager.lua:commitMacro` | | | | |
| DC-6 | `DEBUG:missing:modules/MacroBar.lua:applyVisibility` | | | | |
| DC-7 | `DEBUG:missing:core/ConsumableMaster.lua:OnProfileDeleted` | | | | |
| DC-8 | `DEBUG:missing:core/SlashCommands.lua:say` | | | | |
| DC-9 | `DEBUG:missing:diagnostics:categories` | | | | |
| DC-10 | `DEBUG:missing:diagnostics:macro bar` | | | | |
| DC-11 | `DEBUG:missing:modules/Poison.lua:recomputeSpells` | | | | |
| DC-12 | `DEBUG:missing:core/SkinSetup.lua:MaybeShowSkinPicker` | | | | |
| DC-13 | `DEBUG:noise:settings/CategoryPools.lua:listDebug` | | | | |
| DC-14 | `DEBUG:noise:core/ConsumableMaster.lua:traceCalc` | | | | |
| DC-15 | `DEBUG:noise:settings/OptionsSetup.lua:scheduleTimer` | | | | |
| L-1 | `DEBUG:unsafe:LibKa0s/DebugLogTiming.lua:OpenTimer` | | | | |
| L-2 | `DEBUG:noise:LibKa0s/OptionsWidgets.lua:throttledCommit` | | | | |
| L-3 | `DEBUG:unsafe:LibKa0s/Schema.lua:ResetCounted` | | | | |
