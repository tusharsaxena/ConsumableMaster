# Candidates: LibKa0s v1.140.1 -> v1.141.0

**Class A (delivered on the copy):** nothing. Every change is in Forever-only files this addon prunes.

**Class B (host change required):**

- `ForeverDB.IsToy(itemID)` (CHANGELOG v1.141.0, *Toys in ForeverDB*;
  `docs/api/ForeverDB/version-11.4.3.1-docs.md`). ConsumableMaster ranks consumables from its own seed
  tables and live bag reads; it never asks whether an item is a toy. Recommendation: **do not adopt**.
  Blast radius if adopted: additive, but it would force `forever: yes` and the Forever payload parse for
  no gain.

**Class C (whole-module adoption):** `LibKa0s-ForeverDB-1.0` (with `ForeverDBSpots`) is not consumed;
the seed headers record ForeverDB as evidence only, never a runtime read. Covered by the decline above.
