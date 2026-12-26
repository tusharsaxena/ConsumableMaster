# Analysis — 20261226-114649

- **Addon:** ConsumableMaster 2.1.0 → 2.1.1 (release run, `--release 2.1.1`)
- **Verdict:** green
- **Commit:** c5700b4 (master)
- **Previous run:** 20261217-222709 (the 2.1.0 release run)

## Headline

This is the release record for 2.1.1, and the release gate passed on it: all four suites pass, no
function is above CCN 15, and `lizard` ran sighted with no blind and no crashed files
([`manifest.json`](manifest.json)). Headless tests are green on both clients: Retail 1762 passed,
1 skipped and 0 failed of 1763 ([`tests.txt`](tests.txt)), and Forever the same 1762 passed, 1 skipped
and 0 failed of 1763 (the `KA0S_KIT_CLIENT=forever` run over this commit, which writes no bundle).
Perf now records frame budgets, and all 54 checks are within them. One thing to act on:
`settings/Category.lua` is at 1340 lines, past its 1300 re-check.

The first release gate run on 2026-12-26 (20261226-114117 at 485ee91, not kept in this repo) was
refused: `standDown` (`core/LifecycleSetup.lua`) measured CCN 17, `repaintInPlace`
(`settings/Category.lua`) 19 and `renderSlotList` (`settings/MacroBarSlots.lua`) 16, each grown by the
2026-12-19 perf run or the pooled lists. One commit cleared it: c5700b4 (REL: complexity: split
standDown, repaintInPlace and renderSlotList under CCN 15 for the 2.1.1 gate). This run measured that
commit.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261217-222709 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 176 files | [`lint.txt`](lint.txt) | two more files in scope, still 0/0 |
| tests | pass | 1762 passed, 1 skipped, 0 failed, 1763 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 1734 to 1763; Forever run (no bundle): 1763, 0 failed |
| perf | pass | 5 scenarios, budgets 54/54 | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | same five scenarios; 54 frame-budget checks are new |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | 0 warnings and Max CCN 15, unchanged |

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

- **lint:** 0/0, now over 176 files. The two new files are `settings/CategoryPools.lua` (the Macros
  page's pooled lists, FU-CM-LISTS) and `tests/test_macros_list.lua`.
- **tests:** 1734 to 1763, from the 2026-12-19 perf run (PL-R), the icon crop, the pooled lists and the
  stepped diagnostics. See [`test-cases.md`](test-cases.md).
- **perf:** the same five scenarios, and every `bytes/iter` figure is unchanged within a byte
  (`recompute` 145050.5 to 145041.3). ms/iter moved both ways (`cooldownRefresh` 0.01872 to 0.02916,
  `refreshBurst` 0.02621 to 0.02941); these timings depend on the host, so read them as unchanged. New
  in this run: 54 frame-budget checks (performance-§13), all within budget, each holding its
  deterministic ceilings (bytes, API calls, rows, frames, widgets). The largest is `macrosTabSTATFOOD`
  at 5.4 of 32 ms.
- **complexity:** NLOC 40505 to 41790 and functions 4834 to 5020. Avg NLOC per function 7.7 to 7.6, avg
  tokens 65.9 to 65.2; avg CCN held at 2.5. Warnings stayed at 0 and Max CCN at 15, after c5700b4.
- **file bands:** still 8 files in the 1000–1500 band and none over the cap. LOC moved in four:
  `core/ConsumableMaster.lua` 1178 to 1193, `settings/Category.lua` 1241 to 1340,
  `tests/test_macrobar_chrome.lua` 1180 to 1194 and `tests/test_settingsui.lua` 1133 to 1152.

## Complexity watch list

**Functions `lizard` warned on:**

| Function | CCN | Location | Disposition |
|---|---|---|---|

None. A passing release gate leaves this table empty by construction.

**Files by `layout-§1` band:**

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `core/ConsumableMaster.lua` | 1193 | On notice, re-check at 1300; +15 (the deferred world-entry and regen work) |
| 1000–1500 (on notice) | `core/SlashCommands.lua` | 1106 | On notice, re-check at 1300; unchanged |
| 1000–1500 (on notice) | `settings/Category.lua` | 1340 | **Past the 1300 re-check** (+99); acceptance 3 of 3, owed a fix (the reset popup block) or a deviation ID |
| 1000–1500 (on notice) | `tests/test_disabled.lua` | 1028 | Accepted, case count; acceptance 3 of 3, owed a peel or a deviation ID |
| 1000–1500 (on notice) | `tests/test_macrobar_chrome.lua` | 1194 | Accepted, case count; acceptance 3 of 3, owed a peel or a deviation ID |
| 1000–1500 (on notice) | `tests/test_settingsui.lua` | 1152 | **Accepted ×4** (1.8.0, 2.0.0, 2.1.0, 2.1.1): owed a peel under 1000 or a deviation ID |
| 1000–1500 (on notice) | `tests/test_slash.lua` | 1071 | Accepted, case count; acceptance 3 of 3, owed a peel or a deviation ID |
| 1000–1500 (on notice) | `tests/wow_mock.lua` | 1055 | **Accepted ×4** (1.8.0, 2.0.0, 2.1.0, 2.1.1): owed a peel under 1000 or a deviation ID |

Nothing newly entered the band at this run, but `settings/Category.lua` crossed its own 1300 re-check
line. The full dispositions are in [`RESULTS.md`](../RESULTS.md).

## Preview and simulation data

- **Answer:** Current
- **Asked:** 2026-12-26, by `/dev-copilot:bump-version` (the owner delegated the answer to the run
  lead, who answered Current for ConsumableMaster)
- **Files reviewed:** discovery found `core/SkinSetup.lua` (its `PREVIEW` table, the skin picker's
  sample data) and `tests/test_sample_names.lua`; no simulator file and no preview, test-mode or sim
  suite by name. The heuristic also matched `media/screenshots/showcase/social-preview.png`, a
  showcase image, so it is dropped. The addon's test mode is the unlocked macro bar
  (`core/MacroBarModel.lua`, `docs/macro-bar.md`).
- **Commits since `2.1.0-release` touching them:** 2 touched the two discovered files (42054fd, the icon crop, and
  9673d74, the pooled lists), against 15 that touched `core/`, `modules/` or `settings/`.
- **Note:** the 2026-12-26 re-look (`docs/test-sim/2026-12-26/`) found nothing to fix: the one change the
  preview draws since the tag, the macro bar's icon zoom floored at 8%, is already pinned by
  `tests/test_macrobar_chrome.lua` and smoke IRRCM-3. The 2026-12-09 TS-2 (live-data slot states in the
  preview) stays deferred by design.

## Showcase

Showcase: captured at 3479a06 (2026-12-12), 21 UI commits since

Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots.

## Actions

1. `settings/Category.lua` is at 1340, past its 1300 re-check, at its third accepted release run. Peel
   the reset popup block (the named seam) or record a tracked deviation ID (anti-pattern #53). New here.
2. `tests/test_settingsui.lua` and `tests/wow_mock.lua` are now accepted four times;
   `tests/test_disabled.lua`, `tests/test_macrobar_chrome.lua` and `tests/test_slash.lua` reach three.
   Each is owed a peel under 1000 or a tracked deviation ID (anti-pattern #53). Carried from the 2.1.0
   release run's actions 1 and 2.
3. B11 was waived by the owner for this release; an in-game capture after f993890's regen handler
   change stays owed (performance-§7). New here.
4. The showcase predates 21 UI commits. Re-run `/dev-copilot:wow-screenshot-showcase`.
