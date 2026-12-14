# Test and sim mode re-look 2026-12-14 — 04 Plan and ledger

Phase 2b of `/dev-copilot:wow-test-sim-mode-data`, executed on `feat/2026-12-14-test-sim` from the
fix list in `03_FIX_LIST.md` (committed as e53531c, TS-0). Files 01 to 03 are frozen; only the ledger
below moves. Checked against standard v2.132.0 and LibKa0s v1.133.0 (Sim doc version-9.3.13.7, Role
doc version-1). Clients: `retail+forever`; the focus feature exists on WoW Forever only.

## Approved rows

TS-1 to TS-7, every row the fix list marks **APPROVED** (owner's instruction, as recorded in
`03_FIX_LIST.md` → *Owner approval*). Nothing is added to a test-mode data set or a simulator: the
addon has neither (the unlocked live bar is its test mode under preview-mode's Exception), so the
work lands on the Stat Priority banner's on-demand tree view, headless cases for the combat-only
paths, smoke rows and docs.

## Claude's calls (carried from 03)

- No scenario names and no state words (the lock verbs take no state, anti-pattern #80).
- Smoke IDs **CM51-8** (TS-1) and **CM51-9** (TS-6); the CM51 index row becomes `CM51-1 – CM51-9`.
- All five new cases go in `tests/test_spectrees.lua`, beside the tree fixtures.
- Drawing the viewed tree's picks on the bar, and a `/cm debug hold` tree value, were considered and
  declined: either would rewrite the live secure `KCM_*` macros.

## Execution notes

- Every new case pins WoW Forever with `h.loader.withClient`, so it runs as Forever under both kit
  profiles. Each carries a `-- red under:` comment. They characterize shipped behavior, so each was
  seen red by mutating the named code in a scratch copy of the repo (never in this tree), and green
  here.
- TS-4 installs `issecretvalue` on `_G` only (`Kit.installSecretValue()`): the addon's chunks run in
  a per-load environment the suite cannot reach, so `Kit.installSecretType(env)` has no env to take,
  and installing it on `_G` would hand the kit's own asserts "string" for a wrapper. The case's header
  says so.

## Left for later

- The 2026-12-09 TS-2 carry-over (live-data slot states seen only when the bags produce them),
  **DEFERRED** in 03 for the owner.
- Side findings S-1 (`GetCurrent()` reads `Groups()` in combat when nothing is kept) and S-2 (root
  `CLAUDE.md` lists `Role` as shipped unused) are left alone, as 03 records.

## Ledger

| ID | Priority | Fix | Status | Commit |
|---|---|---|---|---|
| TS-1 | P2 | Smoke row CM51-8: tree order per class (Forever) | Done | f7d788a |
| TS-2 | P3 | Case: a tree move retracks a following banner; an unticked one keeps its tree | Done | 4f61ded |
| TS-3 | P3 | Cases: Stat Food ranks by the tree; a Macros tab viewing a tree key ranks by it | Done | 952f3e9 |
| TS-4 | P3 | Case: in combat with nothing kept, secret talent points never reach a comparison | Done | 278bcc4 |
| TS-5 | P3 | Case: two talent events in one fight replay once at regen | Done | c7fde68 |
| TS-6 | P3 | Smoke row CM51-9: preview another tree with Follow unticked (Forever) | Done | 7f30f6e |
| TS-7 | P3 | Docs: macro-bar.md, scope.md, testing.md (test-cases.md and the README badge moved with each case, TS-2 to TS-5, under the repo's static-badge rule: 1717 to 1722) | Done | this commit |

The Commit column names the commit that landed each row; a row's own commit cannot name its own hash,
so it reads *this commit* there and the next row's commit fills in the hash.
