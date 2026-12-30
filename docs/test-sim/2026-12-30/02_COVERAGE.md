# Test and sim mode re-look 2026-12-30 — 02 Coverage (Ka0s Consumable Master)

Marks: `U` the unlock preview, `U*` the unlock preview only when the player's bags produce the state,
`P` the skin picker's eye, `K:<file>:<line>` a headless case, `M:<ID>` a smoke row, `—` not covered. The
addon has no test-mode data set and no simulator, so there are no `T` or `S` columns. Retail and WoW
Forever agree on every row.

| # | Row | Preview | Suite | Smoke |
|---|---|---|---|---|
| W-a | *Tool window scale* sizes the library's windows and leaves the bar alone | n/a: a settings row about other windows, not a state of the bar | K:test_fade:94, :116, :130 | M:FADE-13, FADE-15 (blank) |
| W-b | The skin picker, at any tool scale, still unlocks the bar with its eye | P | K:test_skin_picker (the eye; no case sets a tool scale) | M:FADE-13 (the picker's size), FADE-12 (its eye) |
| F-a | The unlock fades the bar in under General *Never* | U | K:test_fade:301 | M:FADE-12 |
| F-b | Unlock and re-lock under *Only in combat* | U | K:test_fade:331 | M:FADE-12 |
| C-a | Live-data slot states: stack counts, cooldown swipes, the flyout | U* | K:test_macrobar_display, test_macrobar_flyout | M:BAR-14, BAR-19 to BAR-21 |
| C-b | A flyout with more candidates than *Max entries* (12 by default) | — | K:test_macrobar_flyout | — |

## Totals

Of these 6 rows, 3 are visible on demand (W-b, F-a, F-b), 1 only from live data (C-a), 1 by a suite only
(C-b) and 1 is `n/a` (W-a). C-a and C-b are the 2026-12-09 TS-2 gap, carried forward in 03. There is no
new gap.

**Event-driven features with no scenario step.** The addon ships no simulator, so none has a step.
Nothing event-driven was added since the last bundle; the 2026-12-09 table gives the reason for each
older one.

## The standards check

| Rule | Finding |
|---|---|
| preview-mode, the test-mode *Exception*: unlocking is the test mode, with no state word on the lock verbs | Compliant, unchanged |
| preview-mode, *Placement outranks a visibility rule out of combat* (anti-pattern #80) | Compliant, unchanged |
| preview-mode, *A display fades in and out* (anti-pattern #134) | Compliant, unchanged |
| preview-mode, the marker and the strip (anti-patterns #97, #118) | Not owed: under the exception, the unlocked view draws the player's live buttons |
| preview-mode, *MUST NOT hand an invented game-content id to the client* | Compliant: there are no sample ids |
| preview-mode, the simulator and the sample characters | Not applicable: the addon has neither |
| preview-mode, *Kept current at every release* | **Coverage:** no display element was added or changed. **Currency:** the preview names no game content of its own. **Fidelity:** the unlock still drives the current lock and visibility route. |
| automated-tests-§5 | This bundle supports the answer **Current** |
