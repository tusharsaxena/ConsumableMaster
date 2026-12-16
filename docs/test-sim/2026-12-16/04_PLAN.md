# Test and sim mode re-look 2026-12-16 — 04 Plan and ledger

Phase 2b of `/dev-copilot:wow-test-sim-mode-data`, executed on `feat/2026-12-16-pre-release` from the
fix list in `03_FIX_LIST.md` (committed as 6239ae8, TS2-0). Files 01 to 03 are frozen; only the ledger
below moves. Checked against standard v2.134.0 and LibKa0s v1.135.0. Clients: `retail+forever`; the
matrix's 19 rows are the same on both clients.

## Approved rows

TS-1 to TS-4, every row the fix list marks **APPROVED** (owner's instruction, as recorded in
`03_FIX_LIST.md` → *Owner approval*). Nothing is added to a test-mode data set or a simulator: the
addon has neither (the unlocked live bar is its test mode under preview-mode's Exception). The work is
the unlock's fade: one host fix in `modules/MacroBar.lua` `applyVisibility` (TS-1), two cases in
`tests/test_fade.lua`, one smoke row and docs.

## Claude's calls (carried from 03)

- No scenario names and no state words (the lock verbs take no state, anti-pattern #80).
- Smoke ID **FADE-12**; the Fade index row becomes `FADE-1 – FADE-12`. BAR-51 and FADE-2 keep their
  sign-offs (their steps and expectations are unchanged).
- Both new cases go in `tests/test_fade.lua`, beside its `build`/`live` helpers.
- TS-1 is fixed here rather than routed to `/dev-copilot:review`: a MUST on the preview's own show
  route, one guarded pre-apply in one function, red-first.

## Execution notes

- Commits are subject-prefixed `TS2-<n>` (this is the addon's second test/sim run of the release; the
  bundle's row ids stay `TS-<n>`): TS2-1 lands TS-1, and so on.
- TS-1's case was seen red in this tree before the fix (`unlocked: shown out of combat, to be placed
  (expected true, got false)`), then green on both kit profiles.
- TS-2's case: the fix list stood `bar:Hide()` in for the secure environment's out-of-combat hide,
  because the mock's `RegisterStateDriver` evaluates nothing. After TS-1 the pre-apply hides the bar
  through the fader itself, so the case asserts that hide instead of faking it. Seen red in a scratch
  copy of the tree (never this one): with TS-1's MacroBar.lua reverted, the locked hide fails; with a
  bare `bar:Show()` in the `"show"` branch, the unlock's fade-in fails.

## Left for later

- The 2026-12-09 TS-2 carry-over (live-data slot states seen only when the bags produce them),
  **DEFERRED** in 03 for the owner.
- Side findings S-1 (`GetCurrent()` reads `Groups()` in combat when nothing is kept) and S-2 (root
  `CLAUDE.md` lists `Role` as shipped unused) are left alone. S-3 (FADE-2 held only under a literal
  `show`) is closed by TS-1's fix without touching FADE-2's sign-off.

## Ledger

| ID | Priority | Fix | Status | Commit |
|---|---|---|---|---|
| TS-1 | P1 | `applyVisibility` pre-applies a driver's out-of-combat half through the fader; case: unlocking under General Never fades in | Done | 41c1cc3 |
| TS-2 | P3 | Case: unlocking a bar Only in combat hid fades it in, and re-locking hides it at once | Done | eda2c78 |
| TS-3 | P3 | Smoke row FADE-12: the unlock preview fades in (both clients) | Done | 9aade11 |
| TS-4 | P3 | Docs: macro-bar.md, testing.md, test-cases.md regenerated, README Tests badge (1731 to 1733; `docs/ARCHITECTURE.md` already maps `docs/test-sim/`) | Done | this commit |

The Commit column names the commit that landed each row; a row's own commit cannot name its own hash,
so it reads *this commit* there and the next row's commit fills in the hash.
