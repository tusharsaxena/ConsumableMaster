# 03 Decisions

Decided by the run lead on the owner's behalf (no interview): the RV-CM brief in Ka0sAddonsCommonTasks `docs/2026-12-13-ISSUE_BATCH/` adopts LibKa0s#138 wherever test or sim draws the player, fixes this repo's open LibKa0s#135 rows, and records every other candidate as declined. No GitHub writes this run, so each would-be issue is listed here and in the run's report.

| Candidate | Outcome | Reason | Would-be issue |
|---|---|---|---|
| A1 Lock frame sentence | delivered | Class A; smoke PANEL-33 amended, RVCM-2 added | none |
| A2 Perf `client:` line | delivered | Class A | none |
| A3 kit revision 75 | delivered | Class A | none |
| B1 sample "you" (#138) | nothing to adopt | No test or sim path draws the player (02_CANDIDATES B1 grep) | none |
| B2 `W.Fold` / minimize mark | never (declined) | No titled window with `HeaderButtons` here | `state:will-not-do`, `severity:low`: "Adopt W.Fold (LibKa0s v1.132.0)" |
| B3 `W.FramePick` | never (declined) | The macro bar has no anchor-to-frame setting | `state:will-not-do`, `severity:low`: "Adopt W.FramePick (LibKa0s v1.132.0)" |
| B4 `muted` tabs | never (declined) | No tab maps to a switched-off section | `state:will-not-do`, `severity:low`: "Adopt muted tabs (LibKa0s v1.132.0)" |
| B5 SkinEUI `borderInset` | never (declined) | No host-painted checkbox | `state:will-not-do`, `severity:low`: "Adopt SkinEUI borderInset (LibKa0s v1.132.0)" |

## LibKa0s#135 rows naming this addon

| Row | State at HEAD | Outcome |
|---|---|---|
| ConsumableMaster RV130-1 (To address): Force resync, Force rewrite macros and both resets print "deferred until regen" in combat, but nothing runs at regen | open (`settings/General.lua:74`, `core/SlashCommands.lua:52`) | fixed in the second RV-CM commit: the line reads `in combat — <act> not run.`; the `core/ConsumableMaster.lua` comment, `tests/test_slash.lua`, `tests/test_locale.lua`, `tests/test_refuse_in_combat.lua` (a new red-first case for both Maintenance buttons), README troubleshooting, `docs/slash-dispatch.md` and smoke PANEL-11/PANEL-14 follow; RVCM-1 checks it in game |
| ConsumableMaster SD-1 (Reviewed, not needed): `P._ResetState` has no caller | n/a | left alone, as the issue rules |

The issue's fix text is `"<act> not run."`. The `in combat — ` lead is kept so the line still says why; only the false promise is replaced.
