# 03 Decisions

Decided by the run's plan on the owner's behalf (`docs/2026-12-19-PERF_LOADS_WINDOWS/04_EXECUTION_PLAN.md` M4 and `M4_REVENDOR_STEP.md`; no interview). No GitHub writes this run.

| Candidate | Outcome | Reason | Would-be issue |
|---|---|---|---|
| B1 RefreshScalars | adopt: PL-R-ConsumableMaster | audit row 2 | none |
| B2 kept tabs | adopt: PL-R-ConsumableMaster | Macros tab switches over budget (01_AUDIT) | none |
| B3 Stepper, LoadingState, OpenTimer | adopt: PL-R-ConsumableMaster | performance-§13/§14 | none |
| B4 idle preload/warm | adopt: PL-R-ConsumableMaster | performance-§13 (never in the login/PEW frame) | none |
| B5 VirtualList | adopt: PL-R-ConsumableMaster | audit X-6 | none |
| B6 perf_budget helpers | adopt: PL-R-ConsumableMaster | M4 budget scenarios | none |
| B7 stepReports | adopt: PL-R-ConsumableMaster | performance-§13 report verbs | none |
| B8 SearchBox | not applicable | no search box of its own | none |
| B9 ForeverDB scheduler | not applicable | no ForeverDB read | none |
| B10 v1.136.0 ForeverDB/Verdict surfaces | deferred, out of scope for this run | no consumer in this addon | none filed |
