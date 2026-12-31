# Test and sim mode re-look 2026-12-31 — 03 Fix list (Ka0s Consumable Master)

No P1 and no P2. The two settings added on 2026-12-31 draw on the unlocked bar already; what was missing
is the proof of it.

| ID | Priority | Closes | Kind | Fix | Files | Clients |
|---|---|---|---|---|---|---|
| TS-1 | P3 | E-b, E-d | suite-only | One case on a built bar: *Empty button opacity* reaches the unlocked bar's buttons, and a fight's edges move an AIO button through the real `MB.RefreshEmpty` | `tests/test_macrobar_count.lua`, `docs/test-cases.md`, the README Tests badge | both |
| TS-2 | P3 | N-c, E-b, E-c | smoke | BAR-63: both settings at their ends, on the unlocked bar | `docs/smoke-tests.md` | both |
| TS-3 | P3 | — | doc | The unlocked-bar paragraph names the two settings and this bundle | `docs/macro-bar.md` | both |

## Left for later

None that is open. `SIM:2026-12-09:TS-2` (C-a and C-b: sample counts, swipes and flyout entries when the
bags produce none) was put to the owner on 2026-12-30, and the answer on 2026-12-31 is **no**. The bar's
buttons are secure, so a sample icon on one would show one item and use another. It is not asked again
unless that changes.

## Side findings (reported, left alone)

- The 2026-12-14 side finding S-1 is still there: with no talent reading kept, `currentTree` reads
  `Role.Groups()` in combat on WoW Forever (`core/SpecHelper.lua:205`). It is a code question, not a
  preview one.

## Upstream items

None.
