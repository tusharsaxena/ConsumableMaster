# Test and sim mode re-look 2026-12-09 — 03 Fix list

Phase 2a of `/dev-copilot:wow-test-sim-mode-data`. Nothing here is executed until the fix list is
approved (in this bundle's `04_PLAN.md`, which Phase 2b writes). Cells refer to `02_COVERAGE.md`'s
matrix rows. Cases are named as they will read in `lua tests/run.lua --list`.

| ID | Priority | Gap | Cells closed | Fix kind | Clients |
|---|---|---|---|---|---|
| TS-1 | **P1** | The unlocked view, which is the addon's test mode, shows nothing when a stored visibility hides the bar; the picker's eye then lights over nothing, and `/cm unlock` still says "drag it" | 40, 41, 42, 45 | state (render path) + standard finding | both |
| TS-2 | P2 | Live-data slot states (counts, swipes, flyout, overflow) are seen in the preview only when the bags produce them | 22–24, 26–36 (`U*`), 31 | **recommend decline** (by design) | both |
| TS-3 | P3 | The combat cooldown paths are not driven with the kit's secret simulator; the GCD-suppress curve sees only plain numbers | 47, 48 | suite-only | Retail |
| TS-4 | P3 | Label text *Auto*'s fallback to the short name has no case | 14 | suite-only | both |
| TS-5 | P3 | No in-game row reads *Show GCD* and the completion bling | 27 | smoke | both |
| TS-6 | P3 | No WoW Forever row unlocks the bar or presses the picker's eye | 2, 44, 55 | smoke | Forever |
| TS-7 | P3 | A four-digit stack count on the smallest button is checked nowhere | 25 | smoke | both |
| TS-8 | P3 | No doc says the unlocked bar is the test mode or what it shows; `docs/test-sim/` is not in the Documentation map | (doc) | doc | both |

## P1 — wrong or unsafe

### TS-1. The unlocked view does not show a bar that visibility hides

**Evidence.** `applyVisibility` (`modules/MacroBar.lua:472-497`) decides show or hide from
`MacroBarModel.IsEnabled()` and `ResolveVisibility(p.visibility, c.combatMode)`
(`core/MacroBarModel.lua:76-92`) and never reads `c.locked`. `MB.ApplyLock` (`modules/MacroBar.lua:681`),
which the *Lock frame* row's apply calls (`settings/General.lua:330-331`), re-runs only `applyLock`.
So:

- General visibility **Never**, unlocked: the bar stays hidden (matrix row 40). `tests/test_macrobar.lua:510`
  pins exactly that, on the default unlocked bar.
- General visibility **Only in combat**, or Combat visibility **Only in combat**, unlocked out of combat:
  hidden until a pull, when it can no longer be dragged (row 41).
- The opposed pairs (`ResolveVisibility` answers `"hide"`): hidden always (row 42).
- The skin picker over any of these (row 45): `enter("picker")` unlocks (`core/SkinSetup.lua:524-536`),
  the eye lights, its tooltip says the frames are unlocked, and nothing appears.
- `/cm unlock` prints `macro bar unlocked — drag it, then /cm lock` (`core/SlashCommands.lua:987`); only
  a switched-off bar gets the honest line (`:984-985`).

**Against the standard.** Under the exception the unlocked view **is** the test mode: "unticking *Lock
frame* shows the display with its placeholder content" (options-ui-§15, *Test mode* bullet; preview-mode,
the test-mode bullet's **Exception**), and the test mode "**shows** the display without requiring an
unlock". The library's `lockIsPreview` tooltip this addon draws says "While it is unlocked the display
shows placeholder content, so it can be seen and placed" (options-ui-§15, *The unlocked view as the test
mode*). skinning-§10 enters the preview mode "so a skin is chosen while the player can see it on the
addon". In these three configurations none of that holds. A switched-off bar (row 38) and a stood-down
addon (row 39) are different: the player turned it off, and the line says so.

**The standard does not say which wins** when a player's stored visibility hides a display whose
unlocked view is its test mode. That is filed as a standard gap
(Ka0sAddonsCommonTasks `docs/2026-12-09-ADDON_POLISH/plan-data/gaps/ConsumableMaster.md`); the fix below
does not wait on it, because every reading of the exception wants the display seen while it is unlocked.

**Fix (recommended, option a): unlocking shows the bar out of combat.** `ResolveVisibility` gains a
third argument, `unlocked`; when it is true the out-of-combat half shows, and the in-combat half stays the
player's (`never` → `"[combat] hide; show"`, `inCombat`/`ONLY_IN_COMBAT` → `"show"`, the opposed pairs →
`"[combat] hide; show"`). `applyVisibility` passes `not c.locked`, and `MB.ApplyLock` re-runs
`applyVisibility` out of combat (in combat it takes the existing deferral, `holdUpdate`, because a
state-driver change is protected). A bar switched off or a stood-down addon still draws nothing. The
`/cm unlock` line stays as it is, now true. Re-locking restores the player's visibility.

