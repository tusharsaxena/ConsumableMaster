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

**1692 cases** — 1691 passed, 0 failed, 1 skipped. The generated inventory
[`20261209-184911/test-cases.md`](20261209-184911/test-cases.md) is the authority on which cases existed at this run;
`docs/test-cases.md` is that same list at HEAD.

Moved **1404 → 1692** since the previous run.

**1 case(s) reported a `skip`.** A skip is counted in the total and never in `passed`, and at
the release gate it is NOT EVALUATED rather than passed (`automated-tests-§3`).

## Lint

**0 warnings / 0 errors over 171 files** (`luacheck .`).

Read that figure with its scope attached: `.luacheckrc` excludes 4 path(s) from it — `libs/`, `docs/audits/`, `docs/reviews/`, `tests/_kit/` —
so nothing under them is in the count above. A `0/0` that never moves is partly a statement about
what was never looked at, which is why the exclusions are NAMED here on every run rather than left
to whoever thinks to open `.luacheckrc`.

## Perf

**5 scenarios** from `tests/perf.lua`; the measurements are in
[`20261209-184911/perf.json`](20261209-184911/perf.json).

| `scenario` | `iters` | `ms/iter` | `total` | `ms` |
|---|---|---|---|---|
| `recompute` | 200 | 1.94508 | 389.017 | 145050.5 |
| `cooldownRefresh` | 200 | 0.03065 | 6.130 | 0.0 |
| `probeOverheadOff` | 200 | 0.03119 | 6.239 | 0.0 |
| `probeOverheadOn` | 200 | 0.02671 | 5.343 | 1.3 |
| `refreshBurst` | 200 | 0.02375 | 4.749 | 528.2 |

`perf` never fails a run and never blocks a commit — it is recorded, read and compared, not
thresholded (`performance-§9`). It does gate the **tag** (`automated-tests-§3`).

## Complexity watch list

Current as of [`20261209-184911`](20261209-184911/) — **this run's measurement, not its diff.** Max CCN **23** across 4677
functions, **5** of them warned on; 8 file(s) in the 1000–1500 band and 0 over the 1500 cap
(`layout-§1`).

