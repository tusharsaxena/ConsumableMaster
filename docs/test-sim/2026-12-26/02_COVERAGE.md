# Test and sim mode re-look 2026-12-26 — 02 Coverage (Ka0s Consumable Master)

Rows are 01's 1.1 plus a re-check of the 2026-12-16 rows. Marks: `U` the unlock preview, `K:<file>:<line>`
a headless case, `M:<ID>` a smoke row, `—` not covered, `n/a` cannot apply. Both clients alike; there
is no test-mode data set and no simulator, so there are no `T` or `S` columns.

| # | Row | Unlock (R / F) | Suite | Smoke |
|---|---|---|---|---|
| Z-a | The bar's and flyout's icons at the 8% floor (a stored 0 to 7 draws at 8) | U / U | K:test_macrobar_chrome:129, :147 | M:IRRCM-3 |
| Z-b | A zoom above the floor stands; 40 is the ceiling | U / U | K:test_macrobar_chrome:129 | M:IRRCM-3 |
| L-a | The unlocked bar appears a frame after login when left unlocked | U / U | K:test_events:559 | M: the 2026-12-25 release load check (PRR3-SMOKE) |
| F-a | The unlock fades the bar in under General *Never* (2026-12-16 TS-1) | U / U | K:test_fade:247 | M:FADE-12 |
| F-b | Unlocked under *Only in combat*, re-locking hides at once (2026-12-16 TS-2) | U / U | K:test_fade:277 | M:FADE-12 |
| P-a | The skin picker's sample (`PREVIEW`) | P / P | unchanged suites | unchanged rows |

## Totals

| Class | Rows (6, same on both clients) |
|---|---|
| Visible in the unlock or a one-shot preview, pinned | 6 |
| Gap | 0 |
| `n/a` | 0 |

The 2026-12-16 totals stand for the older rows (12 visible, 2 combat-only by `K`/`M`, 2 `n/a`), with
its three gaps closed by its own Phase 2 (TS-1 to TS-4, ledger in its `04_PLAN.md`).

## Event-driven features with no scenario step

The addon ships no simulator, so no feature has a step. Nothing event-driven was added to the bar.

## The standards check

| Rule | Finding |
|---|---|
| preview-mode, test-mode *Exception* (the unlocked view is the test mode, *Lock frame* its switch, no `test` verb, the lock verbs take no state) | Compliant, unchanged. |
| preview-mode, *Placement outranks a visibility rule out of combat* (anti-pattern #80) | Compliant, unchanged (`modules/MacroBar.lua` untouched since the tag). |
| preview-mode, *A display fades in and out* (#134) | Compliant (2026-12-16 TS-1, TS-2). |
| preview-mode, the marker (#97) | Not owed: the exception's unlocked view draws the player's live buttons, no placeholder data. |
| preview-mode, *MUST NOT hand an invented game-content id to the client* | Compliant: no sample ids. |
| preview-mode, *Sample characters* | Not applicable: no sample person; `tests/test_sample_names.lua` guards it. |
| preview-mode, *Kept current at every release*: Coverage, Currency, Fidelity | Coverage: the one change the unlock draws (the zoom floor) is drawn and pinned. Currency: satisfied (no game content of its own). Fidelity: the unlock still drives the current lock route and visibility applier. **Current.** |
| automated-tests-§5 | This bundle is evidence for a *Current* answer for this addon. |
