# 05 Summary

Written 2026-12-01 by item RV124-CM. This is the re-vendor half only. Milestone M2 of the run adds
`02_CANDIDATES.md`, `03_DECISIONS.md` and `04_EXECUTION_PLAN.md`, and extends this summary with the adoptions.

- Tag moved v1.113.0 -> v1.124.0, base taken from the CLAUDE.md provenance line (it agrees with the last payload
  commit, `a7d7cbe`). Kit revision 60 -> 68. 33 files moved a minor or are new (01_DELTA.md 3c), among them the new
  majors TooltipBlock, ForeverDB, Verdict and Feed, none consumed here.
- Both content diffs against the tag were empty before the prune, and both byte diffs as well.
- Span bundle: `2026-12-01-v1.109.0-v1.113.0/` (v1.109.0, v1.111.0, v1.112.0, v1.113.0). Base correction: none.
- Blockers fixed in the re-vendor commit: the `test_toc_paths` kit suite entry in `tests/run.lua`, and
  `OptionsIconChooser` added to `tests/test_libka0s.lua`'s Options row (files and paired), after `OptionsMedia` as in
  `LibKa0s.xml`. Not owed: the surface-parity case projects only the members this addon calls, so the five
  `O.IconChooser*` names need nothing; no exact-minor pin; TOC comment paths resolve.
- LibKa0s icons: line kept as written. Prune: icons unchanged (the new non-icon `media/icons/CREDITS.txt` ships with
  the folder), the tag's 362 sound files pruned from the copy (no `LibKa0s sounds:` line means none; none was
  vendored before). README credits unchanged (Open Iconic, Phosphor). Dead stub mirrors: none.
- `docs/test-cases.md` regenerated and the README Tests badge moved 1597 -> 1599 (kit suite test_toc_paths, 2 cases).
- Gate: `ka0s-bounded lua tests/run.lua` 1599 passed, 0 failed, 1 skipped (1600) under the default profile and under
  `KA0S_KIT_CLIENT=forever`; `ka0s-bounded luacheck .` 0 warnings / 0 errors in 167 files; `python3 -m pytest -q
  tools/seeds` 34 passed; nothing addon-owned over 1500 lines (the kit's layout-cap gate passes).
