# Test and sim mode re-look 2026-12-14 — 02 Coverage and standards check

Rows come from 01 § 1.1 (the focus rows); columns from 01 § 1.2. The addon has no test-mode data set, no
scenario and no showcase, so the sources are: the **unlock preview** (the live bar), the **Stat Priority
banner** viewing a tree with *Follow my current spec* unticked (settings UI over the shipped seed), the
**suites** (each focus case pins its client with `h.loader.withClient`, so a `K` holds under both kit
profiles) and the **smoke rows**. The macro-bar matrix of `docs/test-sim/2026-12-09/02_COVERAGE.md` (55
rows, all `G` closed by that bundle's TS-1 and TS-3 to TS-8) stands: nothing on the bar's rendering changed
since (01, *The shape*).

## Legend

| Mark | Meaning |
|---|---|
| `U*` | The unlock preview draws it **only from live data**: the current tree's picks, when the bags hold candidates. |
| `B` | The Stat Priority banner draws it on demand: any class's tree, chosen in the selector (and the Macros page's spec-aware tabs for that tree). Never touches the bar. |
| `B*` | The banner draws it only when the character's own live state produces it (its current tree, its no-points or tied state, its migrated profile). |
| `K:<case>` | A headless case covers it (`tests/test_spectrees.lua` unless a file is named). |
| `M:<ID>` | A smoke row checks it in game (all Results blank today). |
| `—` | **Not covered.** A gap. |
| `n/a` | Cannot apply, with the reason in the note. |

**Class** sums each row: **V** visible on demand (`B`), **L** visible only from live state (`U*`, `B*`),
**C** combat-only (`K`/`M` at best, by construction), **G** a gap (`—` where a player-visible source or a
case is owed, or a combat path with only plain-number cases), **NA** not applicable.

## 1.3 The matrix — WoW Forever (the focus feature exists on Forever only)

