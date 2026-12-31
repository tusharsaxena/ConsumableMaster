# Test and sim mode re-look 2026-12-31 — 04 Plan and ledger (Ka0s Consumable Master)

Phase 2b, run at once under `release` on `feat/2026-12-30-pre-release`. Files 01 to 03 are frozen.

## Claude's calls

- **No sample data and no state word.** The unlocked live bar is the preview, and the lock verbs take no
  state (anti-pattern #80).
- **One case, not one per setting.** The count reaches a slot through the same `ApplyStyle` its own cases
  drive, so only the empty-button walk needed a built bar.
- **A large count on a small button is not capped.** The player picks both sizes. BAR-63 checks that clicks
  still land on the right slot.

## Seen red

TS-1 characterizes shipped behavior, so it passes on the tree as found. It was seen to fail in a scratch
copy under three faults: `MB.RefreshEmpty` walking no button, `MB.RefreshEmpty` dropping the side it is
told, and `BB.RefreshIcon` not asking `BB.FadeEmpty`. The older cases stayed green under the first two.

## Ledger

| ID | Priority | Fix | Status | Commit |
|---|---|---|---|---|
| TS-1 | P3 | The built, unlocked bar draws *Empty button opacity*, and a fight's edges move an AIO button | Done | this commit |
| TS-2 | P3 | Smoke row BAR-63, Result blank | Done | this commit |
| TS-3 | P3 | `docs/macro-bar.md` | Done | this commit |
