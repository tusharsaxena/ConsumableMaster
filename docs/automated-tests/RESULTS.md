# Automated test results

<!-- Regenerated whole by tests/_kit/run-automated-tests.sh on every run. -->
<!-- This file is OVERWRITTEN IN PLACE — the git history of this one path is the trend line. -->
<!-- Everything here is generated EXCEPT the watch list's Disposition column. -->

One row per run. The frozen evidence for each is in the dated folder beside this file;
the analysis of a given run is its `ANALYSIS.md`.

**`lint` and `tests` gate the run and gate the commit** (`testing-§4`).
**`perf` and `complexity` never fail a run and never block a commit** — they are recorded,
read and compared, not thresholded (`performance-§9`, `performance-§10`).

**The tag is gated on all four suites at `pass`, plus zero functions above CCN 15**
(`automated-tests-§3`, *The release gate*), evaluated by `/dev-copilot:bump-version` from the
`manifest.json` the release run writes — not by this script, whose exit code is unchanged.

A `skip` is a suite that did not run at all. It is never a pass, and at the release gate it is
**NOT EVALUATED** rather than passed: install the tool and re-run. A `—` is a suite that was
not selected, which is a different fact again.

The **Tests** cell reads `passed/skipped/total`.

**Commit** is the short sha the run measured and **Tree** is whether that tree was clean at the
time. Both are read from git by the runner; neither is ever typed. A **dirty** row measured bytes
that no sha can bring back, so it is kept as an experiment honestly labeled rather than dropped —
and a release record is refused outright on a dirty tree, so no release row can be one.

A row reading `unknown` in both cells was recorded before the runner emitted them. That is what
the record holds about those runs — it is not `clean`, and it is not reconstructed from git
archaeology, for the same reason a skip is never a pass (`automated-tests-§4`).

