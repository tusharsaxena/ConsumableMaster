# Consumable Master: debug coverage, inventory (2027-01-01)

- **Standard:** v2.154.0
- **Evaluated:** 79dfdf977e2cbe722e0c929080b1575721a79a5b
- **Clients:** Retail and WoW Forever (roster). One codebase; a row is for both unless it says otherwise.
- **LibKa0s:** v1.152.0, read from the vendored files.
- **Earlier bundle:** `docs/debug-coverage/2026-12-31-3/`, which found nothing to fix. No answer was waiting. The newest audit
  (`docs/audits/2026-12-31/`) files no debug-logging deviation.
- **What changed since that bundle:** the only Lua change is 79dfdf9, which removes nine published names that nothing used from
  six files: `core/SeedProbe.lua`, `modules/MacroBarButton.lua`, `modules/Poison.lua`, `modules/Ranker.lua`,
  `settings/CategoryPools.lua` and `settings/MacroBar.lua`. None of them is a debug line or a diagnostics section, and no name is
  still read anywhere. Every debug call in the addon was listed at both commits, and the two lists are the same. The flows
  were not walked from nothing again; the tables below are carried over, and the places they cite in those files did not move.
- **Commit gate:** 1804 passed, 0 failed, 1 skipped, for Retail and for WoW Forever, with one job and with four; luacheck 0
  warnings, 0 errors in 178 files; the seed tools 34 passed; the perf scenarios inside their ceilings on both clients; the
  complexity suite green, highest function 15.

Debug logging is off at every login and lasts one session.

## Flows and decision points

| Flow | Class | Where | Trace today |
|---|---|---|---|
| F1 login, saved settings upgraded | main | `core/Database.lua:400` | `[DB]`, held until logging is on; none for a profile just made |
| F2 login, discovery and the 30-day sweep | main | `modules/Selector.lua:751` | `[GC]`, held until logging is on |
| F3 login, launcher | main | `core/LauncherSetup.lua:227` | `[Init]`, `[Launcher]`, held until logging is on |
| F4 bag change to scan | main | `core/ConsumableMaster.lua:499`, `:539` | `[Scan]`, on change |
| F5 scan to ranking and pick | main | `core/ConsumableMaster.lua:281`, `modules/Selector.lua:495`, `:520` | `[Calc] <CAT> passed over`, each with its reason, on change |
| F6 pick to macro written | main | `modules/MacroManager.lua:535` | `[Macro]` with `item=` or `picks=`, `[Calc]` |
| F7 write refused, too long, given up | main | `modules/MacroManager.lua:412`, `:447`, `:774` | `[Macro]`, once per reason |
| F8 combat holds the work, then releases it | main | `core/ConsumableMaster.lua:337`, `modules/MacroManager.lua:806` | `[Calc]`, `[Macro] held`, `[Event]` |
| F9 a category that raises | main | `core/ConsumableMaster.lua:213` | `[Macro]`, once per error |
| F10 spec, weapon, talent, restriction change | main | `core/ConsumableMaster.lua:869` | `[Event]`, then the pass |
| F11 poison choice | minor | `modules/Poison.lua:251` | `[Macro]`; unreadable poisons once (Retail) |
| F12 macro bar shown or hidden, and why | main | `modules/MacroBar.lua:90`, `core/MacroBarModel.lua:175` | `[Bar]`, on change |
| F13 bar slots, reorder, flyouts | minor | `settings/MacroBarSlots.lua:445`, `modules/MacroBarFlyout.lua:591` | `[Bar]`, `[Cmd]`; the page's list on change |
| F14 priority list edited | main | `modules/Selector.lua:575` to `:884` | `[Prio]` |
| F15 a verb refused by the library | minor | `settings/Slash.lua:645` | `[Cmd] refused` |
| F16 a verb refused by the addon | minor | `core/SlashCommands.lua:354` | `[Cmd] refused`, with the guard |
| F17 setting written, refused, reset | main | `settings/Panel.lua:116`, `:272`, `settings/OptionsSetup.lua:237` | `[Set]`, `[Cmd]`; a drag at most every 50 ms |
| F18 profile switched, copied, reset | main | `core/ConsumableMaster.lua:670` | `[Profile]`, `[Set]` |
| F19 profile deleted | main | `core/ConsumableMaster.lua:705` | `[Set] deleted profile` |
| F20 stand-down and stand-up | main | `core/LifecycleSetup.lua:179`, `core/Bus.lua:118` | `[Lifecycle]`, `[State]`, `[Bus]` |
| F21 settings opened, page drawn, a button that raises | main | `settings/OptionsSetup.lua:203`, `settings/Category.lua:710`, `settings/Panel.lua:124` | `[Cfg]`, `[Prio]`, `[TIMING]`, `[Cmd]` |
| F22 first-run skin picker | minor | `core/SkinSetup.lua:609` | `[Skin]` when combat holds it |
| F23 item probe (developer tool) | minor | `core/SeedProbe.lua:577` | its own report |
| F24 empty buttons faded, at both ends of a fight | minor | `core/ConsumableMaster.lua:971`, `modules/MacroBar.lua:619` | none, on purpose: a repaint of what the settings say |
| F25 a Macros page reset, moved to its own file | main | `settings/CategoryReset.lua` | `[Set] reset ...`, `[Prio] reset`, `[Cmd] ... refused` |

