# 02 — Deviations: Ka0s Consumable Master (2026-12-08)

Measured against standard **v2.127.0**. The source was the sibling checkout at `969d90b`; see
`01_CURRENT_STATE.md`. Severity is graded by **impact**, not by how strong the rule is. Each entry
still names its MUST or SHOULD.

## Tally

| Basis | High | Medium | Low | Info | Total | MUST failures |
|---|---|---|---|---|---|---|
| **Headline: roots only** | 0 | 1 | 7 | 3 | **11** | **6** (CM-102, 103, 104, 105, 107, 108) |
| **Including `derived from` dependents** | 0 | 1 | 8 | 3 | **12** | **7** (+ CM-102.1) |

**Verdict: minor deviations.**
- No High is open.
- The one Medium is the stand-down's one-shot `C_Timer.After` survivors, the measured case that v2.127.0 added to slash-commands-§7.
- The Lows are one probe-store MUST that the v2.127.0 text newly reaches, test-conformance gaps, documentation-shape gaps and a naming MUST in the migration runner.

## Open deviations

| ID | Rule | Grade | Strength | Finding | Fix direction |
|---|---|---|---|---|---|
| **CM-102** | `slash-commands-§7` (*Every timer, ticker and `OnUpdate` is canceled*; the one-shot `C_Timer.After` bullet, v2.127.0) | **Medium** | **MUST** | **Four one-shot `C_Timer.After` callbacks can fire after a stand-down, and none can be canceled.** See the site list below. The stand-down comment at `core/LifecycleSetup.lua:92-96` argues that a closure finding nothing pending "is not a survivor". v2.127.0 rules the opposite: the finding stands "whatever its body checks". The cost is reachable but degraded. It is a wake-up the player asked to stop paying for, plus a possible stored-record write in a branch the addon reaches only by being stood down. No user-visible error. | Arm each on `C_Timer.NewTimer` (or AceTimer) and keep the handle. Cancel all of them from `standDown` (`core/LifecycleSetup.lua`). For the skin notice, track the combat-end edge, or cancel the handle, as three sibling addons did (harvest 2026-12-07, P-06 b). |
| CM-102.1 | `slash-commands-§7` conformance step 4; `testing-§12` | Low | MUST | *Derived from CM-102.* `tests/test_disabled.lua:224` ("Disabled 4: no OnUpdate and no state driver is left armed") takes no census of armed `C_Timer` callbacks. A suite that goes green with CM-102's four survivors armed cannot go red on them. | Have the kit's `C_Timer` mock record `After` and `NewTimer` arms. Assert zero live arms after the disable, with a `-- red under:` comment naming the `NOTICE_RETRY` retry. |
| **CM-103** | `slash-commands-§2` (`probe`: "a probe that records across a session stores under `db.global.probe`, **never** in a SavedVariables global of its own", v2.127.0); `audit-review-history` (a register row whose cited rule changed) | Low | **MUST** | **The seed probe records into `ConsumableMasterProbeDB`, a SavedVariables global of its own.** It is declared on the TOC, owned by `core/SeedProbeStore.lua`, and reached from the top-level `probe` verb (`settings/Slash.lua:318`). The register row (`docs/ARCHITECTURE.md:770`, decided 2026-11-08) ratifies it against `toc-file-§2` and `savedvariables-§4` only. Its premise is "inside `ConsumableMasterDB` it would ride profile copy, reset and switch". That holds for `db.profile`, not for `db.global`, which the v2.127.0 rule names. Its own re-check trigger reads "the standard sanctioning a per-addon data store beside the perf ring". The standard has now ruled the other way, which is the new evidence that reopens the row. No user can reach this. | Either move the store under `db.global.probe`, with a one-time migration of `ConsumableMasterProbeDB` and the TOC line dropped, or have the **owner** re-ratify the row citing `slash-commands-§2` with fresh reasoning. Do not edit the row's citation without a ruling. |
| **CM-104** | `slash-commands-§7` (*The conformance test every addon ships*, steps 1, 6 and 7); `testing-§12` | Low | **MUST** | **`tests/test_disabled.lua` is present and green, but three of its ten steps are partial.** See the step list below. No user can reach this, but it is the gate that should have caught CM-102. | Add `T_on`/`F_on` snapshots. Replace the step-6 loop with a per-event `__fireUnconditional` reach assertion (at least 1 for each event), keeping zero writes, prints and shows. Walk `NS.COMMANDS` while disabled. Assert the `skin` refusal line, and the perf-hold line under a held capture. |
| **CM-105** | `documentation-§3` (*`ARCHITECTURE.md` is a hub, and the spill rule keeps it one*: "A mandated section that exceeds roughly 60 lines **MUST** spill") | Low | **MUST** | **`## Module Map` in `docs/ARCHITECTURE.md` runs 131 lines (32–162), `### Per-client features` included, and has not spilled to `module-map.md`.** It has a summary-plus-one-link shape for some rows, but the table body is stored in the hub. Documentation only. | Move the table and the per-client subsection into `docs/module-map.md`. Leave a summary and exactly one link. |
| **CM-106** | `documentation-§3` (hub past roughly 400 lines) | Low | SHOULD | **`docs/ARCHITECTURE.md` is 827 lines.** Beyond the Module Map (CM-105), the addon-specific `## Skins` runs 208 lines (469–676) and `## Tooltip placement` 64 (333–396). The spill MUST does not bind addon-specific sections, but the hub's size SHOULD does. | After CM-105, move `## Skins` into a Tier 3 `docs/skins.md`, registered in the Addon-specific table, and leave a summary. |
| **CM-107** | `documentation-§3` (Tier 2: every trigger answered by the doc or a *Not applicable* row; `docs/forever-probes.md` trigger, v2.127.0) | Low | **MUST** | **The Conditional table lacks three Tier 2 answers.** See the list below. | Add *Not applicable* rows for `known-limitations.md` and `taint.md`, citing the section lengths. Write `docs/forever-probes.md`, with one entry per unanswered probe naming the verb the owner types (`/cm probe` / `/cm dump bags`), and register it. Or record the probe as answered, if the owner has measured it. |
| **CM-108** | `savedvariables-§1` ("**MUST** hold the runner's target in `NS.SCHEMA_VERSION`, equal to the highest step's `to`"; "**MUST** let the **runner** own the stamp") | Low | **MUST** | **The migration target is `D.CURRENT_SCHEMA = 7` (`core/Database.lua:40`), not `NS.SCHEMA_VERSION`.** The per-profile runner is inline `if p.schemaVersion < N` blocks rather than a step table. It keeps an `or 1` floor (`core/Database.lua:282`) that is dead against the declared `schemaVersion = 0` default (`defaults/Profile.lua:136`). The per-profile reach and the stamp-after-return order are compliant in substance: each stamp line follows its step call. The gap is the named seam the standard pins. No user can reach it. | Publish `NS.SCHEMA_VERSION` (with `D.CURRENT_SCHEMA` an alias, or retired). Optionally fold the inline blocks into a `STEPS` table. Drop the `or 1` floor, or write down why it stays. |
| **CM-75** | `documentation-§6` (cite a subsection as `filename-§N`) | Low | SHOULD | **Recurring and grown: 11 bare chained `§N` continuations in authored files**, up from 3 on 2026-10-07. The sites are `skinning-§1, §3`, `debug-logging-§8/§9`, `frame-layering-§1 to §5` and similar, in `docs/ARCHITECTURE.md`, `docs/common-tasks.md`, `docs/module-map.md`, `modules/MacroManager.lua`, `modules/Poison.lua`, `tests/run.lua` (2), `tests/test_debugcoverage.lua`, `tests/test_macrobar_layers.lua`, `tests/test_schema.lua` and `tests/test_skin.lua`. The 36 hits inside the two vendored quirks blocks are excluded, because those blocks are the standard's own text. The command is in `03_EVIDENCE.md`. There are no retired `§N.M` hits (0). | Spell each continuation in full (`skinning-§1`, `skinning-§3`). |
| **CM-95** | `automated-tests-§4`; anti-pattern #51 | Info | — | **The automated-test record is 126 commits behind `HEAD`.** The newest bundle, `20261104-042111`, measured `4c3280a`. Today's sighted run passes with 0 CCN warnings and max 15, the same as the record, so no function crossed a threshold. Four files entered the 1000–1500 band since the run (see the drift list below). The checkpoint is release, so this is a note for the next release run, not a gate failure. | Record a release run at the next tag. The watch list will then regenerate the band rows and ask for dispositions on the four new entries. |
| **CM-101** | `debug-logging-§9` (change gates use the console's `DebugChanged` / `DebugOnce`) | Info | SHOULD (noted) | **Carried forward.** The host still keeps its own change gate, `KCM.DebugQuiet` (`core/ConsumableMaster.lua:142-143`), unchanged since 2026-10-07. | Unchanged: move it onto the library's gates when one answers the "(after N unchanged passes)" suffix. |
| **CM-109** | `performance` (ceilings recorded in `tests/perf.lua`) | Info | — | **Open issue #50** (`state:untriaged`, `severity:medium`): `tests/perf.lua: recompute and dormant allocation over their ceilings`. The issue body gives recompute 275885 against a ceiling of 252000, and dormant 6400 against 6144. The perf suite is a release-gate suite, so this blocks the next tag until it is triaged. It is already tracked, so it is noted here, not re-filed. | Triage #50 before the next release run. |

**CM-102 sites:**
- `core/SkinSetup.lua:644`. The skin notice's combat retry, which is the standard's named measured case. Its stood-down branch, `core/SkinSetup.lua:637`, calls `H.SkinNotice(nil, noticeStore, true)`, which can write `db.global.skinNotice` through `core/SkinSetup.lua:629`.
- `core/ConsumableMaster.lua:793`. The first-run skin picker, two seconds after `PLAYER_ENTERING_WORLD`.
- `core/ConsumableMaster.lua:363`. The recompute coalescer, `C_Timer.After(0, …)`.
- `core/SeedProbe.lua:67`. The probe's generation-guarded `after()`.

**CM-104 partial steps:**
- **Step 1.** It takes `R_on` (`:148`), but there is no `T_on` or `F_on` snapshot.
- **Step 6** (`:280-307`).
  - It fires through `__fire` and sums its return to 0, which is a loop that would pass against a harness that dispatched nothing.
  - Reach is proven only once, in 6b (`:309-337`), and only for `PLAYER_ENTERING_WORLD`. It is not proven per event in `R_on`.
  - The combat-entry event is fired by name only through `__fire` (`:299`).
- **Step 7** (`:368`).
  - It dispatches the reserved verbs, the bare `/cm`, a sample feature verb (`bar on`), the diagnostics forms and `profile`.
  - It does not walk every `NS.COMMANDS` row.
  - It does not pin the `skin` refusal the hub documents (`docs/ARCHITECTURE.md:246`).
  - It does not pin the perf-hold line ("Not available during a performance capture.") of the feature-verb SHOULD the addon implements.

**CM-107 missing answers:**
- `known-limitations.md`. The hub section is 18 lines, so the answer is *Not applicable*, but the row is missing.
- `taint.md`. The hub section is 9 lines, so it is the same case.
- `forever-probes.md`. The trigger has **fired**: Clients includes Forever, and `docs/forever-quirks.md:323` carries an unanswered probe inline ("Which items carry which subclass on Forever is unconfirmed in game; the owner's `/cm dump bags` settles it."). There is neither a doc nor a row.

**CM-95 band drift.** These four files entered the 1000–1500 band since the run:
- `tests/test_macrobar_chrome.lua`: 1147
- `core/SlashCommands.lua`: 1056
- `core/ConsumableMaster.lua`: 1029
- `tests/test_slash.lua`: 1002

The record's watch list names three, and the register's own band list already names all seven.

## Recorded deviations (accepted; not in the tally)

| Register row | Decided | Reopened? | Verdict |
|---|---|---|---|
| `localization-§4`: English tooltip-text parsing, plus Forever's POISON name fallback (`docs/ARCHITECTURE.md:768`) | 2026-08-05; widened 2026-11-27 (issue #47) | No. There is still no stable-ID substitute for parsing a magnitude out of tooltip text. Evidence id `CM-30` resolves to `docs/audits/2026-08-04/02_DEVIATIONS.md:22`. | **Accepted** |
| `compat`: `GetItemCount` read directly at two sites (`:769`) | 2026-08-05; narrowed 2026-09-24 | No. The global is not deprecated, and there is no third direct read. `F-010` and `F-005` now resolve under `docs/reviews/`. | **Accepted** |
| `options-ui-§1`: library-absent `/cm enable` and `/cm disable` (`:771`) | 2026-09-24 | No. The evidence cites a full `Ka0sAddonsCommonTasks@737ca8f:…items.tsv` path, which resolves. | **Accepted** |
| `toc-file-§2`, `savedvariables-§4`: `ConsumableMasterProbeDB` (`:770`) | 2026-11-08 | **Partly.** It is accepted against the two rules it cites. `slash-commands-§2` (v2.127.0) now reaches the same store directly. | Accepted as cited; reopened as **CM-103** |

The **missing-row** check found nothing open. Every `state:will-not-do` issue is one of these:
- a MAY, such as #17 (Wago);
- superseded, such as #20–#25, #28 and #30, whose modules are now consumed;
- an adoption decline, collated below.

None declines a MUST or a SHOULD without a register row.

## Adoption declines (collated, no issue filed)

On the owner's instruction, adoption declines are **collated here for later review, not filed as
issues**. None is a deviation. Library-stack binds an addon to consume a module **when it needs
the subsystem**, and declining a module it has no use for is the compliant state. These declines
are listed here so they can be reviewed in one place.

| # | What is declined | Recorded where | State today |
|---|---|---|---|
| D-1 | `O.RenderTabbedSchema` on the Stat Priority, Category (Macros) and Macro Bar pages. They draw `H.TabStrip` by hand (`settings/StatPriority.lua:820`, `settings/Category.lua:1065`, `settings/MacroBar.lua:844`) because the library's tab switch has no pre-clear hook. | Issue #41 (`state:will-not-do`); standard open-evolutions:383 (library-first) | **Live decline.** It ends when the library ships the pre-clear hook. |
| D-2 | `LibKa0s-Pool-1.0`: both widget sets are keyed and secure, not anonymous. | Issue #31 | **Live decline.** It is shipped in the payload and unused. |
| D-3 | Hoisting the GCD-suppress curve into LibKa0s rather than keeping a duplicate of KickCD's copy. | Issue #26 (`severity:medium`) | **Live decline** of a library-first hoist. Worth the owner's second look, because a duplicated curve in two addons is the drift library-stack exists to stop. |
| D-4 | `LibKa0s-Item-1.0`, declined because "the addon's items are numeric IDs, never links". | Issue #30 | **Superseded.** `core/ItemSetup.lua:53` now consumes Item. |
| D-5 | `LibKa0s-Widgets-1.0`, declined because "no control in this addon wants it". | Issue #28 | **Superseded.** Widgets is consumed through Options. |
| D-6 | Shipped majors not wired: `Pool`, `Glow`, `Sim`, `Toast`, `Charts`, `Callout`, `Role`, `WaypointArrow`, `TooltipBlock`, `ForeverDB`, `Verdict`, `Feed`. | Root `CLAUDE.md` (*Sixteen* majors consumed; the rest named as unused) | **Not a decline to act on.** The whole-folder vendoring (#48) ships them by design. Listed so a future need is checked against them first. |

The plan (`05_EXECUTION_PLAN.md`, step 9) recommends giving these one durable home,
`docs/adoption-declines.md`, rather than closed issues. That home would be a Tier 3 doc registered in
the hub's Addon-specific table.

## Closed since 2026-10-07

| ID | How it closed |
|---|---|
| CM-91 | The re-vendor store holds 81 recorded tags against 81 vendored, and none is unrecorded. |
| CM-97 | The live docs have 0 `file.lua:NN` citations and 0 `wow-addon:` references. |
| CM-98 | The TOC's CoreSetup annotation names SlashDump and SlashCommands. |
| CM-83 | The `# Defaults` seed files are annotated as conventional. |
| CM-99 | The register's evidence ids resolve: `F-010`, `F-005`, `CM-30`, and the full `items.tsv` path. |
| CM-100 | `docs/testing.md:311`'s `complexity` row quotes the runner. The raw `lizard` line is only a note (`:313`) that says not to run it. |

`CM-95` is re-filed above with today's figures. `CM-75` and `CM-101` recur.
