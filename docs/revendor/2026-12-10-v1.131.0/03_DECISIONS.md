# 03 Decisions

Decided by the run lead on the owner's behalf (no interview possible): the run brief for PF-RV-CM adopts nothing beyond
what the run needs (the PF-LK-01/02/04 delta) and records every other candidate as declined. No GitHub writes this run, so
the would-be issue is listed here and in the run's report.

| Candidate | Outcome | Reason | Would-be issue |
|---|---|---|---|
| A1 skin picker close default | delivered | Class A; pinned by a host test in the re-vendor commit | none |
| A2 Perf `(no bucket fired)` | delivered | Class A | none |
| B1 TooltipBlock `perfParent` | never (declined) | This addon builds no TooltipBlock; its tooltips go through the Tooltip major, and the perf delta of this run does not touch them | `state:will-not-do`, `severity:low`: "Adopt TooltipBlock (perfParent, LibKa0s v1.131.0)", evidence `docs/api/TooltipBlock/version-3-docs.md`, CLAUDE.md's unused-majors list |
