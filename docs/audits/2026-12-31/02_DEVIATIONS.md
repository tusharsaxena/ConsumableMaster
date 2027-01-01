# 02. Deviations: Ka0s Consumable Master (2026-12-31)

Measured against standard **v2.154.0**. The grade is impact, not rule strength; each row still names its MUST
or SHOULD.

## Tally

| Basis | High | Medium | Low | Info | Total | MUST failures |
|---|---|---|---|---|---|---|
| **Headline: roots only** | 0 | 0 | 2 | 1 | **3** | **1** (CM-114) |
| **Including `derived from` dependents** | 0 | 0 | 2 | 1 | **3** | **1** |

There are no dependents this run, so the two rows are equal.

**Verdict: minor deviations.** Nothing filed here is a fault a player can hit.

## Open deviations

| ID | Rule | Grade | Strength | Finding | Fix direction |
|---|---|---|---|---|---|
| **CM-114** (new) | `options-ui-§29` (a setting that needs a wider perf ceiling is a `## Documented deviations` row); `documentation-§3` | Low | **MUST** | The 2026-12-30 settings review raised the perf ceilings of three Macro Bar tabs and two chat reports. The reasons are in a comment in `tests/perf.lua`, but the register has no row, and `docs/performance.md` does not mention the change. Every check passes and no time budget moved. | Add one register row that names the raised ceilings, and a paragraph in `docs/performance.md`. |
| **CM-106** (recurring) | `documentation-§3` (hub under roughly 400 lines) | Low | SHOULD | `docs/ARCHITECTURE.md` is 490 lines, 484 at the last audit. No section that must spill is over its limit. **The owner answered "not now" on 2026-12-31**, and six more lines is not new evidence, so it is not asked again. | Move the LibKa0s adoption, reorder-list and disabled-state detail to topic docs. |
| **CM-95** (recurring) | `automated-tests-§4`; anti-patterns #51 | Info | - | The newest test record is 56 commits behind `HEAD`. The checkpoint is a release, so nothing is owed before the next one. | The next release run refreshes it. |

## Recorded deviations (accepted, not counted)

| Register row | Verdict |
|---|---|
| `localization-§4`: English tooltip text | Accepted. |
| `compat`: `GetItemCount` at two sites | Accepted. The same two sites, and no third. |
| `options-ui-§1`: library-absent enable and disable | Accepted. |

## Observations (not deviations)

- **The hub gives a stale line count.** `docs/ARCHITECTURE.md:454` and `:476` say `core/ConsumableMaster.lua` has
  1254 lines. It had 1254 at `ad2ebe9` and has 1243 since `bc0a206`. The next docs sync corrects it.
- **A fourth profile callback.** `docs/ARCHITECTURE.md:181` names three AceDB callbacks that survive a disable.
  `core/ConsumableMaster.lua:755` now registers a fourth, `OnProfileDeleted`, which only writes a trace line. It is
  setup, so it may stay; the table is one name short.
- **Adoption declines** (issues #26, #28, #30, #31, #41) are unchanged and are not deviations.

## Closed since 2026-12-30

| ID | How it closed |
|---|---|
| CM-104 | `2eb6a03`. "Disabled 6" asserts its three zeros after each event that reached a handler; "Disabled 8" counts shows. |
| CM-110 | `1b16027`. The TOC declares two globals; the move, its tests and the register row are gone. |
| CM-111 | `78a171b`. `settings/Category.lua` is 1185 lines; the five test files' watch entries carry the ID. |
| CM-112 | `0833c0d`. The flyout arrow is the catalog's `chevron-right`, with Blizzard's as the fallback only. |
| CM-113 | `3496924`. The map names every record folder. |
