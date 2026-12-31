# Test and sim mode re-look 2026-12-31, second — 02 Coverage (Ka0s Consumable Master)

Marks: `U` the unlock preview, `U*` the unlock preview only when the player's bags produce the state,
`P` the skin picker's eye, `K:<file>:<line>` a headless case, `M:<ID>` a smoke row, `—` not covered. There
is no test-mode data set and no simulator, so there are no `T` or `S` columns. Retail and WoW Forever
agree on every row.

No row is new. These are the last bundle's rows as its Phase 2 left them, and the two paths whose code
is next to this span's changes, checked again at `a1740ad`.

| # | Row | Preview | Suite | Smoke |
|---|---|---|---|---|
| N-a, N-b, N-c | The stack count's size, anchor point and offsets, on a slot and a flyout entry, to their ends | U* | K:test_macrobar_count:114, :131, :145, :155, :170 | M:BAR-55, BAR-63 |
| E-a, E-b, E-c | An empty slot's icon at a middle opacity and at 10%, on the unlocked bar | U* | K:test_macrobar_count:198, :245, :295 | M:BAR-56, BAR-63 |
| E-d | An AIO slot moves as a fight starts and ends | n/a: combat only | K:test_macrobar_count:227, :245, :284 | M:BAR-56 |
| A-a | The flyout arrow, four sides, every skin | U | K:test_macrobar_flyout | M:BAR-54 |
| C-a | Live-data slot states: stack counts, cooldown swipes, the flyout | U* | K:test_macrobar_display, test_macrobar_flyout | M:BAR-14, BAR-19 to BAR-21 |
| C-b | A flyout with more candidates than *Max entries* | — (ruled) | K:test_macrobar_flyout | — (ruled) |
| L-a | The unlock shows the bar out of combat whatever its visibility says | U | K:test_macrobar:519, :557; test_fade:301, :331 | M:FADE-12 |
| L-b | A profile switch, copy or reset re-applies the bar, and the picker's preview leaves the new profile's lock alone | U, P | K:test_profiles:338, :363, :376; test_skin_picker:448 | not looked up again |

## Totals

There is no new gap. The only open `—` is C-b, which the owner has ruled on (03).

**Event-driven features with no scenario step.** The addon ships no simulator, so none has a step, and
none was added since the last bundle.

## The standards check

| Rule | Finding |
|---|---|
| preview-mode, the test-mode *Exception* | Compliant, unchanged |
| preview-mode, *Placement outranks a visibility rule out of combat* (anti-pattern #80) | Compliant, unchanged |
| preview-mode, the marker and the strip (anti-patterns #97, #118) | Not owed under the exception |
| preview-mode, *The skin picker enters this mode* | Compliant, unchanged |
| preview-mode, the simulator and the sample characters | Not applicable |
| preview-mode, *Kept current at every release* | **Coverage:** nothing the preview draws was added or changed since the last bundle. **Currency:** the preview names no game content. **Fidelity:** the unlock still drives the current lock and visibility route |
| automated-tests-§5 | Across this release's re-looks the answer stays **Refreshed**: the 2026-12-31 bundle holds the refresh, and this one adds nothing to it |