- **Option b:** visibility wins; make the words honest instead (`/cm unlock` says the bar is hidden by
  visibility and how to show it, as the switched-off line does), and ratify a `preview-mode` row in
  `## Documented deviations`. Leaves the picker's eye lit over nothing.
- **Option c:** wait for the standard's ruling on the gap. Leaves the defect in place meanwhile.

**Files:** `core/MacroBarModel.lua` (`ResolveVisibility`), `modules/MacroBar.lua` (`applyVisibility`,
`MB.ApplyLock`), `tests/test_macrobar.lua`, `docs/macro-bar.md` (TS-8's paragraph), `docs/smoke-tests.md`.

**Characterization tests** (written first, red before the fix):

- `macrobar master: an unlocked bar shows out of combat whatever visibility says` — the pure truth table
  for `R(master, mode, true)` across all four masters and three modes. `-- red under:` ResolveVisibility
  ignoring its `unlocked` argument (today every hiding pair answers `"hide"` or a hiding driver).
- `macrobar master: unlocking a bar visibility hides puts it on screen, and locking hides it again` —
  frame level, through `buildMacroBar`: `visibility = "never"`, `MB.SetLocked(false)` → `barVisible ==
  true`; `MB.SetLocked(true)` → `false`. `-- red under:` `MB.ApplyLock` not re-running `applyVisibility`.
- `Skin picker preview: over a bar visibility hides, the unlock puts the bar on screen` in
  `tests/test_skin_picker.lua`. `-- red under:` the same.

**Test churn.** `tests/test_macrobar.lua:510` ("General visibility = never takes the bar off screen") runs
on the shipped, unlocked bar and goes red under the fix; it gains `macroBar.locked = true`, which is what
it means. The `:486` truth table keeps its two-argument rows (an omitted `unlocked` is locked).

**Smoke owed:** `BAR-51` (both clients): General visibility *Never*, `/cm unlock` → the bar shows with its
wash and strip; `/cm lock` → it goes. Repeat with Combat visibility *Only in combat*, out of combat; then
`/cm skin` with the bar locked under *Never* → the bar appears and the eye is lit; close → it goes. Results
blank.

## P2 — a player-visible gap

### TS-2. Live-data states are seen only when the bags produce them

**Evidence.** The preview is the live bar of secure buttons whose macro is fixed at creation
(`docs/macro-bar.md` → *Why the bar is CM-only*). A character with empty bags sees sixteen empty-state
icons: no count, no swipe, no flyout band. The flyout's truncation (row 31) needs more than *Max entries*
(12 by default) owned candidates in one category.

**Recommendation: decline, by design.** Placeholder icons on a secure button would show one thing and
use another on click, and a separate non-secure mock bar would be a second render path (preview-mode's
SHOULD on the same render path). The exception accepts the live bar as the preview. The player positions
and styles the bar against sixteen real slots, which is what placing it needs; counts, swipes and the
flyout appear the moment the bags hold anything, and each has a headless case and a signed smoke row
(rows 22–36). Recorded so the next release's re-look does not rediscover it. If taken, the cheapest form is
a `/cm debug hold`-style one-shot (options-ui-§15 allows it as a debug action), not a test mode.

## P3 — depth

### TS-3. The combat cooldown paths under the kit's secret simulator

**Evidence.** The two restricted-cooldown cases (`tests/test_macrobar_display.lua`, "restricted cooldowns
are never compared or set as numbers", "a restricted spell still reports whether it is running") use the
addon's own stand-in (`tests/wow_mock.lua:111-131`), which traps comparison and arithmetic only. No case in
the repo uses `tests/_kit/secrets.lua` (`Kit.secret`, `Kit.installSecretValue`), which also traps
concatenation, indexing, length and calls. The GCD-suppress path (`modules/MacroBarButton.lua:392-394`)
hands `durationObject:EvaluateRemainingDuration(curve)`, a secret in Retail combat, to
`SetAlphaFromBoolean`; its cases feed plain-number duration objects (row 48, `—` under 1.5's rule).

**Fix:** two suite-only cases in `tests/test_macrobar_display.lua`:

- `macrobar cooldowns: a secret curve output reaches SetAlphaFromBoolean untouched` — a duration object
  whose `EvaluateRemainingDuration` answers `Kit.secret(0.5)` under `Kit.installSecretValue()`; asserts no
  raise and that the frame received the same wrapper. `-- red under:` any Lua touch of the value (a debug
  line concatenating it, a comparison, `tonumber`).
- `macrobar cooldowns: a kit-secret start and duration never reach SetCooldown` — the restricted case
  restated with `Kit.secret` start and duration. `-- red under:` `..` or indexing on the secret, which the
  addon's stand-in lets through.

Both pass on today's code (they characterize a correct path); the `-- red under:` comment names the
regression each catches. **Case count +2:** `docs/test-cases.md` and the `[Tests]` badge move.
**Smoke:** none (COMBAT-10 already reads the swipe in combat).

### TS-4. Label text *Auto*'s fallback has no case

**Evidence.** `applyLabelText` (`modules/MacroBarButton.lua:420-441`) sets the full name, measures
`GetStringWidth()` against `buttonSize - 2` for an inside label, and falls back to the short name. No case
in `--list` names it (01 § F).

**Fix:** `macrobar label: Auto falls back to the short name only when the full one does not fit inside` in
`tests/test_macrobar.lua`: a stub FontString whose width tracks the text; inside at 36 px → short, outside →
full, Full mode → full. `-- red under:` the fallback removed, or applied to outside labels. **Case count +1.**
**Smoke:** none (BAR-13 reads the Text tab).

### TS-5. *Show GCD* in game

**Fix:** `BAR-52` (both clients): *Show GCD* off (the default), use a slot whose item is off cooldown → no
GCD swipe on the other slots and no completion sparkle; tick it → the GCD swipe shows on every slot and the
sparkle plays when a cooldown ends. Results blank. No case change.

### TS-6. The unlock preview and the eye on WoW Forever

**Fix:** `FOREVER-27` (Forever): `/cm unlock` → the gold wash and the **Consumable Master** strip with its
?, gear and X; drag the strip → the bar follows; `/cm lock`. `/cm skin` with the bar locked → the bar
unlocks and the eye is lit; press the eye → locked, dimmed; close → locked. Results blank.

### TS-7. A four-digit stack on the smallest button

**Fix:** `BAR-53` (both clients): Button size 16, a food or water stack of 1000 or more in the bags → the
count reads in full or is clipped by the client's own count font, never over a neighbor's slot. Results
blank. If it overlaps, that is a render finding for `/dev-copilot:review`, not this command's to fix.

### TS-8. The docs

**Fix:** `docs/macro-bar.md` → *The drag handle*: one paragraph saying the unlocked bar is this addon's test
mode (options-ui-§15's exemption), that it draws the live bar plus the wash and the strip, what it does
under each visibility (after TS-1), and that the skin picker's eye is the same unlock. Register
`docs/test-sim/` once in `docs/ARCHITECTURE.md` → `## Documentation map` beside the other frozen stores
(`docs/ARCHITECTURE.md:334`; documentation-§3). No smoke.

## Trade-offs

- **One data set against many states.** Not applicable: no data set, no state words. TS-2 declines adding
  either.
- **Overflow without noise.** The bar's overflow is the flyout cap; it stays `K` (TS-2), tuned to the
  default *Max entries* 12.
- **Determinism.** Nothing to seed: the preview is the live bar. The new cases are fixed inputs.
- **A scenario against a suite case.** No scenario (02, *Event-driven features with no scenario step*): every
  event is one the player causes in seconds. The secret paths go to cases (TS-3).
- **Per-client scenarios.** None. TS-6 adds the Forever smoke the shared code lacks.
- **Test churn.** TS-1 changes `tests/test_macrobar.lua:510` (adds `locked = true`); TS-3 and TS-4 add three
  cases (1677 → 1680 total, 1676 → 1679 passing), so `docs/test-cases.md` and the README `[Tests]` badge move.

## Side findings

None left alone. TS-1's chat line is part of TS-1. (Not pursued: `core/SlashCommands.lua`'s 45 `say` lines
carry no `L[...]`; whether slash output belongs in the locale table is outside this re-look.)

## Upstream items

None. The addon consumes no Sim, TestStrip or sample data, and the picker and drag strip behave as their
library contracts say; TS-1 is the host's visibility path.

## Deferred carry-overs

None: no earlier `docs/test-sim/` bundle and no release answer exist (01).

## Open decisions (recommendations)

- **D-1, TS-1's option:** **(a)**, unlocking shows the bar out of combat.
- **D-2, a faded bar while unlocked** (row 43): leave it. The strip shows, the bar draws on hover, and
  BAR-35 is signed. Folding *Fade unless hovered* into TS-1 would also change a look the owner signed.
- **D-3, which P2/P3 rows to take now:** take TS-1, TS-3, TS-4, TS-5, TS-6, TS-7, TS-8; decline TS-2 with the
  reason above.
- **Smoke IDs:** BAR-51 (TS-1), BAR-52 (TS-5), BAR-53 (TS-7), FOREVER-27 (TS-6).
