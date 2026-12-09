# Analysis — 20261209-184911

- **Addon:** ConsumableMaster 1.8.0
- **Verdict:** green
- **Commit:** e8f0003 (feat/2026-12-09-addon-polish)
- **Previous run:** 20261104-042111

## Headline

All four suites pass and the run is green ([`manifest.json`](manifest.json)): lint 0/0 over 171 files, 1691 of 1692 cases passed with 1 skipped, 5 perf scenarios. The Forever re-run of the headless suite also shows 0 failed. One thing to act on: since the previous run (181 commits back), complexity went from no warned function to **5 functions above CCN 15** (max 23), and 5 more files entered the 1000–1500 band. The commit gate is unaffected. The **tag** gate is not: it needs zero functions above CCN 15, so all five must be peeled before 1.8.1 or the next release.

## Suites

Every row links its artifact, so a reader can get from a figure to the evidence in one click. A
skipped suite links nothing — there is no artifact — and says what was not measured.

| Suite | Status | Result | Artifact | Moved since 20261104-042111 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 171 files | [`lint.txt`](lint.txt) | files 151 → 171; still 0/0 |
| tests | pass | 1691 passed, 1 skipped, 0 failed, 1692 total (Retail profile). Forever profile, `KA0S_KIT_CLIENT=forever lua tests/run.lua`, run outside the bundle: 1691 passed, 1 skipped, 0 failed, 1692 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 1404 → 1692 cases (+288); skips 1 → 1 |
| perf | pass | 5 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | same 5 scenarios; see What moved |
| complexity | pass (recorded; see below) | see below | [`complexity.txt`](complexity.txt) | warnings 0 → 5, max CCN 15 → 23 |

**Complexity is reported in full**, because a single figure cannot be compared across a change in
size. Give every field of `lizard`'s footer — totals *and* averages — plus the two derived counts:

| Metric | Value |
|---|---|
| Total NLOC | 39245 |
| Functions | 4677 |
| Avg NLOC / function | 7.7 |
| Avg CCN | 2.5 |
| Max CCN | 23 |
| Avg tokens / function | 65.8 |
| Warnings (CCN > 15) | 5 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 8 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

All values are from [`manifest.json`](manifest.json) `suites.complexity` and the footer of [`complexity.txt`](complexity.txt). `blindFiles` and `crashedFiles` are both 0, so the measurement is sighted and complete. The previous run was sighted too: its manifest records `blindFiles: 0` and `crashedFiles: 0`. That makes the five warned functions **new crossings in the code, not newly measured** ones. Two of them, `SP.MigrateLegacy` and `captureParse`, are in `core/SeedProbeStore.lua`, which did not exist at `4c3280a`. The averages held (avg CCN 2.5 → 2.5, avg NLOC 7.8 → 7.7), so the addon as a whole did not get denser. Five specific functions did.

**Tests: the skipped case.** The one skip is the kit's diagnostics-contract case for an addon that opts out of logging (line 1624 of [`tests.txt`](tests.txt)). It skips because this addon keeps the default, and the case before it covers that path. It is the same skip as in the previous run, a standing condition and not a regression.

**Complexity: the five warnings.** They do not fail the run or block a commit. They do block the tag. The table below gives each function's nature and its peel.

## What moved

