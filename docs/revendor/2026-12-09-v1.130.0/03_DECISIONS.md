# 03 Decisions

No owner is present. The run lead's rulings for Ka0sAddonsCommonTasks `docs/2026-12-09-ADDON_POLISH/` decide each
candidate, as a demanding owner would: adopt every candidate `GAPS.md` names for this addon in a consumer list (G-22,
G-23, G-29, G-36, G-37), plus any other whose value clearly beats its cost; decline the rest with a reason here. The run
makes no GitHub writes, so a decline worth tracking is a row in that run's `plan-data/side-findings/ConsumableMaster.md`
instead of an issue. Order: fixes a live defect, closes a recorded gap, new capability; ties by smallest blast radius.

| # | Candidate | Decision | Reason |
|---|---|---|---|
| B1 | `O.RefuseInCombat` on the settings-page confirmations (G-37) | adopt | GAPS consumer list; options-ui-§2 MUST from this re-vendor (anti-pattern #132). Fixes a live defect too: *Reset category...* and *Reset all priorities* opened and accepted in combat with no refusal |
| B2 | Composer `needs` on the flyout pairs and the label font block (G-29) | adopt | GAPS consumer list; options-ui-§21's tail is the only one missing beside rows that all carry it |
| B3 | `O.PageHeader{ layout = "Flow" }` for the Empty macro icon band (G-36) | adopt | GAPS consumer list; retires the host's band bridge |
| B4 | `Kit.expose`'s secret simulator in `tests/test_macrobar_display.lua` (G-22) | adopt | GAPS consumer list (optional cleanup); two lines, test-only |
| B5 | `docs/settings-rework/` in the Documentation map's out-of-scope sentence (G-23) | adopt | GAPS consumer list; the store exists and the map does not name it |
| B6 | `O.Section(ctx, label, { parent })` | decline | Nothing to serve: no bespoke editor here draws a section heading (02 B6). Not tracked |
| B7 | The composed Test mode row's `default = false` | decline | Not applicable: no `testModePath` (02 B7). Not tracked |
| C | `Sim` 8, `Callout` 8, `WaypointArrow` 4 | decline | Settled: majors this addon does not consume and has no surface for. Not tracked |

Scope note on B1, decided with it: the global reset's `KCM_CONFIRM_RESET` is not converted. It is the popup `/cm resetall`
raises as well, and its accept runs `KCM.ResetAllToDefaults`, whose combat refusal (`core/ConsumableMaster.lua:719`) is
the slash verb's own rule, which options-ui-§2 leaves to the addon ("A slash verb that runs the same act keeps the addon's
own combat rule"). `settings/MacroBarSlots.lua:167` refuses a drag write, not a confirmation, so it is not anti-pattern
#132 either. The Force resync and Force rewrite macros buttons keep `inCombatNotice` (`settings/General.lua:72`), and the
global reset keeps its own refusal line (`core/SlashCommands.lua:52`); both say "deferred until regen" while the act is
refused. That wording is side finding RV130-1 (`plan-data/side-findings/ConsumableMaster.md`), not this candidate.
