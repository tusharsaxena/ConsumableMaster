# 05 — Final summary (written as if `03_SMOKE_TESTS.md` passed)

## Headline

This cycle made Ka0s Consumable Master cheaper to run on Retail and made its performance record true again.

- The poison macro's aura listener now asks the client for the player's own auras only, and only on a rogue. Before, it took every aura change of every unit for every class.
- The tooltip cache stops re-reading consumables it has nothing to say about.
- The offline perf runner, red since mid-November, was attributed and re-pinned on an owner decision, so the next release tag can be evaluated.
- The library was re-vendored to the collection sweep's tag, and a handful of stale counts were corrected.

## Counts

Critical fixed: 0, High fixed: 0, Medium fixed: 3 (F-001, F-002, F-003), Low fixed: 3 (F-004, F-005, F-006). None deferred.

## Changes by theme

### T1. Only the events this addon wants

- **What changed:** `UNIT_AURA` moved off the shared AceEvent frame onto a unit-filter frame for `player`, registered only for a Retail rogue, torn down with the rest on disable and reused on enable.
- **Why it mattered:** every Retail player paid a Lua dispatch for every unit's aura change all session, raids and nameplates included.
- **Findings / changes:** F-001 / C-01.
- **Files:** `core/CoreSetup.lua`, `core/ConsumableMaster.lua`, `modules/Poison.lua`, `core/LifecycleSetup.lua`, `core/SlashDump.lua`, `tests/test_poison.lua`, `tests/test_disabled.lua`, `docs/test-cases.md`, `README.md`.

### T2. A whole tooltip is final

- **What changed:** a pending tooltip entry is fetched at most once per frame. A complete (two or more lines), stable body with no recognized effect becomes final after a short window.
- **Why it mattered:** each unrecognized consumable cost about nine tooltip fetches and parses on every bag update, measured in a headless repro.
- **Findings / changes:** F-002 / C-02.
- **Files:** `core/TooltipCache.lua`, `tests/test_tooltipcache.lua`, `tests/perf.lua`, `docs/test-cases.md`, `README.md`.

### T3. A true perf record

- **What changed:** both runner steps since the last pin were attributed (`974ca61`, `8d63fe2` = POISON's sixteenth slot), decided by the owner, and re-pinned with their three-line records. `docs/performance.md` was updated to match.
- **Why it mattered:** the runner was red, the write-up was stale, and the release gate reads that suite.
- **Findings / changes:** F-003 (and F-005's `tests/perf.lua` rows) / C-03.
- **Files:** `tests/perf.lua`, `docs/performance.md`.

### T4. Re-vendor

- **What changed:** `libs/LibKa0s/` and `tests/_kit/` moved whole to the sweep tag, with the provenance line updated.
- **Why it mattered:** the collection was split across three LibKa0s releases.
- **Findings / changes:** F-004 / C-04.
- **Files:** `libs/LibKa0s/**`, `tests/_kit/**`, `CLAUDE.md`.

### T5. Counts

- **What changed:** comment and brief counts (categories, majors, kit revision) were re-derived from source.
- **Findings / changes:** F-005, F-006 / C-05.
- **Files:** `modules/MacroManager.lua`, `core/ConsumableMaster.lua`, `ConsumableMaster.toc`, `CLAUDE.md`.

## API / behavior changes

- `/cm dump events` lists the unit-filtered `UNIT_AURA` row separately from the AceEvent list.
- Retail non-rogues no longer register `UNIT_AURA` at all.
- `KCM.SafeRegisterUnitEvent` is published (internal namespace).
- No slash verbs, settings, saved-variable keys or defaults changed. No locale keys were added.

## Saved-variable / migration notes

None. No schema change.

## Deprecated-API migrations

None.

## Performance impact

To be filled from the records only:

- the `tests/perf.lua` figures after C-02/C-03, including the new discovery-pass fetch-count scenario;
- the C-01 `/cm perf` capture bundle under `docs/perf-analysis/`.

No estimate is stated here.

## Test and complexity movement

- **Before:** 1627 passed / 1 skipped / 1628 total, under both profiles.
- **After:** the new count from C-01, C-02 and any kit-owned cases from C-04. `docs/test-cases.md` and the README `[Tests]` badge moved in each of those commits.
- No `RESULTS.md` watch-list entry is expected to move (0 warnings today, max CCN 15). The next release's regeneration confirms it.

## Known follow-ups

None deferred. If C-03's investigation finds the `974ca61` step is recoverable, that recovery is its own commit before the re-pin.

## Verification evidence

- `03_SMOKE_TESTS.md` with the sign-off table filled.
- The commit range of M1–M3 on `feat/2026-12-08-collection-sweep`.

## Suggested PR description

```
ConsumableMaster: review 2026-12-08 remediation

- Re-vendor LibKa0s to the sweep tag (F-004)
- UNIT_AURA on a unit-filter frame for "player", Retail rogues only; torn down with the stand-down (F-001)
- TooltipCache: once-per-frame fetch for pending entries; a complete, stable effectless body becomes final (F-002)
- tests/perf.lua: attribute the 974ca61 and 8d63fe2 steps, re-pin both ceilings; docs/performance.md in step (F-003)
- Re-derive stale category / major / kit counts in comments and CLAUDE.md (F-005, F-006)

Gate: lua5.1 tests/run.lua (Retail + forever profiles), luacheck, pytest tools/seeds, all green; tests/perf.lua exits 0.
Review bundle: docs/reviews/2026-12-08/
```
