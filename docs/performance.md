# Performance

How ConsumableMaster is measured, what it brackets, and what the numbers mean. Two sources feed one
schema: an **in-game A/B capture** (`/cm perf`) and an **offline scenario run**
(`lua tests/perf.lua`). In-game captures are filed as frozen dated bundles under
[`perf-analysis/`](./perf-analysis/README.md); offline runs live in the automated-test bundle that
produced them (`automated-tests-§7`).

## The model

`core/PerfSetup.lua` is the addon's half of `LibKa0s-Perf-1.0`. It is an **A/B capture harness, not
a profiler**. The protocol is: pull once with the addon live, pull again with it suspended, and
report the difference in ms-per-frame. Recording opens when combat starts and closes when it ends,
so what it measures is the addon's **in-combat** cost and nothing else.

That framing matters, because this addon's genuinely expensive paths are deliberately **out** of
combat:

* the macro bar's flyout rebuild is skipped in combat, and out of combat one refresh shares one
  `scoreCache` across every slot's flyout, so each candidate is scored once per refresh rather than
  once per slot that lists it ([macro-bar.md](./macro-bar.md#the-flyout)). The claim is that fill
  count, not a byte figure: `tests/wow_mock.lua`'s `C_TooltipInfo.GetItemByID` answers nil, so the
  tooltip cache refetches on every call and any allocation measured off this mock is that refetch,
  which the client memoizes. No number is quoted until a scenario's mock returns real tooltip lines;
* `MacroBar.Update` defers wholesale until regen;
* macro writes queue and flush after combat.

None of those will ever appear in a capture. What does appear is the **cooldown repaint**, which
rides `SPELL_UPDATE_COOLDOWN` and `BAG_UPDATE_COOLDOWN` and walks every bar button plus every shown
flyout row. It is the one path that runs at near-frame frequency mid-fight, and it is the reason
this wiring exists at all.

## The declared buckets

Two, both declared in `core/PerfSetup.lua`'s descriptor. Membership controls **printing** only —
`Note()` accepts any key, so an undeclared bracket records silently rather than raising.

| Bucket | Bracketed at | What it covers |
|---|---|---|
| `cooldown` | `modules/MacroBar.lua`, `MB.RefreshCooldowns` | every bar button's cooldown swipe plus every shown flyout row's — the near-frame-frequency path |
| `recompute` | `core/ConsumableMaster.lua`, `Pipeline.Recompute` | every call, in or out of combat. Out of combat, the whole pass: the 16-category walk, the composite re-picks, every macro write and the bar repaint the pass publishes (`MACROBAR_REFRESH` dispatches synchronously, inside the bracket). In combat, since PF-CM-01, only the deferral and that repaint: the walk waits for `PLAYER_REGEN_ENABLED` and is bracketed again when it runs there. The 2026-12-10 Forever capture recorded three full ~7 ms passes inside a combat-gated arm, before that change |

Both use the same gate, and the gate is not decoration:

```lua
local t0 = (Perf and Perf.on) and debugprofilestop() or nil
...
if t0 then Perf.Note("cooldown", debugprofilestop() - t0) end
```

`Perf` is a **load-time upvalue** (`performance-§2`), which is why `core/PerfSetup.lua` sits after
`core/LifecycleSetup.lua` in the TOC — ahead of every file that takes `local Perf = NS.Perf`. With no capture open the gate
is an upvalue read, a nil test and a field read: no table lookup through `KCM`, no allocation. It
**must** be a gate rather than an unconditional call, because `Note()` records whether or not a
window is open — an ungated bracket would accumulate outside every window and poison the next
report.

## Suspend and resume are two holds on ONE latch

`suspend` and `resume` are no longer this file's, and `LibKa0s-Perf-1.0` minor 12 no longer calls
them. `P.Suspend()` takes the **`perf` hold** on the addon's single `LibKa0s-Lifecycle-1.0` latch and
`P.Resume()` gives it back; the latch runs the teardown, and only if this is the first hold. The
teardown itself is `core/LifecycleSetup.lua`'s `standDown` / `standUp`, which is the very same code
the **disabled** state reaches — see
[ARCHITECTURE.md](./ARCHITECTURE.md#the-disabled-state-is-total).

That is the point of the move rather than a tidy-up. A second teardown path written beside this one
would give the addon two mechanisms that both mean "be inert", and they diverge on the first module
added after the second was written. It also fixes a case a boolean could not represent: a player can
disable the addon **mid-capture** and re-enable it there, so **releasing one hold must not resurrect
an addon the other is still holding down**. "Resume before saving or reporting" is unchanged in
force and sharpened in meaning — it requires the harness to **release its own hold**, not to stand
the addon up, and an addon the player left disabled at the end of a run stays disabled.

`P.suspended` keeps its name and its meaning and is now a **view** on the latch rather than a second
boolean beside it; assigning to it raises.

Two rules the contract depends on, unchanged: it works **without a reload** (reloading shifts
shared-frame ownership, the confound that makes Blizzard's own addon profiler useless for this
question), and visibility is enforced at the **source** — `MacroBarModel.IsEnabled()` — rather than by
hiding frames, or a combat transition would re-show the bar behind the stand-down's back.

Standing up rebuilds from the settings **as they are now**, never from a snapshot taken on the way
down.

## Storage

Captures ride `ConsumableMasterPerfDB`, its **own** SavedVariable, declared alongside
`ConsumableMasterDB` on the TOC's `## SavedVariables` line and named in `.luacheckrc`. It is deliberately not
the AceDB tree: `LibKa0s-Perf` writes `_G[sv]` directly, so folding it into `ConsumableMasterDB`
would stamp `schema` and `runs` onto AceDB's root and trip AceDB's own discard branch on the next
load.

The ring is a bounded diagnostics buffer, not the archive. A capture worth keeping is committed as a
frozen dated bundle under [`perf-analysis/`](./perf-analysis/README.md) — `report.md`, `dump.json`
and `ANALYSIS.md`, the directory stamped in local time from the record's own `timestamp`.

## In game

```
/cm perf
```

opens the library's step panel. It walks the A/B protocol, writes a record into the ring and can
print or export it. With `LibKa0s-Perf-1.0` absent the verb still dispatches and answers
`perf capture unavailable.` — it never silently does nothing (`settings/Slash.lua`).

At the end of a run, `/cm perf report` prints the summary a human reads and `/cm perf dump` prints
the record as one line of JSON; the debug window's **Copy** button carries both, plus the run's
lifecycle lines, out of the client in one paste. That paste is what `/dev-copilot:wow-perf-analysis` turns
into a bundle under [`perf-analysis/`](./perf-analysis/README.md).

## Offline

```
lua5.1 tests/perf.lua                       # print a scenario table
lua5.1 tests/perf.lua --out perf.json       # …and write the record
lua5.1 tests/perf.lua --label pre-release   # label it
```

Five scenarios, run against the whole addon loaded under the test mock:

| Scenario | What it drives |
|---|---|
| `recompute` | `Pipeline.Recompute` out of combat — the full pass. In game the bucket also counts in-combat calls, which since PF-CM-01 defer the walk to regen and only repaint |
| `cooldownRefresh` | `MacroBar.RefreshCooldowns` — the in-combat path |
| `probeOverheadOff` | the same cooldown walk with the brackets **dormant** |
| `probeOverheadOn` | the same cooldown walk with the brackets **armed** |
| `refreshBurst` | `Options.RequestRefresh` × 150 — the first-open item-info storm, one burst |

### Frame budgets

After the five scenarios come the frame-budget checks (`performance-§13`, LibKa0s#149), through the
kit's `tests/_kit/perf_budget.lua`. Each prints one `budget:` line, and the run exits 1 on any breach.
Wall clock (the largest iteration) is held to the owner's budgets times the kit's machine factor (2):
first open 50 ms, a transition or repaint 16 ms, any other frame 16 ms. The deterministic figures are
held strictly to `BUDGET_CEIL`, one row per check and kit profile, set at the measured figure plus
about 2%: bytes (gross, collector stopped), client API calls, `CreateFrame` calls, AceGUI widgets
acquired, Macros rows built (`KCMItemRow`), and for reports the console and chat lines written.

The addon opens no standalone window of its own (the debug console, the icon browser and the skin
picker are LibKa0s's; Profiles is AceConfigDialog's), so the checks cover what it builds itself:

| Checks | What they drive |
|---|---|
| `macroBarFirstBuild`, `macroBarUpdate`, `macroBarRefresh` | `MacroBar.Update` first build (the PEW one), a later one, the in-place `Refresh` |
| `macroBarUnlock` | `/cm unlock` on a locked bar: the bar's preview (it has no test or sim mode) |
| `macrosFirstOpen`, `macrosTab<KEY>` | the Macros page's first `OnShow`, then each tab button's `OnClick` (every tab, both clients): the frame the click lands in |
| `macrosStep<KEY>` | one later step of a long tab's first build (more than 8 rows): 3 rows a frame, the pooled list's stepped first build on `LibKa0s-Stepper-1.0` |
| `macrosRepaint`, `macrosScalars`, `macrosRepaintPipeline` | the structural rebuild a mutation runs; the scalar re-sync; the pipeline's refresh of an unchanged list, which re-dresses the drawn rows in place |
| `statPriorityFirstOpen`, `statPrioritySpecSwitch` | Stat Priority's first draw, and the banner's spec pick |
| `generalFirstOpen`, `generalTab<Label>` | the General page and each of its tabs |
| `macroBarPageFirstOpen`, `macroBarPageTab<Label>` | the Macro Bar page and each tab, the host-built Buttons list among them |
| `report<Verb>` | `/cm dump categories / statpriority / bags / pick stat_food / events`, `/cm priority stat_food list`, `/cm aio hp_aio list`, `/cm list`, `/cm diagnostics`: the verb's frame |
| `reportDumpCategoriesStep`, `reportDiagnosticsStep` | one later step of a report past the console's 100-line head (`stepReports`, 50 lines a frame) |

Every Macros tab is covered on both clients since the 2026-12-19 perf run's fixes (the tabs its audit
measured over budget arrived with their stepped build; [Frame-budget fixes](#frame-budget-fixes-2026-12-19-perf-run-pl-r-consumablemaster)).
The checks' steps wait in a queue in place of the mock's inline `C_Timer.NewTimer`, so each check is one
frame.

**`lua tests/run.lua` does not invoke this, and no commit depends on it.** Wall-clock numbers on a
developer machine are not stable enough to fail a build on, and a perf suite that fails spuriously
gets disabled within a week. The automated-tests runner records it, and `automated-tests-§3` lets
it gate the **tag**, never the run and never the commit.

What it *does* assert is the deterministic half, which is machine-independent:

* a recompute pass allocates no more than its **kit profile's ceiling**: **147300 bytes/iter** on
  `retail` (measured 144525.1) and **299100** on `forever` (measured 293500.9), both re-pinned
  2026-12-08 over three runs per profile (ConsumableMaster#50). The same day's CM-2 added 528 bytes
  to both (145053.1 / 294028.9): the pass's one one-shot timer now goes through `KCM.After`'s
  cancelable `C_Timer.NewTimer` handle, spent on purpose so a stand-down can cancel it. The margin is the file's 1.9% rule,
  under half of the last real step (POISON-01's sixteenth category, 5602 bytes) on Retail. Before
  that the one ceiling was Retail's 252000, and the Forever run had never been under it. **Forever
  re-pinned 2026-12-20 to 311200** (measured 305388.1, three runs, Retail unchanged): bisected to
  `e765709` (CM-51), where the mock's class began resolving its seeded `<classID>_t0` stat order
  instead of the one-stat fallback, mostly ten `SpecHelper.CleanRanked` copies a pass. The feature
  working, so the ceiling moved; the suite had failed on Forever from CM-51 until then. **Retail
  re-pinned 2026-12-31 to 162900** (measured 159793.3, three runs, from 145052.4): the 2026-12-30 seed
  validation added nine Retail ids, about 1640 bytes a pass each;
* the dormant arm allocates no more than an **absolute ceiling** (128 bytes/iter, two empty
  tables, against a measured 0.0 on both profiles that repeats to the tenth of a byte because the
  walk is deterministic under the mock). The ceiling exists because the relation alone cannot go red
  the way it matters: an allocation added to the cooldown path itself lifts **both** arms and
  `off <= on + 1` still holds. Raise it only with a recorded reason — a rise **is** the finding;
* the dormant arm allocates no more than the armed one, which is the zero-overhead property itself;
* an armed capture records exactly **two** bucket notes over the two bracketed paths. Without this
  the two arms above could both be measuring a build where `core/PerfSetup.lua` returned early —
  which reads as a perfect zero-overhead result;
* a 150-call refresh burst arms **at most two timers** and allocates no more than **1024
  bytes** (measured 0.0, baselined 2026-09-08 over three runs). The count leads and the byte
  ceiling follows it: the count states the defect directly, where a byte figure only implies it.
  Two timers rather than one because a burst that straddles the cap legitimately re-arms once.

Timings are printed for orientation only. Read them as ratios between scenarios in one run, never
as absolute numbers to compare across machines.

### Byte figures read with the collector stopped

`measure` stops the collector across the loop, so a byte column is what the loop allocated. A
`recompute` pass allocates **159793.3 bytes** under the mock on the `retail` profile since the
2026-12-30 seed validation (145053.1 before it; `forever` was 305388.1 at CM-51, 294028.9 before that), identical to the tenth from run to run.

**ConsumableMaster#50 (2026-12-08): most of the old figures was the mock.** The frame stub in
`tests/wow_mock.lua` built a fresh closure on every method lookup, and a vararg one, so each call
also built 5.1's compat `arg` table. That was the whole dormant figure (6400.0: sixteen slots, three
lookups each, 400 bytes a slot; never a duration object) and about 74 KB of `recompute`. On top of
it, `Ranker.SortCandidates` built one `{ id, score, base, spell }` row per candidate (about 57 KB
per pass, 16.5 KB of it from #48's two extra fields). The stub now hands back one callable per
method, and the sort works over reused scratch arrays, so Retail went 275885.1 -> 144525.1 and
dormant 6400.0 -> 0.0. The bisect is in the issue: the 2026-10-31 pin read 247385.5, pre-batch drift
added about 6.3 KB, #48's rows 16.5 KB and POISON-01's sixteenth slot 5.6 KB / 400 bytes. The
re-pin is from before the v1.129.0 re-vendor; that re-vendor re-measures it, since it replaces
`tests/_kit/`.

Before 2026-10-31 the collector ran through the loop, and the 200-iteration `recompute` loop provoked
many cycles. The column then read the garbage not yet reclaimed when the loop ended, which followed
the collector's pacing and the live heap. **Runs up to and including `20261031-202052` carry that
residue in their `recompute` column (for example 29832.8), so compare them with each other at most,
never with a later run.** The other four scenarios read the same either way.

**The residue misled twice, and the step in true allocation is one commit.**

* The 2026-10-31 pre-merge run read 13741.2 → 29832.8 over `944e16b..c7658c6`. The residue moved at
  `1373242`, the LibKa0s v1.77.0 re-vendor, which touched no addon source. With the collector stopped
  a pass read 246905.8 at `944e16b` and 247385.5 at `c7658c6`.
* The true figure's one step since 2026-09-26 is `1824054` (CM-06, 226657.8 → 246905.8): a shared
  `scoreCache` keeps one memo row per candidate so each is scored once per refresh. It is an
  out-of-combat cost, spent on purpose.

**The 2026-09-26 sweep (ATS-01) found the first case.** Run `20260926-160431` recorded `recompute` at
**6505.88 → 14740.12** bytes/iter (+126.6%) over `f8729fa..bc284a4`. A per-commit bisect with
`tests/perf.lua` put the step at `b19e9bb` (DR-CM-03, the diagnostics report): 3031.9 → 16751.3.
That commit adds `core/Diagnostics.lua` and does not touch the recompute path. Two checks show the
step is a measurement effect:

* **The true allocation did not move.** With the collector stopped around the same 200-pass loop,
  a pass allocated 226614.5 bytes at `f8729fa`, 226614.5 at `986c51f`, 226613.8 at `b19e9bb` and
  226610.6 at `bc284a4`. Over those commits the live heap grew from 2408 KB to 2528 KB.
* **The step goes away without the file.** At `b19e9bb` with `core/Diagnostics.lua` removed from the
  TOC, `recompute` read 2619.9, on two runs out of two. The recompute never calls that file.

There was no avoidable allocation to remove.

## The exemption does not apply here

`performance-§12` lets an addon with no combat path decline the harness. ConsumableMaster does not
qualify and does not claim it: the cooldown repaint is an in-combat event handler doing real
per-frame work, so the full section binds. There is no deviation row for perf in
[ARCHITECTURE.md](./ARCHITECTURE.md#documented-deviations), and there should not be one.

## Frame-budget fixes (2026-12-19 perf run, PL-R-ConsumableMaster)

Ka0sAddonsCommonTasks `docs/2026-12-19-PERF_LOADS_WINDOWS/`, section 5 of its `01_AUDIT.md`, on
LibKa0s v1.137.0 and standard v2.136.0. The owner's budgets: any frame 16 ms after the first open,
a first open 50 ms, a transition 16 ms, a step 5 ms. Figures are offline, under the kit's mock, on the
frame the action lands in; the commit bodies carry each one.

| Item | What changed | Before -> after |
|---|---|---|
| 3, in-place repaint | The pipeline's refresh (`PANEL_REFRESH` after loot, a recompute or an item-info burst) of an unchanged Macros list re-dresses the drawn rows (owned marks, scores, picks) through `KCMItemRow:SetCustomData` and stops: no release, no rebuild, the scroll stays. A changed list (`listSignature`: tab, spec, hands, the ids in order) rebuilds as before. | Retail Food: 261879 B / 82 widgets / 4.5 ms -> 21012 B / 0 widgets / 0.3 ms. Forever: 208599 B / 64 widgets -> 15332 B / 0 |
| 4, one rebuild a mutation | `afterMutation` paints once, structurally, then asks for the recompute, whose refresh lands on the in-place path. | Two structural paints a Remove, Pin or drag -> one, plus the re-dress |
| 6, shared handlers | Every row's Remove button and the icon buttons share one click handler each, reading their row from the widget's user data, in place of a closure a row. | 480 B a row a repaint: Retail 261879 -> 257559, Forever 208599 -> 205719 |
| 7, stepped list | A list longer than 8 rows builds 8 in the click's frame, in a nested group (since FU-CM-LISTS: the pooled list's stepped first build, no group), then 3 a frame through `LibKa0s-Stepper-1.0` (`macros-list`, `[TIMING]` line in the debug console). A rebuild or a tab switch parks a build in flight and the list's next render takes it up again rather than starting over (before FU-CM-LISTS it was canceled and started over); the stand-down cancels it; the last step restores the scroll. | Forever Elixir, 48 rows: 317 widgets / 1152871 B / 25.3 ms -> 78 widgets / 298407 B / 4.8 ms, then 14 steps of 18 widgets / about 52 KB / 1.8 ms. Forever Stat Food 16.9 -> 4.7 ms, Scroll 10.5 -> 5.4, Poison 10.1 -> 4.9, Combat Potion 9.0 -> 4.3. Retail Stat Food 11.5 -> 3.6 ms (steps 2.3 ms) |
| perf-13, login and regen frames | `PLAYER_ENTERING_WORLD`'s bag sweep, recompute and the bar's first build, and `PLAYER_REGEN_ENABLED`'s held-work replay (macro flush, held tree event, recompute, bar flush), run one frame later through `KCM.After(0)`, so nothing unasked stacks on the client's own frame. | The PEW frame drops the sweep and the bar build (994 API calls on Retail, 1330 on Forever); the regen frame drops the flushes |
| perf-13, stepped reports | The debug console's descriptor sets `stepReports = true`: a report past 100 lines writes its head in the verb's frame and the rest 50 lines a frame. The stand-down cancels a fill in flight. | `/cm dump categories`: 188 lines / 214985 B in one frame -> 1 line / 161957 B, then 50 lines a step (18324 B, about 1 ms) |
| perf-13, idle slot | The Options descriptor sets `fontPreload = "idle"` and `skinPickerWarm = "idle"`: the LibSharedMedia font preload and the skin picker's face warm run on the stepper's idle queue a few seconds after login, out of combat, not in a settings page's or the picker's first show. | Not visible offline (the mock registers no faces); in game the first settings show no longer loads every face |
| perf-13, in-game timer | Each structural render of the Macros page writes one `[TIMING] macros:<TAB>` line (first open against 50 ms, later renders against 16 ms) and `/cm diagnostics` lists the timed labels in a `timing` section. | No in-game figure -> one line a render. Since 2026-12-31 (debug coverage DC-1): one for the page's first draw and one a tab change, none for a redraw of the tab on screen |

**Ceilings re-pinned, with reasons.** The stepped build adds the stepper's timers (+4 API calls on a
long tab's click) and pools fewer drag handles, so `statPriorityFirstOpen`'s frames moved; the report
checks moved with `stepReports` and the timing section. Every `macros*` row, those two and the
report rows were re-measured, two runs a profile with identical counts. Retail's
`macroBarPageTabText` ceiling (655200 B) was the mock's `AceGUI.__created` log doubling its array in
that check, not the page: which check the spike lands in moved with the widget count (retired by
FU-CM-REV, below).

**Re-pinned at the LibKa0s v1.138.0 re-vendor (IR-RV-ConsumableMaster).** The library moved, not
this addon: a schema tab now draws through the flow cursor (OptionsTabbed 5, the stepped first
visit) and the console's report writer carries the per-line-tag fill (DebugLogDiagnostics 19). Four
byte ceilings went over by 0.4 to 2 %, identical on two runs a profile: `generalTabMastercontrols`
62871 B (61600 -> 63500, both profiles), `macroBarPageTabGeneral` 56325 B (56100 -> 56900, both),
Retail `macroBarPageTabBarappearance` 96317 B (95600 -> 97300) and `reportDumpBags` 3824 B (3800 ->
3900, both). Widget, API and frame counts did not move.

**Re-pinned for the pooled Stat Priority list (IR-R-ConsumableMaster, LibKa0s#161).** The Stat
Priority list is the library's `ReorderPool`: its rows, handles and boxes are built once on the
first open and bound again on every repaint ([ARCHITECTURE.md → Reorder lists](./ARCHITECTURE.md#reorder-lists)).
`statPriorityFirstOpen` makes more frames (19 Retail, 71 Forever, from 15 and 59; bytes 92887 and
237529), and the banner's spec switch, a repaint, got cheaper: `statPrioritySpecSwitch` 45882 B and
12 widgets on Retail, 73734 B and 10 widgets on Forever, under ceilings of 55000 and 115300 B. Both
rows were re-pinned at the figures plus 2 %. The other four reorder lists stayed on `ReorderList`
then, for the reasons that section recorded; FU-CM-LISTS moved them (below).

**Every Macros list pooled (FU-CM-LISTS, LibKa0s v1.139.0's `ReorderPool` minor 2).** A single tab's
priority list, each composite and Retail Poison section and the Macro Bar's Buttons list are pooled
lists kept by name on the page's ctx ([ARCHITECTURE.md → Reorder lists](./ARCHITECTURE.md#reorder-lists)).
Item 7's stepping is the pool's own stepped first build now (8 rows, then 3 a frame, `macros-list`,
the same `[TIMING]` line), so the page's stepped group and its own stepper calls are gone. A tab's
first visit costs about what it did (each row's frame, handle and box on top of the same AceGUI
widgets, less the group: frames +4 to +26, widgets -1 to -10, bytes +10 to +25 % a transition); every
later visit and every structural repaint binds the rows the tab already built and makes none
(Retail `macrosTabFOOD` 9 rows / 79 widgets / 255 KB ceiling -> 0 rows / 29 widgets / 130 KB,
`macrosRepaint` 249 KB -> 122 KB; Forever `macrosRepaint` 211 KB -> 116 KB). A build a tab switch
parks goes on at the tab's next render instead of starting over. Every `macros*` row on both
profiles was re-pinned at the figures plus 2 %, and Forever's `generalTabMastercontrols` was raised
to 231300 B because the mock's `__created` doubling landed in it, not for a cost this change made
(retired by FU-CM-REV, below).

**The mock's creation log no longer lands in a ceiling (FU-CM-REV).** `tests/perf.lua`'s `Create`
wrapper counts widgets itself and pops each widget off the kit mock's `AceGUI.__created` log, so
the log stops doubling its array inside whichever check crossed the next power of two. The three
rows that had absorbed a doubling are back at the page's own figure plus about 2 %: Forever
`generalTabMastercontrols` 231300 -> 63500 B and `macroBarPageTabBarappearance` 259100 -> 97300 B,
Retail `macroBarPageTabText` 655200 -> 127000 B. With the log gone `macrosTabHPPOT` settles about
4 KB higher on both profiles (213409 B Retail, 259258 B Forever; re-pinned 217700 and 264500) and
Forever `macrosTabDRINK` about 16 KB lower (lowered 135100 -> 118500). Five runs a profile; bytes
vary by up to about 1 KB between runs.

**Re-pinned at the LibKa0s v1.148.0 re-vendor (2026-12-28, RV-CM).** A composed row's tooltip now
works out its default at the hover, about 160 bytes a row a page draws, which moved the tabs of
composed rows by 1.3 to 2.6 KB: on both profiles `generalFirstOpen` (81700 -> 84900 B),
`generalTabMastercontrols` (63500 -> 65900) and `macroBarPageTabBarappearance` (97300 -> 100300);
`macroBarPageTabButtonappearance` (125900 -> 129200 on Retail, 128600 on Forever); and, on Forever,
`macroBarPageTabText` (125400 -> 128500). `generalTabWindow` draws a fourth row, *Tool window scale*
(36300 -> 37500). No widget, frame or API ceiling moved.

**Re-pinned for the 2026-12-30 seed validation (2026-12-31).** The seeds grew by owner ruling, so the lists
rank, draw and report more rows; no code changed. On Retail (`STAT_FOOD` +5 ids, `VANTUS` +3, `WPN_ENCH`
+1) nine rows went over: `macrosTabVANTUS` most of all, one row to four (140700 -> 207000 B, frames 5 ->
14, widgets 35 -> 50), then `macrosStepWPNENCH` (23900 -> 45800 B), `macrosTabSTATFOOD`, `macroBarFirstBuild`,
`macroBarUpdate`, `macroBarRefresh`, `reportDumpPick`, `reportPriorityList` and `reportDiagnostics`. On
Forever (`FLASK` +1), `macrosTabFLASK` alone (217800 -> 241600 B). Three identical runs a profile, pinned at
the figures plus 2 %. No time budget moved.

**Re-pinned for the 2026-12-30 settings review (2026-12-31, CM-114).** Five ceilings went up for new
settings, a deviation from `options-ui-§29` recorded in
[ARCHITECTURE.md → Documented deviations](./ARCHITECTURE.md#documented-deviations):

| Scenario | Retail | Forever |
|---|---|---|
| `macroBarPageTabButtonappearance` | 129200 -> 170000 B; widgets 45 -> 59 | 128600 -> 170000 B; widgets 45 -> 59 |
| `macroBarPageTabText` | 127000 -> 131100 B | 128500 -> 131100 B |
| `macroBarPageTabFlyout` | 146900 -> 152600 B | 146900 -> 152600 B |
| `reportList` | 72800 -> 75300 B; chat lines 113 -> 118 | 71200 -> 73700 B; chat lines 111 -> 116 |
| `reportDumpEvents` | 15900 -> 17100 B | 18300 -> 19200 B |

Button appearance gained five rows and a heading (the stack count's size and place, *Empty button opacity*),
which `/cm list` also prints; the new event pair is in `/cm dump events`; and Text's and Flyout's rows gray
with their switch, a check a drawn row. The bar's own build, update and refresh did not move for these
settings, and no time budget moved.

**`/cm diagnostics` is stepped (IR-R-ConsumableMaster, LibKa0s#154).** The deviation recorded here
at the 2026-12-19 run ("`/cm diagnostics` is not stepped") is retired: from LibKa0s v1.138.0 the
library's `RunDiagnostics` writes through the console's `stepReports`, which this addon's
descriptor already sets. The verb's frame writes the head (4 lines, 341331 B Retail, 445709 B
Forever, from 279 and 292 lines) and the rest lands 50 lines a frame (`reportDiagnosticsStep`, about
20.8 KB and under 1 ms a step); chat reads "Diagnostics: N lines written, M to come" while it
fills. `reportDiagnostics` was re-pinned down and `reportDiagnosticsStep` given ceilings, both at
the figures plus 2 %.

**Not taken, with reasons (deviations):**

* **Item 2, `W.VirtualList` for the priority list.** The rows are a reorder list (a `ReorderPool`
  since FU-CM-LISTS) that lays every row out in order so a drag can land anywhere; a virtual list
  draws only the visible rows. The
  documented no-AceGUI variant needs a nested fixed-height scroller inside a settings page, a
  visible UX change for the owner to rule on. Item 7's stepping bounds the frame instead.
* **Item 5, memoizing `Explain` / `scoreDescriptor` / `isOwned`.** Measured 0.35 ms for 48 rows.
  There is no one score generation to invalidate a memo on (bags, item info, the tooltip cache,
  stat priorities and the spec all feed it), so a memo risks a stale score tooltip for a saving
  the budget does not need.
* **Item 7's idle AceGUI pre-warm.** It would spend frames every session on a page most sessions
  never open; the stepped build already holds the click's frame under budget.
* **`W.LoadingState` for the stepped list.** The steps finish in about 14 frames (about a quarter
  second), all below the fold; a loading row would flash for less time than it takes to read.

**No login timer walks SavedVariables.** The addon's login-time timers are the PEW work above (now a
frame later) and the skin picker's two-second offer, which reads one flag.

