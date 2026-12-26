# Analysis — 20261226-134234

- **Addon:** ConsumableMaster 2.1.1 → 2.2.0 (release run, `--release 2.2.0`)
- **Verdict:** green
- **Commit:** c0be73b (master)
- **Previous run:** 20261226-114649 (the 2.1.1 release run, earlier the same day)

## Headline

This is the release record for 2.2.0, and the release gate passed on it. The owner ruled on
2026-12-26 that every addon ships as 2.2.0, a minor increase, so the tree released as 2.1.1 this
morning is re-versioned to 2.2.0. The only commits since the 2.1.1 run's c5700b4 are the 2.1.1 bump
(521f069) and the pre-release record (c0be73b), neither of which touches code. All four suites pass,
no function is above CCN 15, and `lizard` ran sighted with no blind and no crashed files
([`manifest.json`](manifest.json)). Headless tests are green on both clients: Retail 1762 passed,
1 skipped and 0 failed of 1763 ([`tests.txt`](tests.txt)), and Forever the same 1762 passed, 1 skipped
and 0 failed of 1763 (the `KA0S_KIT_CLIENT=forever` run over this commit, which writes no bundle).
All 54 frame-budget checks are within. The findings carry across from 2.1.1: `settings/Category.lua`
is still at 1340 lines, past its 1300 re-check.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261226-114649 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 176 files | [`lint.txt`](lint.txt) | unchanged |
| tests | pass | 1762 passed, 1 skipped, 0 failed, 1763 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | unchanged; Forever run (no bundle): 1763, 0 failed |
| perf | pass | 5 scenarios, budgets 54/54 | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | same five scenarios and 54 checks |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | unchanged: 0 warnings, Max CCN 15 |

| Metric | Value |
|---|---|
| Total NLOC | 41790 |
| Functions | 5020 |
| Avg NLOC / function | 7.6 |
| Avg CCN | 2.5 |
| Max CCN | 15 |
| Avg tokens / function | 65.2 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 8 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

Every suite is a clean pass. Complexity ran sighted (`blindFiles` 0, `crashedFiles` 0), so the zero
warnings is a measurement and not an undercount. The one skipped case is the same one as in the
previous run; it is counted in the total and never in `passed`.

## What moved

- **lint:** nothing; 0/0 over the same 176 files.
- **tests:** nothing; the same 1763 cases ([`test-cases.md`](test-cases.md)).
- **perf:** the same five scenarios and 54 frame-budget checks, all within. API, row, frame and widget
  counts are identical; a few `bytes` figures moved by a few hundred bytes (`macrosTabSTATFOOD`
  313715 to 313395), inside their ceilings. ms moved both ways (`macrosTabAUGRUNE` 4.9 to 5.7 of 32 ms,
  `macrosTabSTATFOOD` 5.4 to 4.3); these timings depend on the host, so read them as unchanged.
- **complexity:** nothing; NLOC 41790, functions 5020, warnings 0, Max CCN 15.
- **file bands:** the same 8 files in the 1000–1500 band, none over the cap, no LOC moved.

## Complexity watch list

**Functions `lizard` warned on:**

| Function | CCN | Location | Disposition |
|---|---|---|---|

None. A passing release gate leaves this table empty by construction.

**Files by `layout-§1` band:**

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `core/ConsumableMaster.lua` | 1193 | On notice, re-check at 1300; unchanged since 2.1.1 |
| 1000–1500 (on notice) | `core/SlashCommands.lua` | 1106 | On notice, re-check at 1300; unchanged |
| 1000–1500 (on notice) | `settings/Category.lua` | 1340 | **Past the 1300 re-check**; acceptance 3 of 3, owed a fix (the reset popup block) or a deviation ID |
| 1000–1500 (on notice) | `tests/test_disabled.lua` | 1028 | Accepted, case count; acceptance 3 of 3, owed a peel or a deviation ID |
| 1000–1500 (on notice) | `tests/test_macrobar_chrome.lua` | 1194 | Accepted, case count; acceptance 3 of 3, owed a peel or a deviation ID |
| 1000–1500 (on notice) | `tests/test_settingsui.lua` | 1152 | **Accepted ×4** (1.8.0, 2.0.0, 2.1.0, 2.1.1; 2.2.0 re-versions 2.1.1's tree): owed a peel under 1000 or a deviation ID |
| 1000–1500 (on notice) | `tests/test_slash.lua` | 1071 | Accepted, case count; acceptance 3 of 3, owed a peel or a deviation ID |
| 1000–1500 (on notice) | `tests/wow_mock.lua` | 1055 | **Accepted ×4** (1.8.0, 2.0.0, 2.1.0, 2.1.1; 2.2.0 re-versions 2.1.1's tree): owed a peel under 1000 or a deviation ID |

Nothing entered or left the band and no LOC moved. The full dispositions, each with a 2.2.0 note, are
in [`RESULTS.md`](../RESULTS.md).

## Preview and simulation data

- **Answer:** Current, carried from the 2.1.1 release run
- **Asked:** 2026-12-26, by `/dev-copilot:bump-version` for 2.1.1 (the owner delegated the answer to
  the run lead, who answered Current for ConsumableMaster); this 2.2.0 run re-versions the same tree,
  so the answer stands
- **Files reviewed:** `core/SkinSetup.lua` (its `PREVIEW` table, the skin picker's sample data) and
  `tests/test_sample_names.lua`; no simulator file and no preview, test-mode or sim suite by name. The
  addon's test mode is the unlocked macro bar (`core/MacroBarModel.lua`, `docs/macro-bar.md`).
- **Commits since the 2.1.1 release run touching them:** 0
- **Note:** the 2026-12-26 re-look (`docs/test-sim/2026-12-26/`) found nothing to fix: the macro bar's
  icon zoom floored at 8% is pinned by `tests/test_macrobar_chrome.lua` and smoke IRRCM-3. The
  2026-12-09 TS-2 (live-data slot states in the preview) stays deferred by design.

## Showcase

Showcase: captured at 3479a06 (2026-12-12), 21 UI commits since

Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots.

## Actions

1. `settings/Category.lua` is at 1340, past its 1300 re-check, at its third accepted release run. Peel
   the reset popup block (the named seam) or record a tracked deviation ID (anti-pattern #53). Carried
   from 2.1.1.
2. `tests/test_settingsui.lua` and `tests/wow_mock.lua` are accepted four times;
   `tests/test_disabled.lua`, `tests/test_macrobar_chrome.lua` and `tests/test_slash.lua` three. Each
   is owed a peel under 1000 or a tracked deviation ID (anti-pattern #53). Carried from 2.1.1.
3. B11 was waived by the owner for 2.1.1; an in-game capture after f993890's regen handler change stays
   owed (performance-§7). Carried.
4. The showcase predates 21 UI commits. Re-run `/dev-copilot:wow-screenshot-showcase`.
