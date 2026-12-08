# 05 — Execution plan: Ka0s Consumable Master (2026-12-08)

The plan is ordered by impact first, then by dependency. Each step names its deviation IDs. Figures match `02_DEVIATIONS.md`:
- 11 roots (1 Medium, 7 Low, 3 Info);
- 12 entries including the one dependent;
- 6 root MUST failures, 7 including dependents.

**Gate after every step:** `ka0s-bounded luacheck .`, plus both kit profiles of `ka0s-bounded lua tests/run.lua`, all green. That is the commit gate (testing-§4).

| # | Step | IDs | Grade | Depends on | Done when |
|---|---|---|---|---|---|
| 1 | Pin the gap first. Teach the timer mock to count arms and cancels (or request it from the LibKa0s testkit if the mock is kit-owned). Add the step-4 timer census to `tests/test_disabled.lua`. It must go **red** against today's code. | CM-102.1 | Low | — | A red test names the `NOTICE_RETRY` retry and the other three arms. |
| 2 | Add `KCM.After` with a cancel-all in `standDown`. Migrate `core/SkinSetup.lua:644`, `core/ConsumableMaster.lua:793`, `core/ConsumableMaster.lua:363` and `core/SeedProbe.lua:67`. Rewrite the `core/LifecycleSetup.lua:92-96` comment. | CM-102 | **Medium** | 1 | Step 1's test is green, and so are both suites. |
| 3 | Complete the conformance suite: `T_on`/`F_on`, per-event reach through `__fireUnconditional`, a full `NS.COMMANDS` walk with the `skin` refusal, and the perf-hold line. | CM-104 | Low | 1 | Each new assertion has a `-- red under:` comment and was seen to fail once. |
| 4 | Owner ruling on the probe store: move it to `db.global.probe` with a load-pass migration, or re-ratify the register row citing `slash-commands-§2`. | CM-103 | Low | — | Either `ConsumableMasterProbeDB` is gone from the TOC (after a one-release overlap), or the row cites `slash-commands-§2` with an owner date. |
| 5 | Publish `NS.SCHEMA_VERSION`. Drop or justify the `or 1` floor. Optionally move to a `STEPS` table. | CM-108 | Low | — | `grep -rn 'SCHEMA_VERSION' core` hits, and the migration tests are green. |
| 6 | Spill `## Module Map` into `docs/module-map.md`, then `## Skins` into a Tier 3 `docs/skins.md`, registered in the map. | CM-105, CM-106 | Low | — | No mandated hub section is over ~60 lines, and the hub is under ~400. |
| 7 | Add the *Not applicable* rows for `known-limitations.md` and `taint.md`. Write and register `docs/forever-probes.md` for the subclass probe at `docs/forever-quirks.md:323`, or record its answer. | CM-107 | Low | 6 (same file) | Every Tier 2 trigger has a row. |
| 8 | Spell out the 11 bare `§N` continuations. | CM-75 | Low | — | The `03_EVIDENCE.md` command gives 0 outside the vendored blocks. |
| 9 | **Collate the adoption declines in documentation, not issues** (owner instruction). Create `docs/adoption-declines.md` (Tier 3), seeded from `02_DEVIATIONS.md` D-1 to D-6, and register it in the Addon-specific table. File no new issues for declines. Existing closed issues #41, #31, #30, #28 and #26 stay as history, linked from the rows. | (declines; untallied) | — | 6 (same file) | The doc exists, is in the map, and each row has a *Review status* cell left for the owner. |
| 10 | Triage issue #50 (perf ceilings). | CM-109 | Info | — | #50 is labeled with a decision. |
| 11 | At the next release: a recorded run (`run-automated-tests.sh`, all four suites), dispositions for the four newly banded files, and the release gate evaluated by `/dev-copilot:bump-version`. | CM-95 | Info | 2–10 | `RESULTS.md` regenerated at the release sha. |
| — | Leave `KCM.DebugQuiet` as it is until the library's change gates cover the "(after N unchanged passes)" suffix. | CM-101 | Info | — | — |

**Not in scope.** These are accepted, and nothing in this plan touches them:
- the register rows `localization-§4`, `compat` and `options-ui-§1`;
- the whole-folder LibKa0s payload;
- the line-ending pin;
- the TOC.
