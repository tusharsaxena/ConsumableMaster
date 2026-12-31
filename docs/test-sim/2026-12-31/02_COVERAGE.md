# Test and sim mode re-look 2026-12-31 — 02 Coverage (Ka0s Consumable Master)

Marks: `U` the unlock preview, `U*` the unlock preview only when the player's bags produce the state,
`K:<file>:<line>` a headless case, `M:<ID>` a smoke row, `—` not covered. There is no test-mode data set
and no simulator, so there are no `T` or `S` columns. Retail and WoW Forever agree on every row. The
table is as found, before Phase 2; line numbers are at `abe1b32`.

| # | Row | Preview | Suite | Smoke |
|---|---|---|---|---|
| N-a | The count's size, anchor point and offsets, on a slot | U* | K:test_macrobar_count:98, :113, :143, :154 | M:BAR-55 |
| N-b | The same on a flyout entry | U* | K:test_macrobar_count:98 | M:BAR-55 |
| N-c | The count at 32 px, and on a 16 px button | U* | K:test_macrobar_count:169 (the bound only) | **—** |
| E-a | An empty slot's icon at a middle opacity | U* | K:test_macrobar_count:197 (a slot drawn by hand) | M:BAR-56 |
| E-b | The same on the built bar, unlocked | U* | **—** | **—** |
| E-c | An empty slot at 10%, still found under the wash | U* | K:test_macrobar_count:253 (the bound only) | **—** |
| E-d | An AIO slot moves as a fight starts and ends | n/a: combat only | **—** for `MB.RefreshEmpty` itself; its two ends are K:test_macrobar_count:226, :242 | M:BAR-56 |
| A-a | The flyout arrow, four sides, every skin | U | K:test_macrobar_flyout:139 | M:BAR-54 |
| C-a | Live-data slot states: stack counts, cooldown swipes, the flyout | U* | K:test_macrobar_display, test_macrobar_flyout | M:BAR-14, BAR-19 to BAR-21 |
| C-b | A flyout with more candidates than *Max entries* | — | K:test_macrobar_flyout | — |

## Totals

| | Before | After Phase 2 |
|---|---|---|
| Rows | 10 | 10 |
| Visible on demand (`U`) | 1 | 1 |
| Visible from live data (`U*`) | 7 | 7 |
| By a suite only | 1 (C-b, ruled) | 1 |
| `n/a` in the preview | 1 (E-d) | 1 |
| Rows with an open `—` under Suite or Smoke | 5 | 1 (C-b, ruled) |

**Event-driven features with no scenario step.** E-d has none, because the addon ships no simulator and a
fight is the one state its preview cannot show.

## The standards check

| Rule | Finding |
|---|---|
| preview-mode, the test-mode *Exception* | Compliant, unchanged |
| preview-mode, *Placement outranks a visibility rule out of combat* (anti-pattern #80) | Compliant. *Empty button opacity* stops at 10%, and only the icon fades, so a slot can always be found and placed |
| preview-mode, *A display fades in and out* (anti-pattern #134) | Compliant, unchanged. The empty-button fade is an icon's opacity, not a show or a hide |
| preview-mode, the marker and the strip (anti-patterns #97, #118) | Not owed under the exception |
| preview-mode, *MUST NOT hand an invented game-content id to the client* | Compliant: there are no sample ids |
| preview-mode, the simulator and the sample characters | Not applicable |
| preview-mode, *Kept current at every release* | **Coverage:** the new settings draw on the unlocked bar; the pins for that were missing (03, TS-1 and TS-2). **Currency:** the preview names no game content. **Fidelity:** the unlock still drives the current lock and visibility route |
| automated-tests-§5 | With Phase 2 landed, this bundle supports the answer **Refreshed** |
