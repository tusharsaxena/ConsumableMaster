# Test and sim mode re-look 2026-12-14 — 01 Inventory

Phase 1 of `/dev-copilot:wow-test-sim-mode-data` for Ka0s Consumable Master, read-only on addon code,
run on branch `feat/2026-12-14-test-sim` at `376d7d9`.

**Focus.** The features the 2026-12-13 issue batch added (merged 2026-12-14): WoW Forever's
spec-aware stat priorities keyed by talent tree, the Druid fixed (CM-51, `e765709`, issue #51), and a
talent event that lands in combat held until regen (CM-REV, `d996341`). The inventory and the standards
check still cover the whole addon; the matrix in `02_COVERAGE.md` is narrowed to the focus rows, and the
macro-bar matrix of `docs/test-sim/2026-12-09/02_COVERAGE.md` stands for the rest (nothing on the bar
changed since, below).

**Standard.** Ka0s WoW Addon Standard **v2.132.0 (2026-12-14)**, fetched from
`tusharsaxena/WowAddonStandards@master` (`standards/STANDARDS.md`, then, by its Sections list,
`preview-mode`, `options-ui`, `launcher`, `slash-commands`, `skinning`, `standalone-windows`,
`frame-layering`, `compat`, `clients`, `client-quirks`, `forever-quirks`, `events-frames-taint`,
`localization`, `savedvariables`, `library-stack`, `testing`, `automated-tests`, `documentation` and
`anti-patterns`), saved to the session scratchpad. The previous bundle checked against v2.128.0.

**Library.** LibKa0s **v1.133.0** (`CLAUDE.md` provenance line). Vendored Sim minors: `Sim.lua` 9,
`SimPanel.lua` 13, `SimPanelRender.lua` 7, `SimTimeline.lua` 3; the Sim document at that tag is
`docs/api/Sim/version-9.3.13.7-docs.md`. The addon still consumes no Sim (no setup file, no session),
so only that document's *Sample characters* part bears on it, and the addon draws no person. The
focus feature consumes **`LibKa0s-Role-1.0`'s `Groups()`** (`core/SpecHelper.lua:207`), read at
`git -C ../LibKa0s show v1.133.0:docs/api/Role/version-1-docs.md` (*How `Groups()` reads the tree*,
*The talent seed*: "MATCHED, NOT CONFIRMED").

**Clients.** `retail+forever` (`scripts/roster_clients.py ConsumableMaster`). The focus feature is
WoW Forever only (`SpecHelper.STATS.treeKeyed`, `core/SpecHelper.lua:77-80`); Retail keeps spec-id keys
and is in the matrix only as the "unchanged" column.

**Earlier answers.** The newest deep re-look is `docs/test-sim/2026-12-09/` (TS-1, TS-3 to TS-8 landed;
TS-2 declined in its `04_PLAN.md`). The newest release answer is
`docs/automated-tests/20261211-001116/ANALYSIS.md` → `## Preview and simulation data`: **Refreshed**
(2.0.0, citing that bundle's commits). Both predate the focus feature. TS-2's decline is carried
forward (03, *Deferred carry-overs*).

**Ratified deviations.** `docs/ARCHITECTURE.md` → `## Documented deviations`: none touches a preview
surface or the stat priority.

**The shape, unchanged since 2026-12-09.** No explicit test mode and no simulator. The unlocked macro
bar is the test mode under preview-mode's test-mode **Exception** (options-ui-§15), and it draws the
live bar of secure buttons. Since that bundle, nothing under `modules/` changed the bar's rendering:
the commits between `9e787e3` and `376d7d9` touching `core/`, `modules/` or `settings/` are re-vendors,
the release's CCN peel, PF-CM-01 (an in-combat recompute's scoring walk deferred to regen), RV-CM (a
combat refusal says "not run", `settings/General.lua:74`) and the two focus commits.

## 1.1 What the addon draws — the focus rows

Sources: `docs/forever-quirks.md` → *Stat priority keys by talent tree*, `docs/schema.md`,
`docs/module-map.md`, and the code (read, not trusted from the docs).

### Surfaces the focus feature reaches

| Surface | What the feature changes | Code |
|---|---|---|
| **Stat Priority page** (settings), its banner's spec selector and *Follow my current spec* | Forever lists each class's **General** (t0) row and its three trees, named from `STAT_TREES`; the Druid (11) is listed through `Compat.ClassIDs`; no spec icon on a tree row; the banner tracks the leading tree | `settings/StatPriority.lua:189-200` (`formatSpec`), `:820-850` (banner), `core/SpecHelper.lua:241-268` (`AllSpecs`), `core/Compat.lua:69-82` (`ClassIDs`) |
| **Macros page, spec-aware categories** (Stat Food, Flask, Elixir, Scroll) | their ranking and buckets read the viewed tree key | `settings/StatPriority.lua:8-12`, `:166-182` (`currentSpecKey`), `modules/Selector.lua:62-63`, `:233-243` |
| **Macro bar and the `KCM_*` macros** | the stat-keyed picks follow the leading tree | `modules/Selector.lua:233-243` → `SpecHelper.GetStatPriority` |
| **Chat**: `/cm stat` help, list, order; `/cm dump` | tree keys `<classID>_t<n>` and `CLASS:TREE`; `describeSpec` reads *Druid — Feral Combat (11_t2)* | `core/SlashCommands.lua:153-205`, `:708-715`; `core/SlashDump.lua:74-78` |
| **Debug console** | `tree=<a>-><b>` on a re-resolve; `tree read held until regen` in combat | `core/ConsumableMaster.lua:1066-1080` |

### States

- **Amount:** a class with three seeded trees plus General (every Forever class); a class or tree with
  no seed of its own (falls to the class-wide t0 order, then the primary stat,
  `core/SpecHelper.lua:290-308`); an empty `Groups()` answer (talents not in yet at login: t0, not kept,
  `core/SpecHelper.lua:195-213`).
- **Values:** the leading tree; **no points** (t0, *General*); **two trees tied for the most** (t0); a tie
  below the leader (ignored); the pseudo spec id (1482-1491) in no key; an old pseudo-spec key in a
  saved profile (migrated by schema v8, `core/Database.lua:240-288`).
- **Variety:** every Forever class (nine, ids 1-5, 7, 8, 9, 11); healer, tank and damage trees whose
  orders lead with different stats (Feral Combat STR, Restoration HEAL).
- **Time:** a talent point in the leading tree (nothing moves); a point or respec that moves the lead (one
  recompute, `SPEC_CHANGED`); a level-up in combat (held, replayed at `PLAYER_REGEN_ENABLED`).
- **Mode:** *Follow my current spec* ticked (the banner tracks the tree) and unticked (the viewed tree
  stays); the bar locked and unlocked (the unlocked bar draws the same live picks); the addon stood down.
- **Client:** Forever only. Retail keeps `<classID>_<specID>` keys, spec icons and its client spec reads
  (`tests/test_spectrees.lua` "Retail: GetCurrent still keys by the client's spec id"; CM51-6).
- **Combat and restriction:** a talent event in combat reads nothing and keeps the last tree
  (`core/ConsumableMaster.lua:1069-1073`); a `GetCurrent()` in combat with **nothing kept** still reads
  `Groups()` and does not keep the answer (`core/SpecHelper.lua:205-213`); Forever's secret-value system is
  measured live (forever-quirks-§3), and whether its talent reads answer secrets in combat is not.

### Event-driven features (the player's words)

1. **Spending a point or respeccing so another tree leads re-picks** Stat Food, Flask, Elixir and Scroll
   and moves the page's banner (`TRAIT_CONFIG_UPDATED`, `PLAYER_TALENT_UPDATE`,
   `CHARACTER_POINTS_CHANGED` → `KCM:OnTalentTreeChanged` → `OnSpecChanged` → recompute and
   `MSG.SPEC_CHANGED`, `core/ConsumableMaster.lua:1066-1080`, `:1119-1126`).
