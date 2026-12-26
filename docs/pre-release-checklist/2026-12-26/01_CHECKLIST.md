# ConsumableMaster: checklist, 2026-12-26

Standard v2.142.0 (WowAddonStandards master 10ff37b, clean sibling checkout at origin master). HEAD 521f069 (Release 2.1.1) on master, pushed. Last tag 2.1.0-release (2026-12-17), 49 commits since. Re-run of releasing-§4 step 7, after the bump and the CurseForge apply.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current default branch | pass | `master` = default; `branch.dirty` empty (the record folder left out); after `git fetch`, 0 ahead / 0 behind origin/master |
| releasing-§2.B2 | Vendored LibKa0s is the newest tag | pass | `CLAUDE.md:61` v1.142.0 = newest remote tag v1.142.0; byte-identity proved by the commit gate (B4) |
| releasing-§2.B3 | Standard reference current | pass | three places present (TOC `## X-Standard:` `ConsumableMaster.toc:20`, README badge, CLAUDE.md compliance section); quirks stamps 2.142.0 = current |
| releasing-§2.B4 | Four-suite battery | pass | **Bump:** `docs/automated-tests/20261226-114649/manifest.json` (committed in 521f069, measured c5700b4): lint pass 0/0 over 176 files, tests pass 1762/0/1, perf pass 5 scenarios 54/54 budgets, complexity pass 0 warnings, max CCN 15, blindFiles 0, crashedFiles 0. **Check:** commit gate at HEAD 521f069, through `~/.claude/dev-copilot/bin/ka0s-bounded`: `lua tests/run.lua --jobs auto` 1762 passed, 0 failed, 1 skipped; `KA0S_KIT_CLIENT=forever lua tests/run.lua --jobs auto` 1762 passed, 0 failed, 1 skipped; `luacheck .` 0 warnings / 0 errors in 176 files; `python3 -m pytest -q -p no:cacheprovider tools/seeds` 34 passed. the payload byte-identity suite `tests/test_vendor_sync.lua` (testing-§11) passes inside it (B2) |
| releasing-§2.B5 | Interface numbers current | pass | `ConsumableMaster.toc` `## Interface: 120107, 16001`, shape matches roster `retail+forever`; Retail 120107 confirmed by the owner (`interface=120107`, Ka0sAddonsCommonTasks `docs/2026-12-26-RELEASE/00_PLAN.md` *Rulings*); Forever 16001 = clients-§1 table; README badges Midnight 12.1.7 / Forever 1.60.1, `badges_match: true` |
| releasing-§2.B6 | Quirks catalogs current | pass | `docs/midnight-quirks.md` and `docs/forever-quirks.md` both expected, present, stamped 2.142.0 |
| releasing-§2.B7 | Dual-client load check | pass | REL-LOAD-1 `docs/smoke-tests.md:1118`: `Result: Retail: owner reported pass (2026-12-25); Forever: owner reported pass (2026-12-25)`; both cleared, dated on or after 2026-12-17 |
| releasing-§2.B8 | No smoke debt since tag | pass | 34 checks new since 2.1.0-release, `smoke.blocking` empty |
| releasing-§2.B9 | No open critical/high bug | pass | `timeout 30 gh issue list --repo tusharsaxena/ConsumableMaster --state open --label bug --label severity:critical`, then `severity:high`: both empty |
| releasing-§2.B10 | Changed schema has upgrade test | n/a | `KCM.SCHEMA_VERSION = 8` (`core/Database.lua:46`), unchanged since the tag; no migration step added (`schema.changed: false`) |
| releasing-§2.B11 | Changed hot paths have fresh capture | n/a (owner waiver) | f993890 changes the `PLAYER_REGEN_ENABLED` handler `KCM:OnRegenEnabled` (`core/ConsumableMaster.lua:927`, held work replayed a frame later); newest capture `docs/perf-analysis/20261210-120233` predates it. c5700b4 (since the earlier run) splits `standDown`, `repaintInPlace` and `renderSlotList` (stand-down and settings pages, behavior unchanged, not hot). **Owner waived B11 for this release** (Ka0sAddonsCommonTasks `docs/2026-12-26-RELEASE/00_PLAN.md`, *Rulings*) |
| releasing-§2.B12 | Version named everywhere | pass | `ConsumableMaster.toc:5` `## Version: 2.1.1`; README Version History top row `README.md:188` 2.1.1, 2026-12-26; `core/Namespace.lua:23` `NS.VERSION = "2.1.1"`; no version badge; `git grep '"2.1.0"'` over code, TOC and README: nothing |
| releasing-§2.B13 | No doc drift outside README | pass | report-only analysis: the earlier same-day pass at 485ee91 was clean; since then c5700b4 (local helpers, comments cite no path) and 521f069 (version 2.1.1 in `docs/slash-dispatch.md`, the battery bundle and its `docs/automated-tests/RESULTS.md` row) keep every count in step (tests 1762 = Tests badge = `docs/test-cases.md` Total); `git grep '\b2\.1\.0\b'` over live docs names no current version |
| releasing-§2.B14 | CurseForge page matches repo | pass | published (`ConsumableMaster.toc:21` `## X-Curse-Project-ID: 1522944`), `docs/curseforge.json` present at HEAD. After the bump was on master and pushed, the lead ran `/dev-copilot:wow-update-curseforge-project apply`: save PUT answered 200 with the 2.1.1 row, the public page shows 2.1.1 dated 2026-12-26, name, slug and summary match, no other managed source changed since the 2026-12-24/25 sync (Ka0sAddonsCommonTasks@0a22e4d:docs/2026-12-26-RELEASE/CF_SYNC.md:24). No browser opened by this run |
| releasing-§2.B15 | Test and sim re-look | pass | `docs/automated-tests/20261226-114649/ANALYSIS.md:96` *Preview and simulation data*, `:108` the 2026-12-26 re-look (`docs/test-sim/2026-12-26/`) found nothing to fix |
| releasing-§2.B16 | README passes wow-readme check | pass | 208 lines; the only README change since the same-day full pass is the 2.1.1 Version History row (`README.md:188`, bulleted with `<br>-`, no numbered list, no placeholder); `README.md:106` names `/cm` (or `/cm config`); Usage rows unchanged: Getting started 99, The macro bar 225, Stat priority 189, The Macros page 238, Poison, combo and Battle Rez macros 165, Skins and fades 225, config line 26 |
| releasing-§2.W1 | Older smoke debt | warn | 13 older checks, all blank: SLASH-19, SLASH-20, PANEL-36, MACRO-25, PRIO-34, BAR-47, BAR-49, COMBAT-18, DIAG-34, DIAG-46, SKIN-51, POISON-15, PROBE-11 |
| releasing-§2.W2 | Open lesser bugs and enhancements | warn | bug severity:medium 0, severity:low 0; enhancement 6 (#11 zone-only items, #9 empty-slot styling, #8 cooldown/count styling, #7 per-slot keybindings, #4 Checkbox to enable, #3 Stat Weights) |
| releasing-§2.W3 | Screenshots older than the look | warn | `media/screenshots/` last 2026-12-12; visual commits since: 42054fd (icon art cropped 0.08), e14bc08 (icon browser title), 81b5f01/9673d74 (lists on ReorderPool), 6d3d0d9/a594600 (LibKa0s v1.138.0/v1.142.0 looks). Fix: `/dev-copilot:wow-screenshot-showcase` |
| releasing-§2.W4 | Nothing for players changed | pass | `pkgmeta.nothing_for_players: false` (core/, modules/, settings/, libs/LibKa0s/, README.md, TOC changed) |

### B8: checks new since 2.1.0-release (34, all cleared)

MACRO-26, IRRVCM-1 to IRRVCM-5, IRRCM-1 to IRRCM-6, FUCML-1 to FUCML-9, PLR-1 to PLR-12, REL-LOAD-1 (`why`: new since tag).

### W1: older open checks (13, all blank), by theme

- Slash SLASH-19, SLASH-20; Panel PANEL-36; Macros MACRO-25, PRIO-34, POISON-15
- Macro bar BAR-47, BAR-49; Combat COMBAT-18; Diagnostics DIAG-34, DIAG-46; Skin SKIN-51; Probe PROBE-11

### B11: files changed since 2.1.0-release (75; 55 vendored)

- core/ConsumableMaster.lua: `KCM:OnRegenEnabled` (:927) defers the held work a frame (f993890); `OnPlayerEnteringWorld` deferral (not a combat handler). Waived by the owner for this release.
- core/LifecycleSetup.lua: stand-down cancels two Stepper runs (not hot; c5700b4 moves them to `cancelSteppedRuns`). modules/MacroBarButton.lua: `ApplyIconZoom` crop floor (style path). settings/*.lua: panel lists on ReorderPool (UI, out of combat; c5700b4 splits `repaintInPlace` and `renderSlotList`).
- Vendored: DebugLogTiming.lua OnUpdate debug-gated (:202-209); TooltipBlock(Roles) with no host block; Stepper paused in combat.

### Commits since 2.1.0-release

49 commits (62 with merges); see `03_VERSION.md`. Since the earlier same-day run: c5700b4 (complexity split) and 521f069 (Release 2.1.1).
