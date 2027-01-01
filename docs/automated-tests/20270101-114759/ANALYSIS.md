# Analysis — 20270101-114759

- **Addon:** ConsumableMaster 2.2.0 → 2.3.0 (release run, `--release 2.3.0`)
- **Verdict:** green
- **Commit:** c0b08d8 (feat/2026-12-30-pre-release)
- **Previous run:** 20270101-031607 (this morning's run for 2.3.0, on 8082af3)

## Headline

This run replaces `20270101-031607` as the release record for 2.3.0: nine unused exports were removed
after it (79dfdf9), so it no longer covered the tree. The release gate passed. All four suites pass, no
function is above CCN 15, and `lizard` ran sighted ([`manifest.json`](manifest.json)). Retail gave 1804
passed, 1 skipped and 0 failed of 1805 ([`tests.txt`](tests.txt)), and WoW Forever the same counts (the
`KA0S_KIT_CLIENT=forever` run over this commit, which writes no bundle). Nothing moved but the removed
lines, and nothing here blocks the release.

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

| Suite | Status | Result | Artifact | Moved since 20270101-031607 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 178 files | [`lint.txt`](lint.txt) | no change |
| tests | pass | 1804 passed, 1 skipped, 0 failed, 1805 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | no change, same case list; Forever run (no bundle): 1805, 0 failed |
| perf | pass | 5 scenarios, budgets 54/54 | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | four byte counts by 320 or less, below |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | 11 NLOC and 1 function fewer |

| Metric | Value |
|---|---|
| Total NLOC | 43065 |
| Functions | 5162 |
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

Every suite is a clean pass. The one skipped case is the diagnostics contract's opt-out branch: this
addon keeps the default, so the branch does not apply, and the case above it in the suite holds the
default. A skip is counted in the total and never in `passed`.

## What moved

- **lint:** nothing.
- **tests:** nothing. The case list is identical to the previous run's ([`test-cases.md`](test-cases.md)).
- **perf:** all 54 checks are within ([`perf.txt`](perf.txt)). API calls, rows, frames, widgets and lines
  are identical in every check. Four byte counts moved: `macrosTabDRINK` +34, `macrosTabMPPOT` -320,
  `macrosTabWPNENCH` +320 and `macroBarPageTabFlyout` +160, all under their ceilings. The ms figures moved
  both ways; the largest is `macroBarPageTabButtons` at 6.449 of 32 ms.
- **complexity:** NLOC 43076 to 43065 and functions 5163 to 5162, which is the removal. The averages are
  level.
- **file bands:** the same 8 files at the same lengths, none over the cap.
- **Against the last release** (2.2.0, `20261226-134234`): 1763 to 1805 cases and 41790 to 43065 NLOC. The
  [previous analysis](../20270101-031607/ANALYSIS.md) says what those changes were, and it still holds.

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

Nothing entered or left the band, and no file in it changed since the previous run. The full dispositions
in [`RESULTS.md`](../RESULTS.md) are carried forward as they stood.

## Preview and simulation data

- **Answer:** Refreshed
- **Asked:** 2027-01-01, by `/dev-copilot:wow-pre-release`. The newest bundle is
  `docs/test-sim/2026-12-31-3/`, the last of four looks made for this release. It predates 79dfdf9, which
  touches one file it lists, so the helper's `holds` check no longer passes for it. This run read that
  change: in `modules/MacroBarButton.lua` it drops only the line that exported the local `borderTexture`
  as `BB.BorderTexture`. The local still draws the borders, so the unlocked bar looks the same. That is a
  reading of the diff, not a new look with a bundle of its own.
- **Files reviewed:** the unlocked macro bar, which is this addon's test mode (`modules/MacroBar.lua`,
  `modules/MacroBarButton.lua`, `modules/MacroBarFlyout.lua`, `core/MacroBarModel.lua`) and the skin
  picker's eye (`core/SkinSetup.lua`). No simulator ships. Their suites: `tests/test_macrobar.lua`,
  `test_macrobar_chrome.lua`, `test_macrobar_display.lua`, `test_macrobar_layers.lua`,
  `test_macrobar_count.lua`, `test_macrobar_flyout.lua`, `test_skin_picker.lua`, `test_fade.lua` and
  `test_sample_names.lua`.
- **Commits since 2.2.0-release touching them:** 9 (merges not counted)
- **Note:** the refresh is 4a1cc9f (TS-1 to TS-3: a case that the unlocked bar draws *Empty button
  opacity* through a fight's edges, smoke row BAR-63 and the `docs/macro-bar.md` paragraph). No P1, P2 or
  P3 row is open. `SIM:2026-12-09:TS-2` (sample counts, swipes and flyout entries when the bags hold none)
  was answered **no** by the owner on 2026-12-31.

## Actions

1. `core/ConsumableMaster.lua` is at 1243. If the next change takes it past 1300, move the event table to
   its own file. Carried from the previous run; nothing is owed at this release.