2. **A point in the tree that already leads changes nothing** (one talent read).
3. **A talent event in combat waits for the fight to end** and is replayed once at regen
   (`core/ConsumableMaster.lua:903`, `:919`).
4. **The first login after the update moves old overrides** into every tree row of the class (schema v8).

## 1.2 Inventory of test and sim data

Discovery ran both of the command's queries over tracked files outside `libs/`, `Libs/`, `tests/_kit/`
and `docs/`. By name: `tests/mock_menu.lua`, `tests/test_database.lua`, `tests/test_sample_names.lua`,
`tests/wow_mock.lua` (headless fixtures, as on 2026-12-09). By code: `core/LauncherSetup.lua:190` (a
comment: no `isTestMode`), `core/SkinSetup.lua` (`PREVIEW`, the skin picker's sample data) and test
files. The focus commits added no builder, sample store or preview.

### A. Test mode

None as a separate mode (no `test` verb, no *Test mode* row, no launcher entry; pinned by
`tests/test_launcher.lua`). Under the exception the switch is *Lock frame*; see B. **No data set
exists**, so nothing draws a tree the character is not playing.

### B. The unlock preview

As in `docs/test-sim/2026-12-09/01_INVENTORY.md` § B, with TS-1 landed: unlocking shows the bar out of
combat whatever visibility says (`docs/macro-bar.md:379-392`, `docs/scope.md:18`). For the focus
feature it draws **the current tree's live picks only**: whatever `Selector` ranks under
`GetCurrent()`'s key.

### C. The simulator

None (`Sim` ships unused, root `CLAUDE.md`). No scenario, no step.

### D. One-shot previews and showcases

- The skin picker's unlock preview (`core/SkinSetup.lua`): the same unlock.
- **The Stat Priority banner with *Follow my current spec* unticked** is, for the focus feature, the one
  way a player sees another tree before playing it: choosing *Druid — Restoration* there shows that
  tree's stat order and, on the Macros page, the spec-aware categories' ranking for that tree
  (`O._viewedSpec`, `settings/StatPriority.lua:832-850`). It is settings UI over the shipped seed, not
  placeholder data, and it never touches the bar or the macros.

### E. Sample people

None. `tests/test_sample_names.lua` still asserts no `Sample…`/`Mock…` person literal outside `tests/`.
The focus feature names trees and classes, not people.

### F. Suites (focus)

| Case (`tests/test_spectrees.lua` unless named) | What it asserts | Red if the feature broke? |
|---|---|---|
| "Trees: the tree with the most points leads; a tie and zero points answer t0" | `LeadingTree` truth table | yes |
| "Trees: a Druid with most points in Feral Combat keys 11_t2 and ranks as Feral" | key, name, the Feral order | yes |
| "Trees: the pseudo spec id is in no key, whatever the client answers" | Restoration from talents alone | yes |
| "Trees: zero points and a tie rank by the class-wide t0 order" | t0, *General* | yes |
| "Trees: a reading is kept until a talent event, and never cached from combat" | the cache, and a combat read not kept (plain numbers) | yes, but plain numbers only (1.5) |
| "Trees: an empty Groups() answer (talents not in yet) is t0 and is not kept" | t0, re-read | yes |
| "Retail: GetCurrent still keys by the client's spec id" | Retail unchanged | yes |
| "Trees: AllSpecs lists every Forever class's trees, the Druid included" | the selector's rows | yes |
| "Compat.ClassIDs: Forever's GetAllClassIDs, else 1..GetNumClasses" | the Druid reached | yes |
| "Trees: /cm stat takes a tree key and CLASS:TREE" | the verb's keys | yes |
| "Migration v8: …" (three cases) | copy into every tree, Retail no-op, runs once | yes |
| "Trees: a talent event re-resolves, and only a moved tree runs the spec-change path" | one recompute, one `SPEC_CHANGED`; nothing for a point in the leader | yes, up to the message; **the page's retrack and the pick are not asserted** |
| "Trees: a talent event in combat reads nothing, keeps the last tree, and replays at regen" | zero reads in combat, replay once, a second regen replays nothing | yes; **one event only** |
| "Trees: Forever registers its three talent events on the tree handler" | the event table per client | yes |
| `tests/test_statpriority.lua` (seed shape per tree key, `:98-112`; overrides `:121-159`; the page on `4_t0`, `:465-517`) | the seeds and the page's list on a tree key | yes |
| `tests/test_forever.lua:245-247` | a tree with no seed reads t0; no seed at all reads the primary stat | yes |
| `tests/test_settingsui_category.lua:383`, `:457`; `tests/test_settings_layout.lua:107`, `:155` | spec-aware category pages on a viewed spec | **Retail key `8_262` only**; no case views a Forever tree key there |

No case drives `OptionsShim`'s `SPEC_CHANGED` handler (`settings/OptionsShim.lua:249-254`) with a tree
key, and none uses the kit's secret simulator (`tests/_kit/secrets.lua`) on the tree read.

### G. Smoke rows (focus)

`docs/smoke-tests.md:1066-1072`, index row `:30`: **CM51-1** (the selector and the banner on a Druid,
`/cm dump` key), **CM51-2** (a tree move out of combat re-picks, *Follow* ticked), **CM51-3** (General),
**CM51-4** (the v8 migration), **CM51-5** (`/cm stat` tree keys), **CM51-6** (Retail unchanged),
**CM51-7** (the combat hold). All Forever except CM51-6. **All Results blank** (added 2026-12-14, not yet
run). None checks the tree order on a class other than the Druid, and none unticks *Follow my current
spec* to view another tree.

### H. Docs

- `docs/forever-quirks.md` → *Stat priority keys by talent tree (CM-51, issue #51)*: the key shape, the
  tree-order assumption ("measured only on a Hunter"), the three events, the combat hold.
- `docs/schema.md` (v8), `docs/module-map.md` (SpecHelper), `docs/validate-seeds.md` (tree keys).
- `docs/macro-bar.md:379-392` (*The unlocked bar is this addon's test mode*) and `docs/scope.md:18`:
  **neither says the bar draws only the current tree's picks, nor where another tree is previewed.**
- README *Usage*: the stat priority line (`README.md`, CM-51's change), no preview line.

## 1.4 The client split

| | Retail | WoW Forever |
|---|---|---|
| Spec key | `<classID>_<specID>` (unchanged) | `<classID>_t<index>`, t0 General |
| Selector rows | specs with icons | General plus three trees per class, no icon, the Druid present |
| Talent events | `TRAIT_CONFIG_UPDATED` → `OnTalentsChanged` (recompute only) | the three events → `OnTalentTreeChanged` (re-resolve, hold in combat) |
| Suites | `lua tests/run.lua` | the same cases; each focus case pins its own client through `h.loader.withClient`, so both kit profiles run both clients |
| Smoke | CM51-6 | CM51-1 to CM51-5, CM51-7 |

**Currency.** The focus feature hands the client **no game-content id**: tree names come from the seed
(`defaults/Defaults_StatPriority.lua`, `STAT_TREES`, `:285`) and the stat orders name stat tokens. What
can age is the **tree order**: `Groups()` answers groups in the client's display order, and the seed
assumes vanilla's tab order. `STAT_TREES` matches LibKa0s-Role's own talent seed group for group
(Warrior Arms/Fury/Protection, Paladin Holy/Protection/Retribution, Priest Discipline/Holy/Shadow,
Shaman Elemental/Enhancement/Restoration, Druid Balance/Feral/Restoration), and that seed is
"MATCHED, NOT CONFIRMED" (Role document, *The talent seed*). `docs/forever-quirks.md` records the order
measured on a Hunter only. It cannot be checked offline, so it becomes a smoke row (03, TS-1), never an
assumed pass. CM51-1 reads it for the Druid.

## 1.5 Secret values and combat

Neither mode exists to end at combat, and the focus feature's combat behavior is by construction a
combat-only state: `K` and `M` at best.

| Path in Forever combat | Secret? | Headless case | With a secret? |
|---|---|---|---|
| A talent event in combat → held, nothing read (`core/ConsumableMaster.lua:1069-1073`) | nothing is read, so nothing can be secret | "a talent event in combat reads nothing, keeps the last tree, and replays at regen" (counts `Groups()` calls: 0) | not needed: the assertion is that no value is read |
| `GetCurrent()` in combat with **nothing kept** (a login into combat, or talents not in at login) → `Groups()` read, `LeadingTree` compares `spent` (`core/SpecHelper.lua:173-189`, `:205-213`) | unmeasured on Forever (forever-quirks-§3 measures the system live; the talent reads were never probed) | "a reading is kept until a talent event, and never cached from combat" | **no**: plain numbers. Under 1.5's rule the cell is `—` (03, TS-4; side finding S-1) |
| The replay at regen (`core/ConsumableMaster.lua:919`) | out of combat | the hold case | n/a |

**Combat transition.** The hold is driven headlessly (one event, `mock.setCombat`) and in game by
CM51-7. Two events in one fight (a level-up fires a point event, and a respec or talent update can
follow) are not driven (03, TS-5). The picks do not move mid-fight because the hold reads nothing and
PF-CM-01 already defers an in-combat recompute's scoring walk.

**Restriction model.** Not touched by the focus feature.

## 1.6 The standards check

In `02_COVERAGE.md`.

## 1.7 Baseline

Run 2026-12-14 on `feat/2026-12-14-test-sim` at `376d7d9`, output in the session scratchpad, all
through `~/.claude/dev-copilot/bin/ka0s-bounded`:

| Gate | Result |
|---|---|
| `luacheck .` | 0 warnings / 0 errors in 173 files |
| `lua5.1 tests/run.lua` (Retail) | 1717 passed, 0 failed, 1 skipped, 1718 total |
| `KA0S_KIT_CLIENT=forever lua5.1 tests/run.lua` | 1717 passed, 0 failed, 1 skipped, 1718 total |
| `python3 -m pytest -q tools/seeds` | 34 passed |

Green. Phase 2 is not blocked by the baseline.
