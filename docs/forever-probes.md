# Forever probes — Ka0s Consumable Master

The in-game facts the WoW Forever port still leaves open (`documentation-§3`, `forever-quirks-§1`).
Each probe says what to do, what to read and **what the code assumes today**, so a different answer
is a finding and not a surprise. The answered findings live in
[forever-quirks.md → ConsumableMaster-specific quirks](./forever-quirks.md#consumablemaster-specific-quirks);
this sheet holds only what is not yet measured.

Run them on the WoW Forever client (1.60.1, interface 16001, or later) and record the answer on the
probe's `Result:` line with the date and the client build. These are the owner's to run; an agent
never fills a result. An answered entry stays on this sheet as its record, and a result that
contradicts the safe default becomes a finding in `forever-quirks.md`'s own section.

## Items

**P1. Which consumables carry Draught 13, Device 14 and ItemenhancementTemporary 15.**
`Enum.ItemConsumableSubclass` on Forever adds the three subclasses to Retail's numbers, and the
owner's dump of 2026-11-08 (build 70862, smoke FOREVER-4) settled 6 and 8: Item Enhancement 6 is
"Permanent" (the Light Armor Kit) and every stone and oil is 8. No item in that dump was 13, 14 or
15, so which items carry them, if any, is unmeasured.
*Do:* with every Forever consumable you can gather in your bags (a draught if a vendor sells one, any
weapon coating that is not a stone, oil or poison, any engineering device), `/cm dump bags`, then
`/cm dump item <id>` for each item the bag list shows; both write to the debug console, and
**Copy** takes the output. `/cm probe seed vendor` at each consumables vendor records the same
`classID` / `subClassID` per item into `db.global.probe` ([seed-probe.md](./seed-probe.md)), which is
the faster way to cover a vendor's whole list.
*Read:* every item whose `instant:` line shows `classID=0` with `subClassID=13`, `14` or `15`, its
name and Use: text, and the `classified:` line beside it.
*Assumes (the safe default until this lands):* `core/Classifier.lua`'s per-client lists read a
Draught 13 as a Potion (it joins HP_POT, MP_POT or CMBT_POT by the effect its tooltip names), a
temporary Item Enhancement 15 as a weapon enchant on its subclass alone (WPN_ENCH), and a Device 14
as nothing. A 13 that is not a potion, a 15 that is not a weapon coating, or a 14 a category should
take is the finding.
Result:
