# 02 Candidates

Source: the tag's `CHANGELOG.md` v1.136.0 and v1.137.0 blocks, and the run's plan (Ka0sAddonsCommonTasks `docs/2026-12-19-PERF_LOADS_WINDOWS/04_EXECUTION_PLAN.md` M4, `01_AUDIT.md` section 5 ConsumableMaster and section 6). Base v1.135.0 (01_DELTA 3a).

## Class A, delivered on the copy (not offered)

- **A1.** Skin 20: a skin change paints shown frames now and hidden ones on show.
- **A2.** OptionsTabbed 4 / Options 42: without `keep`, a tab click is unchanged; the refresh contract for pages off screen is stated (PL-LK-X13).
- **A3.** IconBrowser 6: the icon browser's search goes through the debounced `lib.SearchBox` with its clear mark, reached here through the Macros page's icon chooser.
- **A4.** OptionsSkinPicker 15 / OptionsSkinPickerQueue 4: the picker's list rows built on its first open, faces cached.
- **A5.** DebugLog 26 / DebugLogDiagnostics 18: the diagnostics report's timing section is available.

## Class B, host change

| # | Surface | Evidence | Disposition |
|---|---|---|---|
| B1 | `O.RefreshScalars` / `RefreshPanel(ctx, false)` where only values moved | CHANGELOG v1.137.0 PL-LK-X13 ("ConsumableMaster row 2") | adopt: PL-R-ConsumableMaster |
| B2 | Kept tabs (`keep = true`, `O.ViewSwitch`, `O.ForgetTabs`) on the Macros page's tabs | CHANGELOG v1.137.0 PL-LK-X1 | adopt: PL-R-ConsumableMaster |
| B3 | `Stepper` / `Stepper.WhenIdle` for login/PEW work and long builds; `W.LoadingState`; `D:OpenTimer` / `D:WatchLongFrames` | CHANGELOG v1.137.0 PL-LK-149, X7 | adopt: PL-R-ConsumableMaster |
| B4 | `fontPreload = "idle"`, `skinPickerWarm = "idle"` | CHANGELOG v1.137.0 PL-LK-X7, X8 | adopt: PL-R-ConsumableMaster |
| B5 | `VirtualList` for the Macros lists | CHANGELOG v1.137.0 PL-LK-X6, audit X-6 | adopt: PL-R-ConsumableMaster |
| B6 | `perf_budget.lua` kit helpers, a scenario per window | CHANGELOG v1.137.0 PL-LK-KIT | adopt: PL-R-ConsumableMaster |
| B7 | `stepReports = true`, `D:CancelReport()` | CHANGELOG v1.137.0 PL-LK-X9 | adopt: PL-R-ConsumableMaster (where a report can pass 100 lines) |
| B8 | `lib.SearchBox` clear mark / debounce | CHANGELOG v1.137.0 PL-LK-148, X2 | not applicable: no search box of the addon's own |
| B9 | ForeverDB load scheduler | CHANGELOG v1.137.0 PL-LK-150 | not applicable: the addon reads no ForeverDB |
| B10 | ForeverDB creature lookups, ItemVendors, QuestsSourcingItem, verdict changes | CHANGELOG v1.136.0 | deferred, out of scope for this run (no consumer here) |

## Class C, whole-module adoption

Stepper is a new major and is covered by B3. ForeverDB, Verdict, Feed: settled as unused (CLAUDE.md lists them as shipped unused).
