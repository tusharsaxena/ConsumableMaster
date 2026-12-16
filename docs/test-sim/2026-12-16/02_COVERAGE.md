# Test and sim mode re-look 2026-12-16 — 02 Coverage and standards check

Rows come from 01 § 1.1 (the changes since `2.0.0-release`); columns from 01 § 1.2. The addon has no
test-mode data set, no scenario and no showcase, so the sources are: the **unlock preview** (the live
bar, `U`), **on-demand verbs and settings** the player can drive at will (`/cm bar on|off`, the Window
tab, `/cm debug`; `V` below), the **suites** (`K`) and the **smoke rows** (`M`). The fade and the lock
run the same code on both clients, so one matrix holds for Retail and WoW Forever; the Forever column
differs only in which smoke rows name it (FADE-11, FOREVER-27).

The macro-bar matrix of `docs/test-sim/2026-12-09/02_COVERAGE.md` and the CM-51 matrix of
`docs/test-sim/2026-12-14/02_COVERAGE.md` stand for everything else. Every gap the 2026-12-14 matrix
counted (rows 7, 8, 9, 12, 13, 15, 16) was closed by its TS-1 to TS-7 (`f7d788a` … `fcb18a3`), and its
smoke rows CM51-1 to CM51-9 are owner-marked pass 2026-12-16. Nothing in CM-51's code moved since.

## Legend

| Mark | Meaning |
|---|---|
| `U` | The unlock preview draws it. |
| `U~` | The unlock preview draws the bar, **but not the way this row says** (here: it appears without the fade). |
| `D` | On demand: a verb or settings row the player drives at will draws it (`/cm bar on`, the Window tab, `/cm debug`). |
| `K:<file>:<line>` | A headless case covers it. |
| `M:<ID>` | A smoke row checks it in game. |
| `—` | **Not covered.** A gap. |
| `n/a` | Cannot apply, with the reason. |

**Class:** **V** visible on demand, **C** combat-only (`K`/`M` at best), **G** a gap, **NA** not applicable.

## 1.3 The matrix — the fade and the lock (both clients)

| # | Row | Unlock preview | On demand | Suites | Smoke | Class |
|---|---|---|---|---|---|---|
| F1 | Window tab: three rows, defaults (on, 0.2, 0.2), sliders gray while off | n/a (settings) | `D` | `K:test_fade.lua:64` | `M:FADE-1`, `M:FADE-11` | V |
| F2 | The config registered for the folder, follows a profile switch | n/a | `D` | `K:test_fade.lua:95` | `M:FADE-1` | V |
| F3 | General page Defaults puts the Window tab back | n/a | `D` | `K:test_fade.lua:118` | `M:FADE-1` | V |
| F4 | The bar fades in on a plain show (`/cm bar on`, login, Visibility *Always*) | n/a (unlocking under *Always* makes no show) | `D` | `K:test_fade.lua:136` | `M:FADE-2`, `M:FADE-11` | V |
| F5 | The ramp ends at the resting alpha (opacity × master, hover-aware) | `U` (the unlocked bar rests there) | `D` | `K:test_fade.lua:157` | `M:FADE-7` | V |
| F6 | Secure: hides at once; a double toggle ends shown | n/a | `D` | `K:test_fade.lua:174` (via `SetEnabled`) | `M:FADE-3`, `M:FADE-4` | V |
| F7 | Fade off, or 0 s, shows at once | n/a | `D` | `K:test_fade.lua:196` | `M:FADE-5`, `M:FADE-6` | V |
| F8 | The hover poll and the apply pass leave the ramp alone | `U` (fade unless hovered on an unlocked bar) | `D` | `K:test_fade.lua:218` | `M:FADE-7` | V |
| F9 | The debug console fades both ways; its row reads the logical state | n/a | `D` | `K:test_fade.lua:247` | `M:FADE-8`, `M:FADE-11` | V |
| F10 | The library's other windows fade (copy, perf panel, icon browser, skin picker) | n/a | `D` | the library's suite | `M:FADE-9` | V |
| F11 | Combat: the driver's toggles never fade; a running fade-in finishes at combat start | n/a (combat) | n/a | the library's suite | `M:FADE-10` | C |
| **F12** | **Unlocking a bar a plain hide took away (Combat visibility *Only in combat*, or General *In combat*) fades it in** | `U` | n/a | **`—`**: `test_macrobar.lua:557` checks on-screen only, in instant kit mode | **`—`**: no FADE row unlocks; BAR-51 predates the fade | **G** |
| **F13** | **Unlocking under General *Never* fades the bar in** (standalone-windows, *Fading in and out*: every show the addon makes, a test mode included) | **`U~`**: today `applyVisibility` hands `"[combat] hide; show"` to `RegisterStateDriver` and the secure environment shows the bar at once (`modules/MacroBar.lua:530-538`, `core/MacroBarModel.lua:90`) | n/a | **`—`** (and `test_macrobar.lua:557` counts a driver as shown) | `M:BAR-51` (appears; the fade is not checked) | **G (standard)** |
| **F14** | **Re-locking hides at once** (a plain `hideBar` under *Never*; a driver under *Only in combat*), no fade-out, nothing left half-transparent | `U` | n/a | **`—`** under the fader (the secure-hide case drives `SetEnabled`, not the lock) | `M:BAR-51` (goes; the fade is not checked) | **G** |
| F15 | The skin picker's eye unlocks the bar; the picker fades in | `U` | `D` | `tests/test_skin_picker.lua` (the unlock, pre-fade) | `M:BAR-51`, `M:FADE-9` | V |
| F16 | The drag strip and wash are edit chrome, not faded with the bar | `U` | n/a | `tests/test_macrobar_chrome.lua` | `M:BAR-35` | V |
| F17 | The folded test/sim marker (v1.134.0) | n/a: no marker, no foldable window (`docs/revendor/2026-12-15-v1.134.0/03_DECISIONS.md` B3) | | | | NA |
| F18 | A locked window hides its resize grip (v1.135.0) | n/a: no resizable window of the addon's own (`docs/revendor/2026-12-16-v1.135.0/03_DECISIONS.md` B1) | | | | NA |
| R1 | Combat refusals on Force resync, Force rewrite macros and the resets read *not run* (RV-CM) | n/a (chat, combat) | n/a | `K:test_refuse_in_combat.lua:143` | `M:RVCM-1` | C |

