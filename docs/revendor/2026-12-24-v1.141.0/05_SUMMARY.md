# Summary: LibKa0s v1.140.1 -> v1.141.0

- **Tag:** v1.140.1 -> v1.141.0 (pushed tag), base from the CLAUDE.md provenance line. Kit revision 81
  unchanged. ForeverDB 10 -> 11 and ForeverDBSpots 1 (new), both Forever-only and pruned here. No
  `LibKa0s.xml` file moved. No cross-major skew, no span bundle, no base correction.
- **Declarations:** `LibKa0s icons:` (18 names) and `LibKa0s forever: no.` kept. The prune kept the 18
  declared icons and removed 362 sound files and the 8 Forever paths (ForeverDB, ForeverDBCreatures,
  ForeverDBLoad, ForeverDBSpots, GatherNodes, Recipes, RecipesForever, LibKa0sForever.xml). The TOC has
  no `LibKa0sForever.xml` line, correct under `no`. CLAUDE.md's "six files it lists" corrected to
  seven. No provenance split, no README credit change, no dead stub mirror.
- **Delivered free (class A):** nothing; the shipped payload is byte-identical to v1.140.1's.
- **Blockers:** none (3g). **Re-pins:** none.
- **Adopted:** none. **Declined (never):** `ForeverDB.IsToy` / ForeverDB adoption, no use in this addon
  and it would force `forever: yes`. No issue filed (the brief forbids GitHub writes); listed for the lead.
- **Gate (all through `ka0s-bounded`):** `lua5.1 tests/run.lua` 1762 passed, 0 failed, 1 skipped (1763),
  the same under `KA0S_KIT_CLIENT=forever`, and both again with `--jobs auto` (16 shards).
  `luacheck .` 0 warnings / 0 errors in 176 files. `pytest -q tools/seeds` 34 passed.
  `lua5.1 tests/perf.lua` 54 checks, 0 over. Vendor drift: both payloads match
  `git archive v1.141.0` (content and bytes) before the prune. No authored Lua changed, so the
  1500-line cap, `docs/test-cases.md` and the README test badge are unaffected.
