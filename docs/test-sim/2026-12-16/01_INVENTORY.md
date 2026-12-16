# Test and sim mode re-look 2026-12-16 — 01 Inventory

Phase 1 of `/dev-copilot:wow-test-sim-mode-data` (dev-copilot 2.31.2) for Ka0s Consumable Master, read-only on
addon code, run on branch `feat/2026-12-16-pre-release` at `f5f506d`.

**Why now.** The owner: "update test/sim mode data (we'll be releasing changes soon) for all addons that
support it". The release carries everything on `master` since the tag `2.0.0-release`
(`git log 2.0.0-release..HEAD`). The inventory and the standards check cover the whole addon; the matrix in
`02_COVERAGE.md` is written for the player-visible changes that release adds, with the earlier matrices
standing for everything unchanged.

**Standard.** Ka0s WoW Addon Standard **v2.134.0 (2026-12-16)**, read from the sibling
`../WowAddonStandards` checkout, which is clean and whose HEAD (`4d318fe`) equals `git ls-remote origin
master`. Sections followed from `standards/STANDARDS.md`'s Sections list: `preview-mode`, `options-ui`,
`launcher`, `slash-commands`, `skinning`, `standalone-windows`, `frame-layering`, `compat`, `clients`,
`client-quirks`, `forever-quirks`, `events-frames-taint`, `localization`, `savedvariables`,
`library-stack`, `testing`, `automated-tests`, `documentation` and `anti-patterns`. The previous bundle
checked against v2.132.0; since then v2.133.0 added standalone-windows *Fading in and out* and
options-ui-§24 (the Window tab, anti-pattern #134), and v2.134.0 added standalone-windows *Locking*
(anti-pattern #135).

**Library.** LibKa0s **v1.135.0** (`CLAUDE.md:61`). The addon still consumes no Sim (no setup file, no
session; `CLAUDE.md:91` lists `Sim` among the majors shipped unused), so of the Sim document only its
*Sample characters* part bears on it, and the addon draws no person. The re-vendors since 2.0.0 that
moved what the player sees: v1.134.0 (`WidgetsFade`, the folded test/sim marker, library windows that
fade) and v1.135.0 (a locked window hides its resize grip; the plain *Lock frame* tooltip).

**Clients.** `retail+forever` (`scripts/roster_clients.py ConsumableMaster`).

**Earlier answers.** `docs/test-sim/2026-12-09/` (the macro bar, whole addon) and
`docs/test-sim/2026-12-14/` (CM-51, the WoW Forever talent trees; TS-1 to TS-7 all landed, ledger in its
`04_PLAN.md`). The newest release answer is `docs/automated-tests/20261211-001116/ANALYSIS.md` →
`## Preview and simulation data`: **Refreshed** (2.0.0). The 2026-12-09 TS-2 decline is carried forward
(03, *Deferred carry-overs*).

**Ratified deviations.** `docs/ARCHITECTURE.md:388` → `## Documented deviations`: none touches a preview
surface, the fade or the lock.

## What the release adds (git log 2.0.0-release..HEAD)

| Commit | Item | Player-visible change | Re-looked |
|---|---|---|---|
| `c30fd0d` | RV-CM | Combat refusals on Force resync, Force rewrite macros and the resets read *in combat — <act> not run.* | here (chat only; R1 in 02) |
| `dd5afb4`, `51fa50e` | re-vendors v1.132.0, v1.133.0 | The *Lock frame* tooltip gains "or your own content" (RVCM-2) | 2026-12-14 (no surface) |
| `e765709`, `d996341` | CM-51, CM-REV | WoW Forever stat priority keyed by talent tree; the Druid; a talent event in combat held to regen | **2026-12-14**, all 7 rows landed (`f7d788a` … `fcb18a3`) |
| `91e4a92` | FF-1, re-vendor v1.134.0 | The library's windows (debug console, copy window, perf panel, icon browser, skin picker) fade | here |
| `f59cf00`, `61379e9` | FF-2, FF-REV | **The macro bar fades in on every show and hides at once** (secure); the General page's **Window** tab (*Fade windows and displays*, *Fade-in duration (s)*, *Fade-out duration (s)*) | **here, the focus** |
| `99a3864` | R8B-RV1, re-vendor v1.135.0 | Nothing visible here: no resizable window of the addon's own, `lockIsPreview` tooltip kept (`docs/revendor/2026-12-16-v1.135.0/03_DECISIONS.md`) | here (n/a rows) |
| `9bffbf3` | R9-SMOKE | Smoke results only | — |

The FF-3 folded marker was skipped for this addon (`docs/revendor/2026-12-15-v1.134.0/03_DECISIONS.md`,
B3: no folded window, no hand-built mode word).

## 1.1 What the addon draws — the rows for this release

Sources: `docs/macro-bar.md` (the fade row and *The unlocked bar is this addon's test mode*,
`:379-398`), `docs/settings-panel.md`, `docs/schema.md`, and the code, read rather than trusted from docs.

### Surfaces the release reaches

| Surface | What changed | Code |
|---|---|---|
| **Macro bar** (the one HUD display, and the test mode under preview-mode's test-mode *Exception*) | Built hidden; a fader `{ owner = addonName, secure = true, alpha = targetAlpha }`; every `Show`/`Hide` in `MB.Update` through `showBar`/`hideBar`; the hover poll and `applyAlpha` leave a running fade-in alone | `modules/MacroBar.lua:149` (`targetAlpha`), `:162` (`fading`), `:169`/`:173` (`showBar`/`hideBar`), `:271` (the fader), `:513-541` (`applyVisibility`) |
| **General page → Window tab** | The library's three fade rows at `general.fade|fadeIn|fadeOut` (on, 0.2, 0.2); Defaults walks them | `settings/General.lua:386-388`, `defaults/Profile.lua` (`general`), `settings/OptionsSetup.lua` (stub `FadeRows`) |
| **Library windows** (debug console, copy window, perf panel, icon browser, skin picker) | Fade by this addon's config | `core/ConsumableMaster.lua:62-66` (`RegisterFade`) |
| **Chat** (Maintenance buttons, the reset popup, `/cm resetall`) | Combat refusals say *not run* | `settings/General.lua:74`, `core/SlashCommands.lua` |
| CM-51 surfaces (Stat Priority page, spec-aware Macros tabs, the picks, `/cm stat`, `/cm dump`) | as in `docs/test-sim/2026-12-14/01_INVENTORY.md` § 1.1 | unchanged since that bundle |

### States (the fade and the lock)

- **Mode:** locked and **unlocked** (the test mode); the bar off (`macroBar.enabled`) and on; the addon
  stood down; the skin picker's eye (`core/SkinSetup.lua:534`, `PREVIEW`, the same unlock).
- **Visibility × lock:** the bar's show is decided by `MacroBarModel.ResolveVisibility(master,
  combatMode, unlocked)` (`core/MacroBarModel.lua:83-99`). It answers the literal `"show"` or `"hide"`,
  which `applyVisibility` routes through the fader, or a **state-driver string** (`"[combat] hide; show"`,
  `"[combat] show; hide"`), which it hands to `RegisterStateDriver`, so the **secure environment** shows or
  hides the bar and the fader never sees it. Per unlock:
  - General *Always*, Combat *Always*: shown locked and unlocked; unlocking makes no show.
  - Combat *Only in combat* (or General *In combat*): locked → driver `"[combat] show; hide"`, hidden out
    of combat; **unlocked → `"show"` → `showBar()`: fades in.**
  - General **Never**: locked → `"hide"` (`hideBar`, at once); **unlocked → `"[combat] hide; show"`, a
    state driver: the bar appears out of combat at once, with no fade.**
  - Combat *Only out of combat* (or General *Out of combat*): the same driver locked and unlocked; nothing moves.
  - Re-locking: back to the stored answer, a `hideBar` (at once) or a driver (the secure environment hides at
    once). A secure frame never fades out (standalone-windows, *Fading in and out*), so "at once" is right.
- **Fade values:** Fade on (default), off; fade-in 0 (no fade), 0.2, 1.0; the resting alpha = Bar opacity
  (or Faded opacity off-hover) × Master opacity.
- **Time:** mid-ramp (a second toggle inside a fade-in); the ramp's end at the resting alpha.
- **Client:** identical on both; the fader and the Window tab are client-neutral. FADE-11 runs a subset
  on WoW Forever.
- **Combat:** the fader refuses `Show`/`Hide` on a secure frame in combat; a running fade-in finishes at
  combat start; the state driver's combat toggles never fade (FF-2's recorded decision). Test mode and
  the unlock are not refused in combat for this addon (preview-mode's *Exception*), but the lock's
  visibility re-apply waits for regen (`MB.ApplyLock`, `modules/MacroBar.lua:726-735`, `holdUpdate`).

### Event-driven features (the player's words)

1. **Turning the bar on, a login, or a visibility change fades the bar in** (`MB.Update` →
   `applyVisibility` → `showBar`).
2. **Unlocking the bar shows it out of combat over a visibility that hid it, and it fades in** — today
   only where the answer is the literal `"show"` (1.1, *Visibility × lock*).
3. **Leaving the bar off, locking it under a hiding visibility, or Never hides it at once.**
4. **A fight starting finishes a running fade-in**; the state driver toggles the bar in and out of combat
   without a fade.
5. **Opening the debug console, the copy window, the perf panel, the icon browser or the skin picker
   fades it** by the Window tab.
6. **A refused Maintenance act in combat prints *not run*** (RV-CM).

## 1.2 Inventory of test and sim data

Discovery ran both of the command's queries over tracked files outside `libs/`, `Libs/`, `tests/_kit/`
and `docs/`. By name: `tests/mock_menu.lua`, `tests/test_database.lua`, `tests/test_sample_names.lua`,
`tests/wow_mock.lua` (headless fixtures, unchanged in kind since 2026-12-09). By code:
`core/LauncherSetup.lua` (a comment: no `isTestMode`), `core/SkinSetup.lua:534` (`PREVIEW`, the skin
picker's sample data) and test files. No commit since 2.0.0 added a builder, a sample store, a state word
or a preview.

### A. Test mode

None as a separate mode: no `test` verb, no *Test mode* row, no launcher entry (pinned by
`tests/test_launcher.lua`). Under preview-mode's test-mode *Exception* (options-ui-§15, `lockIsPreview`,
`settings/OptionsSetup.lua`) the switch is *Lock frame*, `/cm lock`/`/cm unlock`, the launcher's *Locked*
entry and the skin picker's eye, all onto `MB.SetLocked` → `MB.ApplyLock`. **No data set exists.**

### B. The unlock preview

As in `docs/test-sim/2026-12-09/01_INVENTORY.md` § B: the live bar (sixteen secure slots with the bags'
picks), the gold wash and the drag strip, shown out of combat whatever visibility says (TS-1 of that
bundle). **New since 2.0.0:** the bar's appearance on unlock is a fade-in where the bar was hidden by a
plain hide and the answer becomes `"show"`, and an instant secure-environment show where the answer is a
state driver (General *Never*). The drag strip is edit chrome and is not the fader's (standalone-windows,
*Fading in and out*, the drag-affordance bullet; BAR-35).

### C. The simulator

None (`Sim` ships unused, `CLAUDE.md:91`). No scenario, no step.

### D. One-shot previews and showcases

- The skin picker's eye (`core/SkinSetup.lua:534`, mode `unlock`): the same unlock. The picker window
  itself fades in only (library, v1.134.0).
- The Stat Priority banner's tree view (CM-51), as in the 2026-12-14 bundle.

### E. Sample people

None. `tests/test_sample_names.lua` asserts no `Sample…`/`Mock…` person literal outside `tests/`.

### F. Suites (this release)

| Case | What it asserts | Red if the feature broke? |
|---|---|---|
| `tests/test_fade.lua:64` "the Window tab is the library's three rows, per profile, at its defaults" | rows, paths, defaults | yes |
| `:95` "the config is registered for the addon's folder and follows the profile" | `RegisterFade` | yes |
| `:118` "the General page's Defaults puts the Window tab back" | Defaults | yes |
| `:136` "the macro bar fades in on show and rests at its opacity" | live ramp on the **first build** (unlocked, Always) | yes |
| `:157` "the bar's resting alpha is its opacity times the master opacity, hover-aware" | `spec.alpha` | yes |
| `:174` "the bar is secure to the fader, hides at once, and a double toggle ends shown" | secure; via `SetEnabled` only | yes |
| `:196` "Fade off, or a 0 s fade-in, shows the bar at once" | | yes |
| `:218` "the hover poll and the apply pass leave a fade-in's ramp alone" | the two guards | yes |
| `:247` "the debug console fades by the Window tab, and its row reads the logical state" | a library window | yes |
| `tests/test_macrobar.lua:519` "an unlocked bar shows out of combat whatever visibility says"; `:557` "unlocking a bar visibility hides puts it on screen, and locking hides it again" (2026-12-09 TS-1, before the fade) | the resolver's truth table; on screen or not (a driver's out-of-combat half, or the last plain Show/Hide) | yes for on-screen; **blind to the fade** (instant kit mode, and a driver counts as shown) |
| `tests/test_refuse_in_combat.lua:143` "Force resync and Force rewrite macros say not run, never deferred" | RV-CM | yes |
| CM-51's cases (`tests/test_spectrees.lua`, five added by 2026-12-14 TS-2 to TS-5) | as recorded there | yes |

**No case drives the lock** (`MB.SetLocked` / `MB.ApplyLock`) under the fader: the unlock's fade-in, the
re-lock's hide at once, and the General *Never* unlock that never reaches the fader are all un-pinned. The
mock's `RegisterStateDriver` (`tests/wow_mock.lua:918`) records the string and evaluates nothing, so a
case sees a driver hand-off as "not shown, not fading".

### G. Smoke rows

- **FADE-1 to FADE-11** (`docs/smoke-tests.md:1077-1093`, index row `:30`): Window tab, fade-in on
  `/cm bar on` and at login, hide at once (bar off, X, Visibility *Never* while locked), double toggle,
  0 s, Fade off, resting opacity, the console, the library windows, combat, WoW Forever. All owner-marked
  pass 2026-12-16. **None unlocks the bar.**
- **BAR-51** (`:490`), the unlocked bar over a hiding visibility (2026-12-09 TS-1), and FOREVER-27: both
  predate the fade and check only that the bar appears.
- **RVCM-1, RVCM-2**; **CM51-1 to CM51-9**: owner-marked pass 2026-12-16.

### H. Docs

- `docs/macro-bar.md:379-398`, *The unlocked bar is this addon's test mode*: no word on the fade. The
  fade row in the same file (FF-2) says every `Show` and `Hide` goes through the fader and that the state
  driver's combat toggles stay the secure environment's; it does not say an unlock under *Never* is such a
  hand-off.
- `docs/scope.md:18`, `docs/settings-panel.md` (the Window tab), `docs/testing.md` (*The fade runs instant
  headless*).

## 1.4 The client split

| | Retail | WoW Forever |
|---|---|---|
| The fader, the Window tab, the lock and `ResolveVisibility` | same code | same code |
| Suites | `lua tests/run.lua` | the same cases under `KA0S_KIT_CLIENT=forever` |
| Smoke | FADE-1 to FADE-10, BAR-51 | FADE-11 (a subset), FOREVER-27 |

**Currency.** The fade and the lock hand the client no game-content id. The CM-51 tree order was owed as
CM51-8 and is now owner-marked pass. Nothing to check per client here.

## 1.5 Secret values and combat

The fade reads no combat value: alpha is the host's own settings. What combat touches:

| Path | Covered by |
|---|---|
| The fader refuses `Show`/`Hide` on a secure frame in combat; a running fade-in finishes at combat start | the library's own suite; FADE-10 (`M`) |
| The state driver's combat toggles never fade | by construction (the secure environment); FADE-10, COMBAT-12 (`M`) |
| A lock change in combat holds the visibility re-apply to regen (`holdUpdate("lock visibility")`) | `tests/test_macrobar.lua` lock cases (pre-existing); no fade case at regen |
| The Maintenance refusals (RV-CM) | `tests/test_refuse_in_combat.lua:143` (`K`), RVCM-1 (`M`) |

No secret value reaches a path this release added. The CM-51 combat rows stand as the 2026-12-14 bundle
closed them (TS-4 under the kit's secrets, TS-5).

## 1.6 The standards check

In `02_COVERAGE.md`.

## 1.7 Baseline

Run 2026-12-16 on `feat/2026-12-16-pre-release` at `f5f506d`, output in the session scratchpad, all
through `~/.claude/dev-copilot/bin/ka0s-bounded`:

| Gate | Result |
|---|---|
| `luacheck .` | 0 warnings / 0 errors in 174 files |
| `lua tests/run.lua` (Retail) | 1731 passed, 0 failed, 1 skipped, 1732 total |
| `KA0S_KIT_CLIENT=forever lua tests/run.lua` | 1731 passed, 0 failed, 1 skipped, 1732 total |

Green. Phase 2 is not blocked by the baseline.
