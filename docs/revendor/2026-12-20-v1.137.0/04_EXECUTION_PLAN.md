# 04 Execution plan

On `feat/2026-12-19-perf-loads-windows`:

1. `PL-RV-ConsumableMaster: re-vendor LibKa0s v1.137.0`: both payloads (after the prune), the provenance line, the two test-side blocker fixes (`tests/run.lua` declares `test_foreverdb_loads`; `tests/test_libka0s.lua` knows `DebugLogTiming`), the CLAUDE.md unused-module list gaining `Stepper`, and this bundle.
2. `PL-RV-ConsumableMaster: standards reference v2.136.0`.
3. Adoptions B1-B7: `PL-R-ConsumableMaster` commits (steps 2-3 of the run), characterization test first.

Gate: `lua tests/run.lua` under the default and the forever kit profiles (bounded), `ka0s-bounded luacheck .` at 0/0, `ka0s-bounded lua tests/perf.lua` exit 0.
