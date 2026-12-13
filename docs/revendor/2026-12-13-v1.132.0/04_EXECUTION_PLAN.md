# 04 Execution plan

No candidate adopted, so no adoption commit. Two commits on `feat/2026-12-13-issue-batch`:

1. `RV-CM: re-vendor LibKa0s v1.132.0`: both payloads (after the prune), the provenance line, this bundle and the v1.131.1 span bundle.
2. `RV-CM: LibKa0s#135 RV130-1, combat refusals say "not run"`: the smoke file's changes for both commits (PANEL-33's amendment and RVCM-2 for the re-vendor; PANEL-11, PANEL-14 and RVCM-1 for RV130-1), then characterization first (`tests/test_refuse_in_combat.lua`, red on the old wording in a scratch copy), then the two strings, the comment, the pinned tests, the docs and smoke PANEL-11/PANEL-14 amendments and RVCM-1.

Gate per commit: `lua5.1 tests/run.lua` under both kit profiles (bounded), `ka0s-bounded luacheck .`, `python3 -m pytest -q tools/seeds`.
