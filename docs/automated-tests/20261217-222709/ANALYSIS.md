# Analysis — 20261217-222709

- **Addon:** ConsumableMaster 2.0.0 → 2.1.0 (release run, `--release 2.1.0`)
- **Verdict:** green
- **Commit:** 944f7d7 (feat/2026-12-17-release-2.1.0)
- **Previous run:** 20261211-001116

## Headline

All four suites pass and the run is green ([`manifest.json`](manifest.json)). This is the 2.1.0 release run, and `/dev-copilot:bump-version` passed its gate on it: lint, tests, perf and complexity are all `pass`, `suites.complexity.warnings` is 0 (max CCN 15), and `blindFiles` and `crashedFiles` are both 0. The first gate run on 2026-12-17, at 051fd93, was refused: three spec helpers scored above CCN 15. Its record is in Ka0sAddonsCommonTasks `docs/2026-12-17-RELEASE_2_1_0/inputs/gate-run-1-refused/ConsumableMaster/`. Commit 944f7d7 (REL-FIX) split them with no change in behaviour, and this run measures that tree. The Forever profile is green too (see Suites).

## Suites

Every row links its artifact, so a reader can get from a figure to the evidence in one click. A
skipped suite links nothing — there is no artifact — and says what was not measured.

| Suite | Status | Result | Artifact | Moved since 20261211-001116 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 174 files | [`lint.txt`](lint.txt) | 171 → 174 files, still 0/0 |
| tests | pass | 1733 passed, 1 skipped, 0 failed, 1734 total (Retail profile). Forever profile, `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua` on this tree with only the version strings moved, outside the bundle: 1733 passed, 1 skipped, 0 failed, 1734 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 1701 → 1734 cases |
| perf | pass | 5 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | same 5 scenarios; bytes/iter unchanged in all five |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | max CCN 15 → 15, warnings 0 → 0 |

| Metric | Value |
|---|---|
| Total NLOC | 40505 |
| Functions | 4834 |
| Avg NLOC / function | 7.7 |
| Avg CCN | 2.5 |
| Max CCN | 15 |
| Avg tokens / function | 65.9 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 8 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

Every suite is a clean pass. The one skipped case is the diagnostics-contract opt-out case, skipped because this addon keeps the default (`Kit.diagnostics.enablesLogging` is not false); its reason is in [`tests.txt`](tests.txt). It is counted in the total and not in `passed`, as at the previous run.

### The refused first run

The first `--release 2.1.0` run on 2026-12-17 measured 051fd93. Lint, tests and perf passed there, but complexity listed three functions above CCN 15 (max CCN 19, 3 warnings over 4826 functions):

- `resolveSpecKey` in `core/SlashCommands.lua`, CCN 16
- `describeSpec` in `core/SlashCommands.lua`, CCN 19
- `formatSpec` in `settings/StatPriority.lua`, CCN 18

All three came in with CM-51, the Forever talent-tree stat priorities. The commit that cleared the gate:

- 944f7d7 REL-FIX: split CCN>15 spec helpers (resolveSpecKey, describeSpec, formatSpec) for the 2.1.0 gate

That run wrote no bundle in this repo. Its manifest, `lizard` warnings and perf output are kept in Ka0sAddonsCommonTasks `docs/2026-12-17-RELEASE_2_1_0/inputs/gate-run-1-refused/ConsumableMaster/`.

## What moved

- **lint:** 171 → 174 files, still 0/0. The three new files are test files: `tests/test_fade.lua`, `tests/test_spectrees.lua` and `tests/prose_waivers.lua`.
- **tests:** 1701 → 1734 cases (1700 → 1733 passed, 1 skipped both times). The new cases cover the Forever talent-tree stat priorities (CM-51, CM-REV), the combat "not run" wording, the fade (FF-2) and the TS2 unlock and lock cases.
- **perf:** the same five scenarios. Memory did not move: `recompute` 145050.5, `cooldownRefresh` 0.0, `probeOverheadOff` 0.0, `probeOverheadOn` 1.3 and `refreshBurst` 528.2 bytes/iter, all as at 20261211-001116. Timings moved within noise (`recompute` 1.45879 → 1.46283 ms/iter, `probeOverheadOn` 0.01854 → 0.03028); [`perf.txt`](perf.txt) says timings are for orientation only.
- **complexity:** NLOC 39497 → 40505 and functions 4713 → 4834, the talent-tree, fade and REL-FIX helper code. Max CCN 15 and 0 warnings, as at the previous run. Avg NLOC 7.7 and avg CCN 2.5 unchanged; avg tokens 65.7 → 65.9. Band files unchanged at 8, the same eight files. `core/ConsumableMaster.lua` grew 1128 → 1178 and `core/SlashCommands.lua` 1056 → 1106, both still under their 1300 re-check.

