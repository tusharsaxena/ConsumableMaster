# 04 Execution plan

On `feat/2026-12-16-owner-feedback-r8b`:

1. `R8B-RV1: ...`: both payloads (after the prune), the provenance line, both quirks blocks restamped v2.134.0 and this bundle.
2. R8B-GRIP: no commit; nothing to adopt (02_CANDIDATES B1).

Gate: `lua tests/run.lua` under the default and the forever kit profiles (bounded), `ka0s-bounded luacheck .`.
