# Consumable Master: debug coverage, plan (2026-12-31)

Status: closed

The owner said yes to the row on 2026-12-31. It was built in ffa5d75.

## The ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:noise:settings/MacroBarSlots.lua:slotListDebug` | yes, 2026-12-31 | the open Buttons tab logs its list once… | DIAG-53 | ffa5d75 |

## The counts, before and after

Fakes, from the script in `docs/debug-coverage/2026-12-31-2/02_COVERAGE.md`; Retail, then WoW Forever.

| | Before | After |
|---|---|---|
| Lines in a normal session | 267, 266 | 267, 266 |
| Lines in a steady state of 100 passes, the twelve paths of this bundle | 101, 101 | 1, 1 |
| Lines in the diagnostics report | 260, 271 | 260, 271 |

Three Macros tabs, not in that session, are still noisy: see the second bundle of 2026-12-31.
