# Summary: LibKa0s v1.141.0 -> v1.142.0

- **Tag:** v1.141.0 -> v1.142.0 (pushed tag), base from the CLAUDE.md provenance line. Kit revision 81
  unchanged. Callout 8 -> 9, CalloutSettings 7 -> 8, Feed 5 -> 6, FeedInput 3 -> 4, FeedModel 9 -> 10,
  Toast 5 -> 6, WaypointArrow 5 -> 6, WaypointArrowSettings 3 -> 4. None consumed here. No cross-major
  skew, no span bundle, no base correction.
- **Declarations:** `LibKa0s icons:` (18 names) and `LibKa0s forever: no.` kept. The prune kept the 18
  declared icons and removed 362 sound files and the 8 Forever paths. The TOC has no
  `LibKa0sForever.xml` line, correct under `no`. No provenance split, no README credit change (the
  shipped sets, Open Iconic and Phosphor, are unchanged), no dead stub mirror.
- **Delivered free (class A):** nothing visible; the moved majors are unconsumed.
- **Blockers:** none (3g). **Re-pins:** none.
- **Adopted:** none. **Deferred:** the Callout, WaypointArrow, Toast and Feed opacity, sound and tag
  size settings, to the addon's next settings coverage pass. No issue filed (the brief forbids it).
- **Gate (all through `ka0s-bounded`):** `lua5.1 tests/run.lua` 1762 passed, 0 failed, 1 skipped (1763),
  the same under `KA0S_KIT_CLIENT=forever`, and both again with `--jobs auto` (16 shards).
  `luacheck .` 0 warnings / 0 errors in 176 files. `pytest -q tools/seeds` 34 passed.
  `lua5.1 tests/perf.lua` 54 checks, 0 over. Vendor copy: both payloads match `git archive v1.142.0`
  (content and bytes) apart from the declared prunes. No authored Lua changed, so the 1500-line cap,
  `docs/test-cases.md` and the README test badge are unaffected.
