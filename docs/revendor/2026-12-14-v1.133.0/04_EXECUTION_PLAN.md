# 04 Execution plan

No candidate adopted, so no adoption commit. One commit on `feat/2026-12-13-issue-batch`:

1. `RV133-CM: re-vendor LibKa0s v1.133.0`: both payloads (after the prune), the provenance line, the declaration with `expand` and `minimise`, the two suites' mark lists, the new `tests/prose_waivers.lua` (the catalog's `minimise` key, a library's field name), the console note in `docs/debug.md`, the carve-out line in `docs/ARCHITECTURE.md`, smoke RV133CM-1 and this bundle.

Gate: `lua5.1 tests/run.lua` under the default and the forever kit profiles (bounded), `ka0s-bounded luacheck .`, `python3 -m pytest -q tools/seeds`.
