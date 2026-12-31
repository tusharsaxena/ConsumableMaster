# Summary: LibKa0s v1.151.0 -> v1.152.0

- **Base:** v1.151.0, from the provenance line. The minors are in `01_DELTA.md`. Test kit 84, unchanged.
- **Taken out:** the settings save box code this addon carried (`01_DELTA.md`, *Taken out here*).
- **Adopted, declined:** nothing.
- **Owed in game:** nothing new.
- **Gate:** `lua5.1 tests/run.lua` 1802 passed, 0 failed, 1 skipped on Retail and on WoW Forever, `--jobs 4`, and with `--jobs 1`.
  `luacheck` 0/0. Offline perf 0 over on both. Highest complexity 15.
