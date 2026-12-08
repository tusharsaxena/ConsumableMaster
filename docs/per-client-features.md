# Per-client features

What differs between Retail and WoW Forever, and where each difference is decided. Spilled out of
[ARCHITECTURE.md → Module Map](./ARCHITECTURE.md#module-map) (`documentation-§3`'s ~60-line spill
rule); the hub keeps a summary and a link here.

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
