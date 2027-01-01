# defaults/ — seed item IDs and stat priorities

One file here is not seed data: `Profile.lua` holds `KCM.dbDefaults`, the AceDB defaults tree, and is the single declaration site for every shipped default value (`savedvariables-§2`) — schema rows, page fallbacks and migrations read through it rather than restating a literal.

Everything else in this folder is **seed data**, not persistent user state. Files here are evaluated at addon load and written into `KCM.SEED.*` constants. Each file declares **two lists**, `retail` and `forever`, and hands them to `KCM.PerClient` (`core/Compat.lua`), which answers the running client's once at load (clients-§5). WoW Forever's item lists seed the top tier per ~10-level band (owner ruling 2026-11-27, issue #46, which lifted the 2026-11-08 "empty by decision" ruling; see [WoW Forever's lists](#wow-forevers-lists)), and the bag scan adds every other tier. Its `STAT_PRIORITY` is its own (issues #48 and #51): one `ranked` list per talent tree, plus a class-wide order. `Categories.lua` declares which categories each client has (`clients`), and `Profile.lua`, which loads right after it, builds its buckets from that client's set. The runtime candidate set for each category is computed as:

```
candidates = SEED ∪ db.added ∪ db.discovered − db.blocked
```

That means **updating a defaults file is a free upgrade for every user** — when they next log in, the new seed IDs are picked up without any migration step. User-local changes (added, blocked, pins) live in SavedVariables and are preserved independently.

## Files

| File                          | Populates            | Purpose                                                      |
| ----------------------------- | -------------------- | ------------------------------------------------------------ |
| `Profile.lua`                 | `KCM.dbDefaults`     | The AceDB defaults tree: `global.schemaVersion` (shipped as `0`, the pre-migration floor: a real version there would be stripped by AceDB at logout and backfilled onto legacy accounts, `savedvariables-§1`), `profile.enabled`, the per-category buckets, `statPriority` / `macroState` and the whole `macroBar` table |
| `Categories.lua`              | `KCM.Categories`     | Metadata (macro name, spec-awareness, ranker/classifier key, `clients`); composite rows for HP_AIO / MP_AIO. Retail only: VANTUS, AUG_RUNE, BLOODLUST, BATTLE_REZ. WoW Forever only: ELIXIR, SCROLL, BANDAGE, PROT_POT (each with its own seed file below, empty on Retail) |
| `Defaults_StatPriority.lua`   | `KCM.SEED.STAT_PRIORITY` | Primary + ordered secondary stats per `<classID>_<specID>` (Retail); a `ranked` list per Forever talent tree, `<classID>_t<index>` with `t0` the class-wide order, and `KCM.SEED.STAT_TREES` naming the trees (CM-51) |
| `Defaults_Food.lua`           | `KCM.SEED.FOOD`      | Basic Well Fed food (non-stat); may include spell sentinels (e.g. Recuperate) |
| `Defaults_Drink.lua`          | `KCM.SEED.DRINK`     | Mana-recovery drinks                                         |
| `Defaults_StatFood.lua`       | `KCM.SEED.STAT_FOOD` | Cooked stat meals (feasts excluded)                          |
| `Defaults_HPPot.lua`          | `KCM.SEED.HP_POT`    | Direct-heal potions (no absorb/shield)                       |
| `Defaults_MPPot.lua`          | `KCM.SEED.MP_POT`    | Mana-restoration potions                                     |
| `Defaults_Healthstone.lua`    | `KCM.SEED.HS`        | Warlock Healthstones (Forever: every vanilla rank)           |
| `Defaults_Bandage.lua`        | `KCM.SEED.BANDAGE`   | WoW Forever only: First Aid bandages, ranked by the heal     |
| `Defaults_CombatPot.lua`      | `KCM.SEED.CMBT_POT`  | Offensive combat potions (utility potions excluded)          |
| `Defaults_Flask.lua`          | `KCM.SEED.FLASK`     | Flasks / Alchemist's Concoctions                             |
| `Defaults_Elixir.lua`         | `KCM.SEED.ELIXIR`    | WoW Forever only: elixirs, one per stat per band (utility out) |
| `Defaults_ProtPot.lua`        | `KCM.SEED.PROT_POT`  | WoW Forever only: protection potions, one per school per band |
| `Defaults_Scroll.lua`         | `KCM.SEED.SCROLL`    | WoW Forever only: stat scrolls, one per stat per band        |
| `Defaults_Vantus.lua`         | `KCM.SEED.VANTUS`    | Per-raid Vantus (Versatility) runes                          |
| `Defaults_WpnEnch.lua`        | `KCM.SEED.WPN_ENCH`  | Weapon oils / whetstones / weightstones (per-hand)           |
| `Defaults_Poison.lua`         | `KCM.SEED.POISON` (+ `POISON_FAMILY`, `KCM.POISON_MODEL`) | Rogue poisons: Forever's item ranks per family, Retail's poison spells |
| `Defaults_AugRune.lua`        | `KCM.SEED.AUG_RUNE`  | Augment runes (primary stat; reusable ones break ties)       |
| `Defaults_Bloodlust.lua`      | `KCM.SEED.BLOODLUST`, `KCM.SEED.CLASS_GATE` | Raid haste (spell forms per class, then drums as the item fallback); seed-plus-user-added only, no Classifier matcher; IDs unverified, sourced from wikis pending in-game confirmation |
| `Defaults_BattleRez.lua`      | `KCM.SEED.BATTLE_REZ` | Combat resurrection (spell forms per class, then Emergency Soul Link as the item fallback); seed-plus-user-added only, no Classifier matcher; IDs unverified, sourced from wikis pending in-game confirmation |

Composite categories (`HP_AIO`, `MP_AIO`) have **no seed file** — they compose other categories' picks at recompute time.

`BLOODLUST` and `BATTLE_REZ` are deliberately **not** auto-discovering — unlike every other category above, there is no `Classifier.lua` matcher for them, so bag items never join the candidate set on their own. Only the seed and anything a user adds by ID appear.

## Category scope decisions

- **No feasts.** Personal feasts and raid feasts are deliberately excluded from `STAT_FOOD`. Users wanting a feast macro can add the item ID manually.
- **No bandages on Retail.** Bandage category was considered and cut; first aid is a separate workflow. WoW Forever has one (BANDAGE, owner ruling 2026-11-08).
- **No utility potions** in `CMBT_POT` (invisibility, slow fall, swiftness, absorb potions are not throughput).
- **Healthstones** are always listed; on non-warlock characters the bag scan simply returns zero count and the macro falls back to its `emptyText`.
- **WoW Forever seeds the top tier per band** (owner ruling 2026-11-27, issue #46): see below.

## WoW Forever's lists

Built on 2026-11-27 from offline stores, because no more in-game probe runs were possible then: Forever's own DB2 on wago.tools (product `wowf`, 1.60.1.71139), ForeverDB (the installed WoW Forever data addon, GPL-3.0, read as evidence of which items exist and where they come from; no row of it is copied into the repo), the owner's Auctionator auction-house data and the `/cm probe seed` store. The first run is `docs/seed-research/2026-11-27-forever/`, and later runs add to it (the newest bundle there is current); each id's comment names its evidence (`Evidence: ForeverDB (vendor, drop), AH, probe (ah)`).

- **One item per ~10-level band** (by required level: 1-9, 10-19, ..., 50-60) per list. A bandage, gated by First Aid rather than level, bands by its required skill over five; a level-0 item by its item level less ten.
- **Per stat** for `STAT_FOOD`, `ELIXIR`, `SCROLL`, `FLASK` and `CMBT_POT` (spec-aware like the other four), **per school** for `PROT_POT`, **per weapon kind** for `WPN_ENCH` (a stone for a blade, a weightstone for a mace, an oil for a caster, since the picker works per hand).
- **The top tier** is an item a vendor sells or the auction house trades before one only a drop, quest or recipe names, then the higher item level. An item no source records (a DB2-only ghost) and one its own text confines to a zone or battleground never enter.
- **Header rules still apply:** no utility potion, elixir, flask or scroll, no heal with a drawback (Forever's Discolored potions), no situational undead-only oil or stone, no Well Fed food without a combat stat. No poison: the Rogue poison category owns those.
- **Healthstones:** `HEALTHSTONE_IDS` in `core/Classifier.lua` is one list per client, and Forever's carries every vanilla rank with its two Improved Healthstone variants, because HS matches on that whitelist alone.

---

# Refresh procedure

The playbook for re-running the seed refresh when Blizzard adds new consumables or bumps a patch. Re-run at the start of each content patch and any time a user reports that an expected item isn't showing up.

## Sources (in order of preference)

1. **In-game vendors and dump commands.** Primary source for Midnight seed lists. The seed probe (`/cm probe seed mouseover|vendor|auction`, [docs/seed-probe.md](../docs/seed-probe.md)) records every field a seed list needs, on Retail and WoW Forever, into `db.global.probe`. Walk the relevant vendor (e.g. the Silvermoon innkeeper for FOOD/DRINK), note the item IDs, and run `/cm dump item <id>` to confirm subType / classID / classified bucket. The Silvermoon innkeeper is the canonical source for `FOOD` and `DRINK` in Midnight (vendor IDs 260254–260264). For batch name lookups paste the `/run` snippet under [In-game name dump](#in-game-name-dump) below.

2. **Method.gg — "List of all Midnight Consumables, Enchants and Gems"**
   [https://www.method.gg/guides/list-of-all-midnight-consumables-enchants-and-gems](https://www.method.gg/guides/list-of-all-midnight-consumables-enchants-and-gems)
   Single page covering combat potions, healing/mana potions, utility potions, flasks/phials, stat food, and feasts with itemIDs and stat tags. Useful as a starting list to seed the working set, then verify in-game. Fetches reliably via WebFetch.

3. **Warcraft Wiki — profession recipe pages**
   [https://warcraft.wiki.gg/wiki/Midnight_alchemy_recipes](https://warcraft.wiki.gg/wiki/Midnight_alchemy_recipes)
   [https://warcraft.wiki.gg/wiki/Midnight_cooking_recipes](https://warcraft.wiki.gg/wiki/Midnight_cooking_recipes)
   Recipe-result names and categorization. Useful to cross-check what Method.gg lists and to catch items Method.gg omits.

4. **archon.gg** — the method for `Defaults_StatPriority.lua` (Mythic+ "this week" ranking). See the comment header inside that file for the exact URL pattern and refresh procedure. The 2026-11-27 refresh used the CurseForge addon "Stat Priority" (Icy Veins data) instead, because archon.gg answered HTTP 403 (owner ruling, issue #48).

5. **Wowhead / wowdb — manual browser only.** Both sites front their pages with Cloudflare and return HTTP 403 to WebFetch / curl. Open in a real browser if you need the item DB; do NOT waste time scripting against them.

   Useful URLs (for browser):
   - [https://www.wowhead.com/items/consumables/potions?filter=166:128;12:3;0:0](https://www.wowhead.com/items/consumables/potions?filter=166:128;12:3;0:0)
   - [https://www.wowhead.com/items/consumables/flasks?filter=166:128;12:3;0:0](https://www.wowhead.com/items/consumables/flasks?filter=166:128;12:3;0:0)
   - [https://www.wowhead.com/items/consumables/food-and-drinks?filter=166:128;12:3;0:0](https://www.wowhead.com/items/consumables/food-and-drinks?filter=166:128;12:3;0:0)

   Filter is Midnight (patch 12.0.x) with quality ≥ rare.

## In-game name dump

Paste this single `/run` line in chat with whatever IDs you need. It preloads each item, then opens a copyable edit box:

```
/run StaticPopupDialogs.KCMDUMP={text="Copy:",button1="OK",hasEditBox=true,editBoxWidth=400,OnShow=function(s)s.editBox:SetText(_G.KCM_DUMP)s.editBox:HighlightText()end,timeout=0,whileDead=true,hideOnEscape=true} local ids={260254,260255,260256,260257,260258,260259,260260,260261,260262,260263,260264} local t={} for _,id in ipairs(ids) do C_Item.RequestLoadItemDataByID(id) table.insert(t,id.."="..(C_Item.GetItemNameByID(id) or "?")) end _G.KCM_DUMP=table.concat(t,"; ") StaticPopup_Show("KCMDUMP")
```

Replace the `ids = { ... }` list with whatever IDs you need to label. If a line comes back as `<id>=?` the item wasn't cached yet — run the command a second time and the entries will fill in.

## Procedure

1. **Collect candidate item IDs.** (Retail; WoW Forever's lists come from the seed tool, [above](#wow-forevers-lists).) For FOOD and DRINK, walk the Silvermoon innkeeper in-game and grab their stock. For everything else, start from Method.gg and the Wiki and verify in-game. Group the working list by seed file (`HP_POT`, `MP_POT`, `CMBT_POT`, `FLASK`, `STAT_FOOD`, `FOOD`, `DRINK`). Exclude `HS` — healthstone IDs are a fixed two-entry whitelist in `Defaults_Healthstone.lua`.

2. **Disambiguate dual-purpose items.** Some potions do more than one thing:
   - Refreshing Serum (241306) restores both HP and mana — seed it in both `HP_POT` and `MP_POT`.
   - Potion of Devoured Dreams (241294) restores mana but also has a combat effect — Method.gg lists it under mana potions, wiki under void combat potions. We seed it as `MP_POT` because that's the primary effect; the Classifier may also match it as `CMBT_POT`.
   - Void-Shrouded Tincture (241302) is invisibility — classifier-wise a short-duration potion, but not a throughput buff. Do NOT seed in `CMBT_POT`.

3. **Verify item class (rarely needed).** Classification keys on the numeric `classID`/`subClassID` (Consumable=0; Potion=1, Flask/Phial=3, Food & Drink=5), which are locale-independent and survive Blizzard's display-string renames — a subtype rename no longer needs a code change. Confirm an item's class with `/cm dump item <id>` (the `instant:` line shows `classID`/`subClassID`); only a brand-new consumable subclass would need a `core/Classifier.lua` edit.

4. **Check for new stat-buff phrasings.** The TooltipCache parser matches specific stat names ("Critical Strike", "Haste", etc.) AND the wildcard phrasing `"<amount> of your highest secondary stat"`. If a new potion reads differently (e.g. `"of your primary stat"` or `"of a random secondary stat"`), extend `parseStatBuffs` in `core/TooltipCache.lua` and the corresponding special case in `modules/Ranker.lua`. The wildcard token (`TOP_SECONDARY`) is resolved in `secondaryWeight`, which `statWeight` delegates to for every non-primary stat; a new PRIMARY-side alias token goes in the module-level `PRIMARY_ALIAS` table that `statWeight` reads.

5. **Quality tier variants.** Midnight consumables come in multiple quality tiers — e.g. the Method.gg-listed ID is often the base quality and users may carry a `+1` / `+2` variant (different itemID, same name, different stat amount). The Classifier matches all tiers because they share the same item subclass; auto-discovery picks them up. You do NOT need to seed every tier — seed the base ID only. `VANTUS` is the exception: it lists both crafting qualities, because the whitelist alone matches (owner ruling 2026-12-31).

6. **Update the seed files.** One file per category; see `Defaults_HPPot.lua` for the template. Keep the header comment's `Source:` and `Last refresh:` lines accurate.

7. **Verify in game.** For each updated category run:
   ```
   /cm dump pick <catKey>
   ```
   The `pick` dump prints the effective priority list with per-entry Ranker scores AND the owned-item walk result, so you can confirm the seed ordering and the actual pick in one shot. `<catKey>` is the lower- or upper-case category key (e.g. `flask`, `HP_POT`, `hp_aio`).

   For full coverage after a seed refresh — especially if the refresh introduced a new subType or tooltip phrasing — also run the [Discovery checks](../docs/smoke-tests.md#discovery) and the quick pass MACRO-1 ([Macros](../docs/smoke-tests.md#macros)) from the smoke-test suite.

## Validating against the game's data

After a patch, and after a hand refresh, run the seed validator: `/dev-copilot:wow-validate-seeds ConsumableMaster retail` (and `forever`). It checks every list in this folder, and the `core/Classifier.lua` whitelists, against the client's own DB2 tables on wago.tools for one pinned build: an id the build no longer has, a name that disagrees with its comment, an item whose class no longer fits its list, and the items a list's rule admits but the list lacks (Retail: the current expansion; WoW Forever: its own subclasses, with an item's sources as evidence, issue #46). Every candidate gets a ruling recorded as data, so the next run shows only what is new. The tool is `tools/seeds/seeds.py`; the procedure, the rules a ruling follows and what each list's rule is are in [docs/validate-seeds.md](../docs/validate-seeds.md), and each run is a frozen bundle under `docs/seed-research/`. It does not replace the in-game checks above: DB2 holds no vendor stock (so `FOOD` and `DRINK` get no candidates) and says what an item does, not what a player uses.

## Common pitfalls

- **"Name fabrication" trap.** Do NOT guess item names from itemIDs. The prior seed had ~30 invented stat-food names ("Sizzling Steak Sandwich", etc.) that didn't match any real item. Always cross-check with the in-game name dump snippet, `/cm dump item`, or Method.gg.

- **Cloudflare blocking on item DBs.** Both Wowhead and wowdb sit behind Cloudflare and return HTTP 403 to WebFetch / curl — open them in a real browser if needed. Method.gg renders server-side and fetches reliably.

- **Spec-aware seed is a flat list.** `CMBT_POT`, `FLASK`, and `STAT_FOOD` are spec-aware at runtime via `bySpec[specKey]`, but their seed arrays are FLAT (no per-spec buckets). The Ranker picks the best fit for the active spec via stat priority. Don't attempt to split the seed by spec.

- **Phial pollution in FLASK.** Haranir profession phials share the Flask/Phial subclass (subClassID 3). They classify as FLASK on auto-discovery but NOT in the seed. Keep them out of `Defaults_Flask.lua` so the default priority list stays combat-focused.

All IDs should be treated as data, not code — corrections welcome.
