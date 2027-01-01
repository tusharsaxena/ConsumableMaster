# Data model

The settings schema (persisted state, the declared rows, the structural registry and the named non-setting state), the AceDB tree, the opaque-numeric ID convention, the composite-bucket shape, and the discovered-set garbage collector.

## Settings schema

Spilled from [ARCHITECTURE.md → Settings Schema](./ARCHITECTURE.md#settings-schema), which keeps the summary.

Two layers, and it is worth keeping them apart.

**Persisted state** is an AceDB profile under the `ConsumableMasterDB` SavedVariable (declared with `ConsumableMasterPerfDB` on the TOC's `## SavedVariables` line, which names those two globals and no third, `toc-file-§2`), seeded from the `dbDefaults` tree in `defaults/Profile.lua`, which is the single declaration site for every shipped default (`savedvariables-§2`). `core/Database.lua` owns the version (`KCM.SCHEMA_VERSION = 8`, the namespace target `savedvariables-§1` names, with `D.CURRENT_SCHEMA` its alias) and the ordered `D.STEPS` table and the migration steps. Field semantics, the composite bucket shape, the opaque-numeric ID convention and the discovered-set GC are documented in full in the sections below — this one does not duplicate them.

**Declared rows** are `KCM.Settings.Schema`, an ordered array published by `settings/Panel.lua` and appended to by the page files — **111** rows on Retail (**109** on WoW Forever), counted by the page they sit on: 80 of them `macroBar.*` rows on the Macro Bar page, 19 on the General page (its 7 composed Master controls rows, `options-ui-§15`, which is where the 81st `macroBar.`-prefixed path, `macroBar.locked`, is counted, the 4 composed Window tab rows, `general.fade|fadeIn|fadeOut|toolScale`, `options-ui-§24`, and the 8 `skin.*` rows behind its Skin tab), 11 on the Macros page on Retail (9 on WoW Forever, which has no `categories.BATTLE_REZ.mouseover` and declares two poison rows instead of three; `emptyMacroIcon`, the band's one row, is in both) and 1 on the Stat Priority page. The eight `skin.*` rows are `skipRender`: the library's Skin tab draws seven of them (the Font outline's `skin.outline` since LibKa0s v1.82.0), and nothing draws `skin.pickerSeen` ([skins.md](./skins.md)). Most are scalars. Nine whole-value rows of type `order` or `map` (twelve on Retail, with the Poison tab's `lethal` and `nonLethal` orders and its `enabled` map), plus one bool, `mouseover`, are described below. `settings/Panel.lua` itself declares none: a row is either written out in a page file or emitted by a LibKa0s composer and spliced in by `Helpers.RegisterRows`, which is also why the count is no longer greppable and is read off `#KCM.Settings.Schema`. Each row is `{ path = …, type = …, … }`, and one row is simultaneously three things: the widget on its settings page (its `group` is also the tab it lands on, so the array's order is the strip's order), the `/cm list|get|set|reset <path>` CLI entry (`settings/Slash.lua` hands the whole array to LibKa0s-Slash-1.0 as `allRows`), and the type rule the one write seam applies on write, `LibKa0s-Schema-1.0`'s pipeline ([the write seam](#the-write-seam)).

```lua
#KCM.Settings.Schema
```

reports **111 rows** on Retail and **109** on WoW Forever: 80 `macroBar.*` rows in `settings/MacroBar.lua`, the 7 composed Master controls rows, the 4 composed Window tab rows (`general.fade`, `general.fadeIn`, `general.fadeOut`, `general.toolScale`) and the 8 `skin.*` rows in `settings/General.lua`, 8 declared by `settings/Category.lua` on Retail (7 on Forever, without `categories.BATTLE_REZ.mouseover`; `emptyMacroIcon` is one of them), the Poison tab's 3 (Retail: `lethal`, `nonLethal`, `enabled`) or 2 (Forever: `mainHand`, `offHand`) in `settings/CategoryPoison.lua`, and 1 in `settings/StatPriority.lua`. It is read off the live array rather than grepped, because a composed block declares its rows from one call and `grep -c '^\s*path\s*='` now under-counts by every row a composer emits.

Two things are deliberately *not* schema rows. `KCM.State.debug` — the session LOGGING flag — is never persisted, so it has no path to declare; the Master controls tab's `Debug console` row is a different thing, the console WINDOW's visibility, and it declares the session path `state.debugConsole`, whose store is the row's own `get` / `set` (`settings/General.lua`). The per-category item lists are a collection no row shape describes: they are the structural registry (below), which is also why `/cm resetall` stays host-owned rather than adopting the library's `Sl:CliResetAll` (closed issue [LIBKA0S-12](https://github.com/tusharsaxena/ConsumableMaster/issues/27)). The per-spec stat priorities used to be the same kind of exception, and `architecture-§5` treats them differently. They are a preference, and a preference with no row is a missing row. Since 2026-09-12 they are one whole-value row, `statPriority` (below).

### Structural registry: the per-category item lists

This addon holds **one** structural registry (`architecture-§5`). The player adds and removes its members at runtime, `dbDefaults` ships it empty (`defaults/Profile.lua`, the `categories` table), and no schema row names a member.

The sets pass all three of the rule's tests, and "id sets" is one of the rule's own examples. The standard's v2.43.0 changelog entry (`standards/CHANGELOG.md` since v2.77.0 moved the history out of `STANDARDS.md`) agrees. It lists ConsumableMaster among the seven addons that hold a registry, with `Selector` as the writer and a migration runner that has no step touching these sets. It also named this addon as one of the two that v2.43.0 did not make compliant, because three resets cleared the buckets themselves. Since 2026-09-12 those resets go through `Selector` ([#34](https://github.com/tusharsaxena/ConsumableMaster/issues/34)). The registry is compliant and needs no register row.

- **Storage keys.** `profile.categories[catKey].added` and `.blocked` (sets of opaque ids), plus their order bookkeeping `.pins` (`{ itemID, position }`). These sit on the bucket itself for a single category, and under `profile.categories[catKey].bySpec[specKey]` for the spec-aware ones (`STAT_FOOD`, `CMBT_POT`, `FLASK`, `WPN_ENCH` on both clients, and `ELIXIR` and `SCROLL` on WoW Forever). `.discovered` (`[id] = unixTimestamp`) is in the same bucket. It is membership the addon adds from the bag scan, not membership the player chooses, and only the two `Selector` functions named below write it.
- **Writer.** `modules/Selector.lua`: `AddItem`, `Block`, and `MoveTo` / `MoveUp` / `MoveDown` over `moveBy` for membership and pins; the two registry reset verbs `ResetBucket` (one category, or one spec's bucket) and `ResetAllBuckets` (every bucket, spec buckets included), which clear `added` / `blocked` / `pins` and keep `.discovered`; plus `MarkDiscovered` and `SweepStaleDiscovered` for `.discovered`. The Macros page (`settings/Category.lua`, `settings/CategoryReset.lua`), the `/cm priority` verbs (`core/SlashCommands.lua`) and **Reset all priorities…** (`settings/General.lua`) call these. `GetBucket` lazily creates an empty spec bucket on first read; that is a traversal accessor, not a writer.
- **Load pass.** `KCM.Database.RunMigrations` (`core/Database.lua`, `D.RunMigrations`), called from `KCM:OnInitialize` (`core/ConsumableMaster.lua`) and from the three AceDB profile callbacks that `KCM.RegisterProfileCallbacks` installs (`core/ConsumableMaster.lua`). It has no `categories` step today: AceDB's merge of `dbDefaults` is what seeds the empty buckets.

**Selector is the only runtime writer.** `architecture-§5` makes a registry reset a writer operation, and all four reset doors call the writer: `/cm priority <cat> reset` calls `Selector.ResetBucket` (`core/SlashCommands.lua`, `priorityReset`), the Macros page's per-category reset popup calls it for the viewed spec (`settings/CategoryReset.lua`, `resetSingleCategory`), and **Reset all priorities…** (`settings/General.lua`, `doResetAllPriorities`) and the Macros page's header **Defaults** (`settings/CategoryReset.lua`, `resetMacrosPage`, since the settings rework of 2026-12-09) call `Selector.ResetAllBuckets`. Until 2026-09-12 each of the three cleared the buckets itself, which spread registry writes across three runtime modules. anti-patterns #78 names that as a code finding. It was tracked in [#34](https://github.com/tusharsaxena/ConsumableMaster/issues/34) and is closed. `tests/test_selector.lua` now fails if any file other than `modules/Selector.lua` assigns a bucket's `added`, `blocked` or `pins`. Reset all priorities also clears `statPriority`. That write is a setting, not registry membership, and it goes through the schema helper like the other `statPriority` writers (below).

### Whole-value rows: stat priority, the composite sections, the slot order and visibility

None of these is a registry, because the player never adds or removes a member. Each is a preference or a list over a fixed set of shipped keys, so `architecture-§5` wants each one as a row. Since 2026-09-12 each is one ([#35](https://github.com/tusharsaxena/ConsumableMaster/issues/35)). A writer builds the whole value and hands it to `KCM.Schema:Set`, or to `KCM.Schema:SetMany` for a batch. The helper validates it, normalizes it, stores it and logs it at one path.

- `statPriority` (type `map`, declared in `settings/StatPriority.lua`): every spec's override in one map keyed by spec. Its normalizer keeps a spec key this client stores (`SpecHelper.IsSpecKey`: `<classID>_<specID>` on Retail, `<classID>_t<tree>` on WoW Forever), a real primary and the secondaries deduplicated on Retail, or a cleaned `ranked` list on WoW Forever, which is exactly what `SpecHelper.GetStatPriority` reads. The writers are `/cm stat primary|secondary|reset` (`/cm stat order|reset` on Forever), the Stat Priority page's list, dropdown and Defaults, and Reset all priorities. Each builds the map with `SpecHelper.WithStatPriority`. `/cm get|list|reset` reach the row. `/cm set` refuses it and names `/cm stat`.
- `categories.<KEY>.enabled` (type `map`, a flag map over the composite's own sub-categories) and `.orderInCombat` / `.orderOutOfCombat` (type `order`, over each section's shipped members), for each composite. `settings/Category.lua` generates them from `KCM.Categories.LIST`. The writers are `/cm aio toggle|up|down|reset` and the composite tab's In macro checkbox, drag and reset popup. The drag goes through `Selector.MoveCompositeRef`, which splices a copy with the pure `Selector.SpliceOrder` and writes it through the helper.
- `macroBar.order` (type `order`) and `macroBar.shown` (type `map`, a flag map), the Macro Bar page's Buttons tab. The writers are a drag on the bar (`MacroBar.SwapSlots`), the Buttons tab's draggable list (a drag there splices the shown group and writes the order; a tick writes the shown map and then the order, as one batch; both refused in combat, `settings/MacroBar.lua`), Reset slot order and the page's Defaults. `MacroBarModel.Order()` repairs a stored order on read and writes nothing.
- `categories.BATTLE_REZ.mouseover` (type `bool`), generated for every `targeted` category. The writer is the tab's Cast on mouseover checkbox.

An `order` validator drops unknown and repeated members and appends any missing ones. A flag map drops keys outside its member set and refuses a value that is not a real boolean. Both store a fresh table every time, so neither a caller's table nor a row's `default` (which is the `dbDefaults` table itself) ever lands in the profile. `/cm set` takes an order as comma-separated keys (the keys named lead, and every other key keeps its current stored order behind them) and a flag map as `KEY=on|off` pairs merged over the stored map, so a key the pairs do not name keeps its flag (`settings/Slash.lua`). `tests/test_schema.lua` fails if a runtime file writes one of these fields around the helper.

### Other state written outside the helper

Four pieces of persistent state are written outside the helper, and none of them is a setting. No control sets any of them and no row addresses any of their fields. Since v2.44.0, `architecture-§5` calls such state **named non-setting state**. It needs no row and no register row once this section names its storage key, its one owner module and every function that writes it, with the act that reaches each. The load pass (`KCM.Database.RunMigrations`) is not listed, because the rule lets it seed and backfill such state. Neither is the global reset's `db:ResetProfile()`, which replaces the whole store (`options-ui-§12`).

- **The macro fingerprint cache.** Storage key: `profile.macroState[macroName]` = `{ lastItemID, lastBody, lastIcon, lastCat }`, the fingerprint of the last edit `MacroManager` made to each macro, which its "unchanged" early-out compares against. It is learned data: every entry records an edit the addon made, and the player authors none of them. **Owner:** `MacroManager` (`modules/MacroManager.lua`). **Writers:**
  - `commitMacro` stores a macro's fingerprint, at the end of that function, after a successful `EditMacro`. It is the one write seam behind `SetMacro`, `SetWeaponEnchantMacro` and `SetCompositeMacro`. A pipeline recompute reaches it, and so does `FlushPending` when the combat queue drains on `PLAYER_REGEN_ENABLED`, which replays each queued single-category body through it rather than rebuilding one. Its `macroState = macroState or {}` only creates the empty table on first use, which the rule does not count as a writer.
  - `M.InvalidateState` clears the whole cache so the next pass rewrites every macro. It is a forced rebuild, one of the owner's own operations. Three acts reach it: `/cm rewritemacros` (its `COMMANDS` row in `settings/Slash.lua`), the General page's **Force rewrite macros** button (`doForceRewriteMacros`, `settings/General.lua`), and a profile switch or copy, through the profile handler (`KCM.RegisterProfileCallbacks`, `core/ConsumableMaster.lua`). The incoming profile's fingerprints describe bodies the account's macros may no longer hold, so the handler clears them before its resync ([profiles.md](./profiles.md#why-the-fingerprints-are-forgotten)).
  - `M.MarkAllStale` writes no fingerprint: it flags every stored macro for one write that bypasses the "unchanged" early-out, and `commitMacro` clears the flag when that write lands. The fingerprints stay, so the macro bar keeps drawing its picks while a combat-deferred write waits. One act reaches it: a non-combat restriction lifting (`KCM:OnRestrictionChanged`, `core/ConsumableMaster.lua`).

  Nothing else writes the cache; `core/MacroDisplay.lua` only reads it. The early-out does not trust it alone: `alreadyApplied` reads the live macro through `liveBody` (`GetMacroIndexByName` / `GetMacroInfo`, unprotected reads) and honors the fingerprint only when the live body still equals it, because the macros are account-wide and another profile or the player may have overwritten or deleted one since (review finding `F-001`, `docs/reviews/2026-10-07/`). That is a read; it writes nothing. The global reset empties it with the rest of the profile, and the resync that follows re-issues every macro and rebuilds it. The combat queue `pendingUpdates` lives only in memory, so it is out of scope. `tests/test_macromanager.lua` fails if any file but `modules/MacroManager.lua` writes `macroState`. This was the open remainder of [#35](https://github.com/tusharsaxena/ConsumableMaster/issues/35) once that issue's settings became rows. Since 2026-09-12 it is named here.
- **The macro bar's position.** Storage key: `profile.macroBar.point` / `.relPoint` / `.x` / `.y`, the bar's anchor against `UIParent`. It is geometry only a drag determines. **Owner:** `MacroBar` (`modules/MacroBar.lua`). **Writers:**
  - `savePosition` reads the anchor back off the frame when a drag stops, on the bar itself (the `OnDragStop` script `buildBar` sets) or on its drag handle, which since LibKa0s v1.48.0 hands the same function to the widget as its `onDragStop`.
  - `MB.ResetPosition` puts back the shipped default from `KCM.dbDefaults`. Three acts reach it: the General page's **Reset position** button (`onResetPosition`, `settings/General.lua`), `/cm bar reset` (the `reset` row of `BAR_COMMANDS`, `core/SlashCommands.lua`) and the Macro Bar page's **Defaults** (`doResetPage`, `settings/MacroBar.lua`).

  Nothing else writes these fields. No control chooses a position: a drag captures what is on screen and a reset puts back the default, and neither chooses a value. `/cm set` cannot reach them because they have no row. Until 2026-09-12 the page's Defaults also wrote them as part of its whole-table write over `macroBar` ([#36](https://github.com/tusharsaxena/ConsumableMaster/issues/36)). Now it routes the position through `ResetPosition` and writes no geometry itself. `tests/test_macrobar.lua` fails if any file but `modules/MacroBar.lua` writes these fields, or replaces the whole `macroBar` table outside the load pass. Named here for [#37](https://github.com/tusharsaxena/ConsumableMaster/issues/37).
- **The perf capture ring.** Storage key: the `ConsumableMasterPerfDB` SavedVariable (`schema`, `runs`), a global of its own declared beside `ConsumableMasterDB` on the TOC's `## SavedVariables` line and kept out of AceDB, so a profile copy, reset or switch never touches it. It is recorded data written by a vendored library: the addon hands LibKa0s-Perf the variable's name and never writes it. **Owner:** `core/PerfSetup.lua`, which passes `sv = "ConsumableMasterPerfDB"` to `lib:New`. **Writer:** the library's `P.Save` (`libs/LibKa0s/Perf.lua`), reached when the player ends a run with `/cm perf finish`. It appends the run's record, trims the ring to its maximum length, and discards a ring stored under an older schema.

  Nothing in the addon writes the ring, and `/cm set` cannot reach it. Named here in the 2026-09-12 v2.44.0 sweep.
- **The seed probe's store.** Storage key: `db.global.probe` (`schemaVersion`, `items`, `lastAuctionScan`), account-wide and never in a profile, so a profile copy, reset or switch never touches it (`slash-commands-§2`). It is recorded data: item records captured from the live client to build the seed lists. **Owner:** `core/SeedProbeStore.lua`. **Writers:** `SP.Store` builds it (through `SP.InitStore` from `KCM:OnInitialize`, and on first use); `SP.Capture` and `SP.MergeSource` write a record, reached from `/cm probe seed mouseover`, `vendor` and `auction` (`core/SeedProbe.lua`; the auction source's data key stays `auctionhouse`); the auction-house scan stamps `lastAuctionScan`; `/cm probe seed purge` empties `items` and keeps `lastAuctionScan`. `/cm set` cannot reach it. The record shape is [seed-probe.md](./seed-probe.md).

The Macro Bar page's **Defaults** button (`doResetPage`, `settings/MacroBar.lua`) writes every row on that page back to its default through `Helpers.SetManyAndRefresh`, the helper's batch form (`settings/Panel.lua`, published as `KCM.Schema:SetMany`). Each row is validated and written through `Helpers.Set`. The batch passes `opts.bulk`, so the whole reset logs one `[Set] reset Macro Bar page: N rows` line and no row logs its own (`debug-logging-§10`). N is the rows whose value actually changed, so a page already at its defaults logs `0 rows`. The whole batch then re-applies the bar once and rebuilds the page once. `macroBar.locked` is the General page's row, so the button leaves it standing. Until 2026-09-12 the button replaced the whole `macroBar` table instead, which broke the schema-row MUST. That was [#36](https://github.com/tusharsaxena/ConsumableMaster/issues/36).

## The AceDB tree (account-wide global, plus one tree per profile)

`KCM.dbDefaults` (declared in `defaults/Profile.lua`, the one declaration site for every shipped default). There are **two** `schemaVersion` stamps, one per scope, because a migration step belongs to whichever scope it writes: the account-wide **global** stamp is the marker `savedvariables-§1` asks for, and each profile carries its own, which is what gates the steps that write that profile. Only the global one is a shipped default, and it ships as `0`, the pre-migration floor, never a real version: AceDB's `removeDefaults` strips a stored value equal to its default at logout, and its defaults merge backfills a declared default onto a legacy account, so a real version there could erase a stamp or mask a migration (`savedvariables-§1`). A profile's is written by `RunMigrations` the first time it walks that profile. Everything else is in the profile bar one — the minimap button's visibility, which `launcher-§3` fixes in the **global** store and requires to survive **every** reset the addon ships — so a profile switch, *Reset all settings* and the General page's *Defaults* button all leave it alone (see [settings-panel.md](./settings-panel.md#the-minimap-button-row--shown-says-one-thing-the-store-says-the-other)) — so the Profiles page ([profiles.md](./profiles.md)) switches, copies and resets every other setting the addon has:

```
db.global
├── schemaVersion        8          -- migration marker; default 0, walked to 8 by
│                                   -- RunMigrations (core/Database.lua)
├── probe                           -- the seed probe's store (core/SeedProbeStore.lua,
│                                   -- seed-probe.md): schemaVersion, items,
│                                   -- lastAuctionScan. No default and no schema row;
│                                   -- built on first use (slash-commands-§2).
└── minimap                         -- LibDBIcon-1.0's OWN table, handed straight to
    ├── hide             boolean    -- :Register (launcher-§3). GLOBAL and not profile:
    │                                -- a minimap button belongs to the INSTALLATION, so a
    │                                -- profile switch must not move it, and NO reset may
    │                                -- un-hide it -- not *Reset all settings*, not the
    │                                -- General page's Defaults button, which is carved
    │                                -- out by the row's `neverReset` stamp
    │                                -- (settings/General.lua). The row says SHOWN and this
    │                                -- key says HIDDEN; the row's own get/set
    │                                -- (settings/General.lua) inverts, under the seam.
    └── minimapPos       number     -- the angle the player dragged the button to.
                                    -- LibDBIcon's own write; no schema row addresses
                                    -- it (architecture-§5).

db.profile
├── schemaVersion        8          -- THIS profile's migration marker; gates every
│                                   -- step that writes the profile scope. Not a
│                                   -- default: RunMigrations writes it on arrival.
├── enabled              boolean    -- master enable. It drives the LATCH
│                                   -- (core/LifecycleSetup.lua): writing it
│                                   -- false stands the WHOLE addon down --
│                                   -- every event and bus message
│                                   -- unregistered, the bar off the screen --
│                                   -- rather than gating one macro pass
│                                   -- the three ADDON-WIDE master controls
│                                   -- (options-ui-§15). NOT the macro bar's own
│                                   -- scale/alpha/combatMode -- the two compose.
├── visibility           "always" │ "inCombat" │ "outOfCombat" │ "never"
├── scale                number     -- multiplies macroBar.scale
├── alpha                number     -- multiplies macroBar.alpha
├── general                         -- the fade (options-ui-§24; the Window tab, FF-2)
│   ├── fade             boolean    -- default true
│   ├── fadeIn           number     -- seconds, 0..1, default 0.2 (0 = no fade)
│   ├── fadeOut          number     -- seconds, 0..1, default 0.2
│   └── toolScale        number     -- 0.5..2, default 1 (the library's own windows, LibKa0s#167)
├── categories
│   │                       -- only this client's categories (defaults/Categories.lua `clients`):
│   │                       -- VANTUS/AUG_RUNE/BLOODLUST/BATTLE_REZ on Retail, BANDAGE/PROT_POT and
│   │                       -- ELIXIR/SCROLL on WoW Forever, the rest on both
│   ├── FOOD │ DRINK │ HP_POT │ MP_POT │ HS │ VANTUS │ AUG_RUNE │ BLOODLUST │ BATTLE_REZ │ BANDAGE │ PROT_POT ← single-pick, non-spec-aware
│   │   ├── added       { [id] = true }                  -- user-added items + spells
│   │   ├── blocked     { [id] = true }                  -- never enters candidate set
│   │   ├── pins        { { itemID = N, position = K }, ... } -- override Ranker order
│   │   └── discovered  { [id] = unixTimestamp }         -- last-seen-in-bags
│   ├── STAT_FOOD │ CMBT_POT │ FLASK │ WPN_ENCH │ ELIXIR │ SCROLL  ← single-pick, spec-aware
│   │   └── bySpec
│   │       └── ["<classID>_<specID>"]   -- ["<classID>_t<tree>"] on WoW Forever (CM-51)
│   │           ├── added
│   │           ├── blocked
│   │           ├── pins
│   │           └── discovered
│   ├── POISON                                    ← rogue poisons; the shape is per client
│   │   ├── added │ blocked │ pins │ discovered  -- the item bucket (both clients)
│   │   ├── mainHand   "INSTANT" │ "DEADLY" │ "CRIPPLING" │ "MINDNUMBING" │ "WOUND"
│   │   ├── offHand    (same values)              -- WoW Forever: schema rows (string)
│   │   ├── lethal     { token, ... }             -- Retail: schema row (order)
│   │   ├── nonLethal  { token, ... }             -- Retail: schema row (order)
│   │   └── enabled    { [token] = boolean }      -- Retail: schema row (flag map)
│   └── HP_AIO  │ MP_AIO                        ← composite (no item buckets)
│       ├── enabled            { [refKey] = boolean }         -- schema row (flag map)
│       ├── orderInCombat      { refKey, refKey, ... }         -- schema row (order)
│       └── orderOutOfCombat   { refKey, ... }                 -- schema row (order)
├── emptyMacroIcon                  FileDataID  -- schema row (number); the icon an empty-state
│                                   -- macro stores (IC-CM); default KCM.EMPTY_ICON
├── statPriority                                             -- ONE schema row (map)
│   └── ["<classID>_<specID>"] = { primary, secondary[] }   -- user overrides only (Retail)
│       or ["<classID>_t<tree>"] = { ranked[] }            -- WoW Forever (issues #48, #51)
├── skin                            -- the skin this addon wears (skinning-§2); eight
│   │                               -- skipRender rows, drawn by General's Skin tab
│   ├── source                      "ka0s" │ "eui"
│   ├── skin                        a registered skin key ("ka0s" = Ka0s Default); a new profile
│   │                               -- takes the client's default (KCM.DEFAULT_SKIN): WoW Forever
│   │                               -- on Forever, Ka0s Default on Retail
│   ├── ignorePanel │ ignoreFonts   boolean  -- the Scope (true │ false in a new profile)
│   ├── font │ texture              LibSharedMedia key; "" = the skin's own
│   ├── outline                     "all" │ "hud" │ "off"  -- the Font outline ("hud" in a new profile)
│   ├── pickerSeen                  boolean  -- the first-run picker was closed here
│   └── fullSkinReset               boolean  -- been through the v6 step (no schema row)
├── macroState
│   └── [macroName] = { lastItemID, lastBody, lastIcon, lastCat }   -- early-out cache;
│                                   -- no row: learned data, owner MacroManager
└── macroBar                        -- CM-only macro bar; enabled = true, locked = false
    ├── enabled │ locked            boolean
    ├── point │ relPoint │ x │ y    anchor against UIParent -- no row: drag-only
    │                               -- geometry, owner MacroBar (saved on drag-stop)
    ├── scale │ alpha               number
    ├── buttonSize │ spacing │ padding │ perRow      number   -- grid geometry
    ├── orientation                 "HORIZONTAL" │ "VERTICAL"
    ├── growthH │ growthV           "RIGHT"│"LEFT" │ "DOWN"│"UP"
    ├── barBackdrop │ barBorder │ buttonBackdrop │ buttonBorder   boolean
    ├── barBorderStyle │ buttonBorderStyle       LibSharedMedia border name
    ├── barBorderStyleFromSkin │ buttonBorderStyleFromSkin   boolean  -- follow the skin
    │                               -- (default true); the button one takes the skin's
    │                               -- icon border family, thickness included
    ├── barBorderSize │ buttonBorderSize │ buttonBorderOffset      number (px)
    ├── barBackdropColor │ barBorderColor │ buttonBackdropColor
    │   │ buttonBorderColor         { r, g, b, a }
    ├── barBackdropColorFromSkin │ barBorderColorFromSkin
    │   │ buttonBackdropColorFromSkin │ buttonBorderColorFromSkin   boolean  -- the skin's color (default true)
    ├── useClassColorBarBackdrop │ useClassColorBarBorder
    │   │ useClassColorButtonBackdrop │ useClassColorButtonBorder   boolean
    │                                        -- the options-ui-§17 companions
    ├── iconZoom                    number   -- % cropped off each icon edge (8..40; drawn at least 8)
    ├── showCount │ tooltips        boolean
    ├── countSize                   number (px)  -- the stack count's height; 0 = the game's own,
    │                                        -- 1..7 draw as 8 (max 32)
    ├── countPoint                  9-way grid, e.g. "BOTTOM_RIGHT" (the default)
    ├── countOffsetX │ countOffsetY number (px)  -- -20..20; defaults -2 and 2
    ├── emptyAlpha                  number   -- 0.1..1: a button's icon while its macro has
    │                                        -- nothing to use (default 1)
    ├── flyout                      boolean  -- per-slot hover flyout (default on)
    ├── flyoutPoint                 "TOP" │ "BOTTOM" │ "LEFT" │ "RIGHT"
    │                                        -- indicator edge AND growth direction
    ├── flyoutInvert                boolean  -- put the top rank furthest out
    ├── flyoutMax                   number   -- entries, capped by MAX_ENTRIES
    ├── flyoutScale                 number   -- % of buttonSize
    ├── flyoutSpacing               number (px)  -- between entries
    ├── flyoutGap                   number (px)  -- button to first entry
    ├── flyoutPadding               number (px)  -- entries to panel edge
    ├── flyoutBackdrop              boolean      -- the strip's own panel
    ├── flyoutBackdropColor         { r, g, b, a }
    ├── flyoutIndicatorScale        number   -- band thickness, % of the button
    │                                        -- (clamped to half of it)
    ├── flyoutArrowScale            number   -- arrow size, % of band thickness
    ├── flyoutShadeColor            { r, g, b, a }
    ├── useClassColorFlyoutBackdrop │ useClassColorFlyoutShade   boolean
    ├── flyoutAutoClose             number   -- idle seconds; 0 = never
    ├── buttonLabel                 boolean
    ├── labelText                   "AUTO" │ "FULL" │ "SHORT"
    ├── labelPoint                  9-way grid, e.g. "TOP_CENTER"
    ├── labelPlacement              "INSIDE" │ "OUTSIDE"
    ├── labelFont                   LibSharedMedia font name
    ├── labelFontFromSkin           boolean  -- the skin's HUD face (default true)
    ├── labelScale                  number   -- % of button size (6-24pt clamp)
    ├── labelFlags                  "@skin" (From skin, the default) │ "" │ "OUTLINE"
    │                               │ "THICKOUTLINE" │ "MONOCHROME" │ "OUTLINE, MONOCHROME"
    ├── labelShadow                 boolean
    ├── labelShadowFromSkin │ labelColorFromSkin   boolean  -- the skin's (default true)
    ├── labelOffsetX │ labelOffsetY number (px)
    ├── labelColor                  { r, g, b, a }
    ├── useClassColorLabel          boolean
    ├── combatMode                  "ALWAYS" │ "HIDE_IN_COMBAT" │ "ONLY_IN_COMBAT"
    ├── fadeUnlessHover │ fadeAlpha boolean │ number
    ├── order                       { catKey, ... }   -- slot order, drag-to-swap; schema row (order)
    └── shown                       { [catKey] = false }  -- unset means VISIBLE; schema row (flag map)
```

### Field semantics

- **`added[id] = true`** — user-added entry (item or spell sentinel). Persists across bag changes.
- **`blocked[id] = true`** — user-blocked entry; subtracted from the candidate set. Auto-discovery cannot re-add a blocked id.
- **`pins`** — array of `{ itemID, position }` (the field is `itemID`, and it holds a spell sentinel just as happily as an itemID). Pinned entries land at their requested position; non-pinned entries fill the gaps in score order. Top-to-bottom ordering. `MoveUp` / `MoveDown` rewrite the whole array as one contiguous `1..N` run, so two pins never contend for a position in practice.
- **`discovered[id] = <unixTimestamp>`** — auto-discovered item, with last-sighting timestamp used by the GC sweep. Items only — bag discovery cannot find spells.
- **`emptyMacroIcon`** — the icon every empty-state macro stores, a FileDataID (IC-CM, LibKa0s v1.124.0). The shipped default is the client's own, `KCM.EMPTY_ICON` (`core/Compat.lua`: Retail's cooking pot, Forever's note), and a new key with a default needs no migration. Read only by `MacroManager.EmptyIcon` (`modules/MacroManager.lua`), which treats anything that is not a positive whole number as the default; an active macro always stores `134400` so `#showtooltip` draws its pick, and this setting never reaches it. The schema row `emptyMacroIcon` (`settings/Category.lua`) refuses anything but a FileDataID and recomputes on a write, so the empties are rewritten; it is drawn on every Macros tab as `LibKa0s-Options-1.0`'s `O.IconChooser` with `fileIdOnly` (no glyphs, no markers, no color) and reached as `/cm get|set|reset emptyMacroIcon`. The macro bar's fallback for a never-written macro (`MacroDisplay.Texture`) follows it.
- **`statPriority[<spec>]`** — optional. Missing entries fall back to the seed default (`Defaults_StatPriority.lua`); if the seed is also missing, the class-primary default is used. The whole map is one whole-value schema row, `statPriority` (`settings/StatPriority.lua`). Every writer hands the whole map to `KCM.Schema:Set`, and the row's normalizer keeps a spec key, a real primary (`STR` / `AGI` / `INT`) and the secondaries deduplicated.
  - **The shape is per client** (`core/SpecHelper.lua` `SpecHelper.STATS`, issue #48). Retail's is the one above. WoW Forever's is `{ ranked = { ... } }`: one ordered list over `STR AGI INT STA SPI AP SP FIRE_SP FROST_SP SHADOW_SP HEAL HIT CRIT ARMOR HEALTH MANA MANA_REGEN`, no primary; a stat left out is excluded. `SP` is spell damage of any school; `FIRE_SP` / `FROST_SP` / `SHADOW_SP` are one school's ("Increases spell fire damage by up to 10"), kept apart so a fire-only elixir does not rank for every caster. Holy, nature and arcane spell damage (Elixir of Holy Power, Elixir of Nature Power) are recognized but carry no weight, so they never pass as `SP`. `HEALTH` / `MANA` are maximum health / mana (Elixir of Fortitude, Flask of the Titans, Flask of Distilled Wisdom), `MANA_REGEN` is mana every 5 sec (Mageblood). The Forever normalizer keeps a spec key and the `ranked` list cleaned to Forever's stats, each once.
  - **Migration.** A Retail-shaped entry stored on Forever (the pre-#48 page offered Retail's stats there) is not an override on Forever: `GetStatPriority` reads past it to the shipped Forever order and writes nothing, and the normalizer drops it on the next write the player makes. A `ranked` entry on Retail is likewise no override there.
- **`BATTLE_REZ.mouseover`** — the one bucket-shape exception: an extra `boolean` field (default `true`) alongside `added` / `blocked` / `pins` / `discovered`. Read by `MacroManager` (`modules/MacroManager.lua`, `targetClauseFor`) to decide whether the macro body gets the `[@mouseover,help][@target,help]` targeting clause or falls back to `[@target,help]` alone; it is the schema row `categories.BATTLE_REZ.mouseover`, toggled from that category's tab on the Macros page (the "Cast on mouseover" checkbox) and reachable as `/cm get|set|reset categories.BATTLE_REZ.mouseover`.
- **`BLOODLUST` / `BATTLE_REZ` have no Classifier matcher.** Every other category in this tree gains candidates from the bag scan; these two are seed-plus-user-added only — `discovered` never populates on its own.
- **`KCM.SEED.CLASS_GATE`** — a general mechanism, not specific to any one category: `Selector.spellAvailable` (`modules/Selector.lua`) consults it for every spell-form candidate in every category, falling back to it when `IsPlayerSpell` says no (e.g. a pet-granted ability like Primal Rage, which lives in the hunter pet's spellbook, not the player's). Maps a spell id to the class file name allowed to use it. Declared and explained in `defaults/Defaults_Bloodlust.lua`, the only seed file that currently populates it.
- **`WPN_ENCH` is per-hand, not a single pick.** It still has one `bySpec` bucket like the other spec-aware categories, but the pipeline resolves it as two independent picks: `Selector.PickBestForSlot(catKey, slot, scoreCache)` filters the effective candidate set to entries whose tooltip-derived `tt.weaponAffinity` (`"bladed"` | `"blunt"` | `"any"`, from `TooltipCache`) matches `KCM.WeaponSlots.SlotAffinity(slot)` (`"bladed"` | `"blunt"` | `"other"` | `nil`) for the equipped main-hand (16) / off-hand (17) weapon, then ranks and picks within that filtered set. `AP` and `SP` are scored as spec-role stats — `AP` scores as the spec's primary throughput stat for STR/AGI specs, `SP` for INT specs (`Ranker.lua`'s primary-stat weight), so an Attack Power oil doesn't rank below a secondary-stat oil for a physical-damage spec. `MacroManager.SetWeaponEnchantMacro(cat, mhPick, ohPick)` builds the macro from the two picks, dropping a hand with no weapon or no matching enhancement.
- **`POISON` has one key and a bucket shape per client** (issue #47; `defaults/Profile.lua` picks it with `KCM.PerClient`, like the seed lists). Both carry the ordinary item bucket. **WoW Forever** adds `mainHand` / `offHand`, the poison family each weapon hand takes (defaults `"INSTANT"` / `"DEADLY"`), as string rows whose `values` are `KCM.POISON_MODEL.families`; `/cm set` refuses any other token. The pipeline resolves two picks through `KCM.Poison.PickForHand(slot)` (`modules/Poison.lua`): the first owned, usable entry of the effective priority whose family matches the hand, else the first owned poison of any family, and `MacroManager.SetWeaponEnchantMacro` writes them. **Retail** adds `lethal` and `nonLethal` (order rows over `KCM.POISON_MODEL.lethal` / `.nonLethal`; shipped `DEADLY, AMPLIFYING, INSTANT, WOUND` and `ATROPHIC, NUMBING, CRIPPLING`) and `enabled` (a flag map over all seven, unset reading as on). Tokens are words, not spell IDs, so `/cm get|set` reads plainly; `KCM.SEED.POISON_FAMILY` maps each to its spell. Each client registers only its own model's rows (`settings/CategoryPoison.lua`).
- **`visibility` / `scale` / `alpha`** — the addon-wide master controls (`options-ui-§15`), and **not** the macro bar's `macroBar.scale` / `macroBar.alpha` / `macroBar.combatMode`. The two are different settings and they **compose**: `modules/MacroBar.lua` multiplies the master scale and alpha into the bar's own, and `MacroBarModel.ResolveVisibility(master, combatMode, unlocked)` **intersects** the two combat-conditional visibilities so the bar shows only where both say show, except that an unlocked bar (the test mode) shows out of combat whatever they say. `visibility` is a four-value dropdown and never a boolean, because a boolean can only ever answer two of the four.
- **`useClassColor*`** — one per color swatch, the companion `options-ui-§17` requires beside every picker, default `false`. All seven are player-scoped: the bar is chrome the player owns and tracks no unit. `KCM.SwatchColor` (`core/CoreSetup.lua`) resolves a stored swatch through its companion, and the stored **alpha** always applies — which is why the swatch is never disabled.
- **`general`** — the fade (LibKa0s#98; `options-ui-§24`), per profile: `fade`, `fadeIn`, `fadeOut` (on, 0.2 s, 0.2 s; durations 0 to 1, 0 = no fade). `toolScale` (1, 0.5 to 2; LibKa0s#167) is the size of the library's own windows for this addon. Four composed schema rows on the General page's Window tab (the library's `O.FadeRows`, `settings/General.lua`), with no `apply`: the library reads the table at every show and hide through the config `core/ConsumableMaster.lua`'s `OnInitialize` registers (`W.RegisterFade(addonName, ...)`). They govern the macro bar and the library's own windows. New keys with defaults, so AceDB merges them into every existing profile and no migration is owed (FF-2).
- **`skin`** — the skin this addon wears, per profile (skinning-§2). Eight schema rows, all `skipRender` (`settings/General.lua`): the library's Skin tab draws `source`, `skin`, the Scope's `ignorePanel` / `ignoreFonts`, the `font` / `texture` overrides and the Font outline `outline` (LibKa0s v1.82.0, Skin minor 9, ruling D-06: `all` text, `hud` text only, the default since LibKa0s v1.83.0, or `off`; applied with `Skin:SetOutline` at load and on every profile event; *Ignore fonts* wins), and nothing draws `pickerSeen`, which the first-run picker's close writes. A ninth key, `fullSkinReset`, has a default and no row: only the v6 step writes it, and no Defaults path can reach it. New keys with defaults, so AceDB merges them into every existing profile and no migration is owed; `pickerSeen` defaults to false in every profile, old and new, so every player sees the picker once (O3). Every write goes through `KCM.Schema:Set` (`core/SkinSetup.lua`'s `KCM.WriteSkinChoice`). See [skins.md](./skins.md).
- **`*FromSkin`** — the macro bar's three follow-the-skin companions (`barBorderStyleFromSkin`, `buttonBorderStyleFromSkin`, `labelFontFromSkin`), the composers' `fromSkin` rows. While one is true its style is the skin's and its picker shows the skin's value; the stored pick is kept, so turning it off brings the pick back. Default true (the rollout's X3), and the v4 step turns them on in every existing profile once (below). Eight more put the swatches and the label shadow on the skin (`barBackdropColorFromSkin`, `barBorderColorFromSkin`, `buttonBackdropColorFromSkin`, `buttonBorderColorFromSkin`, `labelColorFromSkin`, `labelShadowFromSkin`, `flyoutBackdropColorFromSkin`, `flyoutShadeColorFromSkin`; FS-CM-FLIP), host rows drawn after their block. The stored swatch stays live, a class color comes first, and the v6 step turns all eleven on once. `barBorderStyleFromSkin` governs `barBorderSize` as well.
- **`labelFlags`** — the canonical font-flags string (`options-ui-§16`). It replaced the `labelOutline` boolean in schema **v3**; `""` is a real stored value and means no flags at all. Since LibKa0s v1.82.0 (compose minor 14, ruling D-07) the row leads with **From skin**, `"@skin"`, the shipped default, which `S.FontFlags` resolves through the Skin tab's Font outline (`skin.outline`: *All text* and *HUD text only* outline the label, *Off* does not); any other value is drawn as picked. Schema **v5** moved a stored `"OUTLINE"`, the old default, to From skin once.
- **`macroState`** — fingerprint cache for `MacroManager`'s "unchanged" early-out. `lastIcon` was added in v1.2.0 to support the `DYNAMIC_ICON` migration; `lastCat` lets `MacroManager` reason about which category owns a slot. It is learned data, not a setting, and has no row. `MacroManager` owns it: `commitMacro` writes a macro's fingerprint after each successful edit, and `InvalidateState` clears the whole cache for `/cm rewritemacros` and **Force rewrite macros**. ARCHITECTURE.md names every writer ([Other state written outside the helper](#other-state-written-outside-the-helper)).

- **`macroBar`** — the optional macro bar's entire state. Every setting has a matching `KCM.Settings.Schema` row (registered by `settings/MacroBar.lua`, defaults sourced from `dbDefaults`), so each is both a panel setting and a `/cm set macroBar.<field>` path. The bar's anchor, `point` / `relPoint` / `x` / `y`, is not a setting and has no row. It is drag-only geometry that `MacroBar` owns: `savePosition` writes it when a drag stops, and `MacroBar.ResetPosition` puts back the default for **Reset position**, `/cm bar reset` and the page's Defaults. ARCHITECTURE.md names every writer ([Other state written outside the helper](#other-state-written-outside-the-helper)). Two of the settings are whole-value rows rather than scalars. **`order`** is the slot order (type `order`). Dropping one slot onto another on the bar writes it (`MacroBar.SwapSlots`), and so do a drag or a tick on the Macro Bar page's Buttons tab and the page's order and page resets (`settings/MacroBar.lua`), each through the schema helper. `MacroBarModel.Order()` repairs it on every read without writing it back: unknown keys are dropped and newly-shipped categories appended. **`shown[catKey] = false`** (type `map`) hides a slot, and an *unset* key means visible so a category shipped after the profile was written appears rather than vanishing. A profile that predates the bar needs no structural migration — AceDB merges the defaults in — but schema **v2** (`core/Database.lua`) does force `enabled = true` + `locked = false` once, so an upgrading user meets the bar exactly like a new one does. That step is deliberately one-shot **per profile**: the profile's own `schemaVersion` bump means a later, deliberate opt-out is never stomped on the next login or the next switch back. Schema **v3** converts `labelOutline` (boolean) to `labelFlags` (string) and removes the old key, because a stored value changing shape is a migration and never an edit to a defaults table. `locked` is still stored here and is still `macroBar.locked`; only the tab it is edited on moved (General → Master controls). Detail in [macro-bar.md](./macro-bar.md).

### Effective candidate set

Computed at recompute time in `Selector.BuildCandidateSet`:

```
candidates = (seed[cat] ∪ added[cat] ∪ discovered[cat]) − blocked[cat]
```

Seeds live in `KCM.SEED.<CATKEY>` Lua constants, **not** in SavedVariables — that's why updating a `defaults/Defaults_*.lua` file is a zero-migration upgrade for existing users.

### Migrations

Both stamps are at `8`. `core/Database.lua`'s `RunMigrations()` runs immediately after `AceDB:New` **and again on every profile switch, copy and reset** (the hooks in `core/ConsumableMaster.lua`), and is the one place version-gated migrations land: the profile steps are the ordered `D.STEPS` table, and the target is `KCM.SCHEMA_VERSION` (`savedvariables-§1`; `D.CURRENT_SCHEMA` is its alias), the last step's `to`; every step is guarded on the stored version for the scope it writes, so it runs at most once per store. The runner owns both stamps: no step writes `schemaVersion`, and each stamp line sits after its step call, so a step that raises leaves the stamp at the last completed version and the next load retries it. The same reaction then forgets the macro fingerprints on a switch or a copy, resyncs, and publishes `PROFILE_CHANGED` ([profiles.md](./profiles.md)).

Every step below writes `db.profile`, so each is gated on `db.profile.schemaVersion`. Gating them on the account-wide stamp — which is what this addon did until the profile stamp existed — meant that once *any* profile had been walked to the current version, every other profile in the file was skipped from then on, whatever build had written it; the `OnProfileChanged` hook that exists to catch exactly that re-ran a pass gated on a stamp that had already moved. The cost of the repair is paid once: no profile in an existing file carries a stamp, so each one meets the v2 step once on its first arrival under this build, and a deliberate opt-out has to be set again. The information needed to avoid that — which profile the old runner migrated — was never written down.

| Version | Step |
|---------|------|
| 1 | Original shape. |
| 2 | Macro bar introduced. `Database.MigrateMacroBarV2` sets `profile.macroBar.enabled = true` and `locked = false` so an upgrading profile gets the bar on and placeable, like a fresh install. One-shot by design — a later opt-out survives. |
| 3 | The label outline became a font-flags string (`options-ui-§16`). `Database.MigrateLabelFlagsV3` writes `macroBar.labelFlags` from the old `macroBar.labelOutline` — `true` → `"OUTLINE"`, `false` → `""` — and removes the boolean, so there is never a second copy for a later reader to guess between. **The presence of `labelOutline` is what gates it**, not the absence of `labelFlags`: AceDB has already merged the shipped `labelFlags = "OUTLINE"` into every live profile before `RunMigrations` looks, so a guard on `labelFlags == nil` could never fire and the step would delete the boolean while keeping the default — losing exactly the un-outlined choice it exists to carry across. A profile carrying no boolean has been through the step already and is left alone: it is a conversion, not a reset. |
| 4 | The macro bar's HUD style follows the skin, once (the skinning rollout's O2, CM-03). `Database.MigrateHudSkinV4` runs `LibKa0s-Skin-1.0`'s `ResetToSkin` on exactly `barBorderStyle`, `buttonBorderStyle` and `labelFont`, which turns each `<key>FromSkin` companion on and leaves the stored pick where it was. No color, size, flag or shadow key is listed, because `ResetToSkin` would write a sentinel into a number or enum key and switch a bool one on (X4). The call passes `{ companions = true }` (Skin minor 8, LibKa0s v1.81.0), so a raw table that lacks a companion still gets it set and never takes the sentinel in an LSM key; without the library the companions are set directly. On an AceDB profile the companions already default true, so the step moves nothing a player can see; it is the record that the reset ran. Under Ka0s Default the bar looks different afterwards (X5; [skins.md](./skins.md)). |
| 5 | The label's Font flags follow the skin's Font outline, once (LibKa0s v1.82.0, ruling D-07, Addendum 01 of the 2026-10-30 skin fonts run). `Database.MigrateLabelFlagsV5` moves a stored `macroBar.labelFlags` of `"OUTLINE"`, the previous default, to `"@skin"` (From skin); any other flag is a pick the player made and stays. Under the default Font outline (*All text* then, *HUD text only* since LibKa0s v1.83.0) the label draws the outline it drew before. A literal rather than `ResetToSkin`, because the step is conditional. The stamp keeps a later deliberate *Outline* from being moved again. In practice the step rarely fires: AceDB's logout strip dropped a stored `"OUTLINE"` while it was the default, so most profiles reach From skin through the new shipped default rather than through this step. |
| 6 | The macro bar's colors, shadow and flags follow the skin, once per profile (FS-CM-FLIP, the owner's rulings of 2026-11-01). `Database.FollowSkinV6` hands `D.SKIN_FOLLOW_KEYS`, the eleven companions and `macroBar.labelFlags`, to `LibKa0s-Skin-1.0`'s `FollowOnce`, which sets each companion and writes `"@skin"` to the flags, whatever was picked, then records `skin.fullSkinReset`. No stored color or pick is written, no size, class color or `skin.ignore*` is named, and a companion turned off afterwards stays off. Its gate is that record, not the stamp, so it runs from every `RunMigrations` and a restored profile with no record still moves. A reset profile runs it again against defaults, which moves nothing a player sees. Without the library the same write runs by hand, skipping a missing table. |
| 7 | The deleted Friz becomes Ka0s Ubuntu (R3-FRIZ). LibKa0s v1.85.0 deleted `Ka0s Friz Quadrata TT` (R3-L7) and WoW Default draws `Ka0s Ubuntu` in its place (R3-L6). `Database.RetireFontsV7` moves every stored string naming the deleted face, at any depth of the profile (`macroBar.labelFont`, the skin's Font override), to `Ka0s Ubuntu`. Blizzard's own `Friz Quadrata TT` is another key and stays. A second pass finds nothing to move. |
| 8 | WoW Forever keys a spec by its talent tree (CM-51, issue #51). `Database.MigrateTreeKeysV8` finds every `<classID>_<specID>` key of a Forever class in `statPriority` and in each spec-aware category's `bySpec` (added, blocked, pins, discovered), copies its entry into every tree key of that class, `<classID>_t0` (General) to `_t3`, and removes the old key, so whichever tree a character plays starts from the choices it already made. A tree key that already holds an entry keeps it. Retail has no trees (`KCM.SEED.STAT_TREES` is empty there), so the step moves nothing and only the stamp moves. A second pass finds nothing to move. |

The discovered-set format change in v1.1.0 (`true` → unix timestamp) is forward-compatible via lazy coercion (see [Discovered-set GC](#discovered-set-gc) below), so it needs no explicit migration step.

## Composite bucket shape

Composites (HP_AIO, MP_AIO) compose other categories' picks via `[combat]` / `[nocombat]` macro conditionals — they don't run their own ranker. The persisted state is just a per-ref enabled flag plus two ordered ref arrays:

```lua
HP_AIO = {
    enabled          = { HS = true, HP_POT = true, FOOD = true },
    orderInCombat    = { "HS", "HP_POT" },
    orderOutOfCombat = { "FOOD" },
}
```

- `enabled[ref] ~= false` defaults to true when the field is unset (e.g. for refs added later via Categories metadata that aren't yet in the saved bucket).
- `orderInCombat` and `orderOutOfCombat` are arrays of single-category keys. Sub-categories are **locked to their section** — HS / HP_POT / MP_POT only ever appear in `inCombat`; FOOD / DRINK only ever in `outOfCombat`. The Options panel enforces this, and so does each section's schema row, whose validator keeps a section to its own shipped members; `Pipeline.RecomputeOne` doesn't double-check.
- Composites have no `added` / `blocked` / `pins` / `discovered` buckets — picks come from the underlying single categories at recompute time.

The composite body is assembled by `MacroManager.SetCompositeMacro` (see [macro-manager.md](./macro-manager.md#composite-body-assembly)).

## Opaque-numeric ID convention

Priority-list entries are **opaque numeric IDs** that the pipeline treats uniformly. The sign encodes the kind:

- **Positive** → itemID.
- **Negative** → spell sentinel. The spell's ID is `math.abs(id)`.

Conversions and predicates live in `KCM.ID` (declared in `core/ConsumableMaster.lua`):

```lua
KCM.ID.AsSpell(spellID)  -- returns -spellID
KCM.ID.IsSpell(id)       -- id < 0
KCM.ID.IsItem(id)        -- id > 0
KCM.ID.SpellID(id)       -- -id when spell, else nil
```

Seed files compose spell entries via `KCM.ID.AsSpell(spellID)` for readability — e.g. `KCM.ID.AsSpell(1231411)` for Recuperate.

### Fork sites

The Selector, pins / added / blocked / discovered tables, Ranker context tables, and most of the pipeline treat these as opaque numeric keys — a negative key works identically to a positive one through every table. **Only three call sites fork on the sign:**

1. `MacroManager` body builders → `/use item:<id>` for items, `/cast <Spell>` for spells (single-pick); `item:<id>` token vs spell name for `/castsequence` (composite).
2. `Ranker.Score` → spell entries short-circuit to a fixed `SPELL_SCORE` above every item (no tooltip lookup).
3. UI widgets (`KCMItemRow`, `KCMMacroDragIcon`) → `GameTooltip:SetSpellByID` vs `:SetItemByID` for hover tooltips.

Keep it that way. No new side channels — every other layer should treat IDs as plain table keys.

### Discovery accepts items only

`Selector.MarkDiscovered` rejects spells (bag discovery can't find them). `Selector.AddItem` accepts both, so the Options panel's Item / Spell picker can seed either kind.

## Discovered-set GC

### The problem

In v1.0.0, `discovered[id] = true` accumulated forever. One-shot consumables looted months ago stayed in the priority list as "not in bags" rows.

### The fix

`discovered[id] = <unixTimestamp>` — the last time the id was seen in `BagScanner.Scan()`'s output. `Selector.MarkDiscovered(catKey, id, specKey, nowUnix)` writes / bumps the timestamp.

### Lazy migration of legacy `true` values

- Reader (`Selector.BuildCandidateSet`, GC sweep) treats `true` as "age unknown".
- `Selector.MarkDiscovered` is idempotent: writes `nowUnix` whether the entry was missing, `true`, or stale.
- Next bag scan that sees the id bumps the timestamp.
- Legacy `true` values that are **not** seen within the TTL get swept on the next sweep.

### Sweep trigger

`PLAYER_ENTERING_WORLD`, and the stand-up after a re-enable, each after auto-discovery and before the recompute (`Pipeline.DiscoverAndSweep`). Pseudo-code:

```
SweepStaleDiscovered(nowUnix):
    cutoff   = nowUnix - 30 * 86400        -- 30-day TTL
    bagCounts = BagScanner.Scan()
    for each category, for each bucket:
        for id, ts in pairs(bucket.discovered):
            if bagCounts[id] and bagCounts[id] > 0:
                bucket.discovered[id] = nowUnix       -- bump; never sweep owned items
            else:
                staleTs = (ts == true) and 0 or ts
                if staleTs < cutoff:
                    bucket.discovered[id] = nil        -- drop: stale
```

TTL is the only gate. A classifier re-check on stale entries was considered and dropped — if an item's classification ever changes across a patch, the stale entry times out on its own within 30 days of bag absence.

### What's never swept

- `added[id]` — user intent.
- `blocked[id]` — user intent.
- Only `discovered` is subject to GC.

### Manual trigger

`/cm gc` (alias `/cm sweep`, issue #15). It runs `Pipeline.SweepNow`: auto-discovery first, so an item in the bags has its timestamp bumped, then `Selector.SweepStaleDiscovered`, then a recompute, so a pick that pointed at a swept entry is re-picked; it prints one `swept N stale discovered item(s) across M categories.` line, and the debug-gated `[GC]` line still logs when something was swept. It refuses while the addon is disabled. `/cm resync` does a full rescan but **does not** include the sweep. Otherwise the sweep runs at login (`PLAYER_ENTERING_WORLD`) and on the stand-up after a re-enable, both through `Pipeline.DiscoverAndSweep`.

## The write seam

Every schema row is written through **one** seam (`architecture-§5`): `LibKa0s-Schema-1.0`'s
instance, built in `settings/Panel.lua` and published as `KCM.Settings.Helpers.schema`
([ConsumableMaster#39](https://github.com/tusharsaxena/ConsumableMaster/issues/39)). The
library owns the machinery (the path walk, the row index, the pipeline, the batch, the bulk
bracket and the reset count). The addon owns the rows, their type rules and what a write sets
off. Its doors are unchanged. `KCM.Schema:Set` / `:SetMany`, `Helpers.SetAndRefresh` /
`SetManyAndRefresh`, every panel widget and every host verb reach it.

**The pipeline, in order** (the library's contract, `docs/api/Schema/version-2-docs.md` in
LibKa0s):

1. A path no row declares is **refused** (`Setting not found`), never stored.
2. `validate(value)`: the row's type rule refuses a wrong type or an enum value outside the
   row's list (`allowed values: …`).
3. `normalize(value)` answers what is stored. A number is clamped to `min` / `max`. A color, an
   order and a map are rebuilt as a fresh table: an order is repaired to its member set, and a
   flag map keeps only its members' booleans. `nil, why` refuses. Stat priority's map carries its
   own `normalize`, which is kept.
4. The store is `db.profile` (the descriptor's `resolveRoot`), and a table value is **copied** in.
   A row with its own `get` / `set` stores there instead: `state.debugConsole` (session-only, the
   console window itself) and `global.minimap.shown` (in `db.global`, where the SHOWN ↔ HIDDEN
   inversion lives, `launcher-§3`: the path says *shown*, the stored key is still LibDBIcon's `hide`). Both stores are stamped on the row in `settings/General.lua`.
5. The `[Set] <path> = <value>` line, when debug is on, **before** any reaction.
6. `announce`: the row's **`apply`**, then the in-place `RefreshScalars`.

The type rules are `TYPE_RULES` in `settings/PanelRows.lua`, split `validate` / `normalize` by type.
`bool`, `string` and enum rows are validate-only. `Helpers.AddRows` / `AddRow` /
`RegisterRows` stamp them onto each row, closed over it, and index the row. A row added any
other way is not writable.

**`apply`, not `onChange`.** A row's reaction (the bar's re-apply, the recompute, the latch) is
the host field `apply`, and `announce` runs it through the `onChange for <path> failed: …`
reporter. A raising reaction is reported and never propagated, because the value has already
landed. Schema's own `row.onChange` would propagate, so no row declares one.

**`SetMany`, all or nothing.** `Helpers.SetManyAndRefresh(entries, opts)` is the library's
`SetMany`. Every entry is validated and normalized before the first store, so one bad value
writes none. The batch's `announceBatch` then runs, once, either the caller's `opts.onChange` or
each **distinct** row `apply` in first-seen order, followed by one refresh
(`RefreshAllPanels` when `opts.structural`, otherwise `RefreshScalars`). A sixty-row page reset
is still one `applyBar`. `opts.bulk = { act, scope }` makes the batch one bracket, so it logs one
`[Set] <act> <scope>: N rows` line (`debug-logging-§10`).

**The bracket and the reset count.** `Helpers.Bulk(act, scope, fn)` is the library's `BulkRun`.
`Helpers.MuteSetLog(fn)` is the same bracket marked as a profile reset, so it logs nothing. A
sweep inside a bracket never resets a row flagged `neverReset` (the minimap button,
`launcher-§3`), because such rows form the descriptor's `resetExempt`. `KCM.ResetAllToDefaults`
wraps `db:ResetProfile()` in `ResetCounted`, and the `OnProfileReset` handler's
`ConsumeResetCount` both silences any open bracket and hands the line its count.

**The degraded build.** With LibKa0s absent the seam is `settings/SchemaStub.lua`
(`KCM.SchemaStub`), the library's documented degradation stub. It is write-completing and
log-silent. Reads, writes, `normalize`, the reaction, the announce and the sweep veto all work,
so `/cm bar on|off`, `/cm enable` and the global reset keep writing. No `[Set]` line, bracket
line or reset count is written. `tests/test_surface_parity.lua` pins its instance surface against
a live instance and its library surface against the major by name.

## Reset path

`KCM.ResetAllToDefaults(reason)` in `core/ConsumableMaster.lua` is the one place that resets the whole active profile back to `dbDefaults`. Both the General page's **Reset all settings** button (Master controls' closing pair, `options-ui-§15`) and `/cm resetall` raise the one `KCM_CONFIRM_RESET` popup, which delegates to it, so semantics stay identical regardless of entry point. It refuses under combat lockdown before any write (`false, "combat"`) and repaints every open panel on success. The General page's **Reset all priorities…** button is a narrower, separately-confirmed act (`KCM.ResetAllPriorities`, `settings/General.lua`): every category's `added` / `blocked` / `pins` — `bySpec` buckets included, through the registry writer's `Selector.ResetAllBuckets` — plus `statPriority`, and nothing else. `discovered` survives it, exactly as it survives a per-category reset. (`/cm reset <path>` is unrelated: it is `Sl:CliReset`, which applies one schema row's `default` and leaves both tables alone.)

After the DB wipe, the `OnProfileReset` handler (`KCM.RegisterProfileCallbacks`, `core/ConsumableMaster.lua`) drives a full resync: `TooltipCache.InvalidateAll` → `RunAutoDiscovery` → `Pipeline.Recompute`. It is the same reaction a switch or a copy gets, and it ends by publishing `PROFILE_CHANGED`, off which the macro bar re-applies itself whole and every open settings page rebuilds. Macro writes that land in combat would defer via the pending queue, so the wipe itself is combat-safe; the reset refuses in combat anyway, to match the General page's other Maintenance verbs rather than half-land mid-fight.

`db:ResetProfile()` empties `macroState` along with the rest of the profile. The resync puts it back: with no fingerprint left to match, `Recompute` re-issues every macro, so live macros stay valid and the cache is rebuilt. A **switch** or a **copy** brings another profile's `macroState` in instead, and that describes the bodies that profile last wrote rather than what the account's macros hold now. So the profile handler calls `MacroManager.InvalidateState()` before the resync on both, and every macro is rewritten ([profiles.md](./profiles.md#why-the-fingerprints-are-forgotten)). To re-issue the macros without resetting anything, use `/cm rewritemacros`, which calls `MacroManager.InvalidateState()` to clear `macroState` + `pendingUpdates` and then re-runs the pipeline.
