# Test and sim mode re-look 2026-12-30 — 03 Fix list (Ka0s Consumable Master)

Nothing to fix.

No change since `docs/test-sim/2026-12-26/` reaches the macro bar's preview, so there is no new P1, P2
or P3 row. No code, suite, smoke row or doc changed, and there is no `04_PLAN.md`.

## Left for later

| Row here | First listed as | Priority | What | Why it is not done here |
|---|---|---|---|---|
| TS-1 | `SIM:2026-12-09:TS-2` | P2 | Stack counts, cooldown swipes, the flyout and a flyout over its *Max entries* show on the unlocked bar only when the player's bags produce them (02, C-a and C-b) | Closing it changes what the addon draws, so it is the owner's to rule |

**Recommendation: leave it as it is.** The bar's buttons are secure and each one's macro is fixed when it
is made. A sample icon on one would show one item and use another. A separate bar of sample buttons
would avoid that, but it is a second drawing path to keep in step. Placing the bar needs the slots, and
those always show. The 2026-12-09 bundle declined it for the same reasons, and nothing has changed since.

## Side findings (reported, left alone)

- The 2026-12-14 side finding S-1 is still there: with no talent reading kept, `currentTree` reads
  `Role.Groups()` in combat on WoW Forever (`core/SpecHelper.lua:205`). It is a code question, not a
  preview one.

## Upstream items

None.