| # | Row | Unlock preview | Banner | Suites | Smoke | Class |
|---|---|---|---|---|---|---|
| 1 | Selector lists General plus three trees per class, no spec icon | n/a (settings) | `B` | `K`: "AllSpecs lists every Forever class's trees, the Druid included" | `M:CM51-1` | V |
| 2 | The Druid's four rows present (`Compat.ClassIDs`) | n/a | `B` | `K`: "Compat.ClassIDs: …", "AllSpecs …" | `M:CM51-1` | V |
| 3 | A viewed tree's shipped order (Feral leads STR, Restoration HEAL) | n/a | `B` | `K`: "a Druid with most points in Feral Combat …"; `test_statpriority.lua:98-112` | `M:CM51-1` | V |
| 4 | A tree with no seed of its own falls to the class-wide t0 order | n/a | `B` | `K`: `test_forever.lua:245` | — (no row; the B view shows it) | V |
| 5 | Banner names the leading tree (the character's own) | n/a | `B*` | `K`: "a Druid … keys 11_t2" | `M:CM51-1` | L |
| 6 | Banner names **General**: no points, or two trees tied | n/a | `B*` | `K`: "zero points and a tie rank by the class-wide t0 order" | `M:CM51-3` | L |
| 7 | **Tree order per class matches the client's talent tabs** (currency) | n/a | `B*` | n/a (client data; the Role seed is "MATCHED, NOT CONFIRMED") | `M:CM51-1` (Druid only); **other classes `—`** | **G** |
| 8 | Spec-aware Macros tabs (Stat Food, Flask, Elixir, Scroll) rank by the **viewed** tree | n/a | `B` | **`—`**: category-page cases view Retail `8_262` only (`test_settingsui_category.lua:383`, `:457`) | — | **G** |
| 9 | The bar's stat-keyed picks follow the current tree | `U*` | n/a | partial: "a talent event re-resolves …" asserts the recompute request, **not that the pick differs by tree** (`—` for the pick) | `M:CM51-2` | **G** (K) |
| 10 | A tree move out of combat: one recompute, one `SPEC_CHANGED` | `U*` | `B*` | `K`: "a talent event re-resolves, and only a moved tree runs the spec-change path" | `M:CM51-2` | L |
| 11 | A point in the leading tree changes nothing | `U*` | `B*` | `K`: same case | `M:CM51-2` | L |
| 12 | *Follow my current spec* ticked: the banner retracks to the new tree | n/a | `B*` | **`—`**: `SPEC_CHANGED` is counted, `OptionsShim`'s retrack (`settings/OptionsShim.lua:249-254`) is never driven with a tree key | `M:CM51-2` | **G** (K) |
| 13 | *Follow* unticked: the viewed tree stays across a tree move | n/a | `B` | **`—`** | **`—`** | **G** |
| 14 | A talent event in combat: nothing read, the last tree kept, replayed once at regen | n/a (combat) | n/a (combat) | `K`: "a talent event in combat reads nothing, keeps the last tree, and replays at regen" | `M:CM51-7` | C |
| 15 | Two talent events in one fight replay once, the last wins | n/a (combat) | n/a | **`—`** | `M:CM51-7` (a level-up; not two events) | **G** (K) |
| 16 | `GetCurrent()` in combat with nothing kept: `Groups()` read, answer not kept | n/a (combat) | n/a | `K`: "a reading is kept …, and never cached from combat", **plain numbers only** | — | **G** (1.5) |
| 17 | Empty `Groups()` at login: t0, not kept | n/a | `B*` | `K`: "an empty Groups() answer …" | — (transient at login) | L |
| 18 | v8 migration: an old override appears in every tree row | n/a | `B*` (a migrated profile) | `K`: the three "Migration v8" cases | `M:CM51-4` | L |
| 19 | `/cm stat` help, tree keys, `CLASS:TREE`; *Druid — Feral Combat (11_t2)* | n/a (chat) | n/a | `K`: "/cm stat takes a tree key and CLASS:TREE" | `M:CM51-5` | V (the verb is on demand) |
| 20 | `/cm dump` prints the tree key | n/a (chat) | n/a | not asserted for the tree key (`tests/test_slash_report.lua` stubs `GetCurrent`); the key comes from the `K` of row 5 | `M:CM51-1` | V |
| 21 | Debug lines `tree=a->b`, `tree read held until regen` | n/a (debug console) | n/a | not asserted | `M:CM51-2`, `M:CM51-7` | V (on `/cm debug on`) |

## The Retail column

| # | Row | Suites | Smoke | Class |
|---|---|---|---|---|
| R1 | Spec-id keys, spec icons, the spec reads unchanged | `K`: "Retail: GetCurrent still keys by the client's spec id", "Migration v8: Retail moves nothing", the event-table case's Retail half | `M:CM51-6` | V |
| R2 | Rows 1 to 21 | n/a: Forever-only (`SpecHelper.STATS.treeKeyed` is false on Retail; the three events register on Forever only, `core/ConsumableMaster.lua:1119-1126`) | n/a | NA |

## Totals

| Class | Forever (21 rows) | Retail (2 rows) |
|---|---|---|
| **V** visible on demand | 7 (1, 2, 3, 4, 19, 20, 21) | 1 |
| **L** visible only from live state | 6 (5, 6, 10, 11, 17, 18) | 0 |
| **C** combat-only, covered by `K` and `M` | 1 (14) | 0 |
| **G** gap | 7 (7, 8, 9, 12, 13, 15, 16) | 0 |
| **NA** | 0 | 1 |

Rows 8, 9 and 12 are visible to the player (`B` or `U*`) but lack the case that would go red if the data
stopped reaching the page or the pick; row 13 lacks both; row 7 lacks the in-game read on eight classes;
rows 15 and 16 are combat-only paths whose cases are missing or plain-number. Row 8 is drawn by `B` but counted as a gap for its missing case. Rows 20 and 21 are chat and debug lines read in game; their missing assertions are not worth a case (the key they print is row 5's).

## Event-driven features with no scenario step

The addon ships no simulator (the Sim major is unused, root `CLAUDE.md`), so no feature has a step. Per
feature, why not and what covers it instead (preview-mode, *Kept current at every release*, Coverage):

| Feature (01 § 1.1) | Why no scenario | Covered instead by |
|---|---|---|
| 1. A tree move re-picks and moves the banner | No simulator. A scenario would have to rewrite the live `KCM_*` macros under a tree the character does not play, and the bar's secure buttons would then use what they show (2026-12-09 TS-2's reason). The **banner** already shows any tree's order and ranking on demand without touching the bar | `B` (rows 3, 8), `K` (rows 9, 10, 12: TS-2, TS-3), `M:CM51-2`, the new `M` for row 13 (TS-6) |
| 2. A point in the leader changes nothing | Nothing to watch | `K`, `M:CM51-2` |
| 3. A talent event in combat waits for regen | Combat-only: a simulation refuses combat (preview-mode, simulator refusals), so no scenario could play it even if one existed | `K` (rows 14, 15, 16: TS-4, TS-5), `M:CM51-7` |
| 4. The v8 migration at the first login | One-shot at load, on a saved profile; not repeatable in a session | `K`, `M:CM51-4` |

## 1.6 The standards check (v2.132.0)

| Rule | Where it bites here | Verdict |
|---|---|---|
| preview-mode, test-mode bullet, **Exception** (options-ui-§15, *The unlocked view as the test mode*) | The unlocked bar is the test mode; the lock verbs take no state argument | **Compliant.** No `/cm unlock <tree>`; the focus feature adds no switch. A tree preview on the bar would be the second switch the exception rules out (anti-pattern #80) |
| preview-mode, test-mode **Exception**: "MAY draw the state whose settings are in view, for as long as that settings section is shown" | The Stat Priority banner views another tree | **Considered and not taken** (03, trade-offs): drawing the viewed tree's picks on the bar means rewriting the live secure macros, so the bar would *use* the viewed tree too. The banner and the Macros tabs show the viewed tree's order and ranking instead |
| preview-mode, **Placement outranks a visibility rule** (v2.129.0) | The unlocked bar shows out of combat whatever visibility says | **Compliant** (2026-12-09 TS-1; `docs/macro-bar.md:379-392`) |
| preview-mode, **MUST NOT hand an invented game-content id to the client** (v2.129.0) | The focus feature names stat tokens and tree names, no ids | **Compliant** |
| preview-mode, **same render path** | The bar draws `Selector`'s live picks; the banner reads the same `GetStatPriority` the picker uses | **Compliant** |
| preview-mode, the simulator (MAY) | None shipped | n/a |
| preview-mode, *Sample characters* rules 1 to 6 (anti-pattern #128) | No person drawn; `tests/test_sample_names.lua` | **Compliant** |
| preview-mode, *Kept current at every release*, **Coverage** | The focus feature is a "feature the release adds" that the preview draws (row 9, `U*`) | The next release's `## Preview and simulation data` owes an answer naming this bundle. Rows 8, 9, 12, 13 are this bundle's TS-2, TS-3, TS-6 |
| preview-mode, *Kept current at every release*, **Currency** | The tree order per class (row 7) | **Unconfirmed** on eight classes: TS-1's smoke row. Not a known error, so not P1 |
| preview-mode, *Kept current at every release*, **Fidelity** | The banner, the selector and the picks read the tree keys end to end; `normalizeRanked` takes tree keys (`settings/StatPriority.lua`, `IsSpecKey`) | **Compliant** (suites green on both profiles) |
| launcher-§2, skinning-§10 | The *Locked* entry and the picker's eye drive the one lock handler | **Compliant**, unchanged |
| slash-commands | `/cm stat`'s help names the Forever key forms (`core/SlashCommands.lua:711-715`); no test or sim verb | **Compliant** |
| events-frames-taint | Nothing is sent; the hold writes no macro in combat (the replay runs at regen) | **Compliant** |
| localization | *General* goes through `L` (`SpecHelper.TreeName`); the seeded tree names are game names, not UI strings | **Compliant** |
| savedvariables | No session store added; `O._viewedSpec`/`_viewedSpecAuto` are session-only view state (`settings/StatPriority.lua:63-69`) | **Compliant** |
| forever-quirks-§3 (secret values measured live on Forever) with client-quirks-§2 | Row 16's combat read | Plain-number case only: TS-4 (P3), side finding S-1 |
| testing-§12 (a test that cannot fail) | The hold case counts `Groups()` calls, so it goes red if the handler reads in combat | **Compliant** |
| testing-§5 (inventory and badge) | Phase 2's new cases move `docs/test-cases.md` and the `[Tests]` badge | Owed in Phase 2 |
| documentation-§3 (Documentation map) | `docs/test-sim/` is registered once (`docs/ARCHITECTURE.md:336`) | **Compliant** |
| library-stack (a consumed major is declared) | The root `CLAUDE.md` still lists `Role` among the majors that "ship in the payload unused" (`CLAUDE.md:89`), while `core/SpecHelper.lua:207` now reads `Role.Groups()` | Doc drift outside this command: side finding S-2 |
| automated-tests-§5 | Where the release answer is recorded | This bundle is evidence for it; it writes no `ANALYSIS.md` |
