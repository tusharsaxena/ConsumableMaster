# Analysis — WoW Forever seed validation, 2026-12-30 (build 1.60.1.71619)

Every Forever list in `defaults/Defaults_*.lua`, and Forever's block of `HEALTHSTONE_IDS`, against the live
WoW Forever build on wago.tools (product `wowf`, 1.60.1.71619), with ForeverDB, the auction house and the
probe store as evidence (`SOURCES.md`; no ForeverDB row is copied). The bundle was frozen on 2026-12-30
with five candidates unruled, and the owner ruled them on 2026-12-31. `RULINGS.md` has every ruling.

## What changed since 2026-11-27

| Check | Result |
| --- | --- |
| Flags (unnamed, renamed, misfiled, unmatched) | 0 |
| Candidates | 269, of which 5 are new |
| Coverage gate | pass |
| Accepted, applied | 1 |

The last run had 483 candidates. Most of the drop is the ids that run accepted, which ship now.

## What was accepted

- **`FLASK`:** Flask of Natural Accuracy (274273), the list's first Stamina flask. The 2026-11-27 analysis
  asked for the four Natural flasks to be looked at once they had a source. All four now have a recipe and
  are on the auction house. They tie, and this one comes first by id. Its Stamina works everywhere; its hit
  chance works only around Mount Hyjal.

## What was rejected

- **`FLASK`:** Flask of Natural Aggression (274274), Precision (274275) and Swiftness (274276), behind
  274273: one flask per stat per band.
- **`FOOD`:** Hyjal Berries (249796), 18th of 23 in band 40-49, which already ships Enriched Manna Biscuit.

The other 264 rejections are earlier rulings that still hold.

## What a later run should re-check

- **Two shipped ids have no source but DB2's create-item effect in this run:** Conjured Crystal Water (8079)
  and Conjured Cinnamon Roll (22895). ForeverDB listed a vendor for both on 2026-11-27 and no longer does,
  so `DIFF.md` has them among the DB2-only items. Nothing is removed for that: they are a mage's own food
  and water, and a missing record is no proof that an item is gone. If a later run still finds no source, put the question to the owner.