| Run | Commit | Tree | Version | Lint w/e | Files | Tests | Perf | NLOC | Funcs | Avg NLOC | Avg CCN | Max CCN | CCN warn | Verdict |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| [`20270102-020003`](20270102-020003/) | `67d4501` | clean | 2.2.0 → 2.3.0 | 0/0 | 178 | 1804/1/1805 | pass (budgets 54/54) | 43064 | 5162 | 7.7 | 2.5 | 15 | 0 | **green** |
| [`20270101-130208`](20270101-130208/) | `20b2bc0` | clean | 2.2.0 → 2.3.0 | 0/0 | 178 | 1804/1/1805 | pass (budgets 54/54) | 43064 | 5162 | 7.7 | 2.5 | 15 | 0 | **green** |
| [`20270101-114759`](20270101-114759/) | `c0b08d8` | clean | 2.2.0 → 2.3.0 | 0/0 | 178 | 1804/1/1805 | pass (budgets 54/54) | 43065 | 5162 | 7.7 | 2.5 | 15 | 0 | **green** |
| [`20270101-031607`](20270101-031607/) | `8082af3` | clean | 2.2.0 → 2.3.0 | 0/0 | 178 | 1804/1/1805 | pass (budgets 54/54) | 43076 | 5163 | 7.7 | 2.5 | 15 | 0 | **green** |
| [`20261226-134234`](20261226-134234/) | `c0be73b` | clean | 2.1.1 → 2.2.0 | 0/0 | 176 | 1762/1/1763 | pass (budgets 54/54) | 41790 | 5020 | 7.6 | 2.5 | 15 | 0 | **green** |
| [`20261226-114649`](20261226-114649/) | `c5700b4` | clean | 2.1.0 → 2.1.1 | 0/0 | 176 | 1762/1/1763 | pass (budgets 54/54) | 41790 | 5020 | 7.6 | 2.5 | 15 | 0 | **green** |
| [`20261217-222709`](20261217-222709/) | `944f7d7` | clean | 2.0.0 → 2.1.0 | 0/0 | 174 | 1733/1/1734 | pass | 40505 | 4834 | 7.7 | 2.5 | 15 | 0 | **green** |
| [`20261211-001116`](20261211-001116/) | `8e6d4d7` | clean | 1.8.0 → 2.0.0 | 0/0 | 171 | 1700/1/1701 | pass | 39497 | 4713 | 7.7 | 2.5 | 15 | 0 | **green** |
| [`20261210-233335`](20261210-233335/) | `d1bdfd9` | clean | 1.8.0 → 2.0.0 | 0/0 | 171 | 1700/1/1701 | pass | 39493 | 4711 | 7.7 | 2.5 | 22 | 1 | **green** |
| [`20261209-221851`](20261209-221851/) | `e01b239` | clean | 1.8.0 | 0/0 | 171 | 1693/1/1694 | pass | 39328 | 4693 | 7.7 | 2.5 | 15 | 0 | **green** |
| [`20261209-221220`](20261209-221220/) | `6adf98b` | clean | 1.8.0 | 0/0 | 171 | 1693/1/1694 | fail | 39323 | 4693 | 7.7 | 2.5 | 15 | 0 | **amber** |
| [`20261209-184911`](20261209-184911/) | `e8f0003` | clean | 1.8.0 | 0/0 | 171 | 1691/1/1692 | pass | 39245 | 4677 | 7.7 | 2.5 | 23 | 5 | **green** |
| [`20261104-042111`](20261104-042111/) | `4c3280a` | clean | 1.8.0 | 0/0 | 151 | 1403/1/1404 | pass | 31776 | 3784 | 7.8 | 2.5 | 15 | 0 | **green** |
| [`20261102-004443`](20261102-004443/) | `911e438` | clean | 1.8.0 | 0/0 | 149 | 1387/1/1388 | pass | 31338 | 3716 | 7.8 | 2.5 | 15 | 0 | **green** |
| [`20261101-202340`](20261101-202340/) | `6e16ffe` | clean | 1.8.0 | 0/0 | 149 | 1387/1/1388 | pass | 31334 | 3716 | 7.8 | 2.5 | 15 | 0 | **green** |
| [`20261101-144811`](20261101-144811/) | `d887ef4` | clean | 1.8.0 | 0/0 | 147 | 1345/1/1346 | pass | 30929 | 3630 | 7.9 | 2.5 | 15 | 0 | **green** |
| [`20261101-025920`](20261101-025920/) | `6321084` | clean | 1.8.0 | 0/0 | 146 | 1318/1/1319 | pass | 30199 | 3547 | 7.8 | 2.5 | 15 | 0 | **green** |
| [`20261101-001317`](20261101-001317/) | `7b56d4c` | clean | 1.8.0 | 0/0 | 146 | 1317/1/1318 | pass | 30213 | 3548 | 7.8 | 2.5 | 15 | 0 | **green** |
| [`20261031-212150`](20261031-212150/) | `0448f15` | clean | 1.8.0 | 0/0 | 146 | 1316/1/1317 | pass | 30188 | 3541 | 7.9 | 2.5 | 15 | 0 | **green** |
| [`20261031-202052`](20261031-202052/) | `c7658c6` | clean | 1.8.0 | 0/0 | 140 | 1316/1/1317 | pass | 30106 | 3541 | 7.9 | 2.5 | 15 | 0 | **green** |
| [`20261009-191755`](20261009-191755/) | `944e16b` | clean | 1.7.0 → 1.8.0 | 0/0 | 130 | 1215/1/1216 | pass | 27450 | 3222 | 7.9 | 2.5 | 14 | 0 | **green** |
| [`20260927-030419`](20260927-030419/) | `86660df` | clean | 1.6.2 → 1.7.0 | 0/0 | 126 | 1112/0/1112 | pass | 25689 | 2838 | 7.8 | 2.5 | 14 | 0 | **green** |
| [`20260926-193121`](20260926-193121/) | `76bdd69` | clean | 1.6.2 | 0/0 | 126 | 1112/0/1112 | pass | 25689 | 2838 | 7.8 | 2.5 | 14 | 0 | **green** |
| [`20260926-160431`](20260926-160431/) | `bc284a4` | clean | 1.6.2 | 0/0 | 122 | 1112/0/1112 | pass | 25645 | 2835 | 7.8 | 2.5 | 14 | 0 | **green** |
| [`20260924-120622`](20260924-120622/) | `f8729fa` | clean | 1.6.2 | 0/0 | 119 | 1071/0/1071 | pass | 24468 | 2685 | 7.8 | 2.5 | 14 | 0 | **green** |
| [`20260916-184427`](20260916-184427/) | unknown | unknown | 1.6.2 | 0/0 | 114 | 928/0/928 | pass | 22707 | 2396 | 8.0 | 2.6 | 15 | 0 | **green** |
| [`20260916-094429`](20260916-094429/) | unknown | unknown | 1.6.2 | 0/0 | 108 | 901/0/901 | pass | 22225 | 2342 | 8.0 | 2.6 | 15 | 0 | **green** |
| [`20260911-220327`](20260911-220327/) | unknown | unknown | 1.6.1 → 1.6.2 | 0/0 | 102 | 796/0/796 | pass | 18992 | 1977 | 8.1 | 2.7 | 15 | 0 | **green** |
| [`20260911-211045`](20260911-211045/) | unknown | unknown | 1.6.0 → 1.6.1 | 0/0 | 102 | 792/0/792 | pass | 18912 | 1966 | 8.1 | 2.7 | 15 | 0 | **green** |
| [`20260910-234511`](20260910-234511/) | unknown | unknown | 1.5.0 → 1.6.0 | 0/0 | 102 | 788/0/788 | pass | 18837 | 1960 | 8.1 | 2.7 | 15 | 0 | **green** |
| [`20260908-181304`](20260908-181304/) | unknown | unknown | 1.5.0 | 0/0 | 102 | 786/0/786 | pass | 18825 | 1957 | 8.1 | 2.7 | 15 | 0 | **green** |
| [`20260825-103407`](20260825-103407/) | unknown | unknown | 1.5.0 | 0/0 | 58 | 698/698 | pass | 15870 | 1703 | 8.0 | 2.7 | 15 | 0 | **green** |
| [`20260807-114612`](20260807-114612/) | unknown | unknown | 1.5.0 | 0/0 | 56 | 675/675 | pass | 15636 | 1676 | 8.0 | 2.7 | 15 | 0 | **green** |
| [`20260807-110619`](20260807-110619/) | unknown | unknown | 1.5.0 | 0/0 | 56 | 675/675 | pass | 15636 | 1676 | 8.0 | 2.7 | 15 | 0 | **green** |
| [`20260807-022923`](20260807-022923/) | unknown | unknown | 1.5.0 | 0/0 | 56 | 675/675 | pass | 15636 | 1676 | 8.0 | 2.7 | 15 | 0 | **green** |
| [`20260804-233147`](20260804-233147/) | unknown | unknown | 1.5.0 | 0/0 | 54 | 656/656 | skip | 15257 | 1630 | 8.0 | 2.7 | 15 | 0 | **green** |
| [`20260804-215640`](20260804-215640/) | unknown | unknown | 1.5.0 | 0/0 | 54 | 656/656 | skip | 15257 | 1630 | 8.0 | 2.7 | 0 | 0 | **green** |
| [`20260804-182045`](20260804-182045/) | unknown | unknown | 1.5.0 | 0/0 | 54 | 605/605 | skip | 14339 | 1477 | 8.3 | 3.0 | 62 | 20 | **green** |

