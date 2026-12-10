# Analysis — 20261211-001116

- **Addon:** ConsumableMaster 1.8.0 → 2.0.0 (release run, `--release 2.0.0`)
- **Verdict:** green
- **Commit:** 8e6d4d7 (feat/2026-12-10-release-2.0.0)
- **Previous run:** 20261210-233335

## Headline

All four suites pass and the run is green ([`manifest.json`](manifest.json)). This is the 2.0.0 release run, and `/dev-copilot:bump-version` passed its gate on it: lint, tests, perf and complexity are all `pass`, `suites.complexity.warnings` is 0 (max CCN 15), and `blindFiles` and `crashedFiles` are both 0. The previous run, [`20261210-233335`](../20261210-233335/), was the first 2.0.0 release attempt and the gate refused it: `KCM.OnRegenEnabled` in `core/ConsumableMaster.lua` scored CCN 22. Commit 8e6d4d7 (REL-200) moved the stand-down branch and the recompute reason into two local helpers with no change in behaviour, and this run measures that tree. The Forever profile is green too (see Suites).

## Suites

Every row links its artifact, so a reader can get from a figure to the evidence in one click. A
skipped suite links nothing — there is no artifact — and says what was not measured.

| Suite | Status | Result | Artifact | Moved since 20261210-233335 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 171 files | [`lint.txt`](lint.txt) | unchanged: 171 files, 0/0 |
| tests | pass | 1700 passed, 1 skipped, 0 failed, 1701 total (Retail profile). Forever profile, `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua` on this commit, outside the bundle: 1700 passed, 1 skipped, 0 failed, 1701 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | unchanged at 1701 |
| perf | pass | 5 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | same 5 scenarios; `recompute` bytes/iter unchanged at 145050.5 |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | max CCN 22 → 15, warnings 1 → 0 |

| Metric | Value |
|---|---|
| Total NLOC | 39497 |
| Functions | 4713 |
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

Every suite is a clean pass. The one skipped case is the diagnostics-contract opt-out case, skipped because this addon keeps the default (`Kit.diagnostics.enablesLogging` is not false); its reason is in [`tests.txt`](tests.txt). It is counted in the total and not in `passed`, as at the previous run.

## What moved

- **lint:** unchanged, 0/0 over 171 files.
- **tests:** unchanged at 1701 cases (1700 passed, 1 skipped). REL-200 added no case.
- **perf:** the same five scenarios. Memory did not move: `recompute` 145050.5, `cooldownRefresh` 0.0, `probeOverheadOff` 0.0, `probeOverheadOn` 1.3 and `refreshBurst` 528.2 bytes/iter, all as at 20261210-233335. Timings moved within noise (`recompute` 1.95999 → 1.45879 ms/iter); [`perf.txt`](perf.txt) says timings are for orientation only.
- **complexity:** NLOC 39493 → 39497 and functions 4711 → 4713, the two helpers REL-200 added. Max CCN 22 → 15 and warnings 1 → 0: `KCM.OnRegenEnabled` left the warned list. Averages unchanged (7.7 NLOC, 2.5 CCN, 65.7 tokens). Band files unchanged at 8; `core/ConsumableMaster.lua` grew 1119 → 1128 LOC, still under its 1300 re-check.

## Complexity watch list

**Functions `lizard` warned on:**

| Function | CCN | Location | Disposition |
|---|---|---|---|

None. A passing release gate leaves this table empty by construction.

**Files by `layout-§1` band:**

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `core/ConsumableMaster.lua` | 1128 | On notice since 20261209-184911, re-check at 1300; +9 lines from REL-200 |
| 1000–1500 (on notice) | `core/SlashCommands.lua` | 1056 | On notice since 20261209-184911, re-check at 1300; unchanged |
| 1000–1500 (on notice) | `settings/Category.lua` | 1241 | Accepted, page breadth; re-check at 1300. First release run since the 2026-10-31 peel: acceptance 1 of 3 |
| 1000–1500 (on notice) | `tests/test_disabled.lua` | 1022 | Accepted, case count; acceptance 1 of 3 |
| 1000–1500 (on notice) | `tests/test_macrobar_chrome.lua` | 1180 | Accepted, case count; acceptance 1 of 3 |
| 1000–1500 (on notice) | `tests/test_settingsui.lua` | 1130 | Accepted, case count; acceptance 2 of 3 (1.8.0, 2.0.0) |
| 1000–1500 (on notice) | `tests/test_slash.lua` | 1071 | Accepted, case count; acceptance 1 of 3 |
| 1000–1500 (on notice) | `tests/wow_mock.lua` | 1038 | Accepted, fake breadth; acceptance 2 of 3 (1.8.0, 2.0.0) |

Nothing newly crossed at this run. The full dispositions are in [`RESULTS.md`](../RESULTS.md).

## Preview and simulation data

- **Answer:** Refreshed
- **Asked:** 2026-12-11, by `/dev-copilot:bump-version` (owner's answer given up front for the 2.0.0 release run)
- **Files reviewed:** discovery found `core/SkinSetup.lua` (its `PREVIEW` table, the skin picker's sample data) and `tests/test_sample_names.lua`; the addon's test mode is the unlocked macro bar (`core/MacroBarModel.lua`, documented in `docs/macro-bar.md`), and the kit's secret simulator drives the combat cooldown paths in `tests/test_macrobar_display.lua`. The 2026-12-09 test and sim mode pass in [`docs/test-sim/2026-12-09/`](../../test-sim/2026-12-09/) holds the full inventory.
- **Commits since the previous release touching them:** 31 commits since `1.8.0-release` touched the two discovered files (108 touched `core/`, `modules/` or `settings/`).
- **Note:** refreshed by the 2026-12-09 pass: 63b2967 (audit), 4747f24 (TS-1, the unlocked bar shows out of combat), fa9f70b (TS-3, combat cooldown paths under the secret simulator), 3ef0173 (TS-4), 6de314e (TS-5, TS-6, TS-7 smoke rows) and 9e787e3 (TS-8, the unlocked bar documented as the test mode). TS-2 was declined in that pass's `04_PLAN.md`.

## Actions

1. The refusal bundle [`20261210-233335`](../20261210-233335/) is a `--release 2.0.0` record frozen without an `ANALYSIS.md`. It is kept unedited as the evidence for the refusal (frozen bundles are never edited); this analysis records why it refused and what fixed it. New here.
2. `tests/test_settingsui.lua` and `tests/wow_mock.lua` reach acceptance 3 of 3 at the next release run. Before that release, peel each under 1000 or convert it to a tracked deviation ID (anti-pattern #53). New here.
3. The README Tests badge reads `1698/1698 passing`; this run has 1700 passed and 1 skipped of 1701. Refresh it in the next docs sync. New here.
