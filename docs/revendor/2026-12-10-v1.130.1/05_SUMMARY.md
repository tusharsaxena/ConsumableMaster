# 05 Summary

**LibKa0s v1.130.0 -> v1.130.1**, base v1.130.0 from the `CLAUDE.md` provenance line (3a), confirmed by the last payload
commit `32c665b` and a clean `diff -rq` of the payload against the v1.130.0 extract. Step 0: `ok`, no base correction.
3h: no unrecorded tag, no span bundle. No refresh file (the tag is on origin).

## Per-file minors

None moved. All 113 files in the tag's `LibKa0s/LibKa0s.xml` keep their v1.130.0 minor, none added or removed, no file
behind, no `NEEDS_*` floor raised. Kit revision 73 -> 74 (`README.md`, `framework.lua`, `run-automated-tests.sh`).

## Delivered on the copy (class A)

- Kit revision 74's perf suite reads scenario rows wider than five columns (KC-AT-1). This addon's `tests/perf.lua`
  prints five, so its count and Perf table render as before.

## Contract blockers

None (01_DELTA 3g). No kit member moved, and no suite pins revision 73 (`tests/test_macrobar_display.lua:328` is a
`>= 73` floor).

## Icons, credits, stub mirrors

`LibKa0s icons:` line kept unchanged (sixteen names, `CLAUDE.md:62`), no provenance split. The prune, run after the
whole-folder copy, removed the 1644 undeclared icon files and the 362 sound files again (no `LibKa0s sounds:` line),
leaving the payload's media exactly as it stood. A second run against a private extract reports
`kept 19 file(s), removed 0` for icons and `removed 0` for sounds. After the prune, the only payload difference from the
tag is the undeclared `media/icons` names and `media/sounds/callout`, on both the plain and the `--strip-trailing-cr`
diff. No README credit line added or removed. No dead stub mirror (`__releaseChrome`: no hit). No README provenance line
to remove.

## Adopted

| # | Candidate | Commit |
|---|---|---|
| — | Re-vendor: both payloads, the provenance line, `docs/testing.md:165`'s kit revision, this bundle | the `SF-RV:` re-vendor commit carrying this bundle |

## Declined

None, and no issue owed (`03_DECISIONS.md`): v1.130.1 adds no library surface.

## Skipped or unreached

None.

## Run note

Other re-vendor runs that day used the same scratch path, and one deleted the shared extract while this run's
`--strip-trailing-cr` diff was still reading it. The copy and the plain diff had already finished (0 lines on both
payloads), but the content-diff figure from that pass is void. Both diffs were then re-run against a private extract of
the same tag (`git -C ../LibKa0s archive v1.130.1 LibKa0s testkit tools`), with the results above.

## Gates

Ran in the foreground through `~/.claude/dev-copilot/bin/ka0s-bounded` before the commit:

| Gate | Result |
|---|---|
| `luacheck .` | 0 warnings / 0 errors in 171 files |
| `lua tests/run.lua` (Retail) | 1693 passed, 0 failed, 1 skipped, 1694 total |
| `KA0S_KIT_CLIENT=forever lua tests/run.lua` | 1693 passed, 0 failed, 1 skipped, 1694 total |
| `python3 -m pytest -q tools/seeds` | 34 passed |

The count did not move (the README badge reads 1693/1693), so `docs/test-cases.md` and the badge are unchanged. The
1500-line cap holds on every authored file. `.luacheckrc` excludes `libs/` and `tests/_kit/`; no Lua outside them changed.