There is no test mode apart from the unlocked bar, and no simulator. The probe's own saved table went away in CM-110, and its
`[DB]` line with it.

## The addon's own lines

| Tag | Where | Fires |
|---|---|---|
| `[DB]` | `core/Database.lua:403`, `:407` | per upgrade |
| `[Scan]` | `core/ConsumableMaster.lua:499`, `:539`, `:543` | on change for bag events, per act otherwise |
| `[Calc]` | `core/ConsumableMaster.lua:269`, `:272`, `:290`, `:340`, `:343`, `:417` | per pass that wrote; on change, per cause and per category, otherwise |
| `[Macro]` | `core/ConsumableMaster.lua:213`, `modules/MacroManager.lua:412` to `:849`, `modules/Poison.lua:254` | per write, per error, per change of the queue |
| `[Event]` | `core/ConsumableMaster.lua:871` | per event, the frequent ones left out |
| `[GC]` | `modules/Selector.lua:753` | per sweep that removed something |
| `[Prio]` | `modules/Selector.lua:575` to `:884`, `settings/Category.lua:710` | per act; page paint on change |
| `[Prio]` from the lists | `settings/CategoryPools.lua:136`, `:138`, `settings/StatPriority.lua:762` | on change, per list; a drag per act |
| `[Bar]` | `modules/MacroBar.lua:83`, `:95`, `:97`, `:715`, `modules/MacroBarFlyout.lua:591` | per edge or on change |
| `[Bar]` from the slot list | `settings/CategoryPools.lua:136`, `:138`, from `settings/MacroBarSlots.lua:445` | on change; a drag per act |
| `[Set]`, `[Profile]` | `core/ConsumableMaster.lua:694` to `:706` | per event |
| `[Cmd]` | `core/ConsumableMaster.lua:836`, `core/MacroDisplay.lua:367`, `core/SlashCommands.lua:356`, `modules/MacroBar.lua:810`, `settings/Panel.lua:116` to `:128`, `settings/Slash.lua:853` | per act |
| `[Skin]` | `core/SkinSetup.lua:609` | per hold |
| `[Bus]` | `core/Bus.lua:118` | per stand-up with a refused event |
| `[State]` | `core/LifecycleSetup.lua:71` | per stand-down in combat |

The library writes `[Debug]`, `[Init]`, `[Set]`, `[Cmd]`, `[Cfg]`, `[Launcher]`, `[Lifecycle]`, `[TIMING]`, `[Perf]` and
`[Diag]` through the sinks the addon passes it. `[TIMING]` is written when the Macros page asks for a timer
(`settings/Category.lua:1108`): at its first draw and at each change of tab.

## The report's sections (`core/Diagnostics.lua`)

| Section | What it prints |
|---|---|
| State | enabled, stood down, holds, schema versions, perf state, refused events |
| Set | what differs from the defaults |
| Spec | class, spec and the stat order in use |
| Tip | how many tooltips are read, and which are pending |
| Cat | per category: edits, the first five entries and up to ten owned ones below them, with score, owned and why one is skipped; the pick as written, or `picks now` for a combined macro |
| Wpn | the weapon in each hand and its kind |
| Macro | per macro: exists, icon, length; the queue, the oversized, the given up |
| Bar | enabled, frame, place, whether it shows and why, visibility settings, slots |
| Bags | how many items were read |
| Events | each event and whether it is registered |
| TIMING | how long pages took |
