# Summary: LibKa0s v1.148.0 -> v1.149.0

- **Base:** v1.148.0, from the provenance line. Per-file minors are in `01_DELTA.md`. Test kit 83, unchanged.
- **Blockers:** none.
- **Declarations:** kept; the prune left no file more or fewer than before.
- **Adopted:** the scale tooltip names five windows and Master scale (LibKa0s#179).
- **Declined:** nothing.
- **Owed in game:** FADE-15, not run yet.
- **Gate:** `lua tests/run.lua --jobs 3` 1767 passed, 0 failed, 1 skipped on Retail; the same on WoW Forever. `luacheck` 0/0.
  `tools/seeds`: 34 passed. Offline perf: 54 checks on Retail and 58 on WoW Forever, 0 over; no ceiling moved.