## Totals

| Class | Rows (19, same on both clients) |
|---|---|
| **V** visible on demand or in the unlock | 12 (F1-F10, F15, F16; F5 and F8 also in the unlock) |
| **C** combat-only, covered by `K`/`M` | 2 (F11, R1) |
| **G** gap | 3 (F12, F13, F14) |
| **NA** | 2 (F17, F18) |

The three gaps are all the **unlock preview meeting the fade**: the release made every plain show fade,
and the unlock is a show the player makes on purpose to see the bar, but no case or smoke row looks at
the fade on that route, and on one route (General *Never*) the bar does not fade at all.

## Event-driven features with no scenario step

The addon ships no simulator (`CLAUDE.md:91`), so no feature has a step.

| Feature (01 § 1.1) | Why no scenario | Covered instead by |
|---|---|---|
| 1. A plain show fades the bar in | No simulator; the verbs draw it on demand | `D`, `K`, FADE-2 |
| 2. Unlocking fades the bar in | The unlock is itself the preview; a scenario would only press it | F12-F14: 03's TS-1 to TS-3 |
| 3. Off, Never or a re-lock hides at once | On demand | `K`, FADE-3, 03's TS-2 for the lock |
| 4. A fight finishes a fade-in; the driver never fades | Combat-only: a simulation refuses combat (preview-mode, the simulator's refusals) | the library's suite, FADE-10 |
| 5. The library's windows fade | Library-owned surfaces, on demand | FADE-8, FADE-9 |
| 6. *Not run* refusals | Combat-only | `K`, RVCM-1 |

## 1.6 The standards check (v2.134.0)

| Rule | Where it bites here | Verdict |
|---|---|---|
| preview-mode, test-mode bullet, *Exception* (options-ui-§15, `lockIsPreview`) | The unlocked bar is the test mode | **Compliant**, unchanged; no state word on the lock verbs (anti-pattern #80) |
| preview-mode, *Placement outranks a visibility rule* (v2.129.0) | Unlocking shows out of combat over any visibility | **Compliant** (`test_macrobar.lua:519`, `:557`; BAR-51) |
| standalone-windows, *Fading in and out*, **What fades** ("every show and every hide the addon makes: … a visibility rule, a test or sim mode") and **Through the library's fader** | The unlock under General *Never* (F13) shows the bar through a state driver the addon registers out of combat, so the test mode's own show never fades; the same hand-off shows the bar unfaded at login or on a settings change under *Only out of combat* | **Not compliant on the preview route** (anti-pattern #134, "a … HUD display shown … other than through the fader"): 03's **TS-1**, P1. FF-2's recorded decision covers the driver's **combat** toggles only, which stay correct |
| standalone-windows, *Fading in and out*, **A secure or protected frame fades in only** | Re-locking and Never hide at once | **Compliant** (`K:test_fade.lua:174`, FADE-3); not pinned on the lock route (F14, 03's TS-2) |
| standalone-windows, *Fading in and out*, **A display with an opacity setting states its resting alpha** | `spec.alpha = targetAlpha` | **Compliant** (`K:test_fade.lua:157`) |
| standalone-windows, *Fading in and out*, **A toggle reads the logical state** | `/cm bar` and the Master-controls rows read `macroBar.enabled`, not `IsShown` | **Compliant** |
| standalone-windows, *Fading in and out*, **A drag affordance that ignores its parent's alpha** | The strip is edit chrome | **Compliant** (BAR-35) |
| standalone-windows, *Fading in and out*, **Testing** (a live-mode case per routed toggle) | `test_fade.lua` drives `SetEnabled`; the lock is a routed toggle with no live-mode case | SHOULD; 03's **TS-2** |
| options-ui-§24 (the Window tab) | General → Window | **Compliant** (`K:test_fade.lua:64`, FADE-1) |
| standalone-windows, *Locking* (anti-pattern #135) | No resizable window of the addon's own | n/a (F18) |
| preview-mode, the folded marker (v2.132.0/v1.134.0) | No marker, no fold | n/a (F17) |
| preview-mode, the simulator (MAY) | None shipped | n/a |
| preview-mode, *Sample characters* rules 1 to 6 (anti-pattern #128) | No person drawn; `tests/test_sample_names.lua` | **Compliant** |
| preview-mode, *Kept current at every release*, **Coverage** | The fade is "a display element the release changes that the preview draws": the unlocked bar now appears by a fade | Gaps F12-F14 (03 TS-1 to TS-4); the release's `## Preview and simulation data` owes an answer naming this bundle and its Phase 2 commits |
| preview-mode, *Kept current at every release*, **Currency** | No game-content id in the fade or the lock; CM51-8 (tree order) now passes | **Compliant** |
| preview-mode, *Kept current at every release*, **Fidelity** | The unlock still drives `MB.SetLocked` → `ApplyLock` → `applyVisibility`; no removed option | **Compliant** |
| slash-commands-§8 (the lock verbs) | `/cm lock`, `/cm unlock` onto the one handler | **Compliant**, unchanged |
| launcher-§2, skinning (the picker's eye) | The *Locked* entry and the eye drive the same lock | **Compliant**, unchanged |
| events-frames-taint | No fade on a secure frame in combat; the fader refuses it | **Compliant**; TS-1's fix must call `showBar` only out of combat (it does nothing in combat anyway) |
| localization | No new strings this release on a preview surface (the Window tab's words are the library's) | **Compliant** |
| savedvariables | `general.fade*` are profile rows by rule (options-ui-§24); no session store added | **Compliant** |
| testing-§12 (a test that cannot fail) | `test_macrobar.lua:557`'s `shownOutOfCombat` counts any driver whose tail is `; show` as on screen, so it passes whether or not the bar faded | Not a defect for what it claims; TS-1's case must read the fader, not that helper |
| testing-§5 (inventory and badge) | New cases move `docs/test-cases.md` and the `[Tests]` badge | Owed in Phase 2 |
| documentation-§3 (Documentation map) | `docs/test-sim/` registered once in `docs/ARCHITECTURE.md` | **Compliant** |
| library-stack (a consumed major is declared) | `CLAUDE.md:91` still lists `Role` among the majors shipped unused while `core/SpecHelper.lua:207` reads `Role.Groups()` | Doc drift, carried side finding S-2 (2026-12-14) |
| automated-tests-§5 | Where the release answer is recorded | This bundle is evidence for it; it writes no `ANALYSIS.md` |
