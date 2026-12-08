# 04 Execution plan

One commit per adopted candidate, characterization test first, then the code, then luacheck 0/0, `lua tests/run.lua`
green under both kit profiles and `pytest tools/seeds` (the repo's four gates), `docs/test-cases.md` and the README
badge when the count moves.

| # | Candidate | Test written first | The assertion that proves it | Commit |
|---|---|---|---|---|
| 0 | Re-vendor + the Skin facade blocker | `tests/test_skin.lua` parity case (existing, red on the copy) | the degraded facade answers `Escape` | aa28073 |
| 1 | DebugLog `unchangedSuffix` (CM-17) | `tests/test_debugcoverage.lua`: the gate case, the Clear case, steady state, oversize | the console's line ends `(after N unchanged passes)`; `KCM.DebugQuiet` is nil; a Clear drops the count | 3be22a8 |
| 2 | `O.SkinNoticeArm` | `tests/test_skin_picker.lua`: built once; re-arms after stand-up | one arm with the spec builder, the store and `KCM.IsStoodDown`; a canceled retry arms again | 8f2e207 |
| 3 | #127 rows one and two | `tests/test_settings_gaps.lua` (new) | the spacer after each note is the instance's `ROW_VSPACER` | 7a3b9e4 |
| 4 | Slash `isPerfHeld` | `tests/test_disabled.lua` 7i (new), 7h re-pinned | a COMMANDS row called past the dispatcher acts; the line is `PERF_HELD_LINE` | df43c99 |
