# 04 — Execution plan

Findings: F-001…F-006 (`01_FINDINGS.md`). Changes: C-01…C-05 (`02_PROPOSED_CHANGES.md`). No `[upstream]` finding, so there is no upstream milestone. C-04 is a re-vendor **in this repo**.

## Milestones

### M1 — Re-vendor to the sweep tag (C-04, F-004)

- **Done when:** `/dev-copilot:wow-revendor-libka0s` has landed `libs/LibKa0s/`, `tests/_kit/` and the `CLAUDE.md` provenance line in one commit; both gate profiles and lint are green; `tests/test_vendor_sync.lua` passes against the new tag; `docs/test-cases.md` and the badge match a fresh `--list`.
- **Why first:** every later change is then tested against the library it will ship with, and the TOC count in C-05 is re-derived against that tag.

| Task | Owner role | Implements | Files |
|---|---|---|---|
| M1-T1 | lib-revendorer | C-04 / F-004 | `libs/LibKa0s/**`, `tests/_kit/**`, `CLAUDE.md` (provenance line), `docs/test-cases.md`, `README.md` (badge) if the count moves |

**Checkpoint A:** a human confirms the cross-addon class 2 and 3 loops print one line and no non-icon diff for this addon.

### M2 — Runtime perf fixes (C-01, C-02; F-001, F-002)

- **Done when:** both gate profiles and lint are green; the new cases carry `-- red under:` comments and were seen red under the named mutation; `docs/test-cases.md` and the badge are regenerated in the same commit as each case change.

| Task | Owner role | Implements | Files |
|---|---|---|---|
| M2-T1 | lua-refactorer | C-01 / F-001 | `core/CoreSetup.lua`, `core/ConsumableMaster.lua`, `modules/Poison.lua`, `core/LifecycleSetup.lua`, `core/SlashDump.lua`, `tests/test_poison.lua`, `tests/test_disabled.lua`, `docs/test-cases.md`, `README.md` (badge) |
| M2-T2 | lua-refactorer | C-02 / F-002 | `core/TooltipCache.lua`, `tests/test_tooltipcache.lua`, `docs/test-cases.md`, `README.md` (badge) |

**Checkpoint B:** in-client C-01 and C-02 from `03_SMOKE_TESTS.md`, including a Retail rogue and a non-rogue.

### M3 — Perf record and counts (C-03, C-05; F-003, F-005, F-006)

- **Done when:** `lua5.1 tests/perf.lua` exits 0 under both profiles with the three-line records refilled; `run-automated-tests.sh --suite perf --no-bundle` reports `pass`; `docs/performance.md` agrees with today's figures; every C-05 row is applied.
- **After M2 on purpose:** C-02 adds a perf scenario and may move the recompute figure, so the ceilings are re-pinned once, against the final code.

| Task | Owner role | Implements | Files |
|---|---|---|---|
| M3-T1 | perf-investigator | C-03 step 1 (bisect `974ca61`'s second parent) | none (scratch only) |
| M3-T2 | perf-recorder | C-03 steps 2–3 / F-003, F-005 (perf.lua rows) | `tests/perf.lua`, `docs/performance.md` |
| M3-T3 | docs-sync | C-05 / F-005, F-006 | `modules/MacroManager.lua`, `core/ConsumableMaster.lua`, `ConsumableMaster.toc`, `CLAUDE.md` |

**Checkpoint C:** the owner rules on recovering or accepting each perf step (C-03 step 2) before M3-T2 writes numbers.

## Critical path and concurrency

- **Serialize:**
  - M1 → everything (it replaces `tests/_kit/` and can move the pass count).
  - `docs/test-cases.md` and `README.md` are touched by M1-T1, M2-T1 and M2-T2, so those three serialize.
  - `core/ConsumableMaster.lua` is touched by M2-T1 and M3-T3, so they serialize (M2-T1 first).
  - `tests/perf.lua` gains C-02's scenario in M2-T2 and is re-pinned in M3-T2, so they serialize.
- **Parallelizable:**
  - M2-T1 and M2-T2 *code* edits have disjoint source files. Only the inventory regen serializes, so run their final regen one after the other.
  - M3-T1 (scratch only) can run any time after M1.
  - M3-T3's `ConsumableMaster.toc` and `CLAUDE.md` rows are disjoint from M3-T2.

## Commit strategy (one commit per task; ID prefix per this repo's convention)

1. `RV-CM: Re-vendor LibKa0s <tag>` (M1-T1)
2. `RV-F001: Register UNIT_AURA on a unit-filter frame, Retail rogues only` (M2-T1)
3. `RV-F002: End TooltipCache's pending state for a complete, stable body` (M2-T2)
4. `RV-F003: Attribute and re-pin the offline perf ceilings` (M3-T2)
5. `RV-F005-F006: Re-derive stale category, major and kit counts` (M3-T3)

Each commit runs the four-line gate in CLAUDE.md first, under both kit profiles. No version bump, per the CLAUDE.md hard rule.
