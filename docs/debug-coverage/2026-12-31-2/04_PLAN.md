# Consumable Master: debug coverage, plan (2026-12-31, second check)

Status: closed

The owner said yes to the row on 2026-12-31. It was built in 48cb560.

## The ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:noise:settings/Category.lua:renderMacros` | yes, 2026-12-31 | the Macros page is timed once a tab change… | DIAG-54 | 48cb560 |

## The counts, before and after

Fakes, from the script in `02_COVERAGE.md`; Retail, then WoW Forever.

| | Before | After |
|---|---|---|
| Lines in a normal session | 267, 266 | 261, 260 |
| Lines in a steady state of 100 passes | 301, 301 | 1, 1 |
| Lines in the diagnostics report | 274, 285 | 274, 285 |
