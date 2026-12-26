# ConsumableMaster: checklist, 2026-12-26

Standard v2.142.0 (WowAddonStandards master 10ff37b, clean sibling checkout at origin master). HEAD 485ee91 on master when checked; the bump's Step 2 then added c5700b4 (REL: complexity: split standDown, repaintInPlace and renderSlotList under CCN 15), the commit the release battery measured. Last tag 2.1.0-release (2026-12-17), 47 commits since. Run as `/dev-copilot:bump-version`'s Step 0b.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current default branch | pass | `master` = default; `branch.dirty` empty (the untracked `docs/pre-release-checklist/` record left out); after `git fetch`, 0 ahead / 0 behind origin/master |
| releasing-§2.B2 | Vendored LibKa0s is the newest tag | pass | `CLAUDE.md:61` v1.142.0 = newest remote tag v1.142.0 (byte-identity half rides B4) |
| releasing-§2.B3 | Standard reference current | pass | three places present (TOC `## X-Standard:` `ConsumableMaster.toc:20`, README badge, CLAUDE.md compliance section); quirks stamps 2.142.0 = current |
| releasing-§2.B4 | Four-suite battery | owed | owed — Step 2 (bump-version's battery decides both halves; commit gate not run here) |
| releasing-§2.B5 | Interface numbers current | pass | `ConsumableMaster.toc` `## Interface: 120107, 16001`, shape matches roster `retail+forever`; Retail 120107 confirmed by the owner (`interface=120107`, 00_PLAN ruling 2026-12-26); Forever 16001 = clients-§1 table; README badges Midnight 12.1.7 / Forever 1.60.1, `badges_match: true` |
| releasing-§2.B6 | Quirks catalogs current | pass | `docs/midnight-quirks.md` and `docs/forever-quirks.md` both expected, present, stamped 2.142.0 |
| releasing-§2.B7 | Dual-client load check | pass | REL-LOAD-1 `docs/smoke-tests.md:1118`: `Result: Retail: owner reported pass (2026-12-25); Forever: owner reported pass (2026-12-25)`; both cleared, dated on or after 2026-12-17 |
| releasing-§2.B8 | No smoke debt since tag | pass | 34 checks new since 2.1.0-release, `smoke.blocking` empty |
| releasing-§2.B9 | No open critical/high bug | pass | `timeout 30 gh issue list --repo tusharsaxena/ConsumableMaster --state open --label bug --label severity:critical`, then `severity:high`: both empty |
| releasing-§2.B10 | Changed schema has upgrade test | n/a | `KCM.SCHEMA_VERSION = 8` (`core/Database.lua:46`), unchanged since the tag; no migration step added (`schema.changed: false`) |
| releasing-§2.B11 | Changed hot paths have fresh capture | n/a (owner waiver) | f993890 changes the `PLAYER_REGEN_ENABLED` handler `KCM:OnRegenEnabled` (`core/ConsumableMaster.lua:927`, held work replayed a frame later); newest capture `docs/perf-analysis/20261210-120233` predates it. **Owner waived B11 for this release** (Ka0sAddonsCommonTasks `docs/2026-12-26-RELEASE/00_PLAN.md`, *Rulings*: no fresh in-game capture for ConsumableMaster) |
| releasing-§2.B12 | Version named everywhere | owed | owed — Step 4 (TOC 2.1.0 = tag version) |
| releasing-§2.B13 | No doc drift outside README | pass | report-only analysis: the earlier same-day pass at 1097c90 was clean; the commits since (70cf5d5 README only, f7d2b2c quirks stamps, e921139 the frozen `docs/test-sim/2026-12-26/` bundle, merge 485ee91) add no count, slash row, export or citation |
| releasing-§2.B14 | CurseForge page matches repo | owed | owed — after the bump (`/dev-copilot:wow-update-curseforge-project apply`); published (`## X-Curse-Project-ID: 1522944`), `docs/curseforge.json` present at HEAD |
| releasing-§2.B15 | Test and sim re-look | owed | owed — Step 1b |
| releasing-§2.B16 | README passes wow-readme check | pass | 207 lines; the earlier finding (`/cm config` unnamed) fixed by 70cf5d5: README.md:106 now names `/cm` (or `/cm config`); Usage rows Getting started 99, The macro bar 225, Stat priority 189, The Macros page 238, Poison, combo and Battle Rez macros 165, Skins and fades 225, config line 26; tests badge 1762/1762 = `docs/test-cases.md` Total |
| releasing-§2.W1 | Older smoke debt | warn | 13 older checks, all blank: SLASH-19, SLASH-20, PANEL-36, MACRO-25, PRIO-34, BAR-47, BAR-49, COMBAT-18, DIAG-34, DIAG-46, SKIN-51, POISON-15, PROBE-11 |
| releasing-§2.W2 | Open lesser bugs and enhancements | warn | bug severity:medium 0, severity:low 0; enhancement 6 (#11 zone-only items, #9 empty-slot styling, #8 cooldown/count styling, #7 per-slot keybindings, #4 Checkbox to enable, #3 Stat Weights) |
| releasing-§2.W3 | Screenshots older than the look | warn | `media/screenshots/` last 2026-12-12; visual commits since: 42054fd (icon art cropped 0.08), e14bc08 (icon browser title), 81b5f01/9673d74 (lists on ReorderPool), 6d3d0d9/a594600 (LibKa0s v1.138.0/v1.142.0 looks). Fix: `/dev-copilot:wow-screenshot-showcase` |
| releasing-§2.W4 | Nothing for players changed | pass | `pkgmeta.nothing_for_players: false` (core/, modules/, settings/, libs/LibKa0s/, README.md, TOC changed) |

### B8: checks new since 2.1.0-release (34, all cleared)

MACRO-26, IRRVCM-1 to IRRVCM-5, IRRCM-1 to IRRCM-6, FUCML-1 to FUCML-9, PLR-1 to PLR-12, REL-LOAD-1 (`why`: new since tag).

### W1: older open checks (13, all blank), by theme

- Slash SLASH-19, SLASH-20; Panel PANEL-36; Macros MACRO-25, PRIO-34, POISON-15
- Macro bar BAR-47, BAR-49; Combat COMBAT-18; Diagnostics DIAG-34, DIAG-46; Skin SKIN-51; Probe PROBE-11

### B11: files changed since 2.1.0-release (74; 55 vendored)

- core/ConsumableMaster.lua: `KCM:OnRegenEnabled` (:927) defers the held work a frame (f993890); `OnPlayerEnteringWorld` deferral (not a combat handler). Waived by the owner for this release.
- core/LifecycleSetup.lua: stand-down cancels two Stepper runs (not hot). modules/MacroBarButton.lua: `ApplyIconZoom` crop floor (style path). settings/*.lua: panel lists on ReorderPool (UI, out of combat).
- Vendored: DebugLogTiming.lua OnUpdate debug-gated (:202-209); TooltipBlock(Roles) with no host block; Stepper paused in combat.

### Commits since 2.1.0-release

47 commits; see `03_VERSION.md`.
