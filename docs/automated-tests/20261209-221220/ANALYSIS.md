# Analysis — 20261209-221220

- **Addon:** ConsumableMaster 1.8.0
- **Verdict:** amber
- **Commit:** 6adf98b (feat/2026-12-09-addon-polish)
- **Previous run:** 20261209-184911

## Headline

Lint, tests and complexity pass, and perf fails, so the run is amber ([`manifest.json`](manifest.json)). The complexity half of the release gate is now met: 0 functions above CCN 15 and max CCN 15, against 5 warnings and max 23 at 20261209-184911. The perf half is not. A recompute pass allocated 158170.5 bytes/iter, over the 147300-byte retail ceiling ([`perf.txt`](perf.txt)). This run introduced the regression, in commit 6adf98b's `pendingStub` helper. Commit 22b3fed fixes it, and the next run records the fix. This bundle was made with `--label release-gate`, not `--release`, because no version was being cut.

## Suites

Every row links its artifact, so a reader can get from a figure to the evidence in one click. A
skipped suite links nothing — there is no artifact — and says what was not measured.

| Suite | Status | Result | Artifact | Moved since 20261209-184911 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 171 files | [`lint.txt`](lint.txt) | unchanged: 171 files, 0/0 |
| tests | pass | 1693 passed, 1 skipped, 0 failed, 1694 total (Retail profile). Forever profile, `KA0S_KIT_CLIENT=forever lua tests/run.lua` on the same tree at the commit gate, outside the bundle: 1693 passed, 1 skipped, 0 failed, 1694 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 1692 → 1694: two characterization cases (test_events.lua, test_seedprobe.lua) |
| perf | **fail** | 5 scenarios; `recompute` 158170.5 bytes/iter over the 147300-byte retail ceiling | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | pass → fail; `recompute` bytes/iter 145050.5 → 158170.5 |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | warnings 5 → 0, max CCN 23 → 15 |

**Complexity is reported in full**, because a single figure cannot be compared across a change in
size. Give every field of `lizard`'s footer — totals *and* averages — plus the two derived counts:

| Metric | Value |
|---|---|
| Total NLOC | 39323 |
| Functions | 4693 |
| Avg NLOC / function | 7.7 |
| Avg CCN | 2.5 |
| Max CCN | 15 |
| Avg tokens / function | 65.7 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 8 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The complexity run is sighted (`blindFiles` 0, `crashedFiles` 0). It passes, and the warnings count of 0 meets the release gate's CCN half.

**perf (fail, a regression this run introduced).** `tests/perf.lua` asserts a per-client allocation ceiling on the `recompute` scenario. The retail ceiling is 147300 bytes/iter, which the file describes as the measured figure plus 1.9%. This run measured 158170.5, up 13120 from 145050.5 at 20261209-184911. The other four scenarios allocate exactly what they did then: 0.0, 0.0, 1.3 and 528.2 bytes/iter. The cause is in commit 6adf98b, the CCN peel of `TC.Get`. Its new `pendingStub` helper built every stub with one constructor, `{ pending = true, unsupported = unsupported, statBuffs = {} }`. Lua 5.1 presizes a constructor's hash part by the fields it names, nil or not, so each stub got a larger hash part than the two-field `{ pending = true, statBuffs = {} }` that `TC.Get` built before. The stub is built on the recompute's hot path. Commit 22b3fed restores the two original literal shapes, and a bounded `lua tests/perf.lua` on that tree reads 145052.4 bytes/iter. The ceiling was not touched.

## What moved

- **lint:** unchanged, 0/0 over 171 files.
- **tests:** 1692 → 1694 total, 1691 → 1693 passed, 1 skipped as before. The two new cases pin the `SP.MigrateLegacy` adopt path's scan-stamp rule and the `/cm dump events` UNIT_AURA@player row. Both passed against the code as it stood before the peel.
- **perf:** pass → fail. `recompute` 145050.5 → 158170.5 bytes/iter. The other four scenarios' bytes/iter did not move. Timings are not compared across runs ([`perf.txt`](perf.txt)).
- **complexity:** NLOC 39245 → 39323, functions 4677 → 4693, avg NLOC 7.7 and avg CCN 2.5 unchanged, avg tokens 65.8 → 65.7, max CCN 23 → 15, warnings 5 → 0. The new functions are the helpers the five warned functions were split into. The band count is 8 both times, and no file is over the cap.

## Complexity watch list

**Functions `lizard` warned on:**

None.

The five functions 20261209-184911 warned on are under the line ([`complexity.txt`](complexity.txt)): `SP.MigrateLegacy` 23 → 13, `TC.Get` 21 → 13, `eventStates` 20 → 10, `captureParse` 17 → 9, `BM.ResolveVisibility` 17 → 8.

**Files by `layout-§1` band:**

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `core/ConsumableMaster.lua` | 1047 | Carried forward unchanged in RESULTS.md: on notice, re-check at 1300 |
| 1000–1500 (on notice) | `core/SlashCommands.lua` | 1056 | Carried forward unchanged: on notice, re-check at 1300 |
| 1000–1500 (on notice) | `settings/Category.lua` | 1241 | Carried forward unchanged: accepted, page breadth, re-check at 1300 |
| 1000–1500 (on notice) | `tests/test_disabled.lua` | 1022 | Carried forward unchanged: accepted, case count |
| 1000–1500 (on notice) | `tests/test_macrobar_chrome.lua` | 1180 | Carried forward unchanged: accepted, case count |
| 1000–1500 (on notice) | `tests/test_settingsui.lua` | 1130 | Carried forward unchanged: accepted, case count |
| 1000–1500 (on notice) | `tests/test_slash.lua` | 1059 | Carried forward unchanged: accepted, case count |
| 1000–1500 (on notice) | `tests/wow_mock.lua` | 1038 | Carried forward unchanged: accepted, fake breadth |

## Actions

1. `core/TooltipCache.lua` `pendingStub`: build the two stub shapes `TC.Get` built before the peel. Done in commit 22b3fed. The next run's perf suite is the evidence.
