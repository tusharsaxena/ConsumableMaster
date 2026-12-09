# Analysis — 20261209-221851

- **Addon:** ConsumableMaster 1.8.0
- **Verdict:** green
- **Commit:** e01b239 (feat/2026-12-09-addon-polish)
- **Previous run:** 20261209-221220

## Headline

All four suites pass and the run is green ([`manifest.json`](manifest.json)). The release gate would admit a tag cut from this commit: lint, tests, perf and complexity are all `pass`, `suites.complexity.warnings` is 0 (max CCN 15), and `blindFiles` and `crashedFiles` are both 0. The perf failure at 20261209-221220 is gone: `recompute` reads 145050.5 bytes/iter against the 147300-byte retail ceiling ([`perf.txt`](perf.txt)). This is a labeled run (`--label release-gate`), not a `--release` record. No version was cut, so the real release run is still owed at the bump, before the tag.

## Suites

Every row links its artifact, so a reader can get from a figure to the evidence in one click. A
skipped suite links nothing — there is no artifact — and says what was not measured.

| Suite | Status | Result | Artifact | Moved since 20261209-221220 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 171 files | [`lint.txt`](lint.txt) | unchanged: 171 files, 0/0 |
| tests | pass | 1693 passed, 1 skipped, 0 failed, 1694 total (Retail profile). Forever profile, `KA0S_KIT_CLIENT=forever lua tests/run.lua` on this commit, outside the bundle: 1693 passed, 1 skipped, 0 failed, 1694 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | unchanged at 1694 |
| perf | pass | 5 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | fail → pass; `recompute` bytes/iter 158170.5 → 145050.5 |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | NLOC 39323 → 39328; warnings 0, max CCN 15, unchanged |

**Complexity is reported in full**, because a single figure cannot be compared across a change in
size. Give every field of `lizard`'s footer — totals *and* averages — plus the two derived counts:

| Metric | Value |
|---|---|
| Total NLOC | 39328 |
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

The run is sighted (`blindFiles` 0, `crashedFiles` 0). Every suite is a clean pass, so there is no per-suite failure to explain.

## What moved

- **lint:** unchanged, 0/0 over 171 files.
- **tests:** unchanged at 1694 (1693 passed, 1 skipped). The Forever profile matches.
- **perf:** fail → pass. `recompute` 158170.5 → 145050.5 bytes/iter, the same figure 20261209-184911 recorded before the peel. Commit 22b3fed restored `pendingStub`'s two original constructor shapes. The other four scenarios did not move: 0.0, 0.0, 1.3 and 528.2 bytes/iter. Timings are not compared across runs.
- **complexity:** NLOC 39323 → 39328 (the five-line comment and branch in `pendingStub`). Functions 4693, avg NLOC 7.7, avg CCN 2.5, avg tokens 65.7, max CCN 15 and warnings 0 are all unchanged. Against 20261209-184911, the last green run before the peel, warnings went 5 → 0 and max CCN 23 → 15.

## Complexity watch list

**Functions `lizard` warned on:**

None.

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

The two suite files first accepted at 20261009-191755 (`tests/test_settingsui.lua`, `tests/wow_mock.lua`) have still been carried by only one release run, 1.8.0. A labeled run is not a release run, so this one does not advance either count toward the three-release shelf life.

## Actions

None. The release gate's four suites and its CCN condition are all met at e01b239. The remaining step is the version bump's own `--release` run, which this run does not stand in for.
