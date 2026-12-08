# Architecture

Orient-yourself map for **Ka0s Consumable Master**. This file is the high-level index; topic detail lives alongside it in `docs/`. Ka0s WoW Addon Standard.

## Overview

Sixteen account-wide global macros per client (on Retail `KCM_FOOD`, `KCM_DRINK`, `KCM_HP_POT`, `KCM_MP_POT`, `KCM_HS`, `KCM_VANTUS`, `KCM_FLASK`, `KCM_CMBT_POT`, `KCM_STAT_FOOD`, `KCM_WPN_ENCH`, `KCM_POISON`, `KCM_AUG_RUNE`, `KCM_BLOODLUST`, `KCM_BATTLE_REZ`, `KCM_HP_AIO`, `KCM_MP_AIO`; on WoW Forever the four Retail-only ones give way to `KCM_ELIXIR`, `KCM_SCROLL`, `KCM_BANDAGE` and `KCM_PROT_POT`, [Per-client features](#per-client-features)) whose bodies auto-rewrite to point at the best consumable currently in your bags. Fourteen macros run a per-category scorer; two are composites that compose other categories' picks via combat conditionals. Identified by name, never by slot — coexists with every other macro in the user's account-wide pool.

Those macros are also hosted on a **CM-only macro bar** (on by default) — one secure slot per category, each with a hover flyout listing every currently-usable candidate in that category. It is the addon's only protected-frame surface; see [macro-bar.md](./macro-bar.md).

## Namespace & promotion

- **Private namespace, no globals.** Every file begins `local addonName, NS = ...` — WoW hands the same private table to each file. `core/Namespace.lua` loads first and names it (`NS.name`). There is **no `_G.KCM`**; the only shared handle is a per-file transition alias `local KCM = NS`, so the tree's internal `KCM.*` references resolve to the private namespace.
- **AceAddon promotion.** `core/ConsumableMaster.lua` calls `AceAddon:NewAddon(NS, addonName, "AceEvent-3.0","AceConsole-3.0")` and stores `NS.addon`. Event handlers are dispatched from `OnEnable`, so their bodies may reference modules that load later.

## Layout

| Folder | Holds |
|--------|-------|
| `core/` | Namespace, AceAddon entry (`ConsumableMaster.lua`) + recompute pipeline, Bus, Compat, Constants, State, Database, Debug, the skin seam (SkinSetup), the pure engine (SpecHelper, TooltipCache, BagScanner, Classifier, WeaponSlots), the macro bar's pure halves (MacroDisplay, MacroBarModel, MacroBarLayout), the `/cm dump` targets (SlashDump), the slash **verb bodies** (SlashCommands) and the diagnostics report's sections (Diagnostics) — the dispatcher itself is `settings/Slash.lua` |
| `modules/` | Ranker, Selector, Poison (the rogue poison models), MacroManager, the macro bar (MacroBar, MacroBarButton, MacroBarFlyout), the `KCM*` AceGUI widgets |
| `defaults/` | Seed itemID lists + the category table (data, not code) |
| `settings/` | Options panel + its five pages (General, Macros, Stat Priority, Macro Bar, Profiles) |
| `locales/` | `enUS.lua` (`KCM.L`) — English only |
| `tools/seeds/` | The seed validator (`seeds.py`, Python 3, never loaded by the client and ignored by `.pkgmeta`): checks the `defaults/` seed lists against each client's DB2 tables on wago.tools (`clients-§10`), with its rulings as data (`retail_rulings.json`, `forever_rulings.json`). Contract: [validate-seeds.md](./validate-seeds.md) |

`ConsumableMaster.toc` is the load-order source of truth (dependency order, not alphabetical).

The over-cap census, *Files over the 1500-line cap*, sits under [Documented deviations](#documented-deviations),
the parent `layout-§1` fixes for it.

## Module Map

```
WoW events ─▶ KCM.bus (RECOMPUTE) ─▶ Core.Pipeline ─▶ Selector ─▶ Ranker     ─▶ candidate score
                                          │              │     ─▶ Classifier ─▶ auto-discovery match
                                          │              │
                                          │              ├─▶ pick (first owned id)
                                          │              └─▶ PickBestForSlot(16/17) ─▶ per-hand pick
                                          │                    (perHand cats; WeaponSlots affinity filter)
                                          │
                                          ├─▶ MacroManager.SetMacro / SetWeaponEnchantMacro
                                          │                 / SetCompositeMacro
                                          │     └─▶ CreateMacro / EditMacro   (the only protected-API caller)
                                          │
                                          ├─▶ KCM.bus (PANEL_REFRESH)    ─▶ Options panel
                                          └─▶ KCM.bus (MACROBAR_REFRESH) ─▶ Macro bar (on by default; can be switched off)

  AceDB (per profile: every setting)  ──  Options panel + /cm slash CLI + Profiles page
      │  OnProfileChanged / OnProfileCopied / OnProfileReset
      └─▶ profile handler ─▶ migrations ─▶ forget fingerprints (switch, copy) ─▶ resync (above)
                           └─▶ KCM.bus (PROFILE_CHANGED) ─▶ Macro bar (Update) + Options panel + Profiles page
```

| Subsystem | Lives in | Read |
|-----------|----------|------|
| Per-module APIs + roles | `core/*.lua`, `modules/*.lua`, `settings/*.lua` | [module-map.md](./module-map.md) |
| Recompute pipeline + score cache + events | `core/ConsumableMaster.lua` (`KCM.Pipeline`) | [data-flow.md](./data-flow.md) |
| AceDB schema + opaque IDs + discovered GC | `defaults/Profile.lua` (`KCM.dbDefaults`), `core/ConsumableMaster.lua` (`KCM.ID`), `core/Database.lua`, `modules/Selector.lua` | [schema.md](./schema.md) |
| MacroManager (body builders, composite assembly, combat deferral, action-bar icons) | `modules/MacroManager.lua` | [macro-manager.md](./macro-manager.md) |
| Tooltip parsing + Midnight gotchas | `core/Classifier.lua`, `core/TooltipCache.lua` | [midnight-quirks.md](./midnight-quirks.md) |
| Settings panel + slash CLI + schema layer | `settings/*.lua` (incl. `settings/Slash.lua`, the dispatcher), `libs/LibKa0s/Options.lua`, `core/SlashCommands.lua` + `core/SlashDump.lua` (verb bodies), `libs/LibKa0s/Slash.lua` | [debug.md](./debug.md), [module-map.md](./module-map.md) |
| Message bus | `core/Bus.lua` | Catalog below |
| Compat seam (spec, spell and item APIs) | `core/Compat.lua` | [compat-layer.md](./compat-layer.md) |
| LibKa0s seams (media, TOC manifest, item-link primitive) | `core/MediaSetup.lua`, `core/EnvSetup.lua`, `core/ItemSetup.lua` | [module-map.md](./module-map.md) |
| Skins (the skin seam, the owner tokens, the Skin tab, the first-run picker, the HUD style that follows the skin) | `core/SkinSetup.lua`, `settings/General.lua` (the Skin tab), `modules/MacroBar*.lua` | [Skins](#skins) |
| Debug console | `core/DebugLogSetup.lua`, `libs/LibKa0s/DebugLog.lua`, `core/State.lua`; the diagnostics report: `core/Diagnostics.lua`, `libs/LibKa0s/DebugLogDiagnostics.lua`; the change gates and at-enable queue: `core/Debug.lua`, `libs/LibKa0s/DebugLogGates.lua` | [debug.md](./debug.md) |
| Seed probe (`/cm probe seed`): item data for the seed lists, in its own store | `core/SeedProbe.lua`, `core/SeedProbeStore.lua` | [seed-probe.md](./seed-probe.md) |
| Perf A/B capture (`/cm perf`) | `core/PerfSetup.lua`, `libs/LibKa0s/Perf.lua`, `libs/LibKa0s/PerfPanel.lua` | [debug.md](./debug.md) |
| Optional CM-only macro bar (secure slots, layout, visibility) | `core/MacroBar*.lua`, `core/MacroDisplay.lua`, `modules/MacroBar*.lua`, `settings/MacroBar.lua`, `settings/MacroBarSlots.lua` | [macro-bar.md](./macro-bar.md) |
| Per-file responsibility map | — | [module-map.md](./module-map.md) |
| Routine recipes (add category, refresh seeds, fix misclassification) | — | [common-tasks.md](./common-tasks.md) |
| Headless gate (tests + luacheck, the vendored-LibKa0s copy diff, TDD policy, badge sync) | `tests/` | [testing.md](./testing.md) |
| Contributor toolchain — what to install to build, run, test or release | — | [../DEPENDENCIES.md](../DEPENDENCIES.md) |
| Automated test records (produced at release — recorded, not a gate) | — | [automated-tests/](./automated-tests/) |
| Smoke-test suite (theme-grouped, with an index) | — | [smoke-tests.md](./smoke-tests.md) |
| In/out scope + resolved design decisions | — | [scope.md](./scope.md) |
| Test-case inventory (generated — the authoritative pass count) | `tests/` | [test-cases.md](./test-cases.md) |
| Seed reference + patch-day refresh procedure | `defaults/` | [../defaults/README.md](../defaults/README.md) |

### Per-client features

The addon serves Retail and WoW Forever from one codebase (Interface 120105, 16001; clients-§1, the
roster's Clients value flips to `Retail · Forever` with this port). The client is asked in one place,
`core/Compat.lua`, through `LibKa0s-Compat-1.0`'s `ClientKey` and `ForClient` (clients-§3); without
the library both answer as Retail, the build a degraded install was already running.

**The categories are the per-client features** (owner ruling 2026-11-08). Each row in
`defaults/Categories.lua` declares `clients`, and `KCM.Categories.LIST` / `BY_KEY` are filtered once,
at load, to the rows the running client admits (clients-§4). Every reader works off those two, so an
absent category has no macro, no Macros tab, no macro-bar slot, no slash name, no profile bucket
(`defaults/Profile.lua` builds the buckets, `perRow` and the slot order from `BY_KEY`) and no schema
row: it is never registered and then hidden.

| Category | Client | Gated in |
|---|---|---|
| FOOD, DRINK, HP_POT, MP_POT, HS, FLASK, CMBT_POT, STAT_FOOD, WPN_ENCH, POISON, HP_AIO, MP_AIO | both | — (no declaration) |
| POISON's model: items per weapon hand (Forever), spells by missing buff (Retail) | per client | `defaults/Defaults_Poison.lua` (`KCM.POISON_MODEL`, a per-client table picked by `KCM.PerClient`) |
| POISON's schema rows: `mainHand` / `offHand` (Forever), `lethal` / `nonLethal` / `enabled` (Retail) | per client | `settings/CategoryPoison.lua` (declared for the running model only) |
| `TRAIT_CONFIG_UPDATED` (the poison macro's talent rebuild) | Retail | `core/ConsumableMaster.lua` (`KCM.EVENTS`' `clients` field, gated by `KCM.ClientEvents`) |
| `UNIT_AURA` for the player (the poison macro's aura rebuild) | Retail, rogues only | `core/ConsumableMaster.lua` (`KCM.AuraFilterUp`: a private unit-filter frame, `RegisterUnitEvent("UNIT_AURA", "player")`, raised by `OnEnable` and lowered by `standDown`; events-frames-taint-§1's unit-filter carve-out) |
| VANTUS, AUG_RUNE, BLOODLUST, BATTLE_REZ (and BATTLE_REZ's `mouseover` row) | Retail | `defaults/Categories.lua` (`clients = { "retail" }`) |
| ELIXIR, SCROLL, BANDAGE, PROT_POT | WoW Forever | `defaults/Categories.lua` (`clients = { "forever" }`) |
| The Macros strip's tab order | per client | `settings/Panel.lua` (`KCM.Settings.macroOrder`, filtered by `BY_KEY`) |
| The macro bar's default slot order | per client | `defaults/Profile.lua` (`SLOT_ORDER`, filtered by `BY_KEY`) |
| `/cm stat primary`, `/cm stat secondary` | Retail | `core/SlashCommands.lua` (`STAT_COMMAND_ROWS`, `clients = { "retail" }`, through `Compat.ForClient`) |
| `/cm stat order` | WoW Forever | `core/SlashCommands.lua` (`STAT_COMMAND_ROWS`, `clients = { "forever" }`) |
| The Stat Priority page's shape (Retail: primary dropdown + four secondaries; Forever: one ranked list) | per client | `core/SpecHelper.lua` (`SpecHelper.STATS`, picked once by `KCM.PerClient`); `settings/StatPriority.lua` reads it |

**The stat priority is per client** (issue #48, owner ruling 2026-11-27). `SpecHelper.STATS` is the
running client's stat model, picked once by `KCM.PerClient`: Retail's `{ primary, secondary }` shape over
Crit/Haste/Mastery/Versatility, unchanged, or Forever's `{ ranked }` shape, one ordered list over
STR, AGI, INT, STA, SPI, AP, SP, FIRE_SP, FROST_SP, SHADOW_SP, HEAL, HIT, CRIT, ARMOR, HEALTH, MANA and
MANA_REGEN. The Ranker scores a ranked stat `RANK_BASE^(N - k) × amount` (`RANK_BASE` 1e4, above any
vanilla amount, so one place up outweighs any amount) and, on Stat Food, Flask and Combat Potion, adds
the stat tier so a ranked stat beats item level. Near the top of a long list a ranked score passes
`SPELL_SCORE` and the precision a double has left for an ilvl, so `Ranker.SortCandidates` sorts spells
first and breaks an equal score on ilvl + quality itself (Retail, whose scores stay below both, sorts
exactly as before). Weapon Enhancement is outside the ruling and weighs no stat under a ranked
priority: Forever's stones and oils keep ranking by their own value. Retail's weights, scores and
explanations do not move.
`core/TooltipCache.lua` picks its stat parser the same way: Retail's tokens, or Forever's vanilla-wording
reader. A Retail-shaped override stored on Forever before #48 reads as no override (the spec takes its
shipped Forever order) and is dropped by the row's normalizer on the next write, never on read.

Every other module, page, verb, launcher entry and event registration serves both clients.

**POISON is one category with a model per client** (issue #47, owner rulings 2026-11-27). Two keys
were the alternative, and were not taken: the macro, the tab, the slot and the slash name are one
thing a player meets on either client, and only how the pick is made differs. So the row carries no
`clients` and the *model* is data, `KCM.POISON_MODEL`, chosen once at load like the seed lists
(clients-§5), with the profile bucket picked the same way (`defaults/Profile.lua`). `modules/Poison.lua`
reads the model's `kind` and never asks which client it is on (clients-§3's per-client table, not a
client branch). WoW Forever's `hands` model picks a family per weapon hand and writes the Weapon
Enchant body; Retail's `spells` model casts the first wanted poison whose buff is missing, reading
auras out of combat only and through `pcall` and `KCM.Compat.IsSecret`. A non-rogue's macro is the
empty-state line on both: there is no class gate.

**Seed data is two lists per file** (clients-§5). Each `defaults/Defaults_*.lua` hands a
`{ retail = …, forever = … }` pair to `KCM.PerClient` (`core/Compat.lua`), which answers the running
client's list once at load; nothing that reads `KCM.SEED` asks which client it is on. Forever's item
lists seed the **top tier per ~10-level band** (per stat, school or weapon kind), built from Forever's
own DB2 and offline stores (owner ruling 2026-11-27, issue #46, which lifted the 2026-11-08 "empty by
decision" ruling; [defaults/README.md](../defaults/README.md#wow-forevers-lists)); the bag scan finds
every other tier, and the POISON lists ship every rank of vanilla's five families (issue #47). Its
`STAT_PRIORITY` is its own since issue #48: a ranked order for each of the nine classes (one spec
each, ids 1482–1491), with the rationale per class in the file's header; an unseeded spec ranks by
its class's primary stat alone. The Healthstone whitelist in `core/Classifier.lua` (`HEALTHSTONE_IDS`) is one list
per client: Retail's two stones, and every vanilla rank on Forever. The Ranker's healthstone preference
follows (`modules/Ranker.lua`, `HEALTHSTONE_PREFERENCE`): Retail's modern-over-legacy table names
5512, which is vanilla's Minor rank, so Forever has none and its ranks sort by ilvl alone.

**Per-client tables in the Classifier.** `core/Classifier.lua` picks two subclass lists the same way:
the subclasses that read as a Potion (Retail: 1; Forever: 1 and Draught 13) and the ones that are a
weapon enchant on their own (Retail: none; Forever: ItemenhancementTemporary 15 only, since Forever
reports Item Enhancement 6 as "Permanent", the Light Armor Kit in the owner's dump of 2026-11-08). A third table, `WEAPON_ENHANCE_RULES`, holds WPN_ENCH's two Forever rules: the subclass-8 stones and oils match through their own tooltip flag (`isVanillaWeaponEnhance`, poisons left out), and subclass 6 never matches, even with Retail's "your … weapon" flag set (the Steel Weapon Chain, 6041). Retail's table is empty. Retail's lists are exactly what it matched before the port. Vanilla's tooltip wording is read
into fields only the Forever paths use ([forever-quirks.md](./forever-quirks.md#wow-forevers-consumable-subclasses)).

The headless suite runs under both kit profiles (clients-§6). A case that pins Retail's content runs
as Retail under both (`h.retailTest`), `tests/test_forever.lua` pins each client's set on both,
`tests/test_statpriority.lua` pins each client's stat priority (shape, seeds, scoring, parser, page, verbs), and the
kit's `test_client_globals` suite checks the tracked source against both clients' API sets.

## Settings Schema

Two layers, and it is worth keeping them apart.

**Persisted state** is an AceDB profile under the `ConsumableMasterDB` SavedVariable (declared with `ConsumableMasterPerfDB` on the TOC's `## SavedVariables` line, and, for one release after CM-8, the retired `ConsumableMasterProbeDB` the seed probe's one-time migration reads), seeded from the `dbDefaults` tree in `defaults/Profile.lua`, which is the single declaration site for every shipped default (`savedvariables-§2`). `core/Database.lua` owns the version (`D.CURRENT_SCHEMA = 7`) and the migration steps. Field semantics, the composite bucket shape, the opaque-numeric ID convention and the discovered-set GC are documented in full in [schema.md](./schema.md) — this section does not duplicate them.

**Declared rows** are `KCM.Settings.Schema`, an ordered array published by `settings/Panel.lua` and appended to by the page files — **101** rows on Retail (**99** on WoW Forever), counted by the page they sit on: 75 of them `macroBar.*` rows on the Macro Bar page, 15 on the General page (its 7 composed Master controls rows, `options-ui-§15`, which is where the 76th `macroBar.`-prefixed path, `macroBar.locked`, is counted, and the 8 `skin.*` rows behind its Skin tab), 10 on the Macros page on Retail (8 on WoW Forever, which has no `categories.BATTLE_REZ.mouseover` and declares two poison rows instead of three) and 1 on the Stat Priority page. The eight `skin.*` rows are `skipRender`: the library's Skin tab draws seven of them (the Font outline's `skin.outline` since LibKa0s v1.82.0), and nothing draws `skin.pickerSeen` ([Skins](#skins)). Most are scalars. Nine whole-value rows of type `order` or `map` (twelve on Retail, with the Poison tab's `lethal` and `nonLethal` orders and its `enabled` map), plus one bool, `mouseover`, are described below. `settings/Panel.lua` itself declares none: a row is either written out in a page file or emitted by a LibKa0s composer and spliced in by `Helpers.RegisterRows`, which is also why the count is no longer greppable and is read off `#KCM.Settings.Schema`. Each row is `{ path = …, type = …, … }`, and one row is simultaneously three things: the widget on its settings page (its `group` is also the tab it lands on, so the array's order is the strip's order), the `/cm list|get|set|reset <path>` CLI entry (`settings/Slash.lua` hands the whole array to LibKa0s-Slash-1.0 as `allRows`), and the type rule the one write seam applies on write, `LibKa0s-Schema-1.0`'s pipeline ([schema.md](./schema.md#the-write-seam)).

```lua
#KCM.Settings.Schema
```

reports **101 rows** on Retail and **99** on WoW Forever: 75 `macroBar.*` rows in `settings/MacroBar.lua`, the 7 composed Master controls rows and the 8 `skin.*` rows in `settings/General.lua`, 7 generated by `settings/Category.lua` on Retail (6 on Forever, without `categories.BATTLE_REZ.mouseover`), the Poison tab's 3 (Retail: `lethal`, `nonLethal`, `enabled`) or 2 (Forever: `mainHand`, `offHand`) in `settings/CategoryPoison.lua`, and 1 in `settings/StatPriority.lua`. It is read off the live array rather than grepped, because a composed block declares its rows from one call and `grep -c '^\s*path\s*='` now under-counts by every row a composer emits.

Two things are deliberately *not* schema rows. `KCM.State.debug` — the session LOGGING flag — is never persisted, so it has no path to declare; the Master controls tab's `Debug console` row is a different thing, the console WINDOW's visibility, and it declares the session path `state.debugConsole`, whose store is the row's own `get` / `set` (`settings/General.lua`). The per-category item lists are a collection no row shape describes: they are the structural registry (below), which is also why `/cm resetall` stays host-owned rather than adopting the library's `Sl:CliResetAll` (closed issue [LIBKA0S-12](https://github.com/tusharsaxena/ConsumableMaster/issues/27)). The per-spec stat priorities used to be the same kind of exception, and `architecture-§5` treats them differently. They are a preference, and a preference with no row is a missing row. Since 2026-09-12 they are one whole-value row, `statPriority` (below).

### Structural registry: the per-category item lists

This addon holds **one** structural registry (`architecture-§5`). The player adds and removes its members at runtime, `dbDefaults` ships it empty (`defaults/Profile.lua`, the `categories` table), and no schema row names a member.

The sets pass all three of the rule's tests, and "id sets" is one of the rule's own examples. The standard's v2.43.0 changelog entry (`standards/CHANGELOG.md` since v2.77.0 moved the history out of `STANDARDS.md`) agrees. It lists ConsumableMaster among the seven addons that hold a registry, with `Selector` as the writer and a migration runner that has no step touching these sets. It also named this addon as one of the two that v2.43.0 did not make compliant, because three resets cleared the buckets themselves. Since 2026-09-12 those resets go through `Selector` ([#34](https://github.com/tusharsaxena/ConsumableMaster/issues/34)). The registry is compliant and needs no register row.

- **Storage keys.** `profile.categories[catKey].added` and `.blocked` (sets of opaque ids), plus their order bookkeeping `.pins` (`{ itemID, position }`). These sit on the bucket itself for a single category, and under `profile.categories[catKey].bySpec[specKey]` for the spec-aware ones (`STAT_FOOD`, `CMBT_POT`, `FLASK`, `WPN_ENCH` on both clients, and `ELIXIR` and `SCROLL` on WoW Forever). `.discovered` (`[id] = unixTimestamp`) is in the same bucket. It is membership the addon adds from the bag scan, not membership the player chooses, and only the two `Selector` functions named below write it.
- **Writer.** `modules/Selector.lua`: `AddItem`, `Block`, and `MoveTo` / `MoveUp` / `MoveDown` over `moveBy` for membership and pins; the two registry reset verbs `ResetBucket` (one category, or one spec's bucket) and `ResetAllBuckets` (every bucket, spec buckets included), which clear `added` / `blocked` / `pins` and keep `.discovered`; plus `MarkDiscovered` and `SweepStaleDiscovered` for `.discovered`. The Macros pages (`settings/Category.lua`), the `/cm priority` verbs (`core/SlashCommands.lua`) and **Reset all priorities…** (`settings/General.lua`) call these. `GetBucket` lazily creates an empty spec bucket on first read; that is a traversal accessor, not a writer.
- **Load pass.** `KCM.Database.RunMigrations` (`core/Database.lua`, `D.RunMigrations`), called from `KCM:OnInitialize` (`core/ConsumableMaster.lua`) and from the three AceDB profile callbacks that `KCM.RegisterProfileCallbacks` installs (`core/ConsumableMaster.lua`). It has no `categories` step today: AceDB's merge of `dbDefaults` is what seeds the empty buckets.

**Selector is the only runtime writer.** `architecture-§5` makes a registry reset a writer operation, and all three reset doors call the writer: `/cm priority <cat> reset` calls `Selector.ResetBucket` (`core/SlashCommands.lua`, `priorityReset`), the Macros page's per-category reset popup calls it for the viewed spec (`settings/Category.lua`, `resetSingleCategory`), and **Reset all priorities…** calls `Selector.ResetAllBuckets` (`settings/General.lua`, `doResetAllPriorities`). Until 2026-09-12 each of the three cleared the buckets itself, which spread registry writes across three runtime modules. anti-patterns #78 names that as a code finding. It was tracked in [#34](https://github.com/tusharsaxena/ConsumableMaster/issues/34) and is closed. `tests/test_selector.lua` now fails if any file other than `modules/Selector.lua` assigns a bucket's `added`, `blocked` or `pins`. Reset all priorities also clears `statPriority`. That write is a setting, not registry membership, and it goes through the schema helper like the other `statPriority` writers (below).

### Whole-value rows: stat priority, the composite sections, the slot order and visibility

None of these is a registry, because the player never adds or removes a member. Each is a preference or a list over a fixed set of shipped keys, so `architecture-§5` wants each one as a row. Since 2026-09-12 each is one ([#35](https://github.com/tusharsaxena/ConsumableMaster/issues/35)). A writer builds the whole value and hands it to `KCM.Schema:Set`, or to `KCM.Schema:SetMany` for a batch. The helper validates it, normalizes it, stores it and logs it at one path.

- `statPriority` (type `map`, declared in `settings/StatPriority.lua`): every spec's override in one map keyed by spec. Its normalizer keeps a `<classID>_<specID>` key, a real primary and the secondaries deduplicated on Retail, or a cleaned `ranked` list on WoW Forever, which is exactly what `SpecHelper.GetStatPriority` reads. The writers are `/cm stat primary|secondary|reset` (`/cm stat order|reset` on Forever), the Stat Priority page's list, dropdown and Defaults, and Reset all priorities. Each builds the map with `SpecHelper.WithStatPriority`. `/cm get|list|reset` reach the row. `/cm set` refuses it and names `/cm stat`.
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
- **The seed probe's store.** Storage key: `db.global.probe` (`schemaVersion`, `items`, `lastAuctionScan`), account-wide and never in a profile, so a profile copy, reset or switch never touches it (`slash-commands-§2`; CM-8 moved it there from its own `ConsumableMasterProbeDB` global, and `SP.MigrateLegacy` carries an old store across once, on load). It is recorded data: item records captured from the live client to build the seed lists. **Owner:** `core/SeedProbeStore.lua`. **Writers:** `SP.InitStore` runs the one-time migration and `SP.Store` builds it (from `KCM:OnInitialize` and on first use); `SP.Capture` and `SP.MergeSource` write a record, reached from `/cm probe seed mouseover`, `vendor` and `auction` (`core/SeedProbe.lua`; the auction source's data key stays `auctionhouse`); the auction-house scan stamps `lastAuctionScan`; `/cm probe seed purge` empties `items` and keeps `lastAuctionScan`. `/cm set` cannot reach it. The record shape is [seed-probe.md](./seed-probe.md).

The Macro Bar page's **Defaults** button (`doResetPage`, `settings/MacroBar.lua`) writes every row on that page back to its default through `Helpers.SetManyAndRefresh`, the helper's batch form (`settings/Panel.lua`, published as `KCM.Schema:SetMany`). Each row is validated and written through `Helpers.Set`. The batch passes `opts.bulk`, so the whole reset logs one `[Set] reset Macro Bar page: N rows` line and no row logs its own (`debug-logging-§10`). N is the rows whose value actually changed, so a page already at its defaults logs `0 rows`. The whole batch then re-applies the bar once and rebuilds the page once. `macroBar.locked` is the General page's row, so the button leaves it standing. Until 2026-09-12 the button replaced the whole `macroBar` table instead, which broke the schema-row MUST. That was [#36](https://github.com/tusharsaxena/ConsumableMaster/issues/36).

## Message Bus

Cross-module control flow that crosses feature boundaries travels over the closed bus (`core/Bus.lua`), never by reaching into another module's tables. Pure-function queries (MacroManager asking Selector/Ranker/Classifier for data) stay direct synchronous calls — they are data reads, not control flow.

`KCM.bus` is an AceEvent-embed, the publisher. **Every receiver owns its own target** via `KCM.NewBusTarget()`; two subscriptions never share one table. Since v1.55.0 the stand-down record behind those targets is `LibKa0s-Bus-1.0`'s: `core/Bus.lua` builds one record (`KCM.busRecord = Bus:New{ name, isDown = KCM.IsStoodDown }`), every target `NewBusTarget` hands out is tracked by it, and `KCM.NewBusTarget(subscribe)` keeps its optional subscribe function as a shim that runs once on the new target. `KCM.MSG` names each message, and is built by the major's `Catalog`, which validates the `Ka0s_ConsumableMaster_<Event>` names at load and answers a strict table: reading an undeclared key raises. With the major absent `core/Bus.lua` takes the untracked-target stub (`options-ui-§1`): private targets, no record, and `KCM.MSG` is the plain table.

| `KCM.MSG.*` | Wire name | Direction | Purpose |
|-------------|-----------|-----------|---------|
| `RECOMPUTE` | `Ka0s_ConsumableMaster_Recompute` | event / UI layer → pipeline | Request a pick recompute. The pipeline owns the **only** subscription (registered at load in `Bus.lua`) and forwards to `Pipeline.RequestRecompute`, which coalesces to one pass per frame. Carries an optional `reason` string. |
| `PANEL_REFRESH` | `Ka0s_ConsumableMaster_PanelRefresh` | pipeline → options panel | The pipeline finished a pass; any open settings page does a debounced rebuild against the new picks. Receiver: `settings/OptionsShim.lua`. |
| `SPEC_CHANGED` | `Ka0s_ConsumableMaster_SpecChanged` | spec change → options panel | Active spec changed; the Stat Priority page retracks to the new spec when auto-tracking. Receiver: `settings/OptionsShim.lua`. |
| `MACROBAR_REFRESH` | `Ka0s_ConsumableMaster_MacroBarRefresh` | pipeline → macro bar | The pipeline finished a pass; the optional macro bar repaints slot icons + counts. Undebounced (unlike `PANEL_REFRESH`) because a live on-screen bar should track the macro it just rewrote. |
| `PROFILE_CHANGED` | `Ka0s_ConsumableMaster_ProfileChanged` | profile handler → macro bar, options panel, Profiles page | AceDB switched, copied or reset the profile. Sender: the one reaction `KCM.RegisterProfileCallbacks` installs, after its resync. Payload: `reason` (`profile_changed` / `profile_copied` / `profile_reset`). Consumers: `modules/MacroBar.lua` runs `MacroBar.Update()`, the whole re-apply a repaint does not do; `settings/OptionsShim.lua` runs an immediate `KCM.Options.Refresh()`; `settings/Profiles.lua` redraws its AceConfigDialog tree. Each on its own target. [profiles.md](./profiles.md) |

A skin change rides no message. The surfaces that rebuild on one subscribe to `KCM.Skin.OnLooksChanged` instead: the macro bar (`MacroBar.Update`) and the Profiles page ([Skins](#skins)).

## Slash Commands

`/cm` and `/consumablemaster` both reach one dispatcher: the LibKa0s-Slash-1.0 instance built in `settings/Slash.lua`. Its input is the `COMMANDS` table in `settings/Slash.lua`, published as `KCM.COMMANDS` so there is one source of truth for the verb set (`slash-commands-§4`). Nothing in the addon reads that table directly — the About page renders its rows through `KCM.SlashCommands.GetLandingRows()` (`settings/Slash.lua`), which delegates to the library instance built from the same table — so `KCM.COMMANDS` is the identity handle the harness asserts against.

Twenty-five verbs are declared, in this order: `help`, `config`, `skin`, `version`, `enable`, `disable`, `perf`, `debug`, `diagnostics`, `resync`, `rewritemacros`, `reset`, `resetall`, `list`, `get`, `set`, `profile`, `bar`, `lock`, `unlock`, `priority`, `stat`, `aio`, `dump`, `probe`. Six of them carry a subcommand tree of their own (`priority`, `stat`, `aio`, `bar`, `dump`, `probe`). The verb *bodies* live in `core/SlashCommands.lua`, the `/cm dump` targets in `core/SlashDump.lua`, and the seed probe's `/cm probe seed` subcommands in `core/SeedProbe.lua` ([seed-probe.md](./seed-probe.md)); `settings/Slash.lua` holds only the table and the dispatcher wiring. The user-facing description of each verb is the help index `/cm help` prints, built from that same table. A bare `/cm` runs `config` instead and opens the settings panel on its About landing page (`slash-commands-§4`, LibKa0s-Slash-1.0 minor 11); the README deliberately no longer restates it (`documentation-§1` item 7).

**The slash surface is UNCHANGED while the addon is disabled** (`slash-commands-§2`, `slash-commands-§7`). Every reserved verb answers — `help`, `config`, `version`, `enable`, `disable`, `debug`, `perf`, `diagnostics`, `get`, `set`, `list`, `reset`, `resetall` — and the bare `/cm` opens the settings panel, because the dispatcher and the settings registration are **setup, not features**. **Ten of the twenty-five refuse**: `skin`, `resync`, `rewritemacros`, `bar`, `lock`, `unlock`, `priority`, `stat`, `aio` and `probe` answer on one tagged line naming `/cm enable` and do nothing else, which is `slash-commands-§2`'s SHOULD and the only refusal in the disabled state. The gate is the dispatcher library's (`LibKa0s-Slash-1.0` minor 13); the host's half is three descriptor fields — `isEnabled`, `brandName` and `liveVerbs`, the last of which **widens** the library's thirteen by this addon's read-only `dump` and by `profile` (a switch into an enabled profile is a way back on), and must never narrow them. The reasoning, the `dump` judgment call and what the degraded arm does are in [slash-dispatch.md](./slash-dispatch.md); the stand-down itself is [below](#the-disabled-state-is-total).

The verb table, the six sub-command tables and their three handler arities, the case-preserving parse, the overridden usage strings and the degraded arm are in [slash-dispatch.md](./slash-dispatch.md).

**Chat or console: what a verb's output is.** The owner's ruling of 2026-11-08, since built collection-wide as LibKa0s's `D:Report` (LibKa0s#79). **Chat** (`KCM.Say`) carries acknowledgments and short answers, refusals and errors (combat, unknown verb, usage lines, disabled, library missing), the help index and sub-command help, and `/cm list`. **The debug console** carries every **report**, a multi-line read-out the player asks for to inspect or share: every `/cm dump <target>`, `/cm priority <cat> list`, `/cm aio <key> list` and `/cm probe seed status`, through one seam, `KCM.DebugLog.Report(tag, title, fn)` (`core/DebugLogSetup.lua`). A report is written with the console's ungated append whether or not logging is on, the console is revealed if it is hidden, and chat gets exactly one pointer line (`dump bags: 23 lines written to the debug console. Use Copy to share it.`). A usage or refusal line inside a report verb stays in chat and writes no report. Without LibKa0s a report prints to chat as before, with no pointer. `/cm diagnostics` already wrote to the console through the library and is unchanged. Since AD-79-CM (LibKa0s#79) the seam is a one-line forwarder onto the library's `D:Report`, which this addon's own body was the reference for, and the dumps' table serializer is `D:Serialize` (`KCM.DebugLog.Serialize`); no caller changed. Detail: [debug.md](./debug.md#reports-chat-or-console).

## Event Subscriptions

Every client event this addon listens to is declared in one place — the `KCM.EVENTS` list of `{ event, handler }` pairs in `core/ConsumableMaster.lua` — and registered by `KCM:OnEnable`, which walks it through AceEvent. Each registration goes through `KCM.SafeRegisterEvent` (`LibKa0s-Core-1.0`'s `SafeRegisterEvent`, bound in `core/CoreSetup.lua`; the degraded stub keeps its one-rung `pcall` body), so a name the client refuses is appended once to `KCM.RejectedEvents` and skipped instead of raising and leaving every later event unregistered (events-frames-taint-§1). The stand-down's combat re-arm of `PLAYER_REGEN_ENABLED` (`core/LifecycleSetup.lua`) and the settings bootstrap frame (`settings/Panel.lua`) go through the same helper with the same list. A player reaches the list two ways: `/cm dump events` prints each `KCM.EVENTS` name as `registered`, `rejected` or `off`, and the `[Init]` debug summary ends `, rejected events: …` when the list is non-empty ([midnight-quirks.md](./midnight-quirks.md#learned_spell_in_tab-removed-in-retail)). No module body subscribes on its own, so the whole surface is readable at a glance. That single list is also what the stand-down tears down and what the stand-up rebuilds: `standDown` drops the lot with `KCM:UnregisterAllEvents()` and `standUp` **calls** `OnEnable` rather than copying its list, so the two can never name different sets ([the disabled state](#the-disabled-state-is-total)). `standUp` then runs login's discovery pass and stale sweep, `KCM.Pipeline.DiscoverAndSweep("stand_up")`, before its recompute: `PLAYER_ENTERING_WORLD` does not fire again on a re-enable, and a consumable looted while the addon was down has to be a candidate on the way back up, not at the next `BAG_UPDATE_DELAYED`. `OnEnable` itself refuses to run while a hold is taken, so a player who logs in with the addon off registers nothing at all.

| Event | Handler | Purpose |
|---|---|---|
| `PLAYER_ENTERING_WORLD` | `OnPlayerEnteringWorld` | Login and `/reload`: auto-discovery, then the discovered-set sweep (the two are `discoverAndSweep`, which the stand-up shares), then the first recompute, then `MacroBar.Update()` — in that order, because each step feeds the next. On the session's first entry only, it also lights the first-run skin picker's two-second fuse ([Skins](#skins)) |
| `BAG_UPDATE_DELAYED` | `OnBagUpdateDelayed` | Bag contents moved; re-run discovery and request a coalesced recompute |
| `PLAYER_SPECIALIZATION_CHANGED` | `OnSpecChanged` | The player's own respec only (a groupmate's `unit` returns early; a nil unit passes): re-run discovery so the new spec's per-spec buckets see what is already in bags, recompute the spec-aware picks and publish `SPEC_CHANGED` for the Stat Priority page |
| `PLAYER_REGEN_ENABLED` | `OnRegenEnabled` | Combat ended: flush MacroManager's pending macro writes and the macro bar's deferred build / relayout / restyle. A settings-category registration parked in combat is `LibKa0s-Options-1.0`'s to replay, on its own frame |
| `GET_ITEM_INFO_RECEIVED` | `OnItemInfoReceived` | Item metadata arrived: invalidate that item's cache entry, then a full recompute only if it is a bag item — everything else takes the debounced `PANEL_REFRESH` path instead |
| `LEARNED_SPELL_IN_SKILL_LINE` | `OnLearnedSpell` | A spell-backed candidate became known after the spell book hydrated; recompute |
| `PLAYER_EQUIPMENT_CHANGED` | `OnEquipmentChanged` | Recompute on main-hand (16) / off-hand (17) swaps only — the per-hand `WPN_ENCH` pick; every other slot is a no-op |
| `SPELL_UPDATE_COOLDOWN` | `OnCooldownUpdate` | Repaint macro-bar and flyout cooldown swipes. Bar-only, with an early-out when the bar is disabled |
| `BAG_UPDATE_COOLDOWN` | `OnCooldownUpdate` | The same repaint, from the item-cooldown side |
| `MERCHANT_SHOW` / `MERCHANT_CLOSED` | `OnProbeEvent` | The seed probe's merchant-open flag (`core/SeedProbe.lua`), which `/cm probe seed vendor` checks. One assignment per event; nothing else runs |
| `AUCTION_HOUSE_SHOW` / `AUCTION_HOUSE_CLOSED` | `OnProbeEvent` | The seed probe's auction-house-open flag. `AUCTION_HOUSE_SHOW` also starts an armed `/cm probe seed auction` scan, and `AUCTION_HOUSE_CLOSED` ends one in flight |
| `UNIT_AURA` (Retail rogues only, on a player-only unit-filter frame, not `KCM.EVENTS`) | `OnUnitAura` | The player's own auras moved: rebuild Retail's poison macro when its next cast changed (`KCM.Poison.AuraChanged`, out of combat only). Through AceEvent it had no unit filter, so every unit's aura change entered Lua for every class (review F-001); the filter frame stops that in the client |
| `TRAIT_CONFIG_UPDATED` (Retail only) | `OnTalentsChanged` | A talent loadout was saved: recompute, since Dragon-Tempered Blades and the talented poisons change what the poison macro may cast |
| `ADDON_RESTRICTION_STATE_CHANGED` | `OnRestrictionChanged` | A non-combat addon restriction lifted (an encounter, a key or a match ended; type `0`, combat, is left to `PLAYER_REGEN_ENABLED`): `MacroManager.MarkAllStale` owes every macro one write, then a coalesced recompute writes them, identical bodies included. The write is what makes the client re-resolve a `#showtooltip` icon, which a `/reload` or relog mid-key left blank on the action bar until the next `/reload` |

Internal control flow that crosses a feature boundary does **not** ride a client event — it rides the closed bus above.

Two client events are registered outside `KCM.EVENTS`, and only while they are owed: a first-run skin picker started in combat holds for `PLAYER_REGEN_ENABLED` on a one-shot bus target of `core/SkinSetup.lua`'s, released the moment it fires and by the stand-down ([Skins](#skins)); and a seed-probe auction-house scan registers `REPLICATE_ITEM_LIST_UPDATE` on `KCM` through `KCM.SafeRegisterEvent` while it waits for its list, and drops it when the list arrives, at the timeout, when the auction house closes, on `/cm probe seed purge` and at the stand-down ([seed-probe.md](./seed-probe.md)).

## The disabled state is total

**Disabled means the addon is not running** (`slash-commands-§7`). Not hidden, not quiet, not skipping a repaint — not running. A player who unticks *Enable Consumable Master* has asked for the same outcome they would get by unticking the addon in Blizzard's own AddOns list, minus the `/reload`.

**What it used to be, because the shape is worth naming.** Through 1.6.2 `db.profile.enabled` had exactly **one** consumer in the whole addon: `macrosEnabled()` in `core/ConsumableMaster.lua`, read once per recompute to skip the macro write pass. No bus message, no module teardown, no visibility publish. Nine game events stayed registered, four bus subscriptions stayed live, the macro bar stayed on screen with its fade tick running, and `/cm disable` did not take the bar down at all. That is a **draw gate**, and it is anti-pattern #85: the addon had not stopped watching, it had stopped reacting, and it went on paying the dispatch on every `BAG_UPDATE_COOLDOWN` in a fight.

**One latch, two named holds.** `core/LifecycleSetup.lua` builds the addon's single `LibKa0s-Lifecycle-1.0` instance, second in the TOC so `core/PerfSetup.lua` can take it as `descriptor.lifecycle`. The holds are `disabled`, taken from the stored `enabled` path, and `perf`, taken by the capture harness for Experiment B. The addon is **stood down whenever at least one hold is taken and stood up only when the last one is released** — there is no `StandUp()` to call, and releasing one hold cannot resurrect an addon the other still holds down. That is the case a boolean could not represent: a player can disable the addon *during* a suspended arm, and a `resume` that stood it up would bring it back to life under them.

**It is NOT a second teardown path.** `suspend` / `resume` used to live in `core/PerfSetup.lua` and are `standDown` / `standUp` now, in one place, reached by both arms. Two mechanisms that both mean "be inert" diverge on the first module added after the second was written.

| On the way DOWN | Where |
|---|---|
| Every registration on a bus target, actually unregistered | `KCM.Bus.StandDown()` — the `LibKa0s-Bus-1.0` record tracks every target `KCM.NewBusTarget` hands out, with or without a subscribe function, and takes its messages and events down; `KCM.Bus.StandUp()` replays the record as it is **now**, and a registration made while down goes live only then. A bare `StandUp` while a hold is still taken is refused (`core/Bus.lua`) |
| Every client event, actually unregistered | `KCM:UnregisterAllEvents()` — `KCM:OnEnable`'s list is **called**, never copied |
| Every one-shot timer, canceled | `KCM.CancelTimers()` (`core/Namespace.lua`): the recompute coalescer, the first-run skin picker's fuse, the skin notice's combat retry, the seed probe's next step, the settings panel's refresh debounce and the Add-by-ID box's next-frame refreshes all arm through `KCM.After` on `C_Timer.NewTimer`, which keeps the live handles. A closure that would find nothing to do is still a survivor (`slash-commands-§7`, "whatever its body checks"), so none is left to fire; each site's cancel hook clears its own armed flag (`_recomputeScheduled`, `O._refreshArmed`, the notice's wait) so it arms afresh. `KCM._recomputePending` is cleared too. Pinned by `tests/test_disabled.lua` case 4b, a census over the kit's recording `C_Timer` |
| The bar hidden **at the source**, its fade `OnUpdate` cleared, its secure visibility driver unregistered and every flyout's `kcmCombat` attribute driver unregistered | `MacroBarModel.IsEnabled()` answers false while the latch is down, so `MB.Update` takes its own disable path, which calls `MacroBarFlyout.StandDown()`; the enable path re-arms the same flyout frames through `MacroBarFlyout.StandUp()`. Hiding imperatively would last until the next combat transition or settings change re-showed it |
| The first-run skin picker taken down unmarked, with a held combat start and its regen target dropped | `KCM.HideSkinPicker`, first in `standDown` (`core/LifecycleSetup.lua`), so the picker comes back on the next login the addon stands up for |
| Secure work held pending in combat | `standDown` re-registers **`PLAYER_REGEN_ENABLED`** — the one registration a disabled addon keeps — and `KCM:OnRegenEnabled` finishes the bar and drops it the moment it fires |

| What SURVIVES, because it is SETUP | |
|---|---|
| The chat command, the dispatcher and `KCM.COMMANDS` | Without them `/cm enable` does not exist and the switch only goes one way |
| The settings-category registration, including one parked in combat (LibKa0s-Options-1.0 replays it on its own frame, whatever the stand-down state), and the panel body | The *Enable Consumable Master* checkbox is live there in either state |
| The AceDB handle, the single write seam, and the `OnProfileChanged` / `OnProfileCopied` / `OnProfileReset` callbacks | A profile switch can flip `enabled` with no verb and no checkbox touched, so the addon **re-evaluates** the latch in its one profile reaction before anything else in that handler runs |
| The launcher's registration | The button stays on the minimap; `minimap.hide` is a display preference and says nothing about whether the addon is running |
| The skin owner's registration with `LibKa0s-Skin-1.0`, its recorded frames and its `OnLooksChanged` listeners | A skin picked on the Skin tab while the addon is off is stored and worn, and the bar wears it when it stands up |

**The panel hydrates its own item rows while stood down** (owner ruling of 2026-11-27, [#40](https://github.com/tusharsaxena/ConsumableMaster/issues/40)). Both of the running addon's hydration triggers go down with it — `GET_ITEM_INFO_RECEIVED` with `UnregisterAllEvents`, and the options bus target's `PANEL_REFRESH` subscription with `KCM.Bus.StandDown` — so before #40 a panel opened in a fresh session showed `[Loading]` for every uncached row until re-enable. Now the row's `[Loading]` fallback (`modules/KCMItemRow.lua`) calls `KCM.HydrateItem` (`core/ItemSetup.lua`), which, **only while `KCM.IsStoodDown()`**, makes one `LibKa0s-Item-1.0` `LoadItem` per uncached id per session: a `C_Item.RequestLoadItemDataByID` and a `C_Timer` one-shot whose callback asks for the panel's debounced repaint (`KCM.Options.RequestRefresh`). It registers **no event and no message**, so the registration set stays empty and the stand-down stays total (`tests/test_disabled.lua`, case 11). While the addon runs it does nothing, because the tuned `GET_ITEM_INFO_RECEIVED` path owns hydration then and a second request path beside it would duplicate it. `slash-commands-§7` still lists *a settings panel's subscription to its own refresh message* as "Recorded, not ruled"; this addon keeps the reading it had (the subscription is the pipeline's route into the panel, and it stands down), and the ruling makes that reading cost the player nothing.

**Standing up rebuilds from current state**, never from a snapshot taken on the way down: the whole schema CLI answers while disabled, so a setting really can change in between.

**The launcher's clicks** follow `launcher-§2` (the standard's v2.67.0, drawn by `LibKa0s-Launcher-1.0` minor 4): the left click opens the settings panel in either state, and the right click opens the options menu — **Enabled** (`/cm enable|disable`'s handler, `Verbs.SetEnabled`) and **Locked** (`/cm lock|unlock`'s, `Verbs.RunLock`), the two entries the standard's `ADDONS.md` records for this addon. While disabled the library grays **Locked** with `enable the addon first` and a click on it reaches no handler and writes no SavedVariables; **Enabled** stays live, so the menu is one of the routes back on. **Its tooltip keeps drawing while disabled** (`launcher-§1`, minor 3's block, drawn from the descriptor): `Enabled: No`, `Locked: Yes|No`, and the same two fixed hints, `Left-click: Open settings` and `Right-click: Options menu`; [settings-panel.md → the Minimap button row](./settings-panel.md#the-minimap-button-row--shown-says-one-thing-the-store-says-the-other) has the full shape.

`tests/test_disabled.lua` is the conformance suite `slash-commands-§7` requires. It asserts on the **registration set** through the kit's recording mock, never on a handler's return value — a suite that asserts "the handler returned early" certifies the draw gate it exists to catch.

## Taint Notes

The addon's protected surface is small and deliberately fenced.

- **`modules/MacroManager.lua` is the only caller of the protected macro writers.** `CreateMacro` and `EditMacro` (both in `doEdit`) appear nowhere else in the tree, and `DeleteMacro` is never called at all. Every engine module the pipeline calls — Selector, Ranker, Classifier, BagScanner, TooltipCache, SpecHelper — is pure, so a recompute can run mid-combat without touching a protected API.
- **The macro bar owns the only protected frames.** Slots and flyout entries are secure buttons: creating, anchoring, showing or hiding them is combat-forbidden. Everything funnels through `MacroBar.Update()`, which defers to `PLAYER_REGEN_ENABLED`. Combat-conditional visibility goes to `RegisterStateDriver`, flyout hover to `_onenter` / `_onleave` snippets, and combat state reaches those snippets via `RegisterAttributeDriver` — the decisions happen inside the secure environment rather than in tainted Lua. A slot's `macro` attribute is stamped once at creation and never rewritten.
- **Restricted (secret) values are tested before they are touched.** Midnight wraps combat-restricted data — cooldown start/duration among it — in opaque values that raise on comparison or arithmetic. Any gate over client data asks `KCM.Compat.IsSecret` first, and `core/MacroDisplay.lua` hands the opaque `C_DurationUtil` object straight back to the client rather than unpacking it ([midnight-quirks.md](./midnight-quirks.md#secret-values)).
- **Options registration is deferred in combat; opening is refused outright.** Both are `LibKa0s-Options-1.0`'s. `Settings.RegisterAddOnCategory` is protected, and registering under lockdown taints the Settings window for the rest of the session — so `settings/Panel.lua`'s `registerPanel` hands the whole surface to `UI.CreateOptionsPanel`, which under lockdown registers nothing, parks the request and replays it once on a library-private `PLAYER_REGEN_ENABLED` frame. The replay does not go through the addon, so it runs whatever the stand-down state: a registration parked while the addon is disabled still lands (ConsumableMaster-R-03). Nothing is lost by waiting, because the panel cannot be opened mid-fight anyway: `KCM.Options.Open` (`settings/OptionsShim.lua`) calls `UI.OpenOptionsPanel`, which turns a mid-fight `/cm config` into the library's one `COMBAT_REFUSED` chat line instead of a silent failure, and `Open` answers `false`. The panel's Defaults action (`settings/Panel.lua`'s `Helpers.CreatePanel`) refuses separately and in its own words, because it is declining a reset rather than an open.

## Frame layering

`KCM.Constants.LAYERS` in `core/Constants.lua` is the one layers table (frame-layering-§5); its
header comment states the whole stack, and every strata and level write reads it
(`tests/test_macrobar_layers.lua` pins that). The addon's own tiers are two: the macro bar at
`HUD` (`MEDIUM`), with its slots, drag handle and unlock wash inside it, and the per-slot flyout
at `HUD_POPUP` (`DIALOG`, set once at construction, clamped). Everything above them is Blizzard's
or the library's: the Settings panel at `HIGH`, StaticPopups, the debug console, the perf panel and the
first-run skin picker at `DIALOG`, the copy window at `FULLSCREEN`, menus and the Add-by-ID suggestions at
`FULLSCREEN_DIALOG`, tooltips and the reorder ghost at `TOOLTIP`. The in-slot ladder is in
[macro-bar.md](./macro-bar.md#buttons).

## Tooltip placement

standalone-windows' *Tooltip placement* (v2.113.0, adopted by AD-92-CM, LibKa0s#92) binds every
tooltip of a HUD display. The macro bar is this addon's one HUD display, and every tooltip it
places itself goes through `LibKa0s-Tooltip-1.0`: owned at `ANCHOR_NONE`, placed after `Show` so
the tooltip's real size is read, never at the cursor and never at a corner offset. The addon has
no `ANCHOR_CURSOR`, no cursor-following `OnUpdate` and no chart.

- **A slot and a flyout entry: body, beside the bar's window group.** `MD.SetTooltip(owner,
  macroName, MD.PlaceBody)` (the slot's `OnEnter`) and `MD.SetTooltipForID` (a flyout entry's)
  fill the tooltip, show it, then `MD.PlaceBody` (`core/MacroDisplay.lua`) calls the library's
  `PlaceOr` (Tooltip minor 2, adopted by RV124A-CM at the v1.124.0 re-vendor; its body kind is
  `PlaceBeside`): the tooltip's `TOPLEFT` `TIP_GAP` (2 px) right of the group's right edge, else its
  `TOPRIGHT` `TIP_GAP` left of its left edge, its top level with the hovered element's top, clamped
  on screen; the client's comparison tooltips open further out on the same side. The **window
  group** is the bar plus the drag strip and every open flyout: `buildBar` (`modules/MacroBar.lua`)
  registers the bar with `SetGroup`, its companions re-read on each hover (the strip and
  `FO.Built()`'s flyouts, the shown ones only), so a tooltip never covers an open flyout or the
  strip. No side is forced: a slot is in the main window, so it opens right, else left; an open
  flyout is a companion docked to the bar, so an entry's tooltip prefers the flyout's side of the
  bar's center, away from the bar (body rule 1), and goes outside the group's other edge when that
  side has no room. A **Flyout side** Left flyout opens its entries' tooltips left of it, a Right
  one right of it, and a Top or Bottom one on whichever side of the bar's center its slot sits.
  Until the AD-92-CM review fixes every member was forced right (`prefer = "right"`), on the
  mistaken ground that a flyout stays inside the bar's span. With no room on
  either side the library attaches the tooltip above the element; with the element unreadable,
  `PlaceOr` attaches it centered above the element (`BOTTOM` on its `TOP`, `TIP_GAP` up), and
  `MD.PlaceBody` does the same itself only when no minor-2 copy of the library is loaded. After
  placing, `MD.PlaceBody` calls `FollowGrowth`, so a tooltip the client refills after `Show` (an
  uncached item) is placed again at its new size while its slot or entry owns it, and stays on
  screen. Every `OnLeave` that hides `GameTooltip` (the slot, the flyout entry and the four
  Settings canvas rows) goes through `MD.HideTooltip`, the library's `HideFor`: it hides only a
  tooltip its own element owns, so crossing a slot with **Show tooltips** off leaves another
  frame's tooltip up. Until AD-92-CM both owned the tooltip at `ANCHOR_RIGHT`, on the slot's
  corner, over the next slot. `tests/test_macrobar_tooltips.lua` pins it on the kit's fake screen.
- **The drag strip: chrome, attached above, placed by the library.** The strip is the bar's title
  bar, so its tooltip and its `?`, X and settings marks' are chrome tooltips: centered on the
  strip, `TIP_GAP` above it, below only without room above. The spec hands the widget no
  `tooltipPlace` hook, so `LibKa0s-Widgets-1.0`'s DragHandle places them through `PlaceAttached`
  (WidgetsDragHandleTip minor 1); a mark places by its strip, and an unreadable or secret read places
  above the strip's nearest readable ancestor, the bar, by the same absolute point (minor 3, LibKa0s
  v1.108.0, LibKa0s#99), or hides the tooltip when nothing up the tree reads. `MB.PlaceTooltipBeside` (TP-CM-02), which put them
  beside the strip, is retired. `tests/test_macrobar_chrome.lua` pins it.

**Left where they are, and why.** Each is outside what this rule binds, or the library's to place:

| Tooltip | Placed by | Why it stays |
|---|---|---|
| The Macros page's drag icon (`modules/KCMMacroDragIcon.lua`, `MD.SetTooltip` with no placer, `ANCHOR_RIGHT`) | this addon, on the Settings canvas | *What it does not bind*: a Settings canvas page |
| A priority row's item or spell tooltip on the Macros page (`modules/KCMItemRow.lua`, `ANCHOR_RIGHT`) | this addon, on the Settings canvas | *What it does not bind*: a Settings canvas page |
| A slot row's tick on the Macro Bar page's Buttons tab (`settings/MacroBarSlots.lua`, `ANCHOR_RIGHT`) | this addon, on the Settings canvas | *What it does not bind*: a Settings canvas page |
| A stat row's tick on the Stat Priority page (`settings/StatPriority.lua`, `ANCHOR_RIGHT`) | this addon, on the Settings canvas | *What it does not bind*: a Settings canvas page |
| Every other settings row, tab, nav, picker and score-button tooltip (General, Macro Bar, Appearance, Profiles, the Skin tab, the Ka0sMedia_* pickers, AceConfigDialog's) | `LibKa0s-Options-1.0` and Ace3, on the Settings canvas | *What it does not bind*: settings canvas pages are options-ui's, not this rule's |
| The launcher's right-click options menu | the client's menu system | *What it does not bind*: a client-placed tooltip |
| The broker row on a LibDataBroker display | the display (Titan Panel, ChocolateBar, ...) | *What it does not bind*: an LDB display places its own tooltip |
| The minimap button | `LibKa0s-Launcher-1.0`, `PlaceLauncher` | bound (launcher-§7), but the library's code; the addon fills no tooltip (no `onTooltipShow`) |
| The debug console and its Copy window, the perf panel, the skin picker | the library's own windows | bound, but the library's to place (LibKa0s v1.105.0) |
| An action-bar button holding a `KCM_*` macro | the client (`#showtooltip`) | *What it does not bind*: a Blizzard frame |

The `ANCHOR_RIGHT` sites above are a closed list: `tests/test_macrobar_tooltips.lua`'s guard holds
the addon's own files to no cursor or corner anchor, and to `ANCHOR_RIGHT` only on one allowed
line in each of those four files, once: in `core/MacroDisplay.lua`, which also serves the HUD, that
line is `MD.SetTooltip`'s no-placer branch, so a HUD path owning at `ANCHOR_RIGHT` there is caught.

## Invariants worth not breaking

- **`MacroManager` is the only caller of `CreateMacro` / `EditMacro`.** Selector, Ranker, Classifier, BagScanner, TooltipCache, SpecHelper must all stay pure (no protected APIs) so the pipeline can run in combat without taint.
- **Macros are always identified by name**, never by slot index. `perCharacter=false` puts them in the account-wide pool. The addon never calls `DeleteMacro` on a `KCM_*` macro.
- **Seed lists are data, not code.** Updating a `defaults/Defaults_*.lua` is a zero-migration upgrade — `added`/`discovered`/`blocked` live in SavedVariables and union with the seed at runtime.
- **English-only — tracked deviation** (localization-§4 / anti-pattern #37; see [scope.md](./scope.md)). Classification keys on the locale-independent numeric `classID`/`subClassID` (`core/Classifier.lua`, `core/WeaponSlots.lua`), so category and weapon-affinity detection work on every client, Forever's POISON apart. The remaining English dependency is TooltipCache's tooltip-TEXT parsing (heal/mana/stat magnitudes, the `Augment Rune` marker, weapon-application effect, Forever's poison wording) and the poison family's item-name fallback. One exception, WoW Forever's POISON (issue #47): a poison item is matched by its English tooltip wording (`core/TooltipCache.lua` `parseVanillaPoison`, read by the POISON matcher in `core/Classifier.lua`), and a rank the seed does not name takes its family from its English item name (`modules/Poison.lua` `NAME_FAMILIES` / `P.FamilyOf`). `locales/enUS.lua` is a shell, not localization plumbing; full tooltip localization is a planned future release.
- **Private-namespace publishing pattern:** every file does `local addonName, NS = ...; local KCM = NS; KCM.Foo = KCM.Foo or {}; local F = KCM.Foo`. The `or {}` is load-bearing — another file may have reached `KCM.Foo` first, and overwriting it drops whatever it published. Never let the local shadow the namespace (`local KCM = {}` breaks everything downstream). Public API goes on `F`; helpers stay `local` to the file.
- **Blizzard API churn goes through `core/Compat.lua`.** `KCM.Compat` wraps the spec, spell and item APIs Blizzard keeps renaming (`GetSpecialization*`, `GetSpecializationInfoForClassID`, spell-name lookup, `GetItemInfo`) and the client's `issecretvalue` (`Compat.IsSecret`). Four of those seven are `LibKa0s-Compat-1.0`'s members bound onto the table, and so are the two client helpers, `ClientKey` and `ForClient`, which answer which client is running ([Per-client features](#per-client-features)); the seam is still the only thing callers name. SpecHelper, SlashCommands, MacroManager, MacroDisplay, the Ranker, the tooltip cache, the Classifier, WeaponSlots, KCMItemRow and the settings pages call through `Compat.*` and never the raw global, so a rename is one edit. Any gate over client data a combat restriction could turn secret must ask `IsSecret` *before* comparing ([midnight-quirks.md](./midnight-quirks.md#secret-values)).
- **Reset is centralized, and it is a PROFILE reset plus a session sweep.** `KCM.ResetAllToDefaults(reason)` (`core/ConsumableMaster.lua`) restores every `sessionOnly` schema row to its default and then runs one `db:ResetProfile()` — the same act as AceDBOptions' Reset Profile (`options-ui-§12`), with the row sweep `options-ui-§12` also makes a MUST because a profile reset by construction cannot reach a row whose storage is its own `set()` (`state.debugConsole`, stamped in `settings/General.lua`). It is the only PROFILE reset path; the General page's **Reset all settings** button (the Master controls tab's closing pair, `options-ui-§15`) and `/cm resetall` both raise the one `KCM_CONFIRM_RESET` popup (`core/SlashCommands.lua`), whose `OnAccept` is its only caller, behind the collection's one confirmation wording. The combat refusal (`false, "combat"`, before any write) and the closing `RefreshAllPanels` repaint are inside the function too, so neither door adds anything the other lacks. Don't add a third door, or a second popup. **Reset all priorities…**, on the General page's **Maintenance** tab beside Master controls, is a different and narrower act — every category's added/blocked/pinned items and every spec's stat-priority override, and nothing else — behind its own confirmation (`KCM.ResetAllPriorities`, `settings/General.lua`); the button used to carry that name and run the profile reset. The resync (`afterReset`: invalidate → discover → recompute) is **not** called from there: `OnProfileReset` reaches it through the profile callbacks `KCM.RegisterProfileCallbacks` installs, so it runs on exactly one path — the one a profile *switch* takes too. The same handler logs the act, once: `[Set] reset profile '<name>' to defaults: N rows` (and `[Set] copied profile 'A' → 'B'` for a copy; a switch rewrites no rows and logs `[Profile] switched to '<name>'` instead of a `[Set]` line). On a switch or copy it also forgets the macro fingerprints before the resync, and on all three it ends by publishing `PROFILE_CHANGED`, off which the macro bar re-applies itself whole and every open settings page rebuilds ([profiles.md](./profiles.md)). `ResetAllToDefaults` runs both halves inside `Helpers.MuteSetLog`, so the session sweep's write logs no row and the whole reset is one line (`debug-logging-§10`). The handler also silences any `Helpers.Bulk` bracket open around it (the seam's `ConsumeResetCount` marks the open bracket as a profile reset), so a reset or copy run inside one is still that one line. N is the rows the reset actually changed, counted by the seam's `ResetCounted` before `db:ResetProfile()` replaces the profile. AceDBOptions' own Reset Profile button gives no earlier hook, so its line carries no count. The hand-written reset function it replaced, which named `categories`, `statPriority` and `enabled` and nothing else, is gone with it: a list of profile keys is the shape that quietly stops being true. `/cm reset path` is unrelated — the library's one-row schema reset ([LIBKA0S-12](https://github.com/tusharsaxena/ConsumableMaster/issues/27)), which never touches `categories` or `statPriority` ([schema.md](./schema.md)).
- **All addon chat carries the cyan `[CM]` prefix, and no layer calls `print` directly.** `KCM.PREFIX` (`core/Constants.lua`) is the single source of truth; one-shot chat routes through the secret-safe `KCM.Say(fmt, ...)` seam and gated verbose output through `KCM.Debug(tag, fmt, ...)`. The sole sanctioned raw `print` is the one embedded in generated macro-body `/run print(...)` strings ([scope.md](./scope.md)).
- **Recompute is coalesced.** Callers fire `KCM.MSG.RECOMPUTE` on the bus (or call `Pipeline.RequestRecompute`), never `Pipeline.Recompute` directly — except the rare direct paths (the profile-callback resync, `/cm resync`, `/cm rewritemacros`) where the write should land this tick.
- **Priority-list IDs are opaque numbers with sign semantics.** Positive = itemID, negative = `KCM.ID.AsSpell(spellID)`. Only `MacroManager`, `Ranker.Score`'s spell shortcut, and the UI fork on the sign; every other layer treats them as plain table keys.
- **Score cache lives for one Recompute pass and no longer.** `scoreCache` is created fresh in `Pipeline.Recompute` and threaded through `PickBestForCategory` → `SortCandidates`. The macro bar's out-of-combat `MacroBar.Refresh` builds its own for the one refresh and shares it across every slot's flyout (`MacroBarFlyout.Apply` → `Candidates` → `Selector.ListAvailable`). Tooltip / bag / spec state can shift between events — never cache across passes, and never store a cache on a module. Other non-pipeline callers (Options panel, `/cm dump pick`) pass `nil`.
- **Composite categories never own item buckets.** No `added`/`blocked`/`pins`/`discovered` — composites compose picks from their referenced single categories at recompute time. Sub-categories are locked to their `inCombat` / `outOfCombat` section.
- **Per-hand categories resolve twice from one bucket.** `perHand = true` (today only `WPN_ENCH`) keeps the ordinary spec-aware `bySpec` bucket — there is no per-slot persisted state. The pipeline calls `Selector.PickBestForSlot(catKey, 16, …)` and `(…, 17, …)` against that one list, each filtered to entries whose `tt.weaponAffinity` matches `WeaponSlots.SlotAffinity(slot)` — where a slot answering `"other"` (a weapon that takes no stone) matches `"any"` oils and nothing else. A hand with no weapon, or with nothing matching, is dropped from the macro body rather than falling back to the other hand's pick.
- **Action-bar icon sentinel.** Active body stores `DYNAMIC_ICON = 134400` (`?` fileID); empty body omits `#showtooltip` and stores `MacroManager.EmptyIcon()`: the profile's `emptyMacroIcon` (the Macros page's **Empty macro icon** row, `O.IconChooser` with `fileIdOnly`, IC-CM, LibKa0s v1.124.0) when it is a plain FileDataID, else `DEFAULT_ICON`, the empty icon per client (`KCM.EMPTY_ICON`, `core/Compat.lua`): `7704166` (cooking pot) on Retail, `134328` (`inv_misc_note_02`) on Forever, whose client has no file 7704166. Storing the empty icon on an active body shows it on the bar instead of the picked item's icon.
- **The macro bar owns the only protected frames, and never pokes them in combat.** Slots and flyout entries are secure buttons, so creating, anchoring, showing or hiding them is combat-forbidden. Everything funnels through `MacroBar.Update()`, which defers to `PLAYER_REGEN_ENABLED`; combat-conditional visibility goes to `RegisterStateDriver`, flyout hover to `_onenter`/`_onleave` snippets, and combat state reaches those snippets via `RegisterAttributeDriver` — all of it running in the secure environment instead. A slot's `macro` attribute is stamped once at creation and never rewritten. Every slot and flyout entry registers for `"AnyUp"` **and** sets `useOnKeyDown = false`; drop the attribute and the `ActionButtonUseKeyDown` cvar (on by default) makes Blizzard's handler wait for a press the button never receives, so clicks silently do nothing ([macro-bar.md](./macro-bar.md#buttons)).
- **Debug flag is session-only.** `KCM.State.debug` (`core/State.lua`) is never persisted — a session left with debug on doesn't leak into the next login.
- **No surface types a color.** Every color a frame this addon draws comes from `KCM.Skin` (an owner token where no library token holds the exact pixel), and the kit's typed-value gate fails on a literal color or client texture no category takes, and the switch test on a declared surface that does not change ([Skins](#skins)).

## Timers

`C_Timer` is used rather than AceTimer, through one host helper, `KCM.After` (`core/Namespace.lua`, on `C_Timer.NewTimer`, so a stand-down can cancel every live handle): the pipeline's frame-coalescing (`RequestRecompute`), the options panel's refresh debounce (`O.RequestRefresh`), the first-run skin picker's two-second fuse after the session's first `PLAYER_ENTERING_WORLD` (`core/ConsumableMaster.lua`), the skin notice's combat retry (`core/SkinSetup.lua`), the seed probe's pacing (`core/SeedProbe.lua`) and the Add-by-ID box's next-frame refreshes (`settings/CategoryAddByID.lua`). The flyout's idle auto-close (`MacroBarFlyout`) is its own poll and exists only while a flyout is open. This is a **deliberate, documented choice** (CM-09): the addon needs only fire-once short delays, `C_Timer` is a first-party API with no extra embed, and AceTimer is not otherwise required. The standard treats the timer choice as a SHOULD, so this justification satisfies it.

Note the flyout timer's limit: there is no timer inside the *secure* environment, so it cannot close a flyout mid-combat and deliberately stands down instead ([macro-bar.md](./macro-bar.md#closing)).

**On the way down** (`slash-commands-§7`): every live `KCM.After` timer is canceled (`KCM.CancelTimers`), the coalescer included, and `KCM._recomputePending` is cleared. Until 2026-12-08 the coalescer was only disarmed by its flag, on the reasoning that a one-frame-old closure that finds nothing pending is not a survivor; standard v2.127.0 rules otherwise, whatever the body checks, and the skin notice's combat retry could write `db.global.skinNotice` while stood down (audit CM-102). The bar's fade `OnUpdate` is **cleared** on the disable path rather than left armed to wake up and find a hidden bar, and the flyout's idle poll only exists while a flyout is open, which a hidden bar's cannot be. The panel refresh debounce is the settings layer's and belongs to what SURVIVES: the stand-down cancels a debounce armed before it, and a panel opened while the addon is down arms a fresh one of its own (the stood-down hydration below).

The picker's fuse needs no disarming either: `KCM.MaybeShowSkinPicker` asks the latch when it fires, so a stand-down inside the two seconds shows nothing.

## External dependencies

These are the addon's **runtime** libraries. The **contributor toolchain** — what you install to
build, test or release — is a separate list in [../DEPENDENCIES.md](../DEPENDENCIES.md).

All vendored under `libs/`:

- LibStub
- CallbackHandler-1.0
- AceAddon-3.0
- AceEvent-3.0
- AceDB-3.0
- AceDBOptions-3.0 (the Profiles page's options table, `settings/Profiles.lua`)
- AceConsole-3.0
- AceGUI-3.0
- AceConfig-3.0, with its Registry, Cmd and Dialog sub-libraries (AceConfigDialog draws the Profiles page and nothing else, `options-ui-§3`). Byte-identical to MultiMeters' and KickCD's copies: AceConfig-3.0 minor 3, AceConfigRegistry-3.0 minor 22, AceConfigCmd-3.0 minor 14, AceConfigDialog-3.0 minor 92, AceDBOptions-3.0 minor 15
- LibSharedMedia-3.0 (debug-console monospace font registration; also the media source behind the macro bar's `Ka0sMedia_*` pickers, which LibKa0s-Options-1.0 owns)
- LibDataBroker-1.1 and LibDBIcon-1.0 (the launcher — the broker plugin and the minimap button, `launcher-§1`). LibDataBroker is listed **first** and that is load-bearing: LibDBIcon resolves it with a non-silent `LibStub` at file load and calls `error()` when it answers nil. `LibKa0s-Launcher-1.0` resolves both with `LibStub(..., true)` at Register time instead, so it degrades by name rather than raising — no LibDataBroker means no launcher at all, no LibDBIcon means the broker plugin without the button
- LibKa0s — the Ka0s-owned shared modules, vendored whole-folder (except `media/icons/`, which ships only the marks the `LibKa0s icons:` line in [../CLAUDE.md](../CLAUDE.md) declares, cut by `tools/prune-icons.lua` at re-vendor, `library-stack-§7`) from [github.com/tusharsaxena/LibKa0s](https://github.com/tusharsaxena/LibKa0s) and loaded through the library's own packaged XML. Sixteen majors are adopted: `Core-1.0` (chat printer), `DebugLog-1.0` (debug console), `Slash-1.0` (dispatcher, help rows, schema CLI and the sub-command vocabulary — `SplitVerb`, `FindCommand`, `CommandRows` — behind `/cm priority`, `stat`, `aio` and `bar`), `Options-1.0` + its `OptionsWidgets` / `OptionsScroll` attachments (panel shell, row widgets, canvas contract), `Perf-1.0` + `PerfPanel` (A/B capture), `Media-1.0` (the declared icon marks and the font), `Env-1.0` (the TOC-manifest reader behind `KCM.Meta` / `KCM.Version`), `Item-1.0` (one primitive, `ItemIDFromLink`), `Widgets-1.0` (two surfaces: `ReorderList`, behind the priority rows' drag handle, and `DragHandle`, the macro bar's unlocked strip, adopted at v1.48.0, its settings mark turned on at the v1.105.0 adoption, AD-86-CM, LibKa0s#86, and its place spec, `place = { extent = bar, grow = growthV }` with no `onDrop`, at the v1.124.0 re-vendor, PS-CM, LibKa0s#120, [macro-bar.md](./macro-bar.md#the-drag-handle); this addon owns no window with a title bar, so `HeaderButtons` has no caller here, and the library's windows lay their own marks), `Launcher-1.0` (the minimap button and the broker plugin as one object, adopted at v1.39.0) and `Lifecycle-1.0` (the one latch the disabled state and the perf harness's suspended arm are two named holds on, adopted at v1.41.0), `Compat-1.0` (the spec and spell ladders and the secret guard behind `KCM.Compat`, adopted at v1.55.0), `Bus-1.0` (the stand-down record behind every bus target, and the strict message catalog, adopted at v1.55.0), `Schema-1.0` (the settings write seam, adopted at v1.56.0, [#39](https://github.com/tusharsaxena/ConsumableMaster/issues/39)), `Skin-1.0` (the skin this addon wears, its owner tokens, the Skin tab and the first-run picker, adopted at v1.80.0 in the 2026-10-29 skinning rollout, [Skins](#skins)) and `Tooltip-1.0` (the macro bar's window group and its body tooltips' placement, `SetGroup` / `Own` / `PlaceBeside`, adopted at the v1.105.0 adoption, AD-92-CM, LibKa0s#92, and minor 2's `PlaceOr` / `FollowGrowth` / `HideFor` at the v1.124.0 re-vendor, RV124A-CM, [Tooltip placement](#tooltip-placement)). `IconBrowser` (new at v1.89.0) is reached only through `Options-1.0`'s `O.IconChooser`, the Macros page's Empty macro icon row (IC-CM, v1.124.0; [settings-panel.md](./settings-panel.md)), and is never called directly. `Pool`, `Glow`, `Sim`, `Toast`, `Charts`, `Callout`, `Role`, `WaypointArrow`, and v1.124.0's new `TooltipBlock`, `ForeverDB`, `Verdict` and `Feed`, are vendored with the payload but not consumed. Never patched in place — a fix goes upstream, then re-vendors whole-folder ([testing.md](./testing.md)).

### LibKa0s adoption

Each adopted major has one host **setup file** that builds ONE instance via `lib:New(descriptor)`,
publishes the addon's flat, dot-callable names as forwarders onto it, and carries a degradation stub
for a missing library. The per-major table (host half, what the addon keeps), the three load-bearing
rules and the declined surfaces are [module-map.md → LibKa0s adoption](./module-map.md#libka0s-adoption).

The libraries are listed directly in `ConsumableMaster.toc` under `# Libraries` (LibStub first, then CallbackHandler, LibSharedMedia, the Ace3 sub-libraries in dependency order, the two broker libraries, and LibKa0s last) — no `embeds.xml` wrapper (per the standard, toc-file-§4). The TOC's `## Interface:` line is `120105`.

## Load order

`ConsumableMaster.toc` is the source of truth. Order is dependency, not alphabetical:

1. `# Libraries` — LibStub, CallbackHandler-1.0, LibSharedMedia-3.0, the Ace3 sub-libraries (AceAddon/AceEvent/AceDB/AceDBOptions/AceConsole/AceGUI/AceConfig), LibDataBroker-1.1 then LibDBIcon-1.0 (that order is load-bearing — LibDBIcon `error()`s at load without LibDataBroker), then LibKa0s last, listed directly in the TOC. AceConfig sits **after** AceGUI, and that is load-bearing: AceConfigDialog resolves AceGUI with a non-silent `LibStub` at file load
2. `# Locales` — `locales/enUS.lua`
3. `# Core` — `Namespace.lua` (names `NS` and `KCM.VERSION`) → `LifecycleSetup.lua` (the `LibKa0s-Lifecycle-1.0` latch; **load-bearing position** — `PerfSetup.lua` takes the instance as `descriptor.lifecycle` at load) → `PerfSetup.lua` (`performance-§1`: ahead of every file taking `local Perf = NS.Perf` as a load-time upvalue) → `MediaSetup.lua` (the `LibKa0s-Media-1.0` seam; **load-bearing position** — `DebugLogSetup.lua` resolves the console font eagerly at load, so the seam has to be published first) → `ConsumableMaster.lua` (AceAddon promotion + DB + pipeline) → `Bus.lua` → `Constants.lua` → `CoreSetup.lua` → `SkinSetup.lua` (the `LibKa0s-Skin-1.0` seam; **load-bearing position** — it registers the skin owner at file load, so the EllesmereUI provider can offer it before EllesmereUI dispatches its skins, and every file that builds a frame, `settings/General.lua` among them, which reads the Skin tab's option lists at load, comes after it) → `Compat.lua` → `EnvSetup.lua` (the `LibKa0s-Env-1.0` seam; position conventional — nothing resolves at load and both callers are in `settings/`) → `ItemSetup.lua` (the `LibKa0s-Item-1.0` seam; anywhere after the libs block and before `settings/Category.lua`, its only caller) → `LauncherSetup.lua` (the `LibKa0s-Launcher-1.0` seam; position conventional — it resolves the library at load and nothing else, and `Register()` runs from `KCM:OnInitialize` once AceDB has built `db.global.minimap`) → `State.lua` → `DebugLogSetup.lua` (`debug-logging-§1`: the console seam, after the printer and the flag, before every sink caller) → `Database.lua` → `Debug.lua` → `SpecHelper` → `TooltipCache` → `WeaponSlots` → `BagScanner` → `Classifier` → `MacroDisplay` → `MacroBarModel` → `MacroBarLayout` → `SlashDump` → `SlashCommands` → `Diagnostics` (the diagnostics report's sections, asked for at run time) → `SeedProbeStore` → `SeedProbe` (the seed probe; after `CoreSetup.lua` because `SeedProbe.lua` takes the printer at load, and `SeedProbeStore.lua` first because it opens `KCM.SeedProbe`)
4. `# Defaults` — `Categories.lua` (filtered to this client's rows), then `Profile.lua` (`KCM.dbDefaults`; **load-bearing position**, it builds the buckets, `perRow` and the slot order from `KCM.Categories.BY_KEY`), then `Defaults_*.lua`
5. `# Modules` — `Ranker` → `Selector` → `Poison` → `MacroManager` → the macro bar (`MacroBarFlyout` → `MacroBarButton` → `MacroBar`, in that order: the container builds slots that own flyouts) → AceGUI widgets (`KCMIconButton` → `KCMScoreButton` → `KCMMacroDragIcon` → `KCMItemRow`)
6. `# Settings` — `OptionsSetup.lua` (must come first — the `LibKa0s-Options-1.0` seam; creates `KCM.Settings.Helpers` and publishes `KCM.Settings.optionsUI`) → `Panel.lua` (the schema half, `RegisterTab`, the panel bootstrap and `KCM.Options.Register`) → `PanelRows.lua` (the type rules and `Helpers.AddRows`; after `Panel.lua`, whose write seam it reads at load, and before every page, which declares its rows at load) → `About.lua` → `OptionsShim.lua` (the run-time `KCM.Options` surface: `Refresh` / `RequestRefresh` / `Open`, the refresh debounce and the bus receivers; after `Panel.lua`, whose `Helpers`, `optionsUI` and panel-unavailable notice it takes as file-scope locals) → `General.lua` → `MacroBar.lua` → `MacroBarSlots.lua` → `StatPriority.lua` → `Category.lua` → `CategoryAddByID.lua` (the Add-by-ID line) → `CategoryComposite.lua` (the composite tabs) → `CategoryPoison.lua` (the Poison tab's per-client half; all three after Category.lua, whose `KCM.Settings.MacrosPage` helpers they take as file-scope locals) → `Slash.lua` → `Profiles.lua` (last, as the Profiles page is last in the sidebar)

Event handlers and `Pipeline` functions are *defined* while `core/ConsumableMaster.lua` loads but only *called* from `OnEnable` / Ace event dispatch, which runs after every file has loaded — so the bodies can freely reference modules that load later.

## Skins

The 2026-10-29 skinning rollout (Ka0sAddonsCommonTasks `docs/2026-10-29-SKINNING_ROLLOUT/`, items
CM-RV and CM-01 to CM-05) adopted `LibKa0s-Skin-1.0` (skinning-§1 to §7) at LibKa0s v1.80.0. The
shape is LootHistory's, the collection's first adopter; the paths, the brand, the owner tokens and
the HUD are this addon's. The 2026-10-30 skin library follow-ups (`docs/2026-10-30-SKIN_LIBRARY_FOLLOWUPS/`,
CM-RV to CM-02) re-vendored LibKa0s v1.81.0 and deleted the workarounds it made unnecessary: the
HUD's own *Ignore fonts* predicate, the reorder lists' owner switch, the panel text's give-back and
the v4 step's companion seed. The 2026-10-30 skin fonts run and the 2026-10-31 font pickers run
(CM-01, CM-F01; LibKa0s v1.82.0 and v1.83.0) added the Font outline, the From skin font flags, the
HUD size, the reserved `/cm skin` verb, the v5 step and the faces below.

- **The seam.** `core/SkinSetup.lua` registers the owner `"ConsumableMaster"` (the folder name) at
  file load, labeled *Ka0s Consumable Master*, with its read and write seams (`KCM.SkinChoice`,
  `KCM.WriteSkinChoice`, which writes every half through `KCM.Schema:Set`) and four **owner tokens**:
  `cm.iconHover` (the priority rows' icon-button hover wash, following `list.hover`), `cm.warn` (the
  settings pages' warning lines, following `sem.warn`), and `cm.tipNote` / `cm.tipSummary` (the
  score tooltip's two grays, following `gtip.muted` / `gtip.subtle`). Each answers Ka0s Default's
  exact pixel and follows its library role in every other skin (DECISIONS X1, X2, X12; gaps CM-G1 to
  CM-G3). It publishes `KCM.Skin`, the owner's facade every surface reads, `KCM.SkinColor` /
  `KCM.SkinEscape` (LootHistory's helpers: a token at the call site's arity, or as a `|cff` escape),
  the settings-surface helpers `KCM.SkinPanelOn` / `SkinPanelColor` / `SkinPanelEscape` /
  `SkinPanelText` (below), the settings marks `KCM.SkinPanelMark` / `SkinPanelMarkOpts` /
  `SkinPanelGlyph` / `SkinPanelGhost` / `SkinPanelMarkText` / `SkinPanelHoverArt` (cause L6: the Ka0s icon in a token's
  tint through `S.Mark`, the client's art while the panel is ignored or degraded), the four `KCM.ApplySkin*` functions, `KCM.SkinAcquire` / `KCM.SkinPaintAce` /
  `KCM.SkinPaintAceTree`, the picker's three functions and `KCM.RunSkinVerb` ([module-map.md](./module-map.md)).
  Without the library a degraded facade answers every vocabulary name and Ka0s Default's values from
  `KCM.SKIN_FALLBACK`, and `tests/test_skin.lua` holds each entry to the live facade's answer.
- **The choice is per profile.** Eight rows under `skin.` ([schema.md](./schema.md)): the source and
  the skin, the Scope's two exceptions (*Ignore settings panel*, on in a new profile, and *Ignore
  fonts*, off), the Font and Texture overrides (`""` for the skin's own), the Font outline and `pickerSeen`. All eight
  are `skipRender`; the library's Skin tab (`O.AppearanceTab`, key `Appearance`) draws the first seven
  as General's last tab, after Maintenance, since the page has no Keybindings tab
  ([settings-panel.md](./settings-panel.md#the-general-pages-skin-tab)). Each row's `apply` moves only
  its own half, so a tab pick or another addon's *Copy to every Ka0s addon* is one effective
  `Skin:SetChoice` and one repaint, while a bare `/cm set skin.skin obsidian` still repaints.
- **Repaint flow.** `KCM.ApplySkinChoice` runs in `KCM:OnInitialize` right after the migrations,
  before the latch, the launcher, the bar or any page is built, and in the profile reaction after
  the migrations ([profiles.md](./profiles.md#reacting-to-a-profile-change)). `Skin:SetChoice`
  repaints every frame recorded for the owner and then fires `KCM.Skin.OnLooksChanged`, on which the
  macro bar re-applies itself (`MacroBar.Update`, which holds itself to `PLAYER_REGEN_ENABLED` in
  combat) and the Profiles page redraws. No skin change rides the bus.
- **The HUD follows the skin** (skinning-§6). The rollout's X4 kept the colors the player's; the
  owner reversed that on 2026-11-01 (FS-CM-FLIP, causes D2, D4 and D6).
  Three composed companions, default true (X3), each the composer's *Use the skin's …* row:
  `macroBar.barBorderStyleFromSkin` (the bar's and the flyout panel's edge and thickness, read
  through `S.BarBorder` in `BB.BarEdge`, `fromSkin = "bar"`: a skin's None defers to the player's
  Show border, stored style and thickness, and a real style wins over all three, Azeroth, High
  Contrast, WoW Default and WoW Midnight stating one; the shipped default is `None`, so Ka0s Default
  still draws no edge, and no migration is owed because AceDB stores no value equal to its default),
  `macroBar.buttonBorderStyleFromSkin` (the buttons' and flyout entries' edge, from the skin's icon
  family, `icon.borderStyle` and `icon.borderSize`, so it governs the thickness too) and
  `macroBar.labelFontFromSkin` (the label face, from `hud.font`). `BB.Follow`
  (`modules/MacroBarButton.lua`) resolves each through `KCM.Skin.Resolve` when the bar is styled,
  never on a hot path, and falls back to the player's pick where the skin leaves the token alone.
  The stack count takes `hud.font` and `hud.outline` at its font object's own size (D6) scaled by
  the skin's HUD size (`S.HudFontSize`, LibKa0s v1.82.0, D-09), all on a font object through
  `S.HudFont`, with the skin's `hud.shadow` where it states one and otherwise the shadow its own
  font object gave it, read off the string so Ka0s Default's pixels hold; the unlocked
  wash `menu.hover` (D4, today's pixel), the flyout arrow `icon.arrow` (D9) and the count's color
  `hud.text`. Eight host rows, each in its block's `extra`, put each swatch and the shadow on the skin:
  `barBackdropColorFromSkin` (`bar.bg`), `barBorderColorFromSkin` (`bar.border`, the bar's and the
  flyout's edge, since U-16: the owner's ruling of 2026-11-20 dropped the 0.25 gray `cm.barBorder`),
  `buttonBackdropColorFromSkin` (`cm.buttonBg`), `buttonBorderColorFromSkin` (`cm.buttonBorder`),
  `flyoutBackdropColorFromSkin` (`cm.flyoutBg`), `flyoutShadeColorFromSkin` (`cm.flyoutShade`),
  `labelColorFromSkin` (`hud.label`) and `labelShadowFromSkin` (`hud.shadow`). The `cm.*` four keep
  today's pixels under Ka0s Default (`cm.buttonBorder`'s is `icon.border`'s black since SF1-CM, the owner's
  ruling: a thin dark edge as under every other skin, where it was white; `cm.buttonBg`, `cm.flyoutBg`
  and `cm.flyoutShade` are owner OVERRIDES under Ka0s Default, U-17 of 2026-11-20) and follow their library role elsewhere (`HUD_TOKENS` in
  `core/SkinSetup.lua`), and they stay out of `KCM.SKIN_FALLBACK`, so a degraded bar draws its stored
  swatches. `BB.Swatch` is the one resolver: a class color first, then the skin, then the stored
  swatch over its shipped default in `defaults/Profile.lua`. Every skin states its own `icon.border`,
  `bar.bg`, `bar.border`, `glow.color` and `cover.dim` (LibKa0s v1.85.0). Sizes and the offset stay the player's. The Font override reaches the labels and counts wherever the label face
  follows the skin; the Texture override has nothing here to change, because the bar draws no bar
  texture. *Ignore fonts* wins over both, the library's way (Skin minor 8, LibKa0s v1.81.0): while
  it is on, `Resolve` answers the stored value for `hud.font` and `hud.outline`, so the label draws
  the player's stored *Labels font* (a stored `FROM_SKIN` answers nil, the shipped face), and
  `Token("hud.font")` answers nil. The count has no setting of its own and its `SetFont` is not a
  recorded paint the library could give back, so `BB.ApplyCountFont` reads that nil as "no face"
  and puts a count the skin's face reached back on the face its font object gave it
  (`NumberFontNormal`). `Skin:SetIgnore` fires `OnLooksChanged`, which re-applies the bar, so it is
  live. Each skin draws HUD text in a face of its own (SkinDefs minor 18, LibKa0s v1.83.0): Obsidian
  Expressway, Azeroth Open Sans Semibold, Glass Avant Garde, High Contrast Doris PP, Ember Emblem,
  WoW Default the shipped Ka0s Ubuntu (LibKa0s R3-L6; Ka0s Friz Quadrata TT before, which schema v7
  moves a stored pick of), WoW Midnight Segoe UI Semibold, WoW Forever Fira Sans
  SemiBold, Ka0s Default Prototype. The label draws through `S.HudFont`, whose font object is the only
  place a 12.0.7 client draws a shadow: the stored `labelShadow`, a legibility constant at black 1, -1
  (D7), stands with its companion off or under *Ignore fonts*.
- **Font size, flags and outline (LibKa0s v1.82.0; D-06, D-07, D-09).** The label's font block is
  the minimum set every font setting carries (face with *Use the skin's font*, size, color with *Use
  class color*, flags, shadow). Its *Font flags* lead with **From skin** (`"@skin"`, the default),
  which `BB.LabelFont` draws through `S.FontFlags`, so it follows the Skin tab's **Font outline**
  (`skin.outline`: *All text* and *HUD text only*, the default since LibKa0s v1.83.0, outline the
  bar's text, *Off* does not); a picked flag wins. Every HUD string in the skin's face draws at `S.HudFontSize(stored,
  fromSkin)`: the label while *Use the skin's font* is on, and the stack count always, scaled by the
  skin's HUD size so its text is as wide as Ka0s Default's (Obsidian 13 over 12, Glass 11 over 12);
  as stored with the label's own face and under *Ignore fonts*. The stored size is never rewritten.
  The v5 step moved a stored `"OUTLINE"`, the old default, to From skin once
  ([schema.md](./schema.md#migrations)).
- **The one-time reset (O2).** The profile v4 step `Database.MigrateHudSkinV4` runs
  `Skin.ResetToSkin` on exactly the three style keys (`barBorderStyle`, `buttonBorderStyle`,
  `labelFont`) with `{ companions = true }`, which turns each companion on, stored or not, and
  leaves the stored pick where it was, so unticking
  the companion brings the player's own pick straight back ([schema.md](./schema.md#migrations)).
  **So under Ka0s Default the bar looks different after this run** (DECISIONS X5, D1): the bar and
  the flyout panel lose their 4px *Blizzard Tooltip* edge (Ka0s Default's bar border style is
  *None*), every button and flyout entry takes a flat 2px edge (1px since LibKa0s v1.85.0's R3-FIX, in
  every skin) in the player's own border color, and
  the labels and stack counts read in Ka0s Default's HUD face (Oxanium SemiBold then, Prototype since
  LibKa0s v1.82.0) instead of Friz Quadrata. That is the rulings'
  intended change, not a regression.
- **The one step onto the skin (schema v6).** `Database.FollowSkinV6` calls `Skin.FollowOnce` with
  `D.SKIN_FOLLOW_KEYS`, the eleven companions and `macroBar.labelFlags`, on every `RunMigrations`.
  Its only gate is the profile's own record, `skin.fullSkinReset`, which has a default and no schema
  row, so no Defaults button can walk it back. Stored colors and picks are never written, so unticking
  a companion brings the player's own back; a companion turned off afterwards stays off. Without the
  library the same write runs by hand ([schema.md](./schema.md#migrations)).
- **The settings pages.** The page chrome, the tab strips, the schema rows and the composers are the
  library's and carry the owner already (the Options descriptor passes `addonName`); nothing of
  theirs is painted while *Ignore settings panel* is on. Every AceGUI widget a settings file acquires
  itself goes through `KCM.SkinAcquire` (Create, then `KCM.SkinPaintAce`), so it is painted on the
  same terms and handed back to AceGUI's pool stock. The Profiles page paints AceConfigDialog's tree
  after every Open (`KCM.SkinPaintAceTree`, `settings/Profiles.lua`). The four `KCM*` widgets and the
  raw Stat Priority and Buttons rows have no library painter, so they paint themselves from
  `KCM.Skin`: the owner tokens above, `text.highlight`, `text.disabled`, `text.accent` and
  `sem.unknown` through `S.Text`, and the reorder ghosts the same tokens. They draw through the
  panel helpers in `core/SkinSetup.lua`, never `KCM.SkinColor` or `S.Text` directly
  (`tests/test_skin_surfaces.lua` holds every file under `settings/` and every `KCM*` widget to
  that). `KCM.SkinPanelText` is `S.Text(fs, role, { panel = true })` (SkinPaintExtras minor 6):
  while *Ignore settings panel* is on the library gives the string its template face and color back
  and paints nothing, and the helper then puts the role's stock color on, because these rows draw
  state colors their templates do not carry (the disabled gray and the drag icon's gold on a white
  template). `SkinPanelColor` / `SkinPanelEscape` answer the stock colors (the host copy of Ka0s
  Default, the pixels these rows drew before skins) for the raw colors no primitive draws, gated on
  `Skin:GetIgnore` (D-03). The reorder lists are panel-scoped by default (WidgetsReorder minor 3), so
  they draw minor 1's colors, ghost included. Under Ka0s Default with the box ticked, the default,
  these rows therefore look exactly as before skins, faces included. Toggling the box repaints them
  live: `Skin:SetIgnore` replays the recorded strings and fires `OnLooksChanged`, and the Options
  instance re-renders the open pages.
- **The icon rule on the settings pages** (R5-ICON, LibKa0s `docs/api/README.md` *Icon art: the rule*).
  A settings page is a window, so a Blizzard icon on it is cropped 0.07 a side and edged 1 px in
  `icon.outline`, never the HUD's `icon.border`. `KCM.SkinPanelIcon(tex, edge)` does both for the item
  row's item or spell icon and the Macros page's drag icon. The crop is always applied. The edge is
  `S.IconBorder` on a plain frame the widget owns over the art, never on the art itself, and it is
  untracked at release and hidden while *Ignore settings panel* is on. The Stat Priority spec label's
  inline icon is markup, so it is cropped to 5..59 of 64 and has no edge. The icon and score buttons
  draw an atlas and a catalog mark, which the rule exempts. The macro bar and its flyout are HUD: the
  player's icon zoom crops them (8% by default) and the bar's own border edges them.
- **GameTooltip lines** this addon writes take skin colors (X8): the macro fallback tooltip's
  `gtip.title` / `gtip.value`, the Stat Priority and Buttons rows' `gtip.value`, and the score
  tooltip's `gtip.value`, `cm.tipNote` and `cm.tipSummary`, rendered to escapes at format time. The
  lines a settings page writes go through the panel helpers, so they are stock while *Ignore
  settings panel* is on. The
  tooltip frame is Blizzard's (skinning-§7), and item and spell tooltips are the client's.
- **The library draws the rest for the owner.** The debug console, its copy window and the perf
  panel already passed the folder as `addonName`, the macro bar's drag handle is handed
  `owner = addonName`, and so are the four reorder lists, which the library keeps stock while the
  settings panel is ignored. The windows wear the skin whatever *Ignore settings panel* says (D-01):
  since v1.81.0 *Ignore fonts* reaches their labels (the console's title-bar words, the perf panel's
  columns, the drag handle's label), which draw Prototype under Ka0s Default (Oxanium before LibKa0s v1.82.0), the resize grip takes
  `icon.grip` (the client's art under Ka0s Default and WoW Default), a close mark gets its own tint
  back when it is unpainted, and the drag handle's tooltip takes `gtip.title`, `gtip.value` and
  `gtip.footer` (Ka0s Default's gold, white and gray, as before).
- **The first-run skin picker** (O3; X6). `KCM.MaybeShowSkinPicker` shows the library's picker
  (`O.SkinPicker`) while the profile's `skin.pickerSeen` is false and the addon stands up: once per
  session, two seconds after the first `PLAYER_ENTERING_WORLD`, and after every profile event,
  because a new, copied or reset profile carries its own flag. A start in combat is held for
  `PLAYER_REGEN_ENABLED` on a one-shot bus target. Only the player's close writes `pickerSeen`;
  `KCM.HideSkinPicker` (the stand-down, and first in every profile reaction) takes it down
  unmarked. Its gear opens General on the Skin tab. **Its eye is the unlock** (R6-PV, the library's
  `spec.preview`, OptionsSkinPicker minor 11): the addon has no window and no test mode, so its
  preview mode is `"unlock"`, the unlocked macro bar. On a locked bar the picker unlocks it when it
  shows, the eye locks and unlocks it, and every close (Apply, *Apply to all*, the gear, the close
  mark, Escape, `KCM.HideSkinPicker`) puts back the lock it opened with; a bar already unlocked is
  left alone. Enter and exit are `KCM.MacroBar.SetLocked`, the write `/cm lock` / `/cm unlock`, the
  launcher's *Locked* and the *Lock frame* row land in, so all four stay in step. A restore after a
  profile switch is refused, so the incoming profile keeps its own lock; the guard's profile record
  lasts until the next showing starts, so a restore the library parks through combat and asks after
  the close is refused too. The lock is stored, so a
  `/reload` while the picker is up leaves the bar unlocked until `/cm lock`. The `LibKa0s icons:`
  declaration carries `settings` and `eye` for it. `/cm skin` (`KCM.RunSkinVerb`, `O.SkinVerb`)
  opens the same picker on demand, whatever `pickerSeen` says, and a close still marks the profile seen.
- **The EllesmereUI provider** is the library's (`SkinEUI.lua`). With source `eui` and its gate
  holding, the owner wears EllesmereUI's look; otherwise the Ka0s skin, and the Skin tab names the
  failing condition. `ka0s` to `eui` is live; back needs one reload, which the Skin tab asks for and
  a profile event leaving EllesmereUI announces on one chat line. `## OptionalDeps` names
  EllesmereUI. This addon never reads EllesmereUI's settings itself.
- **What stays unskinned, on purpose.** Chat output (`KCM.PREFIX`, the `ON` / `OFF` marks, the
  `/cm` verbs' highlights, the schema-error line) is not a skinned surface (X7, D11). The three
  StaticPopups, the launcher's tooltip and menu (LibDBIcon and Blizzard's menu), the LibSharedMedia
  pull-outs, the macro icons, Blizzard's pushed and highlight art and the cooldown swipe are the
  client's. A non-applicable item row's 0.4 alpha is state, not chrome (D8).
- **The gates.** The kit's typed-value gate (`tests/_kit/test_skin_values.lua`, kit revision 59,
  `Kit.skinValues` in `tests/run.lua`) fails on a color or texture typed where a skin cannot reach
  it. Every value this addon types sits in a kit category but one, `KCM.SwatchColor`'s scratch
  table, whose row takes the kit's `unreachable default` category. The kit's switch test
  (`tests/_kit/test_skin_switch.lua`) flips a probe skin and fails a surface that does not change,
  or one whose texture, color, font or shadow family stays put while another moves (revision 58);
  `tests/skin_switch_facts.lua` is the declaration, one setter per HUD surface, and a surface left
  out is not tested. It declares every painted surface the skin-defaults audit listed (SD-SK-CM.2,
  LibKa0s#97): the bar, its buttons and its flyout with its entries, the macro bar's tooltip lines,
  and, panel-scoped, the settings widgets' marks, labels, hover washes and icon edges, the
  descriptions, the warning and score-tooltip escapes and the reorder rows' carried copy. The edge
  styles declare `expect = "texture"`, a border texture from the skin. No surface holds a family:
  the U-17 overrides are Ka0s Default values that still follow under every other skin. `tests/test_skin_hud.lua` pins what the
  bar draws, the companions and the reset running once; `tests/test_skin_picker.lua` the picker;
  `tests/test_skin_settings.lua` the settings pages' painting.

## Known Limitations

Things that are true today, understood, and not bugs. Each is either a ratified deviation with its own register row below, or a consequence of a client rule this addon cannot argue with.

- **Retail and WoW Forever** (Interface 120105, 16001), one codebase. The categories differ per client ([Per-client features](#per-client-features)); no Classic flavor. Forever's item seed lists hold the top tier per ~10-level band (issue #46), the bag scan finding every other tier; its stat priority is one ranked list per class over Forever's own stats (issue #48).
- **A slot order saved on one client loses the other client's categories when it is next written.** `macroBar.order` is normalized on write (`core/MacroBarModel.lua`), so a profile carried from Retail to WoW Forever and reordered there drops VANTUS and the other Retail-only slots; back on Retail they are appended at the end. The buckets themselves are untouched. Saved variables live per client folder, so this needs a hand-copied profile.
- **English clients only, for tooltip magnitudes.** Category and weapon-affinity detection are locale-independent (numeric `classID` / `subClassID`), but `core/TooltipCache.lua` reads heal / mana / stat magnitudes, the `Augment Rune` marker and the weapon-application effect out of English tooltip text. On WoW Forever, POISON detection itself is English: the poison wording in the tooltip, and an unseeded rank's family from its item name (issue #47). Ratified below against `localization-§4`; reasoning in [scope.md](./scope.md).
- **A flyout cannot auto-close mid-combat.** The idle auto-close is a `C_Timer`, and there is no timer inside the secure environment, so a flyout opened as combat starts stays open until the hover state changes or combat ends. It deliberately stands down rather than attempting a hide the client would refuse ([macro-bar.md](./macro-bar.md#closing)).
- **Macro-bar changes made in combat land late.** Building, relayouting or restyling the bar anchors protected frames, so `MacroBar.Update()` defers the whole batch to `PLAYER_REGEN_ENABLED`. A skin picked in combat reaches the bar the same way, at combat's end. The same is true of macro writes, which queue in MacroManager and flush on regen.
- **A pick can be briefly wrong while item data hydrates.** `C_TooltipInfo` and `GetItemInfo` are asynchronous; an item whose body has not arrived is cached `pending` and re-parsed on the next `Get()`, but until then it scores on what was readable.
- **A row the server never answers stays `[Loading]` in a panel opened while disabled.** The panel hydrates its own rows then ([below](#the-disabled-state-is-total), #40), but with one `LoadItem` per id per session: the panel repaints once, on the library's fixed 0.4 s callback plus the panel's 1 s debounce, and an id whose data has not arrived by then is not asked for again, so a slow or unknown id keeps the placeholder until the panel is next repainted for another reason (a tab switch is enough once the data has landed), or until re-enable.
- **The perf harness measures in-combat cost only.** Recording opens at combat start and closes at combat end by design, so the addon's genuinely expensive paths — the flyout rebuild, `MacroBar.Update`, macro writes — never appear in a capture, because they are deliberately not in combat (`core/PerfSetup.lua`, its header comment).
- **A build with no `LibKa0s-Widgets-1.0` draws no drag-handle strip.** Since v1.48.0 the unlocked strip above the macro bar is the library's `DragHandle`, and `modules/MacroBar.lua` keeps no hand-built copy to fall back to: a second copy of a widget is the drift the adoption removed. A vendored payload missing that major — or one older than v1.48.0, whose Widgets shell has no `DragHandle` — leaves `bar.handle` nil, and nothing raises, because `applyLock` guards on it. The bar is still positionable: its own frame still drags from any pixel the slots leave bare, and a reset (`/cm bar reset`, or the General page's **Reset position**) still puts back the default anchor. `/cm set` cannot reach the position, because `point`, `relPoint`, `x` and `y` have no schema row.
- **A build with no `LibKa0s-Compat-1.0` reads no spec and no spell name.** Since v1.55.0 `KCM.Compat.GetSpecialization`, `GetSpecializationInfo` and `GetSpellName` are the library's, and a payload missing that major takes the reader arm its API document prescribes: each answers `nil` rather than a host copy of the ladder. The addon then behaves as for a character with no spec chosen (`SpecHelper.GetCurrent` answers the class alone) and labels spell rows with their placeholder. `IsSecret` keeps asking the client, so no secret reaches a comparison on that install. `core/CoreSetup.lua` already announces the missing payload.
- **A build with no `LibKa0s-Bus-1.0` leaves its bus subscriptions live when disabled.** The stand-down record is the library's since v1.55.0, and `core/Bus.lua`'s library-absent stub is the untracked-target shape the Bus API document prescribes: receivers still get private targets and still subscribe, but nothing is recorded, so `KCM.Bus.StandDown` takes nothing down on that install. Every publisher of those messages is itself stood down, so what survives is registered but unreached. `core/CoreSetup.lua` already announces the missing payload.
- **A build with no `LibKa0s-Skin-1.0` has no skin.** No Skin tab and no picker, and every surface draws what it drew before skins, from `core/SkinSetup.lua`'s degraded facade: the bar the player's own border styles and face, the settings rows Ka0s Default's colors. The `skin.*` rows are still stored and read.
- **The addon never deletes a `KCM_*` macro.** The account macro quota is 120; when it is full, `doEdit` in `modules/MacroManager.lua` refuses the create and returns `"error", "account macro quota full (120)"`. It will not free a slot on the user's behalf.

## Repository

- **Dual-path WSL checkout.** `/home/tushar/GIT/ConsumableMaster/` and
  `/mnt/d/Profile/Users/Tushar/Documents/GIT/ConsumableMaster/` are the same repo via symlink; either
  path works for git and file tools.
- **Remote.** `origin` → `https://github.com/tusharsaxena/ConsumableMaster.git` (GitHub repo
  `tusharsaxena/ConsumableMaster`), `master` is the default branch, and the `gh` CLI is authenticated
  for issues.
- **Tracked vs ignored.** `libs/` is tracked (vendored Ace3 / LibSharedMedia / LibKa0s — standard WoW
  addon practice), as are `defaults/`, `docs/`, `tests/`, `locales/` and all `.lua` source.
  `.gitignore` covers `.claude/settings.local.json`, OS cruft and editor scratch files;
  `tools/seeds/.gitignore` keeps the validator's per-build download cache (`.cache/`) out.

## Documentation map

Every `.md` under `docs/` appears in exactly one table below (`documentation-§3`). Frozen and
generated directories are named once each and never enumerated per run: `docs/audits/`, `docs/reviews/`, `docs/automated-tests/`, `docs/superpowers/`, `docs/perf-analysis/`, `docs/revendor/`, `docs/seed-research/`.

### Required (documentation-§3, Tier 1)

| Doc | Covers |
|---|---|
| `ARCHITECTURE.md` | This file — the hub: overview, layout, module map, schema, bus, slash, events, invariants, and the ratified deviations |
| `scope.md` | What the manager picks and macros, and what it leaves to the player |
| `module-map.md` | Every non-vendored file, its responsibility, and load order; the LibKa0s adoption table and the peel history |
| `schema.md` | The AceDB profile, the composite buckets, and the discovered-set GC |
| `settings-panel.md` | The panel tree, per-option behavior, and the write seam |
| `data-flow.md` | Bag scan → classify → rank → select → macro rewrite |
| `common-tasks.md` | Recipes for the changes made most often here |

### Conditional (documentation-§3, Tier 2)

| Doc | Status | Trigger |
|---|---|---|
| `slash-dispatch.md` | Present | Twenty-five verbs, over the eight-or-more threshold, and six of them carry a subcommand tree (`priority`, `stat`, `aio`, `bar`, `probe`, plus the `dump` targets) |
| `midnight-quirks.md` | Present | Clients includes Retail (documentation-§3): the vendored Retail catalog block (client-quirks-§1), then the addon’s own Retail client-version workarounds |
| `forever-quirks.md` | Present | Clients includes Forever (`Retail · Forever`, forever-quirks-§1): the vendored Forever catalog block, then the addon’s own Forever findings (the consumable subclasses) |
| `debug.md` | Present | The diagnostics report (`core/Diagnostics.lua`, debug-logging-§14) and the `/cm dump` targets in `core/SlashDump.lua` are the addon’s own beyond the library console |
| `message-bus.md` | Not applicable | Five messages; threshold is more than ten. The table lives in `ARCHITECTURE.md` → `## Message Bus` |
| `compat-layer.md` | Present | `core/Compat.lua` publishes three addon-specific shims (`grep -cE '^\s*function\s+Compat\.' core/Compat.lua` answers 3; `KCM.PerClient` beside them is a seed-list helper, not a shim), at the three-or-more threshold since `GetItemInfo` joined the two class-ID spec readers. The other six are `LibKa0s-Compat-1.0`'s, which the library documents ([module-map.md → LibKa0s adoption](./module-map.md#libka0s-adoption)) |
| `profiles.md` | Present | A profile control ships: the Profiles page (`settings/Profiles.lua`, AceDBOptions), and every setting the addon stores is profile-resident |
| `perf-analysis/README.md` | Present | The performance harness is wired (`core/PerfSetup.lua`) |

### Verification and record

| Doc | Covers |
|---|---|
| `testing.md` | How to run the harness and lint; the green commit gate |
| `smoke-tests.md` | The in-game smoke-test suite |
| `test-cases.md` | The generated case inventory (authoritative pass count) |
| `performance.md` | The addon performance page |
| `automated-tests/README.md` | What the automated-test record is and how to produce it |
| `automated-tests/RESULTS.md` | One row per run; generated, never hand-edited |

### Addon-specific (documentation-§3, Tier 3)

| Doc | Covers |
|---|---|
| `macro-bar.md` | The optional on-screen macro bar — its model, slots and repaint path |
| `macro-manager.md` | Macro ownership, fingerprints, and the rewrite protocol |
| `seed-probe.md` | The seed probe's commands (`/cm probe seed ...`), its store and record shape, and how a scan is paced |
| `validate-seeds.md` | The seed-validation contract `/dev-copilot:validate-seeds` runs: `tools/seeds/seeds.py`, its flavors (`retail`, `forever`), the precedent a ruling follows, and the gate. Each run is a frozen bundle under `docs/seed-research/` |

## Documented deviations

The single home for a ratified deviation from the Ka0s WoW Addon Standard (`documentation-§3`). A
decision may be reasoned at length elsewhere — `docs/scope.md`, an audit or review bundle — but a
deviation that is not in this table is not ratified, and an audit re-files it as an open failure.
The **Re-check trigger** is the condition that ends the deviation; a row without one is a permanent
opt-out wearing a table's clothes.

| Rule | What differs | Why | Decided | Re-check trigger |
|---|---|---|---|---|
| `localization-§4` | `core/TooltipCache.lua` parses English tooltip **text** — heal/mana/stat magnitudes, the `Augment Rune` marker, the weapon-application effect, and on WoW Forever the poison wording (`parseVanillaPoison`) the POISON matcher depends on (`core/Classifier.lua`); `modules/Poison.lua` (`NAME_FAMILIES` / `P.FamilyOf`) reads an unseeded poison rank's family from its English item name | There is no stable-ID substitute for reading a numeric magnitude out of free text. The deviation is deliberately narrow: item and weapon **classification** already runs on the locale-independent numeric `classID`/`subClassID` (`core/Classifier.lua`, `classOf`; `core/WeaponSlots.lua`), so category and weapon-affinity detection work on every client, except Forever's POISON category, which has no numeric marker of its own (poisons share consumable subclass 8, "Other", with stones and oils); all 20 vanilla ranks are seeded with their family, so the name fallback serves only an unseeded rank. Reasoned at `docs/scope.md` → *Out of scope* → Localization; audit finding `CM-30` | 2026-08-05; widened 2026-11-27 (issue #47), owner ruling | A client API that exposes those magnitudes as structured data, or the first non-enUS client this addon commits to supporting |
| `compat` | Two sites read the item-count API without the Compat seam: `modules/KCMItemRow.lua` (`refreshLabelText`) calls the `GetItemCount` global directly (guarded by `_G.GetItemCount`, with no `C_Item` rung), and `core/MacroDisplay.lua` (`MD.CountForID`) keeps it as the fallback rung behind `C_Item.GetItemCount`. No other direct item-API global read remains: `GetItemInfo` is owned by `core/Compat.lua` (`KCM.Compat.GetItemInfo`, `C_Item.GetItemInfo` first, the global as a guarded fallback) since review finding `F-005` (`docs/reviews/2026-09-23/`), and every former direct site (`core/TooltipCache.lua`, `modules/Ranker.lua`, `modules/KCMItemRow.lua`, and the fallback rungs in `core/Classifier.lua` and `core/WeaponSlots.lua`) calls it | `compat`'s routing MUST is scoped to **deprecated** APIs, and `GetItemCount` is a live retail global. `C_Item.GetItemCount` answers the same count, so the row covers a missing first rung at one display-only call site (the Priority-list row's `[n]` prefix) and a fallback at the other, not a correctness gap. The `GetItemInfo` half of this row, and the reasoning that kept it direct (a live global needs no seam), was retired on 2026-09-24: whether a 12.x patch still ships that global is unverified, and it is read on every recompute and every tooltip-cache fill. Review findings `F-010` (`docs/reviews/2026-08-05/`) and `F-005` (`docs/reviews/2026-09-23/`), audit findings `CM-63` (`docs/audits/2026-08-05/`) and `CM-96` (`docs/audits/2026-09-23/`) | 2026-08-05; narrowed 2026-09-24 | Blizzard deprecating the `GetItemCount` global, or a third direct item-count read being added |
| `toc-file-§2` | The TOC still declares a **third** SavedVariables global, `ConsumableMasterProbeDB`, after `ConsumableMasterDB` and `ConsumableMasterPerfDB`. Nothing stores into it any more: the seed probe's store moved under `db.global.probe` (audit deviation CM-103, `slash-commands-§2`), and the only reader is `SP.MigrateLegacy` (`core/SeedProbeStore.lua`), which moves an old store across once on load and clears the global | An upgrading client's file still holds the probe's records under the old global, and WoW only loads a global the TOC declares, so dropping the declaration in the same release as the move would strand them. The owner's ruling of 2026-12-08 on audit deviation CM-103 (option (a)): move the store, keep the declaration for one release of overlap. It replaces the 2026-11-08 row that ratified the probe's own global, which the v2.127.0 rule reopened | 2026-12-08 | The release after the one that ships the move: drop the TOC entry, the `.luacheckrc` global, `SP.MigrateLegacy` and its cases in `tests/test_seedprobe.lua`, and this row |
| `options-ui-§1` | On a library-absent load, `/cm enable` and `/cm disable` take **route (b)** of `options-ui-§1`: they refuse with the one library-absent line (`/cm enable is unavailable: the LibKa0s library did not load.`), write nothing and raise nothing, instead of the SHOULD route (a), a `writeThrough` path on the Schema seam. `/cm lock`, `/cm unlock`, `/cm bar lock` and `/cm bar unlock` refuse the same way (the rule allows either route for them, so they are listed for completeness, not as a deviation). `/cm bar`, `bar on` and `bar off` are not composed-row verbs: `macroBar.enabled` is hand-declared in `settings/MacroBar.lua`, so on that build the write lands and the verb says so, and it prints its success line only when the seam's verdict is true (`core/SlashCommands.lua` `setBarShown`) | A library-absent build has no stand-down latch (`core/LifecycleSetup.lua` returns early), so a stored switch would not be honored as the switch it is this session: the one runtime reader outside the latch, `macrosEnabled()` in `core/ConsumableMaster.lua`, would skip the macro write pass while the bar, the events and the bus stayed up, which is the half-down state anti-pattern #85 names. Acknowledging that write would be the false success the rule forbids. The `enabled` row itself is composed by the library, so on this build no row exists for the seam to validate, and the stub is handed no `writeThrough` list (`settings/SchemaStub.lua`) | 2026-09-24 (commit `77254dd`, under the route ruling of the 2026-09-23 remediation bundle, `Ka0sAddonsCommonTasks@737ca8f:docs/2026-09-23-REVIEW_AND_STANDARDS_AUDIT_REMEDIATION/items.tsv`) | A library-absent Lifecycle latch stub, which would make a stored switch whole on this build; or `enabled` gaining a runtime reader outside the latch beyond `macrosEnabled()`; or the Master controls `enabled` row becoming host-declared |

**Retired on 2026-09-08.** The register carried a `toc-file-§5` row for the within-`core/` file sequence, filed as `CM-49` in `docs/audits/2026-08-04/`. The section has since said what its MUST binds: the **section-header** order is the rule, the file sequence inside a section is a reference implementation, and an addon whose bootstrap forces a different one states the reason in a comment in the TOC itself — at which point the ordering is *compliant* and "needs no deviation-register row" (`WowAddonStandards@2e5e637:standards/standards/toc-file.md:129`). Those comments sit in `ConsumableMaster.toc` itself: the `# Core` header comment ("Namespace.lua first …") and the one above `core\PerfSetup.lua` have been there since the row was written, and the one above `core\LifecycleSetup.lua` joined them on 2026-09-17; the row was recording a departure from a rule that no longer exists to depart from, which is the graveyard `documentation-§3` forbids. `CM-71` in `docs/audits/2026-09-07/` is the finding that says so.

**Retired on 2026-09-24.** The register carried a `preview-mode` row (no unlocked placeholder, no preview verb), decided 2026-08-05 on audit finding `CM-67`. Its trigger, a preview / test verb added to `/cm`, fired at `87ed204` (the macro bar's `/cm test` mode) and was reversed at `9c45eff`, and the row was never revisited. The rule has since moved too: from v2.49.0 the standard exempts an addon whose unlocked view is its preview and names Ka0s Consumable Master (`preview-mode`, its test-mode exception), so the row recorded a departure the current text no longer asks for. `CM-90` in `docs/audits/2026-09-23/` is the finding that says so.

### Files over the 1500-line cap

`layout-§1` caps every **authored** `.lua` this repository tracks at 1500 lines — `tests/` included,
with vendored code (`libs/`, `tests/_kit/`) the only carve-out that reaches anything here; nothing in
this repo is generated non-shipping data, so the second carve-out has no instance. It gives a file
over the cap three terminal states: peeled, an open issue naming the seam a peel would follow, or a
ratified row in [Documented deviations](#documented-deviations) carrying a re-check trigger. What it
does not allow is a breach nothing anywhere remarks on — "the count sitting in a bundle manifest that
no document reads". This table is the remark, and it is why an audit **MUST NOT** re-file `layout-§1`
against any file in it.

**Nothing is over the cap today.** Both breaches this section was written for were peeled in 2026-09:
`tests/test_macrobar.lua` (2229) on the two cuts issue [#32](https://github.com/tusharsaxena/ConsumableMaster/issues/32) named, and
`tests/test_settingsui.lua` (2028) on the one cut issue [#33](https://github.com/tusharsaxena/ConsumableMaster/issues/33) named. Measured 2026-09-16 with

```
git ls-files '*.lua' | grep -v '^libs/' | grep -v '^tests/_kit/' | xargs wc -l | sort -rn
```

and re-measured 2026-09-26 by the kit's gate, `tests/_kit/test_layout_cap.lua`, green on its five
`layoutcap:` cases; the largest authored file is `tests/test_macrobar_chrome.lua`, at 1147 lines (measured 2026-12-02).

| File | Lines | Disposition |
|---|---|---|

**No authored file in this repository is over the cap.**

That sentence is load-bearing rather than decorative. `tests/_kit/test_layout_cap.lua` reads it: a census
with no rows and no such line is a failure, because an empty table and a table that has been quietly
emptied look identical on the page and are not the same claim. Rows alongside that line are a failure
too. The section itself stays whether or not there is a breach — it is where the rule is written
down, and it is what an audit reads before re-filing `layout-§1` against anything here.

**The 1000–1500 band is on notice, not in breach** (measured 2026-12-02):
`tests/test_macrobar_chrome.lua` (1147, crossed 1000 with the v1.124.0 DragHandle place-spec
adoption, PS-CM), `settings/Category.lua` (1131, grown by the Empty macro icon row, IC-CM),
`tests/test_settingsui.lua` (1114), `tests/wow_mock.lua` (1012,
crossed 1000 with the `/cm profile` fakes), and three that crossed 1000 in the #40/#46/#47/#48 batch:
`core/SlashCommands.lua` (1056), `core/ConsumableMaster.lua` (1029) and `tests/test_slash.lua`
(1002). The three test suites that
led it — `tests/test_slash.lua` (1426), `tests/test_macrobar.lua` (1425) and
`tests/test_settingsui.lua` (1440) — were peeled below 1000 on 2026-09-26 (see
[module-map.md → Peel history](./module-map.md#peel-history)). They are named here so a later
reader can tell the band was looked at rather than missed; none needs a disposition until it
crosses. The 2026-10-31 pass took `settings/Panel.lua`, `settings/MacroBar.lua`,
`tests/test_schema.lua` and `tests/test_selector.lua` out of the band and took
`settings/Category.lua` from 1186 to 1034 with its filed peel
([#42](https://github.com/tusharsaxena/ConsumableMaster/issues/42),
[#43](https://github.com/tusharsaxena/ConsumableMaster/issues/43)). How the peels were cut, and
where each moved case went, is [module-map.md → Peel history](./module-map.md#peel-history), beside
issues #32 and #33.
