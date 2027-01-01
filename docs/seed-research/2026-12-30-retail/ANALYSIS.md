# Analysis — Retail seed validation, 2026-12-30 (build 12.1.7.71586)

Every Retail list in `defaults/Defaults_*.lua`, and the `HEALTHSTONE_IDS` (Retail's block), `VANTUS_IDS`
and `REUSABLE_AUG_IDS` whitelists, against the live Retail build on wago.tools (product `wow`,
12.1.7.71586), with the Retail auction house as a cross-check (`evidence.json`). The bundle was frozen
on 2026-12-30 with three candidates unruled. The owner ruled them, and the eleven candidates still
marked for owner review since 2026-11-15, on 2026-12-31. `RULINGS.md` has every ruling.

## What changed since 2026-11-27

| Check | Result |
| --- | --- |
| Flags (unnamed, renamed, misfiled, unmatched) | 0 |
| Candidates | 123: the 120 of the last run, and 3 new |
| Coverage gate | pass |
| Accepted, applied | 9 |

The three new candidates are the specializations of class 15 (Traveler), which 12.1.7 added.

## What was accepted

- **`STAT_FOOD`, five meals that raise the highest secondary stat:** Champion's Bento (242274), Flora
  Frenzy (255848), Venom-Spiced Cutlets (275258), Puffer Plate (275260) and Sweet-And-Sour Skewers
  (275261). The tooltip parser reads the wording as `TOP_SECONDARY` and the Ranker weighs it as the
  spec's best secondary stat, so no code changed.
- **`WPN_ENCH`:** Smuggler's Enchanted Edge (243737), in the lower crafting quality, like the list's other oils.
- **`VANTUS` and `VANTUS_IDS`:** the lower quality of Vantus Rune: Radiant (245879), and both qualities
  of Vantus Rune: Tides (272194, 272195). The whitelist alone matches a Vantus Rune, so a quality left out
  is never found in the bags. The contract's precedent and the file header now say so.

## What was rejected

- **`STAT_PRIORITY`:** Witch, Slayer and Inquisitor (15_1496 to 15_1498). No source for their secondary
  order was found, and DB2 does not say whether players can pick the class.
- **`WPN_ENCH`:** the higher quality of Smuggler's Enchanted Edge (243738), one quality tier per item.
- **`AUG_RUNE`:** Tidesworn Augment Rune (274797). Its `ExpansionID` is -3 and the auction house data has
  no record of it. The 2026-11-27 analysis called it traded, but that run's `evidence.json` does not show it.

The other 109 rejections are earlier rulings that still hold. No ruling is marked for owner review any more.

## What a later run should re-check

- **The raid behind Vantus Rune: Tides.** Its text names Ula'tek Temple, which is still no
  `JournalInstance`. The journal has The Venomous Abyss (1320), a raid about Ula'tek that may be the same one.
  The data cannot confirm that the raid is open.
- **Which rune the macro picks when a player holds both raids' runes.** `VANTUS` ranks by item level and
  quality. On this build both Tides runes are item level 278, the same as the lower Radiant (245879), and the
  higher Radiant (245880) is 295. So 245880 outranks either Tides rune. The two Tides
  qualities tie, and a tie goes to the lower id, 272194, the lower quality. DISC-11 asks for a look in the game.
- **Class 15.** If players can pick it, its three specializations need rows written by hand.