## Test suite

**1805 cases** — 1804 passed, 0 failed, 1 skipped. The generated inventory
[`20270102-020003/test-cases.md`](20270102-020003/test-cases.md) is the authority on which cases existed at this run;
`docs/test-cases.md` is that same list at HEAD.

The count has been **flat at 1805 across the last 4 runs**. A suite that stopped growing while
the addon did is a coverage gap, and it is the one thing the table above cannot show.

**1 case(s) reported a `skip`.** A skip is counted in the total and never in `passed`, and at
the release gate it is NOT EVALUATED rather than passed (`automated-tests-§3`).

## Lint

**0 warnings / 0 errors over 178 files** (`luacheck .`).

Read that figure with its scope attached: `.luacheckrc` excludes 4 path(s) from it — `libs/`, `docs/audits/`, `docs/reviews/`, `tests/_kit/` —
so nothing under them is in the count above. A `0/0` that never moves is partly a statement about
what was never looked at, which is why the exclusions are NAMED here on every run rather than left
to whoever thinks to open `.luacheckrc`.

## Perf

**5 scenarios** from `tests/perf.lua`; the measurements are in
[`20270102-020003/perf.json`](20270102-020003/perf.json).

| `scenario` | `iters` | `ms/iter` | `total` | `ms` |
|---|---|---|---|---|
| `recompute` | 200 | 1.36289 | 272.579 | 159793.3 |
| `cooldownRefresh` | 200 | 0.01633 | 3.267 | 0.0 |
| `probeOverheadOff` | 200 | 0.01635 | 3.270 | 0.0 |
| `probeOverheadOn` | 200 | 0.01812 | 3.625 | 1.3 |
| `refreshBurst` | 200 | 0.01771 | 3.541 | 528.2 |

**Frame budgets: 54 of 54 checks within budget** (`performance-§13`; the kit's
`perf_budget.lua`: ms against the budget times the machine factor, the other figures against
their ceilings).

