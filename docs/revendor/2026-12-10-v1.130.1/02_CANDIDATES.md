# 02 Candidates

Sources, never memory: `git -C ../LibKa0s log --oneline v1.130.0..v1.130.1` (base from 3a; three commits, `67f4cb8f`,
`8fbfb952`, `0fb3ee3e`), the tag's `CHANGELOG.md` v1.130.1 block, and `docs/api/testkit/version-74-docs.md` against
`version-73-docs.md`. No LibStub minor moved (01_DELTA 3c), so no `docs/api/<Major>/` document carries a new `Since`
marker in this range.

## Class A: reached the addon on the copy alone (delivered, not offered)

| Item | Evidence | Why nothing is owed |
|---|---|---|
| Kit revision 74: the runner's perf suite counts and tables scenario rows wider than five columns (KC-AT-1) | CHANGELOG v1.130.1, *The runner reads perf rows wider than five columns*; `docs/api/testkit/version-74-docs.md`, *What changed* and *What a consumer owes* | `tests/perf.lua:329` prints five columns, which "renders byte for byte as it did through revision 73". The fix arrives on the copy; this addon's count (5 scenarios) and Perf table are unchanged. Nothing pins `KIT_VERSION` 73 exactly (`tests/test_macrobar_display.lua:328` is a `>= 73` floor) |

## Class B: host change required (candidates)

None. The version-74 document states "no public member moves" and no kit suite is added, removed or renamed; no LibStub
major gained a surface.

## Class C: whole-module adoption

No major moved, so no premise of an earlier settled decline changed. The unconsumed majors (`Pool`, `Glow`, `Sim`,
`Toast`, `Charts`, `Callout`, `Role`, `WaypointArrow`, `TooltipBlock`, `ForeverDB`, `Verdict`, `Feed`, `Recipes`,
`Export`, per `CLAUDE.md`) stay settled as recorded in `docs/revendor/2026-12-09-v1.130.0/03_DECISIONS.md` and before.
Nothing is offered.
