# 05. Execution plan: Ka0s Consumable Master (2026-12-30)

Each row is one commit whose subject starts with its ID. After each, the gate is `lua tests/run.lua` and
`ka0s-bounded luacheck .`, both clean. Regenerate `docs/test-cases.md` and the README badge when the case
count changes.

| Row | ID | Work | Depends on | Done when |
|---|---|---|---|---|
| 1 | CM-110 | Drop `ConsumableMasterProbeDB`, the one-time move, its tests, docs and register row | - | The TOC declares two globals and `git grep MigrateLegacy` finds only frozen records |
| 2 | CM-104 | Strengthen "Disabled 6" and "Disabled 8" | - | A handler that writes turns "Disabled 6" red |
| 3 | CM-111 | Move the reset popups out of `settings/Category.lua`; point five test files at `CM-111` | - | `settings/Category.lua` is under 1300 lines, and no watch-list entry past three runs lacks an ID |
| 4 | CM-112 | Draw the flyout arrow from the catalog | - | No `ChatFrameExpandArrow` except as the fallback; a smoke row is added with a blank Result |
| 5 | CM-113 | Name `docs/pre-release-checklist/` in the documentation map | - | The store list matches the tree |
| 6 | CM-106 | Move hub detail into topic docs | 1, 5 | `docs/ARCHITECTURE.md` is near 400 lines |
| 7 | CM-95 | Record a release run | 1 to 6 | The chain's release step writes it |

None of these blocks a release: every one is Low or Info.

The owner's in-game checks: row 4's arrow on both clients, and row 1's `/cm probe seed status` after an
update.
