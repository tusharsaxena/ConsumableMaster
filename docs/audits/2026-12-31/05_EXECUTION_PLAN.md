# 05. Execution plan: Ka0s Consumable Master (2026-12-31)

Each row is one commit whose subject starts with its ID. After each, the gate is `lua tests/run.lua` and
`ka0s-bounded luacheck .`, both clean.

| Row | ID | Work | Depends on | Done when |
|---|---|---|---|---|
| 1 | CM-114 | Add the `options-ui-§29` register row and the paragraph in `docs/performance.md` | the owner's answer | The register names the five raised ceilings and `docs/performance.md` gives their old and new figures |
| 2 | CM-106 | Move hub detail into topic docs | deferred: the owner said "not now" | `docs/ARCHITECTURE.md` is near 400 lines |
| 3 | CM-95 | Record a release run | 1 | The chain's release step writes it |

None of these blocks a release: every one is Low or Info. There is no in-game check to make for them.
