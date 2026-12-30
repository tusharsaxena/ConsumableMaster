# 02. Deviations: Ka0s Consumable Master (2026-12-30)

Measured against standard **v2.153.1**. The grade is impact, not rule strength; each row still names
its MUST or SHOULD.

## Tally

| Basis | High | Medium | Low | Info | Total | MUST failures |
|---|---|---|---|---|---|---|
| **Headline: roots only** | 0 | 0 | 6 | 1 | **7** | **5** (CM-104, 110, 111, 112, 113) |
| **Including `derived from` dependents** | 0 | 0 | 6 | 1 | **7** | **5** |

There are no dependents this run, so the two rows are equal.

**Verdict: minor deviations.** Nothing filed here is a fault a player can hit.

## Open deviations

| ID | Rule | Grade | Strength | Finding | Fix direction |
|---|---|---|---|---|---|
| **CM-104** (recurring, narrowed) | `slash-commands-§7` (conformance steps 6 and 8); `testing-§12` | Low | **MUST** | `tests/test_disabled.lua` proves less than two of its steps ask. Step 6 asserts its zeros over a loop that reached no handler, then fires for reach without asserting them. Step 8 asserts no frame-show count for either click. The addon itself passes the full step 6 when measured by hand. | Assert the three zeros over the unconditional fires; count shows in "Disabled 8". |
| **CM-106** (recurring, reduced) | `documentation-§3` (hub under roughly 400 lines) | Low | SHOULD | `docs/ARCHITECTURE.md` is 484 lines, down from 827. No single section is over its spill limit. | Move the LibKa0s adoption and reorder-list detail to topic docs. |
| **CM-110** | `toc-file-§2` (exactly two SavedVariables globals); `audit-review-history` (a fired trigger ends the row) | Low | **MUST** | The TOC still declares `ConsumableMasterProbeDB`. The register row allows that for one release after the move. The move shipped in 2.0.0, and 2.1.0 and 2.2.0 have shipped since with the global still there. | Drop the declaration, the one-time move, its tests and the row. |
| **CM-111** | `automated-tests-§4`; anti-patterns #53 | Low | **MUST NOT** | Six files have been carried as accepted for three or more release runs with neither a fix nor a tracked ID. `settings/Category.lua` is also past its own 1300-line re-check, at 1340. | Peel `settings/Category.lua`; point the five test files at this ID. |
| **CM-112** | `library-stack-§8` (the catalog is the vocabulary); anti-patterns #63 | Low | **MUST** | The macro bar's flyout arrow draws Blizzard's `ChatFrameExpandArrow`, while the LibKa0s catalog has chevrons for it. | Draw the catalog's `chevron-right`, with the current texture as the fallback. |
| **CM-113** | `documentation-§3` (the documentation map names each frozen store once) | Low | **MUST** | `docs/pre-release-checklist/` exists since 2026-12-26 and the map's store list does not name it. | Add the directory to the list. |
| **CM-95** (recurring) | `automated-tests-§4`; anti-patterns #51 | Info | - | The newest test record is 21 commits behind `HEAD`. No threshold moved. The checkpoint is a release, so nothing is owed before the next one. | The next release run refreshes it. |

## Recorded deviations (accepted, not counted)

| Register row | Verdict |
|---|---|
| `localization-§4`: English tooltip text | Accepted. There is still no stable-ID substitute. |
| `compat`: `GetItemCount` at two sites | Accepted. The same two sites, and no third. |
| `options-ui-§1`: library-absent enable and disable | Accepted. |

## Observations (not deviations)

- **2.2.0 was set by an owner ruling.** `docs/pre-release-checklist/2026-12-26/03_VERSION.md` records that
  the commits read as a patch, 2.1.1, and that the owner put every addon on 2.2.0. The tag is out and the
  reason is on file.
- **Two stale comments.** `.pkgmeta:29` says the screenshots are "seven files, 4.2M"; the folder now
  tracks 64 files, 173M. `core/DebugLogSetup.lua:213` names the retired `KCM.DebugQuiet` as history.
  Neither changes the package or the code.
- **Adoption declines from 2026-12-08** (issues #26, #31, #41) are unchanged and are not deviations.

## Closed since 2026-12-08

| ID | How it closed |
|---|---|
| CM-75 | 0 bare `§N` citations in 209 live authored files. |
| CM-101 | The addon uses the library's change gate; `KCM.DebugQuiet` is gone. |
| CM-102, CM-102.1 | Every one-shot timer arms through `KCM.After` and the stand-down cancels them all. "Disabled 4b" takes the census. |
| CM-103 | The probe store is `db.global.probe`. The leftover global is `CM-110`. |
| CM-105 | `## Module Map` is 58 lines and spills to `module-map.md`. |
| CM-107 | The Conditional table answers every trigger; `docs/forever-probes.md` exists. |
| CM-108 | `KCM.SCHEMA_VERSION` is the runner's target. |
| CM-109 | Issue #50 is closed; the perf suite passes. |
