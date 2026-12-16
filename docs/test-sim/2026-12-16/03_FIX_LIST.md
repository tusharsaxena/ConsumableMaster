# Test and sim mode re-look 2026-12-16 — 03 Fix list

Phase 2a of `/dev-copilot:wow-test-sim-mode-data`. Cells refer to `02_COVERAGE.md`'s matrix rows. Cases
are named as they will read in `lua tests/run.lua --list`. Every row closes a gap on a feature this
release changed (FF-2's fade meeting the unlock preview), so every row is APPROVED; the one row about an
older, unchanged feature is a carry-over, DEFERRED.

| ID | Priority | Gap | Cells closed | Fix kind | Clients | Decision |
|---|---|---|---|---|---|---|
| TS-1 | **P1** | Unlocking the bar under General visibility *Never* shows it through a state driver, so the test mode's own show never fades (anti-pattern #134) | F13 | standard (host: `modules/MacroBar.lua` `applyVisibility`) + suite case | both | **APPROVED** |
| TS-2 | P3 | No live-mode case drives the lock: the unlock's fade-in over a plain hide, and the re-lock's hide at once | F12, F14 (K) | suite-only | both | **APPROVED** |
| TS-3 | P3 | No smoke row unlocks the bar under the fade | F12, F13, F14 (M) | smoke | both | **APPROVED** |
| TS-4 | P3 | `docs/macro-bar.md`'s test-mode paragraph says nothing of the fade | (doc) | doc | both | **APPROVED** |

## Owner approval

The owner's instruction for this run, given in the run lead's conversation: **"update test/sim mode data
(we'll be releasing changes soon) for all addons that support it"**. Under it, the run lead's computed
task approved every P1 row and every P2/P3 row that closes a gap on a feature changed since
`2.0.0-release` (here: FF-2's fade of the macro bar, the addon's test-mode display, and the lock that
is its test mode), and deferred rows about older, unchanged features for the owner to choose later.

- **APPROVED:** TS-1, TS-2, TS-3, TS-4.
- **DEFERRED:** the 2026-12-09 TS-2 carry-over (older feature, below).

**How the instruction maps onto this addon.** Consumable Master has no test-mode data set and no
simulator: its test mode is the unlocked live bar (preview-mode's test-mode *Exception*), and the
2026-12-09 bundle declined a placeholder bar. The CM-51 feature in this release was re-looked and closed
by `docs/test-sim/2026-12-14/` (TS-1 to TS-7 landed, smoke owner-marked pass). What the release changed
on the preview itself is how the bar **appears**: every show now fades in. So the "data" this release
owes is the unlock's fade, made correct on its one unfaded route (TS-1), pinned (TS-2), checkable in game
(TS-3) and written down (TS-4). Claude's call.

## P1 — wrong or unsafe

### TS-1. The unlock under General visibility *Never* bypasses the fader

**Evidence.** `MacroBarModel.ResolveVisibility` answers `"[combat] hide; show"` for General *Never* on an
unlocked bar (`core/MacroBarModel.lua:90`), and `applyVisibility` hands every non-literal answer to
`RegisterStateDriver` (`modules/MacroBar.lua:534-535`). Locked under *Never* the bar was hidden by
`hideBar()`; unlocking registers the driver, and the secure environment shows the bar out of combat at
once. The fader is never called (`libs/LibKa0s/WidgetsFade.lua` hooks no `OnShow`), so the one show the
player makes in order to *see* the bar is the one show that does not fade. standalone-windows, *Fading in
and out*, names "a visibility rule, a test or sim mode" among the shows that fade and makes a display
shown other than through the fader anti-pattern #134. FF-2's decision that "the state driver's combat
toggles stay the secure environment's" (`f59cf00`) covers the in-combat half, which stays correct; this
is the out-of-combat show the addon itself causes. The same hand-off also shows the bar unfaded at login
or on a settings change under any visibility whose answer is a driver with an out-of-combat *show*
(*Only out of combat*, *Hide in combat*, the opposed pairs while unlocked); one fix covers both.

**Fix.** In `applyVisibility`, before `RegisterStateDriver(bar, "visibility", driver)`: when not in
combat, apply the driver's out-of-combat half through the fader first: `showBar()` where the string ends
`; show`, `hideBar()` where it ends `; hide` (a secure hide is at once, so the second changes nothing the
player sees but ends a running ramp the fader would otherwise keep). The driver then finds the bar
already in that state and keeps only the in-combat half; nothing in combat changes
(the fader refuses a secure frame in combat, and `MB.ApplyLock` already holds the re-apply to regen,
`modules/MacroBar.lua:729-733`). No secure attribute, no new state.

**Case** (in `tests/test_fade.lua`, using its `build`/`live` helpers):
`fade: unlocking the bar under General visibility Never fades it in, and the driver keeps the in-combat half`.
Live mode, `W.FadeFinish()`, `/cm lock` equivalent (`MB.SetLocked(true)`), `profile.visibility = "never"`,
`MB.Update()` → `bar:IsShown() == false`; `MB.SetLocked(false)` → `W.FadeIsFading(bar) == "in"`,
`h.mock.stateDrivers[bar].visibility == "[combat] hide; show"`; step 0.3 s → shown at the resting alpha.
`-- red under:` today's `applyVisibility` (the driver alone: not shown, not fading, in the mock as in the
client's fader). **Case count +1.** **Smoke:** TS-3's FADE-12. **Test churn:** none changed;
`test_macrobar.lua:557` still passes (the bar is shown and the driver still ends `; show`).

## P3 — depth

### TS-2. The lock as a routed toggle, under the live fader

**Evidence.** `tests/test_fade.lua`'s ramp cases drive `MB.SetEnabled`; the lock's route
(`MB.SetLocked` → `MB.ApplyLock` → `applyVisibility`) reaches the fader with no live-mode case, which
standalone-windows, *Fading in and out*, **Testing** asks of each routed toggle (SHOULD).
`tests/test_macrobar.lua:557` runs in the kit's instant mode and reads on-screen only.

**Fix.** One case in `tests/test_fade.lua`:
`fade: unlocking a bar Only in combat hid fades it in, and re-locking hides it at once`. Live mode,
`macroBar.combatMode = "ONLY_IN_COMBAT"`, locked, `MB.Update()`, then `bar:Hide()` standing in for the
secure environment's out-of-combat hide (the mock's `RegisterStateDriver` evaluates nothing; the case
says so); `MB.SetLocked(false)` → `FadeIsFading(bar) == "in"`, alpha below rest, no driver registered;
`MB.SetLocked(true)` mid-ramp → the driver `"[combat] show; hide"` registered, the bar hidden and no fade
running (`FadeIsFading(bar) == nil`); then General *Never* locked → `bar:IsShown() == false` at once.
`-- red under:` `applyVisibility`'s `"show"` branch with a bare `bar:Show()`, `hideBar` fading out a
secure frame, or (the re-lock half) a driver registered without TS-1's pre-apply, which leaves the ramp
running on a bar the driver hides. The unlock half characterizes shipped behavior and is seen red by
mutating a scratch copy, never this tree; the re-lock half lands after TS-1 and is red before it.
**Case count +1.** **Smoke:** FADE-12.

### TS-3. Smoke row FADE-12: the unlock preview under the fade

**Fix.** One row in `docs/smoke-tests.md`'s *Fade* section, both clients, **Results blank**, and the
index row's range `FADE-1 – FADE-12`:

> **FADE-12. The unlock preview fades in (both clients; docs/test-sim/2026-12-16 TS-1 to TS-3).** Window
> tab: Fade-in duration 1.0. `/cm lock`; Macro Bar → **Combat visibility** *Only in combat* → the bar
> leaves the screen. `/cm unlock` → the bar fades up over about a second, with the gold wash; the
> **Consumable Master** strip is there at once (edit chrome). `/cm lock` → the bar goes in one frame.
> Combat visibility back to *Always*, General → **Visibility** *Never* → `/cm lock` (gone), `/cm unlock` →
> the bar **fades** up the same way, and pulling a dummy still hides it in the fight; `/cm lock` → gone in
> one frame. The skin picker's eye (`/cm skin`) unlocks the same way. Repeat once on WoW Forever. No Lua
> error. *Failure:* the bar blinks in on any unlock, or stays half-transparent after a re-lock.

### TS-4. The doc says how the preview appears

**Fix.** One sentence in `docs/macro-bar.md` → *The unlocked bar is this addon's test mode*
(`:379-398`): unlocking fades the bar in through the Window tab's fade on every visibility (out of combat;
the in-combat half stays the secure driver's), and re-locking hides it at once, as a secure frame never
fades out; plus the re-look citation `docs/test-sim/2026-12-16/`. And the fade row in the same file names
TS-1's pre-apply before a driver. `docs/testing.md`'s `test_fade.lua` paragraph names the two new cases;
`docs/test-cases.md` regenerated and the README `[Tests]` badge moved (1731 → 1733 passing, 1732 → 1734
total).

## Trade-offs

- **One data set against many states.** No data set and no state word: the lock verbs take no state
  (anti-pattern #80). The states are the visibility × lock pairs the player already sets.
- **Fix TS-1 here or route it to `/dev-copilot:review`.** The command reports render bugs and leaves them.
  This one is a MUST on the preview's own show route (P1 by the command's table), the fix is a guarded
  pre-apply in one function with a red-first case, and the release is the deadline. **Taken here.**
- **Pre-apply before the driver, against a fader hook on `OnShow`.** A library hook would fade every
  driver-made show, in combat too, which the standard rules out for a secure frame. The host knows when it
  is out of combat and about to hand off; the pre-apply does exactly that. Not an upstream item.
- **A fade-out on re-lock (considered, not taken).** A secure frame fades in only; hiding at once is the
  rule.
- **Determinism.** Fixed inputs; the live fader stepped by `W.FadeStep`.
- **A scenario against a suite case.** No simulator; the unlock is itself the player-visible route.
- **Test churn.** Two cases added, none changed; `docs/test-cases.md` and the `[Tests]` badge move.

## Claude's calls (the open decisions, decided)

| Decision | Call | Why |
|---|---|---|
| TS-1's priority | **P1**, landed in Phase 2 | A MUST (standalone-windows, *Fading in and out*; anti-pattern #134) on the test mode's own show route |
| Scenario names, state words | **None** | No simulator; the lock takes no state |
| Smoke ID | **FADE-12** | The fade's own range; the index row becomes `FADE-1 – FADE-12`. BAR-51 keeps its sign-off (its steps and expectation are unchanged) |
| Where the cases go | `tests/test_fade.lua` | Its `build`/`live` helpers and the fader reads live there |

## Side findings (reported, left alone)

- **S-1 (carried from 2026-12-14).** `GetCurrent()` still reads `Role.Groups()` in combat when nothing is
  kept (`core/SpecHelper.lua:205-213`). A code question for `/dev-copilot:review`.
- **S-2 (carried from 2026-12-14).** `CLAUDE.md:91` lists `Role` among the majors shipped unused, while
  `core/SpecHelper.lua:207` reads `Role.Groups()`. A `/dev-copilot:sync-docs` item.
- **S-3.** FADE-2's "`/reload` → the bar fades in at login" holds only where visibility answers a literal
  `show`; under a driver visibility the login show is unfaded until TS-1 lands. FADE-2 keeps its sign-off
  (run under the defaults, where it held); TS-1's fix makes it true for every visibility.

## Upstream items

- **None to file.** The fader's refusal to hook a secure frame's driver-made show is the standard's
  design; the host pre-apply (TS-1) is the fix.

## Deferred carry-overs

| From | Row | Reason | Decision |
|---|---|---|---|
| `docs/test-sim/2026-12-09/` | TS-2: live-data slot states (counts, swipes, flyout, overflow) seen in the preview only when the bags produce them | Declined there by design (a placeholder on a secure button would show one thing and use another); older feature, unchanged since 2.0.0 | **DEFERRED** for the owner |