| Check | Kind | Result | Figures |
|---|---|---|---|
| `macroBarFirstBuild` | frame | ok | `ms=4.481/32 bytes=378005/381200 api=998/1018 rows=0/0 frames=7/8 widgets=0/0` |
| `macrosFirstOpen` | open | ok | `ms=4.322/100 bytes=354236/362600 api=110/113 rows=8/9 frames=45/46 widgets=71/73` |
| `macrosTabFOOD` | transition | ok | `ms=0.947/32 bytes=126969/132500 api=64/66 rows=0/0 frames=0/0 widgets=29/30` |
| `macrosStepFOOD` | frame | ok | `ms=0.526/32 bytes=22664/23200 api=8/9 rows=1/2 frames=3/4 widgets=5/6` |
| `macrosTabDRINK` | transition | ok | `ms=0.881/32 bytes=114390/116600 api=41/42 rows=0/0 frames=0/0 widgets=29/30` |
| `macrosTabHPPOT` | transition | ok | `ms=2.186/32 bytes=209340/217700 api=58/60 rows=4/5 frames=13/14 widgets=49/50` |
| `macrosTabMPPOT` | transition | ok | `ms=2.205/32 bytes=185106/188800 api=44/45 rows=3/4 frames=10/11 widgets=44/45` |
| `macrosTabHS` | transition | ok | `ms=1.335/32 bytes=161283/164500 api=24/25 rows=2/3 frames=7/8 widgets=39/40` |
| `macrosTabHPAIO` | transition | ok | `ms=1.845/32 bytes=162892/169100 api=59/61 rows=3/4 frames=11/12 widgets=38/39` |
| `macrosTabMPAIO` | transition | ok | `ms=0.904/32 bytes=98045/99900 api=28/29 rows=0/0 frames=0/0 widgets=26/27` |
| `macrosTabFLASK` | transition | ok | `ms=2.671/32 bytes=230675/235000 api=63/65 rows=5/6 frames=16/17 widgets=55/57` |
| `macrosTabCMBTPOT` | transition | ok | `ms=3.035/32 bytes=255579/260600 api=71/73 rows=6/7 frames=19/20 widgets=60/62` |
| `macrosTabSTATFOOD` | transition | ok | `ms=4.903/32 bytes=322322/328300 api=228/233 rows=8/9 frames=25/26 widgets=70/72` |
| `macrosStepSTATFOOD` | frame | ok | `ms=2.193/32 bytes=70313/71800 api=20/21 rows=3/4 frames=9/10 widgets=15/16` |
| `macrosTabWPNENCH` | transition | ok | `ms=4.966/32 bytes=302333/307500 api=85/85 rows=8/9 frames=25/26 widgets=71/73` |
| `macrosStepWPNENCH` | frame | ok | `ms=1.234/32 bytes=44819/45800 api=16/17 rows=2/3 frames=6/7 widgets=10/11` |
| `macrosTabPOISON` | transition | ok | `ms=3.473/32 bytes=224351/228500 api=31/32 rows=7/8 frames=23/24 widgets=54/56` |
| `macrosTabAUGRUNE` | transition | ok | `ms=4.316/32 bytes=303003/308400 api=110/113 rows=8/9 frames=25/26 widgets=69/71` |
| `macrosStepAUGRUNE` | frame | ok | `ms=1.284/32 bytes=66881/68300 api=20/21 rows=3/4 frames=9/10 widgets=15/16` |
| `macrosTabVANTUS` | transition | ok | `ms=2.111/32 bytes=203085/207000 api=46/47 rows=4/5 frames=13/14 widgets=49/50` |
| `macrosTabBLOODLUST` | transition | ok | `ms=3.417/32 bytes=265193/270500 api=45/46 rows=7/8 frames=22/23 widgets=64/66` |
| `macrosTabBATTLEREZ` | transition | ok | `ms=2.759/32 bytes=230188/234500 api=33/34 rows=5/6 frames=16/17 widgets=56/58` |
| `macrosRepaint` | repaint | ok | `ms=1.034/32 bytes=120948/124600 api=67/69 rows=0/0 frames=0/0 widgets=29/30` |
| `macrosScalars` | frame | ok | `ms=0.022/32 bytes=0/0 api=0/0 rows=0/0 frames=0/0 widgets=0/0` |
| `macrosRepaintPipeline` | repaint | ok | `ms=0.341/32 bytes=22380/22900 api=71/73 rows=0/0 frames=0/0 widgets=0/0` |
| `statPriorityFirstOpen` | open | ok | `ms=1.678/100 bytes=93944/94800 api=51/53 rows=0/0 frames=19/20 widgets=14/15` |
| `statPrioritySpecSwitch` | transition | ok | `ms=0.230/32 bytes=44602/46800 api=29/30 rows=0/0 frames=1/2 widgets=12/13` |
| `generalFirstOpen` | open | ok | `ms=0.302/100 bytes=83179/84900 api=7/8 rows=0/0 frames=5/6 widgets=21/22` |
| `generalTabMastercontrols` | transition | ok | `ms=0.318/32 bytes=64551/65900 api=1/2 rows=0/0 frames=0/0 widgets=19/20` |
| `generalTabWindow` | transition | ok | `ms=0.425/32 bytes=36670/37500 api=1/2 rows=0/0 frames=0/0 widgets=8/8` |
| `generalTabMaintenance` | transition | ok | `ms=0.338/32 bytes=24203/24800 api=1/2 rows=0/0 frames=0/0 widgets=5/6` |
| `generalTabSkin` | transition | ok | `ms=0.622/32 bytes=150132/152900 api=1/2 rows=0/0 frames=0/0 widgets=48/49` |
| `macroBarPageFirstOpen` | open | ok | `ms=0.385/100 bytes=83488/83900 api=10/11 rows=0/0 frames=8/9 widgets=19/20` |
| `macroBarPageTabGeneral` | transition | ok | `ms=0.695/32 bytes=56517/56900 api=1/2 rows=0/0 frames=0/0 widgets=17/18` |
| `macroBarPageTabLayout` | transition | ok | `ms=0.341/32 bytes=70069/70100 api=1/2 rows=0/0 frames=0/0 widgets=22/23` |
| `macroBarPageTabBarappearance` | transition | ok | `ms=0.583/32 bytes=98813/100300 api=15/16 rows=0/0 frames=0/0 widgets=31/32` |
| `macroBarPageTabButtonappearance` | transition | ok | `ms=0.798/32 bytes=166213/170000 api=5/6 rows=0/0 frames=0/0 widgets=58/59` |
| `macroBarPageTabText` | transition | ok | `ms=0.793/32 bytes=128453/131100 api=5/6 rows=0/0 frames=0/0 widgets=40/41` |
| `macroBarPageTabFlyout` | transition | ok | `ms=0.629/32 bytes=149533/152600 api=1/2 rows=0/0 frames=0/0 widgets=52/54` |
| `macroBarPageTabButtons` | transition | ok | `ms=7.735/32 bytes=206902/219300 api=66/67 rows=0/0 frames=65/66 widgets=6/22` |
| `macroBarUpdate` | frame | ok | `ms=2.765/32 bytes=96540/98500 api=951/971 rows=0/0 frames=0/0 widgets=0/0` |
| `macroBarRefresh` | frame | ok | `ms=1.000/32 bytes=85612/87400 api=540/551 rows=0/0 frames=0/0 widgets=0/0` |
| `macroBarUnlock` | frame | ok | `ms=0.237/32 bytes=1060/1100 api=5/6 rows=0/0 frames=0/0 widgets=0/0` |
| `reportDumpCategories` | frame | ok | `ms=1.025/32 bytes=162797/165200 api=57/59 rows=0/0 chat=1/2 frames=17/18 lines=1/2 widgets=0/0` |
| `reportDumpCategoriesStep` | frame | ok | `ms=0.639/32 bytes=18324/18700 api=1/2 rows=0/0 chat=0/0 frames=0/0 lines=50/51 widgets=0/0` |
| `reportDumpStatPriority` | frame | ok | `ms=0.179/32 bytes=10614/10700 api=3/4 rows=0/0 chat=1/2 frames=0/0 lines=9/10 widgets=0/0` |
| `reportDumpBags` | frame | ok | `ms=0.208/32 bytes=3824/3900 api=6/7 rows=0/0 chat=1/2 frames=0/0 lines=2/3 widgets=0/0` |
| `reportDumpPick` | frame | ok | `ms=0.924/32 bytes=68587/70000 api=371/379 rows=0/0 chat=1/2 frames=0/0 lines=40/41 widgets=0/0` |
| `reportDumpEvents` | frame | ok | `ms=0.365/32 bytes=16681/17100 api=1/2 rows=0/0 chat=1/2 frames=0/0 lines=18/18 widgets=0/0` |
| `reportPriorityList` | frame | ok | `ms=0.860/32 bytes=59277/60500 api=283/289 rows=0/0 chat=1/2 frames=0/0 lines=37/38 widgets=0/0` |
| `reportAIOList` | frame | ok | `ms=0.126/32 bytes=5564/5600 api=0/0 rows=0/0 chat=1/2 frames=0/0 lines=7/8 widgets=0/0` |
| `reportList` | frame | ok | `ms=0.522/32 bytes=74277/75300 api=0/0 rows=0/0 chat=116/118 frames=0/0 lines=0/0 widgets=0/0` |
| `reportDiagnostics` | frame | ok | `ms=3.288/32 bytes=366775/374300 api=528/539 rows=0/0 chat=2/3 frames=0/0 lines=4/5 widgets=0/0` |
| `reportDiagnosticsStep` | frame | ok | `ms=0.473/32 bytes=21040/21300 api=1/2 rows=0/0 chat=0/0 frames=0/0 lines=50/51 widgets=0/0` |

