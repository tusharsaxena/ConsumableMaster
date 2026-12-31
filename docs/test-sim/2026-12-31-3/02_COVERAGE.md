# Test and sim mode re-look 2026-12-31, third — 02 Coverage (Ka0s Consumable Master)

No row is new and none changed. The matrix in `docs/test-sim/2026-12-31-2/02_COVERAGE.md` stands as
written, carried forward and not checked again row by row: the code it covers has not changed since.
There is no test-mode data set and no simulator, so there are no `T` or `S` columns, and Retail and
WoW Forever agree on every row.

## Totals

There is no new gap. The only open `—` is C-b (a flyout with more candidates than *Max entries*), which
the owner has ruled on (03).

**Event-driven features with no scenario step.** The addon ships no simulator, so none has a step, and
none was added since the last bundle.

## The standards check

The standard is the commit the last bundle was checked against, and no preview code moved, so its findings
stand.

| Rule | Finding |
|---|---|
| preview-mode, the test-mode *Exception* | Compliant, unchanged |
| preview-mode, *Placement outranks a visibility rule out of combat* (anti-pattern #80) | Compliant, unchanged |
| preview-mode, the marker and the strip (anti-patterns #97, #118) | Not owed under the exception |
| preview-mode, *The skin picker enters this mode* | Compliant, unchanged |
| preview-mode, the simulator and the sample characters | Not applicable |
| preview-mode, *Kept current at every release* | **Coverage:** nothing the preview draws was added or changed. **Currency:** the preview names no game content. **Fidelity:** the unlock route is unchanged and its cases pass |
| automated-tests-§5 | Across this release's re-looks the answer stays **Refreshed**: `docs/test-sim/2026-12-31/` holds the refresh, and this bundle adds nothing to it |