- **lint:** 0/0 then and 0/0 now, over 171 files where the previous run had 151. The `.luacheckrc` scope is the same four exclusions (`libs/`, `docs/audits/`, `docs/reviews/`, `tests/_kit/`), so the new files are all in scope.
- **tests:** 1404 → 1692 cases (+288), 0 failed in both runs, 1 skip in both. The case names added since the previous [`test-cases.md`](test-cases.md) include the seed-probe store and its verbs (`Probe …`), `/cm gc` and `/cm sweep`, the poison module, the disabled-state cases (`Disabled …`), the quality glyph on Forever and the settings gaps. The `PlaceTooltipBeside` cases are gone from the addon's list.
- **perf:** the same 5 scenarios. `recompute` measured 1.94508 ms/iter, against 1.41220 in the previous run, and 145050.5 bytes/iter against 247384.4 ([`perf.txt`](perf.txt)). The other four stay near 0.02–0.03 ms/iter. The kit itself says these timings orient within a run and do not compare across runs or machines, so the `recompute` rise is a reading to watch, not a regression finding.
- **complexity:** NLOC 31776 → 39245 and functions 3784 → 4677, which is growth. Avg NLOC 7.8 → 7.7 and avg CCN 2.5 → 2.5, so density is unchanged. Max CCN 15 → 23 and warnings 0 → 5: these are the signal. The 1000–1500 band went from 3 files to 8, and nothing is over the 1500 cap.

Of the 27 bundles under `docs/automated-tests/`, 2 earlier ones carry no `ANALYSIS.md`: `20260807-110619` and `20260825-103407`. They are not backfilled (`automated-tests-§5`).

## Complexity watch list

**Functions `lizard` warned on:**

| Function | CCN | Location | Disposition |
|---|---|---|---|
| `SP.MigrateLegacy` | 23 | `core/SeedProbeStore.lua:88` | Newly crossed (new file). Real branching: an adopt-whole or merge-per-item migration. Peel next, before the tag. |
| `TC.Get` | 21 | `core/TooltipCache.lua:719` | Newly crossed. A long sequential guard chain plus the bounded body-tries hold. Peel next, before the tag. |
| `eventStates` | 20 | `core/SlashDump.lua:425` | Newly crossed. Dense guarding (`KCM.X and KCM.X()`), not tangle. Peel next, before the tag. |
| `captureParse` | 17 | `core/SeedProbeStore.lua:245` | Newly crossed (new file). Mostly guarding chains. Peel next, before the tag. |
| `BM.ResolveVisibility` | 17 | `core/MacroBarModel.lua:83` | Newly crossed. Boolean defaulting (`or false`), not tangle. Peel next, before the tag. |

**Files by `layout-§1` band:**

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `settings/Category.lua` | 1241 | Carried. Accepted as page breadth. It grew from 1050 and is still under the 1300 re-check. |
| 1000–1500 (on notice) | `tests/test_macrobar_chrome.lua` | 1180 | Newly crossed. Accepted: case count, not tangle. |
| 1000–1500 (on notice) | `tests/test_settingsui.lua` | 1130 | Carried. Accepted: case count, not tangle. |
| 1000–1500 (on notice) | `tests/test_slash.lua` | 1059 | Newly crossed. Accepted: case count, not tangle. |
| 1000–1500 (on notice) | `core/SlashCommands.lua` | 1056 | Newly crossed. On notice; re-check at 1300. |
| 1000–1500 (on notice) | `core/ConsumableMaster.lua` | 1047 | Newly crossed. On notice; re-check at 1300. |
| 1000–1500 (on notice) | `tests/wow_mock.lua` | 1038 | Carried. Accepted: fake breadth, not tangle. |
| 1000–1500 (on notice) | `tests/test_disabled.lua` | 1022 | Newly crossed. Accepted: case count, not tangle. |

The full dispositions are in `RESULTS.md`. No row has reached the three-release shelf limit: the carried acceptances are at 1 of 3, from the 1.8.0 release run, and no release has happened since.

## Actions

1. Peel the five functions above CCN 15 before the next tag, one helper each, as the dispositions in `docs/automated-tests/RESULTS.md` describe: `core/SeedProbeStore.lua` (`SP.MigrateLegacy`, `captureParse`), `core/TooltipCache.lua` (`TC.Get`), `core/SlashDump.lua` (`eventStates`) and `core/MacroBarModel.lua` (`BM.ResolveVisibility`). Until then the release gate refuses. This is new here: no deviation ID or review finding owns it. It is recorded as row AT-1 in the polish run's side findings.
