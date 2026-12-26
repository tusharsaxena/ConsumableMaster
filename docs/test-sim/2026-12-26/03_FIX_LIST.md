# Test and sim mode re-look 2026-12-26 — 03 Fix list (Ka0s Consumable Master)

Phase 2a of `/dev-copilot:wow-test-sim-mode-data`. No addon code changed in this stage.

**Summary: needs nothing.** No P1, P2 or P3 row. Since `2.1.0-release` the one change the preview
draws is the macro bar's icon zoom floored at 8%, which the unlocked live bar draws and which
`tests/test_macrobar_chrome.lua:129`, `:147` and smoke IRRCM-3 (owner reported pass, 2026-12-25)
already pin. The lock route and the visibility applier that 2026-12-16 TS-1 fixed are unchanged. The
addon has no test-mode data set and no simulator to regenerate: its test mode is the unlocked live bar
under preview-mode's *Exception*, and the 2026-12-09 bundle declined a placeholder bar by design.

| ID | Priority | What | Files | Effort |
|---|---|---|---|---|
| (none) | | | | |

## Side findings (reported, left alone)

- The 2026-12-16 side finding S-1 (`GetCurrent()` reads `Groups()` in combat when nothing is kept) is
  still open and still not a preview matter.

## Upstream items

None.

## Deferred carry-overs

- **2026-12-09 TS-2: live-data slot states (counts, swipes, the flyout, overflow) are seen in the
  preview only when the bags produce them.** Declined there by design (a placeholder on a secure button
  would show one thing and use another); the feature is unchanged since 2.0.0. **DEFERRED** unless the
  owner takes it.

## Rulings (2026-12-26)

Lead's judgement under the owner's go-ahead (Ka0sAddonsCommonTasks docs/2026-12-26-RELEASE/TEST_SIM_RULINGS.md): Nothing proposed; Step 1b Current, citing this bundle.