`perf` never fails a run and never blocks a commit — it is recorded, read and compared, not
thresholded (`performance-§9`). It does gate the **tag** (`automated-tests-§3`).

## Complexity watch list

Current as of [`20270102-020003`](20270102-020003/) — **this run's measurement, not its diff.** Max CCN **15** across 5162
functions, **0** of them warned on; 8 file(s) in the 1000–1500 band and 0 over the 1500 cap
(`layout-§1`).

Every row below is generated from this run's own `lizard` output. **The `Disposition` column is
the one authored cell in this file** (`automated-tests-§4`, *the one boundary*): it is carried
forward verbatim while its entry is unchanged, and left **blank** when the entry is new — a blank
cell is this file saying something crossed and nobody has ruled on it yet.

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `core/ConsumableMaster.lua` | 1243 | **Newly crossed at [`20261209-184911`](20261209-184911/): on notice, re-check at 1300.** 479 NLOC across 58 functions at avg CCN 5.1. This is the addon's entry module, and the breadth is lifecycle wiring. If it grows, the next seam is the event table. At the 2.0.0 release run [`20261211-001116`](20261211-001116/) it reads 1128, 9 lines up from the REL-200 split of `KCM.OnRegenEnabled` into two local helpers (the CCN 22 that refused [`20261210-233335`](20261210-233335/)); still under the 1300 re-check. At the 2.1.0 release run [`20261217-222709`](20261217-222709/) it reads 1178, +50 from the talent-tree events (CM-51, CM-REV) and the fade wiring (FF-2); still under the 1300 re-check. At the 2.1.1 release run [`20261226-114649`](20261226-114649/): 1193 (+15 from 1178, the world-entry and regen work deferred a frame); still under the 1300 re-check. At the 2.2.0 release run ([`20261226-134234`](20261226-134234/)): 1193 LOC, unchanged; the 2.1.1 tree re-versioned, so the 2.1.1 ruling stands. At the 2.3.0 release run ([`20270101-031607`](20270101-031607/)): 1243 (+50 from 1193: mostly the approved debug coverage lines, and the empty button's combat events); 57 lines short of the 1300 re-check, on notice. |
| 1000–1500 (on notice) | `core/SlashCommands.lua` | 1134 | **Newly crossed at [`20261209-184911`](20261209-184911/): on notice, re-check at 1300.** 711 NLOC across 79 functions at avg CCN 4.7. Verb breadth, one handler per verb. If it grows, the next seam is a per-verb-family file. Unchanged at 1056 at the 2.0.0 release run [`20261211-001116`](20261211-001116/). At the 2.1.0 release run [`20261217-222709`](20261217-222709/) it reads 1106, +50 from `/cm stat` tree keys (CM-51) and the REL-FIX spec helpers; still under the 1300 re-check. Unchanged at 1106 at the 2.1.1 release run [`20261226-114649`](20261226-114649/); still under the 1300 re-check. At the 2.2.0 release run ([`20261226-134234`](20261226-134234/)): 1106 LOC, unchanged; the 2.1.1 tree re-versioned, so the 2.1.1 ruling stands. At the 2.3.0 release run ([`20270101-031607`](20270101-031607/)): 1134 (+28 from 1106, the refused-command debug lines); still under the 1300 re-check, on notice. |
| 1000–1500 (on notice) | `settings/Category.lua` | 1185 | **Peeled 2026-10-31 ([#43](https://github.com/tusharsaxena/ConsumableMaster/issues/43)): 1186 → 1034.** The composite section editor moved whole to `settings/CategoryComposite.lua`, the seam the issue named. Its under-1000 estimate predated the file's growth, so it stays on notice by 34 lines; the shelf life this row spent is answered by that peel. Accepted — page breadth, not tangle; re-check at 1300. Next seam, if it has to leave: the reset popup block. At [`20261209-184911`](20261209-184911/) it reads 1241, 191 over the line and no longer "by 34 lines", but still under the 1300 re-check. Unchanged at 1241 at the 2.0.0 release run [`20261211-001116`](20261211-001116/), the first release run since the peel: acceptance 1 of 3. Unchanged at 1241 at the 2.1.0 release run [`20261217-222709`](20261217-222709/): acceptance 2 of 3, so the next release run owes a fix or a tracked deviation ID (anti-pattern #53). **At the 2.1.1 release run [`20261226-114649`](20261226-114649/): 1340, past the 1300 re-check** (+99 from 1241: the stepped first build and the in-place repaint of the 2026-12-19 perf run, then the pooled lists). Acceptance 3 of 3: owed a fix (the reset popup block is the named seam) or a tracked deviation ID (anti-pattern #53). At the 2.2.0 release run ([`20261226-134234`](20261226-134234/)): 1340 LOC, unchanged; the 2.1.1 tree re-versioned, so the 2.1.1 ruling stands. **Peeled 2026-12-31 (`CM-111`, `docs/audits/2026-12-30/`):** the reset popup block moved whole to `settings/CategoryReset.lua` (184), leaving 1183, under the 1300 re-check. At the 2.3.0 release run ([`20270101-031607`](20270101-031607/)): 1185, the first release run since the `CM-111` peel; under the 1300 re-check, on notice. |
| 1000–1500 (on notice) | `tests/test_disabled.lua` | 1050 | **Newly crossed at [`20261209-184911`](20261209-184911/): accepted, case count not tangle; re-check at 1300.** 631 NLOC across 71 functions at avg CCN 2.0. The 2.0.0 release run [`20261211-001116`](20261211-001116/) is acceptance 1 of 3. At 1028 at the 2.1.0 release run [`20261217-222709`](20261217-222709/): acceptance 2 of 3, so the next release run owes a fix or a tracked deviation ID (anti-pattern #53). Unchanged at 1028 at the 2.1.1 release run [`20261226-114649`](20261226-114649/): acceptance 3 of 3 (2.0.0, 2.1.0, 2.1.1), owed a peel or a tracked deviation ID (anti-pattern #53). At the 2.2.0 release run ([`20261226-134234`](20261226-134234/)): 1028 LOC, unchanged; the 2.1.1 tree re-versioned, so the 2.1.1 ruling stands. **Tracked as `CM-111`** (`docs/audits/2026-12-30/`) since 2026-12-31, by the owner's ruling: case or stub count, not tangle. Owner: the addon's owner. Revisit when it passes 1300. At the 2.3.0 release run ([`20270101-031607`](20270101-031607/)): 1050 (+22 from 1028, the `CM-104` assertions); already tracked as `CM-111`, revisit past 1300. |
| 1000–1500 (on notice) | `tests/test_macrobar_chrome.lua` | 1194 | **Newly crossed at [`20261209-184911`](20261209-184911/): accepted, case count not tangle; re-check at 1300.** 789 NLOC across 139 functions at avg CCN 1.5. The 2.0.0 release run [`20261211-001116`](20261211-001116/) is acceptance 1 of 3. Unchanged at 1180 at the 2.1.0 release run [`20261217-222709`](20261217-222709/): acceptance 2 of 3, so the next release run owes a fix or a tracked deviation ID (anti-pattern #53). At the 2.1.1 release run [`20261226-114649`](20261226-114649/): 1194 (+14, the icon crop cases): acceptance 3 of 3 (2.0.0, 2.1.0, 2.1.1), owed a peel or a tracked deviation ID (anti-pattern #53). At the 2.2.0 release run ([`20261226-134234`](20261226-134234/)): 1194 LOC, unchanged; the 2.1.1 tree re-versioned, so the 2.1.1 ruling stands. **Tracked as `CM-111`** (`docs/audits/2026-12-30/`) since 2026-12-31, by the owner's ruling: case or stub count, not tangle. Owner: the addon's owner. Revisit when it passes 1300. At the 2.3.0 release run ([`20270101-031607`](20270101-031607/)): 1194, unchanged; already tracked as `CM-111`. |
| 1000–1500 (on notice) | `tests/test_settingsui.lua` | 1152 | **Newly crossed at [`20261009-191755`](20261009-191755/): accepted — case count, not tangle; re-check at 1300.** 972 at the 1.7.0 tag → 1002, then 1151 at [`20261031-202052`](20261031-202052/). 570 NLOC across 68 functions at avg CCN 1.9. A suite file just past the line; the 1.8.0 release run is acceptance 1 of 3; the 2.0.0 release run [`20261211-001116`](20261211-001116/) is 2 of 3, so the next release run owes a fix or a tracked deviation ID (anti-pattern #53). **Accepted ×3 at the 2.1.0 release run [`20261217-222709`](20261217-222709/)** (1133 LOC; 1.8.0, 2.0.0, 2.1.0): owed a peel under 1000 or a tracked deviation ID now (anti-pattern #53). At the 2.1.1 release run [`20261226-114649`](20261226-114649/): 1152 (+19); accepted four times now (1.8.0, 2.0.0, 2.1.0, 2.1.1), still owed a peel under 1000 or a tracked deviation ID (anti-pattern #53). At the 2.2.0 release run ([`20261226-134234`](20261226-134234/)): 1152 LOC, unchanged; the 2.1.1 tree re-versioned, so the 2.1.1 ruling stands. **Tracked as `CM-111`** (`docs/audits/2026-12-30/`) since 2026-12-31, by the owner's ruling: case or stub count, not tangle. Owner: the addon's owner. Revisit when it passes 1300. At the 2.3.0 release run ([`20270101-031607`](20270101-031607/)): 1152, unchanged; already tracked as `CM-111`. |
| 1000–1500 (on notice) | `tests/test_slash.lua` | 1071 | **Newly crossed at [`20261209-184911`](20261209-184911/): accepted, case count not tangle; re-check at 1300.** 831 NLOC across 120 functions at avg CCN 1.3. The 2.0.0 release run [`20261211-001116`](20261211-001116/) is acceptance 1 of 3. Unchanged at 1071 at the 2.1.0 release run [`20261217-222709`](20261217-222709/): acceptance 2 of 3, so the next release run owes a fix or a tracked deviation ID (anti-pattern #53). Unchanged at 1071 at the 2.1.1 release run [`20261226-114649`](20261226-114649/): acceptance 3 of 3 (2.0.0, 2.1.0, 2.1.1), owed a peel or a tracked deviation ID (anti-pattern #53). At the 2.2.0 release run ([`20261226-134234`](20261226-134234/)): 1071 LOC, unchanged; the 2.1.1 tree re-versioned, so the 2.1.1 ruling stands. **Tracked as `CM-111`** (`docs/audits/2026-12-30/`) since 2026-12-31, by the owner's ruling: case or stub count, not tangle. Owner: the addon's owner. Revisit when it passes 1300. At the 2.3.0 release run ([`20270101-031607`](20270101-031607/)): 1071, unchanged; already tracked as `CM-111`. |
| 1000–1500 (on notice) | `tests/wow_mock.lua` | 1055 | **Newly crossed at [`20261009-191755`](20261009-191755/): accepted — fake breadth, not tangle; re-check at 1300.** 990 at the 1.7.0 tag → 1012, all 22 added lines being the AceDB `GetProfiles` fake that `/cm profile` needs. 605 NLOC across 134 functions at avg CCN 2.2; one small stub per API. The 1.8.0 release run is acceptance 1 of 3; the 2.0.0 release run [`20261211-001116`](20261211-001116/) is 2 of 3, so the next release run owes a fix or a tracked deviation ID (anti-pattern #53). **Accepted ×3 at the 2.1.0 release run [`20261217-222709`](20261217-222709/)** (1055 LOC; 1.8.0, 2.0.0, 2.1.0): owed a peel under 1000 or a tracked deviation ID now (anti-pattern #53). Unchanged at 1055 at the 2.1.1 release run [`20261226-114649`](20261226-114649/); accepted four times now (1.8.0, 2.0.0, 2.1.0, 2.1.1), still owed a peel under 1000 or a tracked deviation ID (anti-pattern #53). At the 2.2.0 release run ([`20261226-134234`](20261226-134234/)): 1055 LOC, unchanged; the 2.1.1 tree re-versioned, so the 2.1.1 ruling stands. **Tracked as `CM-111`** (`docs/audits/2026-12-30/`) since 2026-12-31, by the owner's ruling: case or stub count, not tangle. Owner: the addon's owner. Revisit when it passes 1300. At the 2.3.0 release run ([`20270101-031607`](20270101-031607/)): 1055, unchanged; already tracked as `CM-111`. |

`lizard` counts every `and`/`or` short-circuit as a decision, so in Lua a run of
`t.k = rec.k or D.k` defaulting lines scores high with no visible branching at all: a large CCN
here usually means *this function defaults or guards a lot of fields* rather than *this function
is tangled*, and the two want different fixes (`performance-§10`).

