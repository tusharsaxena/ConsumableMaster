# Summary: LibKa0s v1.139.0 -> v1.139.1

- **Tag:** v1.139.0 -> v1.139.1 (local tag, commit `b3686ebf`), base from the CLAUDE.md provenance line;
  kit revision 81 unchanged. One file moved: WidgetsSearchBox 1 -> 2. No cross-major skew, no span
  bundle, no base correction.
- **Declarations:** `LibKa0s icons:` and `LibKa0s forever: no.` kept. The prune cut the copy back to
  the declarations: 5821 undeclared icon files (18 declared, 21 files kept), the 362 sound files (no
  `LibKa0s sounds:` line) and the 7 Forever files (`forever no`), leaving the tree as it was at
  v1.139.0 apart from WidgetsSearchBox.lua. No README credit change, no dead stub mirror.
- **Delivered free (class A):** the library search box's re-fire loop is gone (FU-LK-SBLOOP).
  Consumable Master draws no search box of its own.
- **Blockers:** none (3g).
- **Adopted / declined:** none; no issue filed.
- **Gate:** `lua tests/run.lua` (Retail) 1762 passed, 0 failed, 1 skipped (1763);
  `KA0S_KIT_CLIENT=forever lua tests/run.lua` 1762 passed, 0 failed, 1 skipped (1763);
  `luacheck .` 0 warnings / 0 errors in 176 files; `tests/perf.lua` exit 0 (54 budget checks, 0 over).
  No authored Lua changed, so the 1500-line cap is unaffected.