Every row below is generated from this run's own `lizard` output. **The `Disposition` column is
the one authored cell in this file** (`automated-tests-§4`, *the one boundary*): it is carried
forward verbatim while its entry is unchanged, and left **blank** when the entry is new — a blank
cell is this file saying something crossed and nobody has ruled on it yet.

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|
| `eventStates` | 20 | `core/SlashDump.lua` | **Newly crossed at [`20261209-184911`](20261209-184911/): peel next.** Dense guarding, not tangle: 16 NLOC where most of the 20 come from `KCM.X and KCM.X()` existence guards and `a and b or c` state picks. Fix: resolve the optional hooks once into locals, or move the aura-filter row into its own helper. Must be zero above CCN 15 before the next tag (`automated-tests-§3`, the release gate). |
| `SP.MigrateLegacy` | 23 | `core/SeedProbeStore.lua` | **Newly crossed at [`20261209-184911`](20261209-184911/) (the file is new since the previous run): peel next.** Real branching: a one-shot migration that either adopts the legacy table whole or merges it item by item, with a `lastAuctionScan` keep-the-newer rule in each branch. Fix: split the adopt path and the merge path into two locals, and pull the stamp rule into one helper both call. Must be zero above CCN 15 before the next tag (`automated-tests-§3`, the release gate). |
| `captureParse` | 17 | `core/SeedProbeStore.lua` | **Newly crossed at [`20261209-184911`](20261209-184911/) (the file is new since the previous run): peel next.** Mostly guarding: `TC and TC.Get and TC.Get(id)` and `KCM.Classifier and ... or {}` chains plus a three-way parsed / no-effect / untouched branch. Fix: move the classifier copy into its own helper. Must be zero above CCN 15 before the next tag (`automated-tests-§3`, the release gate). |
| `BM.ResolveVisibility` | 17 | `core/MacroBarModel.lua` | **Newly crossed at [`20261209-184911`](20261209-184911/): peel next.** Defaulting, not tangle: 13 NLOC of `or false` / `and not` boolean algebra over a master mode, a bar mode and the unlock flag, ending in a four-way return. Fix: a lookup on the two booleans in place of the trailing `if` ladder, or drop the `or false` / `and true or false` coercions. Must be zero above CCN 15 before the next tag (`automated-tests-§3`, the release gate). |
| `TC.Get` | 21 | `core/TooltipCache.lua` | **Newly crossed at [`20261209-184911`](20261209-184911/): peel next.** Long guard chain: five early returns for the pending and unsupported states, then the bounded body-tries hold (review F-002). Each branch is simple and the whole is sequential. Fix: put the repeated `{ pending = true, statBuffs = {} }` stub-and-cache into one `pendingStub` helper and move the body-tries hold into its own function. Must be zero above CCN 15 before the next tag (`automated-tests-§3`, the release gate). |

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `core/ConsumableMaster.lua` | 1047 | **Newly crossed at [`20261209-184911`](20261209-184911/): on notice, re-check at 1300.** 479 NLOC across 58 functions at avg CCN 5.1. This is the addon's entry module, and the breadth is lifecycle wiring. If it grows, the next seam is the event table. |
| 1000–1500 (on notice) | `core/SlashCommands.lua` | 1056 | **Newly crossed at [`20261209-184911`](20261209-184911/): on notice, re-check at 1300.** 711 NLOC across 79 functions at avg CCN 4.7. Verb breadth, one handler per verb. If it grows, the next seam is a per-verb-family file. |
| 1000–1500 (on notice) | `settings/Category.lua` | 1241 | **Peeled 2026-10-31 ([#43](https://github.com/tusharsaxena/ConsumableMaster/issues/43)): 1186 → 1034.** The composite section editor moved whole to `settings/CategoryComposite.lua`, the seam the issue named. Its under-1000 estimate predated the file's growth, so it stays on notice by 34 lines; the shelf life this row spent is answered by that peel. Accepted — page breadth, not tangle; re-check at 1300. Next seam, if it has to leave: the reset popup block. At [`20261209-184911`](20261209-184911/) it reads 1241, 191 over the line and no longer "by 34 lines", but still under the 1300 re-check. |
| 1000–1500 (on notice) | `tests/test_disabled.lua` | 1022 | **Newly crossed at [`20261209-184911`](20261209-184911/): accepted, case count not tangle; re-check at 1300.** 631 NLOC across 71 functions at avg CCN 2.0. This is acceptance 0 of 3: no release run has carried it yet. |
| 1000–1500 (on notice) | `tests/test_macrobar_chrome.lua` | 1180 | **Newly crossed at [`20261209-184911`](20261209-184911/): accepted, case count not tangle; re-check at 1300.** 789 NLOC across 139 functions at avg CCN 1.5. This is acceptance 0 of 3: no release run has carried it yet. |
| 1000–1500 (on notice) | `tests/test_settingsui.lua` | 1130 | **Newly crossed at [`20261009-191755`](20261009-191755/): accepted — case count, not tangle; re-check at 1300.** 972 at the 1.7.0 tag → 1002, then 1151 at [`20261031-202052`](20261031-202052/). 570 NLOC across 68 functions at avg CCN 1.9. A suite file just past the line; the 1.8.0 release run is acceptance 1 of 3. |
| 1000–1500 (on notice) | `tests/test_slash.lua` | 1059 | **Newly crossed at [`20261209-184911`](20261209-184911/): accepted, case count not tangle; re-check at 1300.** 831 NLOC across 120 functions at avg CCN 1.3. This is acceptance 0 of 3: no release run has carried it yet. |
| 1000–1500 (on notice) | `tests/wow_mock.lua` | 1038 | **Newly crossed at [`20261009-191755`](20261009-191755/): accepted — fake breadth, not tangle; re-check at 1300.** 990 at the 1.7.0 tag → 1012, all 22 added lines being the AceDB `GetProfiles` fake that `/cm profile` needs. 605 NLOC across 134 functions at avg CCN 2.2; one small stub per API. The 1.8.0 release run is acceptance 1 of 3. |

`lizard` counts every `and`/`or` short-circuit as a decision, so in Lua a run of
`t.k = rec.k or D.k` defaulting lines scores high with no visible branching at all: a large CCN
here usually means *this function defaults or guards a lot of fields* rather than *this function
is tangled*, and the two want different fixes (`performance-§10`).

