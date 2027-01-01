# Consumable Master (Retail and Forever)

![Interface](https://img.shields.io/badge/Midnight-12.1.7-purple)
![Interface](https://img.shields.io/badge/Forever-1.60.1-brown)
![CurseForge Version](https://img.shields.io/curseforge/v/1522944)
<br>
[![License](https://img.shields.io/badge/License-MIT-orange)](LICENSE)
[![Standard](https://img.shields.io/badge/Ka0s-WoW_Addon_Standard-yellow)](https://github.com/tusharsaxena/WowAddonStandards)
[![Tests](https://img.shields.io/badge/Tests-1804%2F1804_passing-green)](docs/automated-tests/RESULTS.md)

![Consumable Master: The best consumable in your bags, one macro each](https://media.forgecdn.net/attachments/2505/170/consumablemaster-showcase-webp.webp)

Consumable Master keeps a fixed set of account-wide macros pointed at the best consumable in your bags: fourteen categories, plus two combo macros that switch depending on whether you're fighting. Put your food, flask and potion macros on your bars once and you never have to rebuild them.

Loot something better, change spec, reload or drop out of combat, and each macro re-points at your current best pick. Usually that's an item. Where a class ability does the job (Recuperate, for one), it's the spell. One set covers every character you have. The addon finds its macros by name rather than by slot, so you can shuffle them around your macro list and they'll keep working next to macros of your own.

> English game clients only, for now. To work out how much a consumable heals, or which stats it grants, the addon reads the item's tooltip, and it only understands English text. Other clients aren't fully supported yet, although item and weapon *type* detection already works on any client. Full localization is planned for a later release.

| #  |Category                                                     |Macro         |Spec-aware? |
| -- |------------------------------------------------------------ |------------- |----------- |
| 1  |Basic / conjured food                                        |<code>KCM_FOOD</code> |No          |
| 2  |Drink (mana regen)                                           |<code>KCM_DRINK</code> |No          |
| 3  |Healing potion                                               |<code>KCM_HP_POT</code> |No          |
| 4  |Mana potion                                                  |<code>KCM_MP_POT</code> |No          |
| 5  |Warlock healthstone                                          |<code>KCM_HS</code> |No          |
| 6  |Vantus rune (raid Versatility)                               |<code>KCM_VANTUS</code> |No          |
| 7  |Flask                                                        |<code>KCM_FLASK</code> |<strong>Yes</strong> |
| 8  |Combat potion (throughput)                                   |<code>KCM_CMBT_POT</code> |<strong>Yes</strong> |
| 9  |Stat food                                                    |<code>KCM_STAT_FOOD</code> |<strong>Yes</strong> |
| 10 |Weapon enchant (oil / stone, per hand, weapon-type aware)    |<code>KCM_WPN_ENCH</code> |<strong>Yes</strong> |
| 11 |Rogue poison (the next poison missing from your weapons)     |<code>KCM_POISON</code> |No          |
| 12 |Augment rune (primary stat, reusable-aware)                  |<code>KCM_AUG_RUNE</code> |No          |
| 13 |Bloodlust / Heroism / Time Warp (raid haste, incl. drums)     |<code>KCM_BLOODLUST</code> |No          |
| 14 |Battle resurrection                                          |<code>KCM_BATTLE_REZ</code> |No          |
| 15 |All-in-one health (combat: HS → HP pot, out of combat: food) |<code>KCM_HP_AIO</code> |No          |
| 16 |All-in-one mana (combat: MP pot, out of combat: drink)       |<code>KCM_MP_AIO</code> |No          |

On WoW Forever four of these (Vantus rune, augment rune, Bloodlust and battle resurrection) are swapped for Elixir, Scroll, Bandage and Protection potion macros. The FAQ has the details.

Supports Retail and WoW Forever.

## Screenshots

**_The right item, every time_**

![The right item, every time](https://media.forgecdn.net/attachments/2505/171/consumablemaster-showcase-01-jpg.jpg)

**_Every macro, one bar_**

![Every macro, one bar](https://media.forgecdn.net/attachments/2505/172/consumablemaster-showcase-02-jpg.jpg)

**_See why it picked that_**

![See why it picked that](https://media.forgecdn.net/attachments/2505/173/consumablemaster-showcase-03-jpg.jpg)

**_Ranked by your stats_**

![Ranked by your stats](https://media.forgecdn.net/attachments/2505/174/consumablemaster-showcase-04-jpg.jpg)

**_Nine skins, one click_**

![Nine skins, one click](https://media.forgecdn.net/attachments/2505/175/consumablemaster-showcase-05-jpg.jpg)

## Usage

### Getting started

Log in after installing and all sixteen macros are already there, scored from what's in your bags, along with a bar of the addon's own that holds them. The bar starts unlocked so you can drag it into place.

Getting the picks right for your character takes four steps, in this order: put the macros within reach, set your stat order, check the picks, and overrule anything you disagree with. Left-click the minimap button for the settings; right-click it for the Enabled and Locked switches and the skin selector. `/cm disable` switches the whole addon off until `/cm enable`.

### The macro bar

The addon's own bar is the easy way to keep the macros within reach. `/cm lock`, or **Lock frame** on General → Master controls, pins it in place, and `/cm unlock` frees it again. The unlocked bar doubles as the addon's test mode: it stays on screen out of combat even if a visibility setting would hide it, so you can always find it and check your layout. A strip along its edge carries a **?** that explains the drag moves, a gear that opens the Macro Bar settings, and an **X** that hides the bar until `/cm bar on`.

Hover the shaded strip along the edge of a button and a flyout lists everything in that category you can use right now, best first. If you'd rather use your own bars, drag the macros out of the macro window, or grab the small icon under the title of a category tab on the Macros page. `/cm bar off` hides the addon's bar, a bare `/cm bar` toggles it, and `/cm bar reset` moves it back to the middle of the screen.

The Macro Bar page covers the rest of the bar: layout, size, colors, labels and the flyout, showing it only in or out of combat, fading it until you hover, and on its Buttons tab which buttons it shows and in what order. Each button shows how many of its item you're carrying; the Button appearance tab sizes and moves that count, and **Empty button opacity** there fades a button whose macro has nothing to use.

### Stat priority

Flask, Combat Potion, Stat Food and Weapon Enchant rank by the stats your spec wants, and they read that order from the Stat Priority page. Drag Crit, Haste, Mastery and Versatility into the order you want. Click a stat's green tick to drop it to the bottom, where it counts for nothing. The banner names the spec you're editing, and its **Follow my current spec** box keeps the page on the spec you're playing; pick another spec and it unticks, so you can edit that one through a respec.

On WoW Forever there's no primary stat to pick: the page is one list of every stat Forever's consumables give, from Strength and Spirit to spell damage by school, healing, armor and mana per 5 sec. The order follows your talents: the tree with the most points spent picks it, so a Feral Druid ranks Strength and Agility and a Restoration Druid ranks healing, and it changes when you respec or spend points. With no points spent, or two trees tied, you get your class's general order. Each class and tree starts with a sensible order for you to adjust.

### The Macros page

Each category has a tab on the Macros page that lists its candidates in order. A green check marks the ones you own, and a yellow star marks the one the macro is using right now. The blue info button on each row explains why it landed where it did. A macro with nothing to use shows a cooking pot (a note on WoW Forever), and the **Empty macro icon** row at the top of the Macros page, above the tabs, swaps that for any icon you like, one choice for every category.

Overrule anything you disagree with. Drag a row by its handle and drop it higher to pin it above the score. Press × to block it, and a later bag scan won't put it back. For something the addon has never heard of, use **Add an item or spell** near the top of the tab: pick Item or Spell, then type the ID or the name, or shift-click it into the box. `/cm priority`, `/cm stat` and `/cm aio` make the same changes from chat, and each one typed on its own lists what it takes.

After that the macros look after themselves. If a pick ever looks stale, `/cm resync` checks them all again. An item the addon found in your bags drops off its list once it's been gone for 30 days; that cleanup runs at login, and `/cm gc` runs it now.

### Poison, combo and Battle Rez macros

The Rogue poison macro exists for every class; for anyone who isn't a rogue it just prints `[CM] no poison available`, as the Healthstone macro does for non-warlocks. On Retail, poisons are rogue spells that coat both weapons. You put your Lethal and Non-lethal poisons in order on the Poison tab (untick **In macro** on any you never want), and out of combat the macro casts the first one you know that isn't on your weapons, lethal first. It keeps one of each up, or two of each if you've taken Dragon-Tempered Blades. Once they're all applied, clicking it just prints a note.

The AIO Health and AIO Mana tabs choose what feeds each combo macro: tick the categories for the in-combat and out-of-combat halves and drag them into order. On Retail the Battle Rez macro casts on whoever you're hovering, a raid frame or a corpse, and falls back to your target. Untick **Cast on mouseover** on its tab to use your target only.

### Skins and fades

The first time you log in on a profile, a small window asks you to choose a skin, and `/cm skin` opens that skin picker again whenever you want it. Click a skin in the list and the macro bar tries it on straight away; the settings panel joins in only if you untick **Ignore settings panel**. Press **Apply** to keep it, or close the window to keep the skin you had. The first time, that's Ka0s Default on Retail and the WoW Forever skin on Forever. The picker unlocks the bar while it's open so you can see the skin on it; the eye button toggles that, and closing the picker restores the lock. General → **Skin** changes the skin too, sets the font outline, and can copy your pick to your other Ka0s addons. If you run EllesmereUI, choose it as the skin source there and the addon wears EllesmereUI's look. The macro bar's edges and label font follow the skin until you untick **Use the skin's border** or **Use the skin's font** on the Macro Bar page.

The macro bar and the addon's own windows fade in when they appear, and the debug console fades out too. General → **Window** turns the fade off or sets how long it takes each way, from 0 (no fade) to a second. **Tool window scale** on the same tab makes those windows bigger or smaller. The bar still disappears at once when you hide it, because it holds the secure buttons your clicks go through.

Everything else is on the addon's page under Settings → AddOns, which `/cm` (or `/cm config`) opens, and `/cm help` (or `/consumablemaster help`) lists every command.

## How picking & ranking works

The macros are ordinary WoW macros. The addon creates and edits them with the game's own macro functions, which is why any bar addon can hold them. The game locks those functions during combat, so a better pick found mid-fight waits until you leave combat.

Each macro is built like this.

- Gather the candidates. That's everything in the built-in default list, anything you added by hand and anything found in your bags, minus whatever you blocked with **×**.
- Score each candidate. Higher is better, and each category scores differently:
  - Food and Drink score on how much they heal or restore, with a bonus for conjured items and percentage-based ones. That's why Midnight's %-based food beats older flat food.
  - HP and MP potions score on how much they restore. An instant potion beats a heal-over-time one unless the heal-over-time total is more than 20% bigger. A slightly larger slow heal won't win you an emergency.
  - For Stat Food, Combat Potion and Flask, what counts is how well the item matches your spec's stat priority. Primary stat always beats secondary. Among secondary stats, the ones you put earlier count for more. On WoW Forever a stat one place higher in your list always wins, whatever the amounts; between two items with the same stat, the bigger amount wins, and an item whose stat you've ranked beats one whose stat you haven't, whatever its item level.
  - Weapon Enchant checks each equipped weapon on its own. Attack Power oils and stones score highest for Strength and Agility specs, and Spell Power ones for Intellect specs, since that's each spec's real throughput stat. Other oils rank by your stat priority. The addon also tags every enhancement from its tooltip as bladed (whetstone), blunt (weightstone) or any (oil), and only considers the ones that match that hand's weapon. Dual-wield a sword and a mace and you can end up with a whetstone on one hand and a weightstone on the other. A hand that's empty, or has nothing valid to apply, is dropped from the macro. Swap weapons and the macro follows immediately, without a reload.
  - Augment Rune picks the rune that grants the most primary stat. "Permanent" runes like Ethereal and Dreambound don't give a longer buff. They just aren't consumed, so they win ties and nothing else. The addon discovers new runes from their tooltip, which means a future one works without an addon update.
  - Healthstone has a small preference for modern auto-leveling stones over old ones. On WoW Forever there is no preference: the highest rank wins, so a Major Healthstone beats a Minor one.
  - Rogue poisons on WoW Forever rank by the level a rank needs, so Instant Poison II beats Instant Poison. Each hand then takes the best one of the family you chose for it. On Retail, poisons are spells, and your order on the Poison tab decides what the macro casts.
  - On WoW Forever, Elixir and Scroll rank by your stat priority, the same way Flask does. One whose stat your spec doesn't use still makes the list, below the ones it does, ordered by the size of its effect. Bandages rank on how much they heal, and protection potions on how much damage they absorb, whatever the school.
  - Spell entries are class abilities (Recuperate as a Food entry, say). They score above every item, so they sit at the top by default. Pin items above them if you prefer.
- Apply your pins. Any rows you dragged into place override the score.
- Pick the first one you have, meaning the first item you own or spell you know. If you have none of them, clicking the macro prints a short note instead, such as `[CM] no food in bags`.

Hover the blue info button on any row to see exactly why it landed where it did.

## FAQ

| Question | Answer |
|----------|--------|
| Does it work on WoW Forever? | Yes, from the same download. The set is a little different there, because vanilla Azeroth has no Vantus runes, augment runes, Bloodlust or battle resurrection. Those four macros don't exist there. Forever gets four of its own instead: <code>KCM_ELIXIR</code> (spec-aware, by your stat priority), <code>KCM_SCROLL</code> (spec-aware, the same way), <code>KCM_BANDAGE</code> (the biggest heal) and <code>KCM_PROT_POT</code> (protection potions, the biggest absorb). With the rogue poison macro that makes fourteen categories plus the two combo macros. There, poisons are items, and you pick a family for each hand on the Poison tab (Instant in the main hand and Deadly in the off hand to start with). The macro applies the best rank of that family you carry. If you have none of it, it uses the best poison you do carry. Forever ships its own built-in item lists, the best item of each level range (per stat, for the stat-based ones), so a macro has something to show before your bags are scanned; anything else you carry is found in your bags as usual. |
| Will this delete or overwrite my existing macros? | No. The addon finds its macros by name, never by slot, and it only ever touches its own. It never reads, moves or deletes yours. If you delete one of its macros by hand, it comes back on the next update. |
| Do the macros work across all my characters? | Yes. They're account-wide, so every character shares one set, and your priority lists and stat choices are shared too. |
| Why are some categories per-spec and others aren't? | Flask, Combat Potion, Stat Food and Weapon Enchant depend on your stat priority, which changes with your spec. Weapon Enchant also looks at your weapon types. Food, Drink, HP Potion, MP Potion, Healthstone, Augment Rune, Vantus, Bloodlust and Battle Rez rank the same for every spec, so they share one list. On WoW Forever, Elixir and Scroll are per-spec too, and Bandage and Protection Potion share one list. |
| How does it pick weapon enchants when I'm dual-wielding? | It picks for each hand separately. A whetstone only goes on a bladed weapon and a weightstone only on a blunt one. Oils fit any weapon at all, including a bow, gun or wand, which can't take a stone. So a sword-and-mace pair can end up with a different enhancement on each hand. A hand with nothing equipped is left out of the macro. Swapping weapons updates it right away, and you don't need to reload. |
| Why isn't it using my reusable (permanent) augment rune? | That's deliberate. A reusable rune like Ethereal or Dreambound doesn't give a longer buff. It just isn't consumed, so it only wins when it ties the best rune on primary stat. If a single-use rune grants more stat, the addon picks that one instead. Drag the reusable one to the top of its list if you'd rather never spend charges. |
| How do I add an item or spell the addon doesn't know about? | Open the category's tab on the Macros page and use **Add an item or spell**, under the Macro heading. Choose **Item** or **Spell**, then type the ID or the name, or shift-click the item (or spell) into the box, and press Enter or click **Add**. If it can't be found, the line under the box says so. An item's name only works once the game has seen that item this session. |
| How do I force a specific item to always win? | Grab its row by the drag handle and drop it where you want it. A pinned item overrides the automatic ranking. |
| How do I permanently remove an item? | Press **×** on its row. That blocks it, so it won't get auto-added again. **Reset category…** or **Reset all priorities…** clears the block. |
| Does it work with ElvUI / Bartender / other bar addons? | Yes. The macros are plain WoW macros. If a picked item's icon doesn't show on the bar, see Troubleshooting; a one-time **Force rewrite macros** plus `/reload` usually sorts it out after an upgrade. |
| Can I use this in a non-English client? | Not fully, yet. Item and weapon *type* detection works on any client, but the addon reads heal, mana and stat amounts out of the tooltip text, and it expects that text in English. Full localization is planned for a later release. |
| Will new patch flasks / potions work automatically? | Usually. It scans your bags and recognizes anything that matches by type and tooltip, so a freshly looted new flask joins the list on the next bag update. If a patch renames something, please file an issue. |
| Why does a smaller instant HP potion beat a bigger heal-over-time one? | When you're about to die, an instant restore is usually what you want. The heal-over-time potion only wins if its total is more than 20% bigger. Pin the heal-over-time potion above the instant one to override that. |

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| Action bar shows a cooking-pot icon (a note on WoW Forever) instead of the picked item's icon. | Run **Force rewrite macros** on General → Maintenance (or `/cm rewritemacros`), then `/reload`. Some bar addons hold the old icon until the button redraws. |
| The macro shows the cooking pot (the note, on WoW Forever) but I _do_ own the item. | Run `/cm dump pick catKey` (e.g. `/cm dump pick FLASK`) to list every candidate with its score and owned status in the debug console (use **Copy** to share it). If your item isn't there, it is blocked or its tooltip hasn't loaded yet. |
| I just looted a better food / flask but the macro didn't update. | Give it a second; bag updates are batched. If nothing changes, run `/cm resync`. If it happened in combat, the macro updates when you leave combat. |
| My macro changed but my action bar didn't. | `/reload`. Some bar addons cache icons and don't redraw on every macro change. |
| Swapped specs but the flask / combat-potion / stat-food / weapon-enchant macro didn't update. | Run `/cm resync`, and check that the viewed spec on the **Stat Priority** page matches the spec you are actually playing. |
| The poison macro says every poison is applied, but one fell off. | On Retail the macro is rebuilt out of combat. If a poison wore off during a fight, the macro catches up when the fight ends. Run `/cm dump pick POISON` to see which poisons it wants and what it will cast next. |
| Only one weapon got an enchant, or a hand was left bare. | Either that hand has nothing equipped, or you own nothing that fits it. Whetstones need a bladed weapon, weightstones need a blunt one, and oils fit anything. The Weapon Enchant tab names each hand's weapon type above the list, so a hand reading **no stone (oils only)** wants an oil. |
| I opened the debug console but nothing shows up in it. | The window and the logging are two separate switches, and that's what trips people up. A bare `/cm debug` only shows or hides the window and never turns logging on. `/cm debug on` (or the window's **Debug: ON/OFF** toggle) is what captures output. The log also clears on every login. |
| `/cm dump item id` shows a type the addon doesn't recognize. | A patch probably renamed that item type. Please file an issue with the type shown in the dump. |
| Chat says "macro body exceeds 255 bytes" once on login. | WoW limits macros to 255 characters. The addon won't write a broken macro, so it leaves that category on its empty note instead. Please report it with the category name. |
| Chat says it "gave up on a macro after 3 failed writes". | Something keeps blocking the macro write, usually another addon getting in the way. Follow [Reporting a bug](#reporting-a-bug) below and reproduce the failed writes at the first step. |
| `/cm resetall` or "Reset all settings" says it didn't work. | The addon's saved data hasn't finished loading. Reload and try again. |
| `/cm resetall` or "Reset all settings" says "reset not run". | You were in combat, so nothing was reset. Run it again once combat ends. |
| I want to restore a default list after removing items by hand. | **Reset category…** clears that one category. **Defaults** at the top of the Macros page resets every tab at once, after asking, and keeps your stat order. **Reset all priorities…** on General → Maintenance clears every category and every stat choice. **Reset all settings** puts the whole profile back the way it shipped. |
| I want different settings on different characters. | The **Profiles** page creates, switches, copies, resets and deletes profiles. `/cm profile` lists them, and `/cm profile name` switches to one you already have. Everything moves with the profile: the priority lists, the stat order, the macro bar and where it sits. The macros rewrite themselves on the spot. They are shared by the whole account, so two characters on different profiles take turns rewriting the same set. |
| After an update the macro bar lost its edges and the labels changed font. | The bar now follows your skin, and Ka0s Default draws no edge around the bar unless you picked a border style, a thin one around each button and the Prototype font. Your own choices were kept: untick **Use the skin's border** on Macro Bar → Bar appearance and Button appearance, and **Use the skin's font** on Macro Bar → Text, to get them back. Or pick another skin on General → **Skin**, or type `/cm skin` to open the skin picker again. |
| After an update the bar's colors changed. | The bar now follows your skin, colors and label shadow included, and every profile moved over once. Your own colors are still stored: untick **Use the skin's color** beside a swatch, or **Use the skin's shadow** on Macro Bar → Text, and they come back. |
| The labels lost their outline, or I want it off. | The labels' **Font flags** (Macro Bar → Text) are **From skin** unless you picked one, so they follow **Font outline** on General → **Skin**: *All text* and *HUD text only* outline them, *Off* does not. Pick a flag there to keep it whatever the Skin tab says. |
| Something looks wrong and I want to report it. | Follow [Reporting a bug](#reporting-a-bug) below. |

## Reporting a bug

- Type `/cm debug on` and reproduce the bug.
- Type `/cm diagnostics`.
- If the debug window isn't open, open it with `/cm debug`. Press **Copy**, copy the entire output, and include it with your bug report.

The report is added after the debug trace in the same window, so one copy carries both.

## Issues and feature requests

Bugs, feature requests and planned work all live on GitHub: [github.com/tusharsaxena/ConsumableMaster/issues](https://github.com/tusharsaxena/ConsumableMaster/issues). Please file them there rather than in comments. The tracker is the project's to-do list; a comment isn't.

## Version History

| Version | Date | Highlights |
|---------|------|------------|
| 2.3.0 | 2027-01-02 | - Added settings for the stack count on the macro bar and its flyouts: its size, the point of the button it sits at, and its offsets, all under Macro Bar > Button appearance<br>- Added **Empty button opacity**, which fades a button's icon while its macro has nothing to use<br>- Added a **Tool window scale** slider on General > Window that sizes the addon's own windows, such as the debug console and the skin picker, from half size to double<br>- Added new items to the built-in lists: on Retail, five stat meals, Smuggler's Enchanted Edge, the lower quality of Vantus Rune: Radiant and both qualities of Vantus Rune: Tides; on WoW Forever, Flask of Natural Accuracy |
| 2.2.0 | 2026-12-26 | - A Macros tab with a long item list opens at once: the first rows draw straight away and the rest follow over the next few frames. A drag, Remove or Add redraws the list once instead of twice<br>- The addon's work after a loading screen or at the end of combat (the bag scan, the macro bar build, macro edits held during the fight) now runs a frame later, off the frame where the game and other addons do theirs<br>- Long reports such as `/cm diagnostics` and `/cm dump categories` print their first lines at once and the rest a few lines a frame, so they no longer stall the game<br>- Game icons in the settings and on the macro bar are cropped the same way everywhere |
| 2.1.0 | 2026-12-17 | - On WoW Forever, stat priorities now follow the talent tree you've spent the most points in, each tree with its own order, and Druids get their settings rows back<br>- A talent change during a fight, such as a level-up off a kill, waits until combat ends before the stat order moves<br>- The macro bar fades in and out, and a new General > Window tab sets the fade for the bar and the addon's own windows<br>- Force resync, Force rewrite macros and the resets now say "not run" when you press them in combat, instead of promising to run after it |
| 2.0.0 | 2026-12-13 | - Now runs on WoW Forever too, with Elixir, Scroll, Bandage and Protection Potion macros, one stat priority list over Forever's stats, and built-in item lists for every level range<br>- New Rogue poison macro (`KCM_POISON`): on Retail it casts the next lethal or non-lethal poison missing from your weapons, on Forever it applies the best rank of the family you picked for each hand<br>- A skin picker on your first login, or `/cm skin` later, dresses the macro bar and the settings panel<br>- New **Empty macro icon** setting, a **Follow my current spec** checkbox on the Stat Priority banner, and `/cm gc` to clear items you haven't carried for 30 days<br>- Retail's default stat priorities refreshed, and updated for game patch 12.1.7 |
| 1.8.0 | 2026-10-09 | - `/cm profile` lists your profiles and switches between them from chat<br>- Fixed macro icons going blank after a /reload or relog mid-key; every macro is rewritten once the restriction lifts<br>- A macro that another character overwrote, or that you deleted, is now rewritten when you log in<br>- Devourer Demon Hunters get their own stat priority, so flasks, food and potions rank for Intellect instead of Agility<br>- Changing spec now picks up consumables in your bags for the new spec straight away |
| 1.7.0 | 2026-09-27 | - New Profiles page: create, switch, copy, reset and delete profiles, and every setting follows the active profile<br>- Minimap button, also shown in broker displays: left-click opens the settings, right-click offers Enabled and Locked. New `/cm enable` and `/cm disable`, and a bare `/cm` now opens the settings<br>- `/cm diagnostics` writes a snapshot for bug reports to the debug console<br>- Add by ID accepts an ID, a link or a name, suggests IDs as you type, and finds items by name even when they aren't in your bags<br>- Macro bar: an X on the unlocked drag handle hides the bar, and the Buttons tab is now a list you reorder by dragging |
| 1.6.2 | 2026-09-11 | - Fixed the AIO Health and AIO Mana tooltips on the macro bar showing the macro's text instead of the item or spell it will use |
| 1.6.1 | 2026-09-11 | - Fixed the macro bar and its flyouts doing nothing when clicked while WoW's "cast on key down" setting is on (the game's default) |
| 1.6.0 | 2026-09-10 | - **Maintenance** has its own tab on the General page again<br>- Fixed a refresh burst arming about a hundred and fifty timers to perform one rebuild<br>- Category registration is now refused in combat and replayed when combat ends, instead of tainting<br>- Fixed the info glyph lighting up a whole panel; it now matches Loot History's<br>- Updated for game patch 12.1.0 |
| 1.5.0 | 2026-07-13 | - Three new macros: weapon enchant (`KCM_WPN_ENCH`, best oil/stone per hand, weapon- and spec-aware), augment rune (`KCM_AUG_RUNE`, best primary-stat rune, reusable-aware), and Vantus rune (`KCM_VANTUS`). New on-screen debug console: a movable window with Copy and Clear, opened by `/cm debug` or the General → Debug console toggle (`/cm debug on/off`); logging now resets each login. Updated for World of Warcraft: Midnight (12.0.7). |
| 1.4.0 | 2026-05-03 | - Redesigned settings panel with Blizzard sub-categories and an About page; slash commands moved to `/cm` with a cyan `[CM]` chat tag; new `/cm list`, `/cm get`, and `/cm set` commands; master enable toggle; Stat Priority now follows your active spec automatically. |
| 1.3.0 | 2026-04-25 | - New combo macros `KCM_HP_AIO` and `KCM_MP_AIO` that switch picks based on whether you're in combat, with AIO Health and AIO Mana settings pages to toggle and reorder each side. |
| 1.2.1 | 2026-04-25 | - Fixed a Lua error on login. |
| 1.2.0 | 2026-04-24 | - Action-bar icons now show correctly on ElvUI, Bartender, and other bar addons; new `/cm rewritemacros` command (and Settings → General → Force rewrite macros); category drag icons now show the picked item's texture. |
| 1.1.0 | 2026-04-24 | - Stability fixes: pinned items no longer cause macros to flip back and forth, over-long macros fall back cleanly instead of breaking, and spell names appear without a reload. Category tabs can be reordered, and empty categories show a fallback icon. |
| 1.0.0 | 2026-04-24 | - Initial release: auto-updating account-wide macros across eight categories, spell entries in priority lists, an item/spell picker, and a per-row score tooltip that explains each ranking. |

## Credits

Icons: [Open Iconic](https://github.com/iconic/open-iconic) by Waybury, MIT license, and the **?** on the macro
bar's drag handle from [Phosphor](https://phosphoricons.com) by Phosphor Icons (MIT, the Fill weight). Only the icons
the addon draws are shipped, with their license text beside them.
