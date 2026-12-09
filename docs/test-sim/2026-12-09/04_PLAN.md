# Test and sim mode re-look 2026-12-09 — 04 Plan

Phase 2b of `/dev-copilot:wow-test-sim-mode-data`, run on the existing branch
`feat/2026-12-09-addon-polish` (the run's branch takes precedence over `feat/<date>-test-sim`).
Files 01 to 03 are frozen from this approval on; only the ledger below moves.

## Approval

**Decision: approve.** Approved on the owner's behalf by the run lead, under the owner ruling in
`Ka0sAddonsCommonTasks/docs/2026-12-09-ADDON_POLISH/00_PLAN.md`. Judged against `01_INVENTORY.md`,
`02_COVERAGE.md` and `03_FIX_LIST.md` in this folder and the live code. The fix list is not changed by
this approval.

## Open decisions, answered

| Decision | Answer | Why |
|---|---|---|
| D-1, TS-1's option | **(a)**: unlocking shows the bar out of combat; the in-combat half stays the player's | Every reading of the `lockIsPreview` exception (options-ui-§15, preview-mode) wants the display seen while it is unlocked, and skinning-§10's picker eye means nothing over a hidden bar. Option (b) leaves the eye lit over nothing; option (c) leaves the defect in place. The standard gap is already filed in `Ka0sAddonsCommonTasks/docs/2026-12-09-ADDON_POLISH/plan-data/gaps/ConsumableMaster.md`. |
| D-2, a faded bar while unlocked (row 43) | **Leave it** | The strip shows and the bar draws on hover, so it can be placed; BAR-35 is signed off, and folding *Fade unless hovered* into TS-1 would change a look the owner signed. |
| D-3, which rows to take now | **Take TS-1, TS-3, TS-4, TS-5, TS-6, TS-7, TS-8; decline TS-2** | As recommended; TS-2's reason below. |
| Smoke IDs | BAR-51 (TS-1), BAR-52 (TS-5), BAR-53 (TS-7), FOREVER-27 (TS-6) | The next free IDs in `docs/smoke-tests.md`'s two ranges. |

## Claude's calls

- **TS-1's in-combat branch.** `MB.ApplyLock` re-runs `applyVisibility` only out of combat; in combat it
  parks the work with the existing `holdUpdate`, because a state-driver change is protected. The lock
  toggle itself (mouse, wash, strip) still applies at once, as before.
- **TS-1's `/cm unlock` line** stays as it is, now true.
- **TS-3** goes in `tests/test_macrobar_display.lua` beside the two restricted-cooldown cases.
- **TS-4** goes in `tests/test_macrobar_chrome.lua`, not `tests/test_macrobar.lua` as 03 named: the
  recording button fixture (`styleButton`) and the other label cases live there, and a copy would drift.

## Rows left for later

| ID | Why |
|---|---|
| TS-2 | **Declined, by design.** Placeholder icons on a secure button would show one thing and use another on click, and a separate non-secure mock bar would be a second render path (preview-mode's SHOULD on the same render path). The live bar is the preview the exception accepts, and each live-data state has a headless case and a signed smoke row. Not worth its cost. |

## Ledger

| ID | Status | Commit |
|---|---|---|
| TS-1 | done | 4747f24 |
| TS-3 | done | fa9f70b |
| TS-4 | done | 3ef0173 |
| TS-5 | done | 6de314e |
| TS-6 | done | 6de314e |
| TS-7 | done | 6de314e |
| TS-8 | done | (this commit) |

## Result

Gate after the last fix, both client profiles: `luacheck .` 0 warnings / 0 errors in 170 files;
`lua tests/run.lua` 1682 passed, 0 failed, 1 skipped (1683 total), the same under
`KA0S_KIT_CLIENT=forever`. Baseline before Phase 2b: 1676 passed, 1 skipped (1677 total) on both.
Six cases added (TS-1 three, TS-3 two, TS-4 one); `docs/test-cases.md` and the `[Tests]` badge read
1682/1682.

Matrix totals (02's classes, 55 rows, Retail and Forever alike):

| Class | Before | After | Moved |
|---|---|---|---|
| **V** visible on demand | 25 | 29 | rows 40, 41, 42, 45: the unlock preview draws them (TS-1), K and M:BAR-51 |
| **L** visible only from live data | 13 | 14 | row 25: M:BAR-53 (TS-7) |
| **K** headless only | 2 | 2 | |
| **C** combat-only | 7 | 8 | row 48: a case with the kit's secrets (TS-3) |
| **G** gap | 6 | 0 | |
| **NA** | 2 | 2 | |

Also: row 14 gains K (TS-4), row 27 gains M:BAR-52 (TS-5), row 55 gains M:FOREVER-27 (TS-6).

**Smoke rows owed** (Results blank): BAR-51, BAR-52, BAR-53, FOREVER-27. PANEL-8 and COMBAT-12 keep
their sign-off with an amendment note (their hiding expectations now hold on a locked bar).

**Side findings left alone:** none from the fix list. Noticed in passing: `docs/settings-rework/` is
not named in `docs/ARCHITECTURE.md`'s Documentation map, filed as a side-finding row in
`Ka0sAddonsCommonTasks/docs/2026-12-09-ADDON_POLISH/plan-data/side-findings/ConsumableMaster.md`.

**Upstream items:** none. **Standard gap:** the visibility-against-unlock question, already filed in
`Ka0sAddonsCommonTasks/docs/2026-12-09-ADDON_POLISH/plan-data/gaps/ConsumableMaster.md`.

The next `/dev-copilot:bump-version` asks Step 1b's preview and simulation question; this bundle and
its TS commits are the evidence for a *Refreshed* answer.
