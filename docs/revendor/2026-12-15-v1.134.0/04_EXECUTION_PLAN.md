# 04 Execution plan

On `feat/2026-12-15-fade-fold-marker`:

1. `FF-1: re-vendor LibKa0s v1.134.0, standard v2.133.0`: both payloads (after the prune), the provenance line, the mock's tracked visibility (01_DELTA 3g), the quirks blocks restamped v2.133.0 and this bundle.
2. `FF-2: ...` the Window tab (B1) and the macro bar through the fader (B2): characterization cases first (`tests/test_fade.lua`, red under the pre-FF-2 tree), then `defaults/Profile.lua`, `settings/General.lua`, `core/ConsumableMaster.lua` and `modules/MacroBar.lua`, then smoke rows and docs.
3. FF-3: no commit; nothing to replace (02_CANDIDATES B3).

Gate at each commit: `lua5.1 tests/run.lua` under the default and the forever kit profiles (bounded), `ka0s-bounded luacheck .`, `python3 -m pytest -q tools/seeds`.
