# Analysis — 20270101-031607

- **Addon:** ConsumableMaster 2.2.0 → 2.3.0 (release run, `--release 2.3.0`)
- **Verdict:** green
- **Commit:** 8082af3 (feat/2026-12-30-pre-release)
- **Previous run:** 20261226-134234 (the 2.2.0 release run)

## Headline

This is the release record for 2.3.0, and the release gate passed on it. All four suites pass, no
function is above CCN 15, and `lizard` ran sighted with no blind and no crashed files
([`manifest.json`](manifest.json)). Both clients are green: Retail 1804 passed, 1 skipped and 0 failed
of 1805 ([`tests.txt`](tests.txt)), and WoW Forever the same counts (the `KA0S_KIT_CLIENT=forever` run
over this commit, which writes no bundle). All 54 frame-budget checks are within. Nothing here blocks
the release. The one thing to watch is `core/ConsumableMaster.lua`, now 57 lines short of its re-check
at 1300.

## Release gate

| Gate | Result | Detail |
|---|---|---|
| Lint | PASS | 0 warnings / 0 errors in 178 files |
| Tests | PASS | 0 failed of 1805 (1 skipped) |
| Forever tests | PASS | 0 failed of 1805 (1 skipped) |
| Perf | PASS | 5 scenarios, budgets 54/54 |
| Complexity | PASS | ran; `lizard` 1.24.0 |
| CCN <= 15 | PASS | 0 functions over 15, max CCN 15 |
| Sighted | PASS | `blindFiles` 0, `crashedFiles` 0 |

**RELEASE GATE PASSED** for 2.3.0.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261226-134234 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 178 files | [`lint.txt`](lint.txt) | +2 files, still 0/0 |
| tests | pass | 1804 passed, 1 skipped, 0 failed, 1805 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | +42 cases; Forever run (no bundle): 1805, 0 failed |
| perf | pass | 5 scenarios, budgets 54/54 | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | the same five scenarios and 54 checks; some counts and ceilings moved, below |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | 0 warnings and Max CCN 15, both unchanged |

| Metric | Value |
|---|---|
| Total NLOC | 43076 |
| Functions | 5163 |
| Avg NLOC / function | 7.7 |
| Avg CCN | 2.5 |
| Max CCN | 15 |
| Avg tokens / function | 65.6 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 8 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

Every suite is a clean pass. The one skipped case is the diagnostics contract's opt-out branch: this
addon keeps the default, so the branch does not apply, and the case above it in the suite holds the
default. A skip is counted in the total and never in `passed`.

## What moved

