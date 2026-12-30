# Consumable Master: debug coverage, inventory (2026-12-30)

- **Standard:** v2.153.1
- **Evaluated:** fa33a6539e9636389043c49829f2f07687ab6b61
- **Clients:** Retail and WoW Forever (roster). One codebase; a row is for both unless it says otherwise.
- **LibKa0s:** v1.150.0, read from the vendored files.
- **Earlier bundles:** none. The newest audit (`docs/audits/2026-12-30/`) files no debug-logging deviation.
- **Commit gate:** 1767 passed, 0 failed, 1 skipped, for Retail and for WoW Forever, in order and with `--jobs auto`;
  luacheck 0 warnings, 0 errors in 176 files. The seed tools' own suite has one failure, which waits for the seed rulings
  and is not part of this check.

Debug logging is off at every login and lasts one session.

## Flows and decision points

| Flow | Class | Where | Trace today |
|---|---|---|---|
| F1 login, saved settings upgraded | main | `core/Database.lua:378` | `[DB]`, but never at a login (DC-3) |
| F2 login, discovery and the 30-day sweep | main | `core/ConsumableMaster.lua:540`, `modules/Selector.lua:695` | `[GC]`, but never at a login (DC-4) |
| F3 login, launcher | main | `core/LauncherSetup.lua:227` | `[Init]`, `[Launcher]`, held until logging is on |
| F4 bag change to scan | main | `core/ConsumableMaster.lua:874`, `:496` | `[Scan]`, on change |
| F5 scan to ranking and pick | main | `modules/Selector.lua:268`, `:282`, `:353` | the pick alone; not why an owned item was passed over (DC-5) |
| F6 pick to macro written | main | `modules/MacroManager.lua:572` | `[Macro]`, `[Calc]`; a composite or two-hand macro says `item=nil` or one hand (DC-5) |
| F7 write refused, too long, given up | main | `modules/MacroManager.lua:412`, `:450`, `:730` | `[Macro]`, once per reason |
| F8 combat holds the work, then releases it | main | `core/ConsumableMaster.lua:305`, `:927`, `modules/MacroManager.lua:762` | `[Calc]`, `[Macro] held`, `[Event]` |
| F9 a category that raises | main | `core/ConsumableMaster.lua:214` | `[Macro]`, once per error |
| F10 spec, weapon, talent, restriction change | main | `core/ConsumableMaster.lua:828` | `[Event]`, then the pass |
| F11 poison choice | minor | `modules/Poison.lua:242` | `[Macro]`; the unreadable state is silent (DC-11, Retail) |
| F12 macro bar shown or hidden, and why | main | `modules/MacroBar.lua:513`, `:645` | held and flushed only (DC-6) |
| F13 bar slots, reorder, flyouts | minor | `modules/MacroBar.lua:785`, `modules/MacroBarFlyout.lua:590` | `[Bar]`, `[Cmd]` |
| F14 priority list edited | main | `modules/Selector.lua:519` to `:828` | `[Prio]` |
| F15 a verb refused by the library | minor | `settings/Slash.lua:645` | `[Cmd] refused` |
| F16 a verb refused by the addon | minor | `core/SlashCommands.lua:409` to `:1071` | the typed command only (DC-8) |
| F17 setting written, refused, reset | main | `settings/Panel.lua:270`, `:116` | `[Set]`, `[Cmd]` |
| F18 profile switched, copied, reset | main | `core/ConsumableMaster.lua:652` | `[Profile]`, `[Set]` |
| F19 profile deleted | main | `core/ConsumableMaster.lua:712` | none (DC-7) |
| F20 stand-down and stand-up | main | `core/LifecycleSetup.lua:179` | `[Lifecycle]`, `[State]` |
| F21 settings opened, page drawn | main | `settings/OptionsSetup.lua:203`, `settings/Category.lua:864` | `[Cfg]`, `[Prio]`, `[TIMING]` |
| F22 first-run skin picker | minor | `core/SkinSetup.lua:594` | held for combat is silent (DC-12) |
| F23 item probe (developer tool) | minor | `core/SeedProbeStore.lua:137` | `[DB]`, and its own report |

There is no test mode apart from the unlocked bar, and no simulator.

## The addon's own lines

| Tag | Where | Fires |
|---|---|---|
| `[DB]` | `core/Database.lua:381`, `:385`, `core/SeedProbeStore.lua:137` | per upgrade |
| `[Scan]` | `core/ConsumableMaster.lua:464`, `:504`, `:508` | on change for bag events, per act otherwise |
| `[Calc]` | `core/ConsumableMaster.lua:262`, `:265`, `:305`, `:309`, `:382` | per pass that wrote; on change otherwise (DC-14) |
| `[Macro]` | `core/ConsumableMaster.lua:214`, `modules/MacroManager.lua:412` to `:805` | per write, per error, per change of the queue |
| `[Event]` | `core/ConsumableMaster.lua:830` | per event, the frequent ones left out |
| `[GC]` | `modules/Selector.lua:697` | per sweep that removed something |
| `[Prio]` | `modules/Selector.lua:519` to `:828`, `settings/Category.lua:864` | per act; page paint on change |
| `[Prio]` from the lists | `settings/CategoryPools.lua:127`, `settings/StatPriority.lua:763` | per repaint (DC-13) |
| `[Bar]` | `modules/MacroBar.lua:83`, `:691`, `modules/MacroBarFlyout.lua:590`, `settings/MacroBarSlots.lua:416` | per edge or on change |
| `[Set]`, `[Profile]` | `core/ConsumableMaster.lua:659` to `:665` | per event |
| `[Cmd]` | `core/ConsumableMaster.lua:795`, `core/MacroDisplay.lua:349`, `modules/MacroBar.lua:785`, `settings/Panel.lua:116` to `:126`, `settings/Slash.lua:853` | per act |
| `[Bus]` | `core/Bus.lua:117` | per stand-up with a refused event |
| `[State]` | `core/LifecycleSetup.lua:71` | per stand-down in combat |

The library writes `[Debug]`, `[Init]`, `[Set]`, `[Cmd]`, `[Cfg]`, `[Launcher]`, `[Lifecycle]`, `[TIMING]`, `[Perf]` and
`[Diag]` through the sinks the addon passes it.

## The report's sections (`core/Diagnostics.lua`)

| Section | What it prints |
|---|---|
| State | enabled, stood down, holds, schema versions, perf state, refused events |
| Set | what differs from the defaults |
| Spec | class, spec and the stat order in use |
| Tip | how many tooltips are read, and which are pending |
| Cat | per category: edits, the first five entries with score and owned, the pick as written |
| Wpn | the weapon in each hand and its kind |
| Macro | per macro: exists, icon, length; the queue, the oversized, the given up |
| Bar | enabled, frame, place, visibility settings, slots |
| Bags | how many items were read |
| Events | each event and whether it is registered |
| TIMING | how long pages took |