## Complexity watch list

**Functions `lizard` warned on:**

| Function | CCN | Location | Disposition |
|---|---|---|---|

None. A passing release gate leaves this table empty by construction.

**Files by `layout-§1` band:**

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `core/ConsumableMaster.lua` | 1178 | On notice since 20261209-184911, re-check at 1300; +50 lines (talent-tree events, fade wiring) |
| 1000–1500 (on notice) | `core/SlashCommands.lua` | 1106 | On notice since 20261209-184911, re-check at 1300; +50 lines (`/cm stat` tree keys, REL-FIX helpers) |
| 1000–1500 (on notice) | `settings/Category.lua` | 1241 | Accepted, page breadth; re-check at 1300. Unchanged; acceptance 2 of 3 (2.0.0, 2.1.0) |
| 1000–1500 (on notice) | `tests/test_disabled.lua` | 1028 | Accepted, case count; acceptance 2 of 3 (2.0.0, 2.1.0) |
| 1000–1500 (on notice) | `tests/test_macrobar_chrome.lua` | 1180 | Accepted, case count; acceptance 2 of 3 (2.0.0, 2.1.0) |
| 1000–1500 (on notice) | `tests/test_settingsui.lua` | 1133 | **Accepted ×3** (1.8.0, 2.0.0, 2.1.0): owed a peel under 1000 or a tracked deviation ID (anti-pattern #53) |
| 1000–1500 (on notice) | `tests/test_slash.lua` | 1071 | Accepted, case count; acceptance 2 of 3 (2.0.0, 2.1.0) |
| 1000–1500 (on notice) | `tests/wow_mock.lua` | 1055 | **Accepted ×3** (1.8.0, 2.0.0, 2.1.0): owed a peel under 1000 or a tracked deviation ID (anti-pattern #53) |

Nothing newly crossed at this run. The full dispositions are in [`RESULTS.md`](../RESULTS.md).

## Preview and simulation data

- **Answer:** Refreshed
- **Asked:** 2026-12-17, by `/dev-copilot:bump-version` (owner answer given in conversation, for all 21 addons)
- **Files reviewed:** discovery found `core/SkinSetup.lua` (its `PREVIEW` table, the skin picker's sample data) and `tests/test_sample_names.lua`; no simulator file and no preview, test-mode or sim suite by name. The addon's test mode is the unlocked macro bar (`core/MacroBarModel.lua`, `docs/macro-bar.md`), with its fade cases in `tests/test_fade.lua`, and the kit's secret simulator drives the combat cooldown paths in `tests/test_macrobar_display.lua`. The re-look bundles [`docs/test-sim/2026-12-14/`](../../test-sim/2026-12-14/) and [`docs/test-sim/2026-12-16/`](../../test-sim/2026-12-16/) hold the full inventory.
- **Commits since `2.0.0-release` touching them:** 0 touched the two discovered files; 6 touched `core/`, `modules/` or `settings/`.
- **Note:** refreshed by the 2026-12-16 pre-release TS2 pass: 6239ae8 (TS2-0, the re-look), 41c1cc3 (TS2-1, the unlock under General Never fades in through the fader), eda2c78 (TS2-2, the lock as a routed toggle under the live fader), 9aade11 (TS2-3, smoke row FADE-12) and af7fee8 (TS2-4, docs). The 2026-12-14 TS pass (e53531c through fcb18a3) covered the talent-tree data for the 2026-12-13 batch.

## Showcase

Showcase: captured at 3479a06 (2026-12-12), 6 UI commits since

Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots.

## Actions

1. `tests/test_settingsui.lua` and `tests/wow_mock.lua` are at acceptance 3 of 3. Peel each under 1000 or convert it to a tracked deviation ID before the next release (anti-pattern #53). Carried from the 2.0.0 release run's action 2.
2. `settings/Category.lua`, `tests/test_disabled.lua`, `tests/test_macrobar_chrome.lua` and `tests/test_slash.lua` reach acceptance 3 of 3 at the next release run. New here.
3. The showcase predates 6 UI commits, among them the Window tab and the fade. Re-run `/dev-copilot:wow-screenshot-showcase`. New here.