- **lint:** 176 to 178 files, still 0/0.
- **tests:** 1763 to 1805 cases ([`test-cases.md`](test-cases.md)). The largest gains are the debug log
  (`test_debugcoverage.lua`, 20 to 38) and the new `test_macrobar_count.lua` (13: the stack count's
  size and place, and the empty button's opacity). `test_seedprobe.lua` fell from 30 to 27, because the
  one-time move out of the old `ConsumableMasterProbeDB` left with its tests (`CM-110`).
- **perf:** all 54 checks are within, on ceilings that were raised for this release and are written up in
  `docs/performance.md`. The counts that moved most ([`perf.txt`](perf.txt)):
  - `macrosTabVANTUS`: 137788 to 203085 bytes, 1 row to 4, 34 widgets to 49. The Vantus Rune list gained
    three items.
  - `macrosStepWPNENCH`: 23395 to 44819 bytes, 1 row to 2. One new weapon enchant.
  - `macroBarPageTabButtonappearance`: 124709 to 166213 bytes, 44 widgets to 58. The new settings rows
    (`CM-114`, a registered deviation).
  - `reportDiagnostics`: 375 to 528 API calls. `/cm diagnostics` says more, among it why an owned item
    was passed over.
  - `macroBarUpdate` 927 to 951 and `macroBarRefresh` 516 to 540 API calls, from the longer lists.
  - Most ms figures fell (`macroBarUpdate` 2.863 to 1.728 of 32 ms). The deterministic counts did not
    fall, so this is the machine and not a faster addon.
- **complexity:** NLOC 41790 to 43076 and functions 5020 to 5163. The averages are level (CCN 2.5; NLOC
  7.6 to 7.7), so the addon grew and did not get denser.
- **file bands:** the same 8 files, none over the cap. `settings/Category.lua` fell from 1340 to 1185.
  `core/ConsumableMaster.lua` rose from 1193 to 1243, `core/SlashCommands.lua` from 1106 to 1134 and
  `tests/test_disabled.lua` from 1028 to 1050. The other four did not move.

## Complexity watch list

**Functions `lizard` warned on:**

| Function | CCN | Location | Disposition |
|---|---|---|---|

None. A passing release gate leaves this table empty by construction.

**Files by `layout-§1` band:**

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `core/ConsumableMaster.lua` | 1243 | On notice, re-check at 1300 and 57 lines short of it; the next seam is the event table |
| 1000–1500 (on notice) | `core/SlashCommands.lua` | 1134 | On notice, re-check at 1300 |
| 1000–1500 (on notice) | `settings/Category.lua` | 1185 | Peeled under `CM-111`; on notice, re-check at 1300 |
| 1000–1500 (on notice) | `tests/test_disabled.lua` | 1050 | Already tracked as `CM-111`, revisit past 1300 |
| 1000–1500 (on notice) | `tests/test_macrobar_chrome.lua` | 1194 | Already tracked as `CM-111`, revisit past 1300 |
| 1000–1500 (on notice) | `tests/test_settingsui.lua` | 1152 | Already tracked as `CM-111`, revisit past 1300 |
| 1000–1500 (on notice) | `tests/test_slash.lua` | 1071 | Already tracked as `CM-111`, revisit past 1300 |
| 1000–1500 (on notice) | `tests/wow_mock.lua` | 1055 | Already tracked as `CM-111`, revisit past 1300 |

Nothing entered or left the band. The full dispositions, each with a 2.3.0 note, are in
[`RESULTS.md`](../RESULTS.md).

## Preview and simulation data

- **Answer:** Refreshed
- **Asked:** 2027-01-01, by `/dev-copilot:wow-pre-release`. The newest bundle is
  `docs/test-sim/2026-12-31-3/`, the last of four looks made for this release (`2026-12-30`,
  `2026-12-31`, `2026-12-31-2`, `2026-12-31-3`), and it still holds for this tree.
- **Files reviewed:** the unlocked macro bar, which is this addon's test mode (`modules/MacroBar.lua`,
  `modules/MacroBarButton.lua`, `modules/MacroBarFlyout.lua`, `core/MacroBarModel.lua`) and the skin
  picker's eye (`core/SkinSetup.lua`). No simulator ships. Their suites: `tests/test_macrobar.lua`,
  `test_macrobar_chrome.lua`, `test_macrobar_display.lua`, `test_macrobar_layers.lua`,
  `test_macrobar_count.lua`, `test_macrobar_flyout.lua`, `test_skin_picker.lua`, `test_fade.lua` and
  `test_sample_names.lua`.
- **Commits since 2.2.0-release touching them:** 8 (merges not counted)
- **Note:** the refresh is 4a1cc9f (TS-1 to TS-3: a case that the unlocked bar draws *Empty button
  opacity* through a fight's edges, smoke row BAR-63 and the `docs/macro-bar.md` paragraph). The newest
  look found nothing to fix, and no P1, P2 or P3 row is open. `SIM:2026-12-09:TS-2` (sample counts,
  swipes and flyout entries when the bags hold none) was answered **no** by the owner on 2026-12-31.

## Actions

1. `core/ConsumableMaster.lua` is at 1243. If the next change takes it past 1300, move the event table to
   its own file. New here; nothing is owed at this release.
