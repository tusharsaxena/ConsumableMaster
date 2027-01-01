# ConsumableMaster: checklist, 2026-12-31

Standard v2.153.1, moment `check`, HEAD b785d10.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current branch | block | `git status --porcelain` (record left out): ` M docs/ARCHITECTURE.md`, ` M docs/performance.md`, ` M docs/smoke-tests.md`, ` M docs/testing.md`, the docs step's finished edits, held back by the red gate. After `git fetch`, `git rev-list --count HEAD..origin/master` printed 0; branch `feat/2026-12-30-pre-release` |
| releasing-§2.B2 | Vendored LibKa0s is the newest tag | pass | `CLAUDE.md:61` v1.150.0; newest remote tag v1.150.0. The byte-identity test is in the suite, which passed in the working tree (B4) |
| releasing-§2.B3 | Standard reference current | pass | TOC `## X-Standard:`, README badge and CLAUDE.md section all present; both quirks stamps 2.153.1 = current standard 2.153.1 |
| releasing-§2.B4 | Four-suite battery | block | **Battery:** `prerelease.py holds --step tests --version 2.3.0` printed "there is no release battery for 2.3.0 under docs/automated-tests/". It waits for the red gate and the open questions. **Quick gate:** not evaluated at HEAD, because the tree is dirty. Run in the working tree for information: `lua5.1 tests/run.lua --jobs auto` 1767 passed, 0 failed, 1 skipped, the same with `KA0S_KIT_CLIENT=forever`; `luacheck .` 0/0 in 176 files; `pytest tools/seeds` **1 failed, 33 passed**: `tools/seeds/test_seeds.py:716` `test_the_newest_bundle_of_each_flavor_is_fully_ruled`, on seed files unchanged since HEAD. The two plain, unsharded runs were not repeated |
| releasing-§2.B5 | Interface numbers current | pass | `ConsumableMaster.toc:1` `120107, 16001`, the shape for `retail+forever`. Retail 120107 was passed by the chain as confirmed (`retail=120107`), not by the owner; Forever 16001 matches clients-§1. README badges 12.1.7 and 1.60.1, `badges_match: true` |
| releasing-§2.B6 | Quirks catalogs current | pass | `docs/midnight-quirks.md` and `docs/forever-quirks.md` present, both stamped 2.153.1 |
| releasing-§2.B7 | Dual-client load check | block | REL-LOAD-1, `docs/smoke-tests.md:1121`, Result `:1125`: `Retail: owner reported pass (2026-12-25); Forever: owner reported pass (2026-12-25)`. Both dates are before the tag's, 2026-12-26, so neither client is recorded as loading this build |
| releasing-§2.B8 | No smoke debt since the tag | block | 3 checks new since 2.2.0-release; FADE-13 and FADE-14 cleared (2026-12-29); FADE-15 is blank (`docs/smoke-tests.md:1098`) |
| releasing-§2.B9 | No open critical or high bug | pass | `gh issue list --repo tusharsaxena/ConsumableMaster --state open --label bug` with `severity:critical`, then `severity:high`: both empty, exit 0 |
| releasing-§2.B10 | Changed schema has an upgrade test | n/a | `schema.changed: false`; `KCM.SCHEMA_VERSION = 8` (`core/Database.lua:46`) at the tag and at HEAD, no migration file changed |
| releasing-§2.B11 | Changed hot paths have a fresh capture | n/a | No hot path changed since 2.2.0-release. Authored Lua: `defaults/Profile.lua` (one default) and `settings/General.lua` (one settings row). 30 vendored files: no `OnUpdate`, event or combat handler line in the diff; see below |
| releasing-§2.B12 | Version named everywhere | owed | After the bump: `/dev-copilot:bump-version 2.3.0` |
| releasing-§2.B13 | No doc drift outside the README | block | The docs step's analysis found 7 items at HEAD, listed below: five are corrected but uncommitted, two wait for the owner (CM-113 and `DOCS:.pkgmeta:seven files, 4.2M`) |
| releasing-§2.B14 | CurseForge page matches the repo | owed | After the bump: `/dev-copilot:wow-update-curseforge-project apply`. Published (`ConsumableMaster.toc` `## X-Curse-Project-ID: 1522944`); `docs/curseforge.json` exists at HEAD |
| releasing-§2.B15 | Test and sim data re-looked at | block | The re-look was made (`docs/test-sim/2026-12-30/03_FIX_LIST.md`: nothing to fix, no open P1 row), but the release run whose `ANALYSIS.md` must record it does not exist yet (B4) |
| releasing-§2.B16 | README passes the README check | pass | `/dev-copilot:wow-readme` Steps 0 to 2 run here, read-only, because the chain stopped before its readme step: no finding. 208 lines. Usage: Getting started 99, The macro bar 225, Stat priority 189, The Macros page 238, Poison, combo and Battle Rez macros 165, Skins and fades 225, configuration line 25 (`README.md:106`), total 1166 (cap 1500); no lead, no table. Tests badge 1767/1767 = `docs/test-cases.md:2176` |
| releasing-§2.B17 | No open MUST deviation, Medium or above | pass | `docs/audits/2026-12-30/02_DEVIATIONS.md` (standard v2.153.1): 0 High, 0 Medium; the five MUST rows are all Low (W6) |
| releasing-§2.B18 | Log can explain a bug, no unsafe line | block | `docs/debug-coverage/2026-12-30/03_FIX_LIST.md`: 7 blocking rows open, DC-1 to DC-7, listed below; `prerelease.py holds --step debug` printed `holds`. No commit since closes one |
| releasing-§2.W1 | Older smoke debt | warn | 13 older checks, all blank, listed below |
| releasing-§2.W2 | Open lesser bugs and enhancements | warn | Medium bugs 0, low bugs 0, enhancements 6: #11, #9, #8, #7, #4, #3 |
| releasing-§2.W3 | Screenshots older than the look | warn | `media/screenshots/` last changed 2026-12-27; b69f023 (2026-12-28) adds the Tool window scale row to General → Window and defaults to tooltips. Small. Showcase: captured at 3479a06 (2026-12-12), 26 UI commits since. Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots. |
| releasing-§2.W4 | Nothing for players changed | pass | `pkgmeta.nothing_for_players: false`: `defaults/`, `settings/`, `libs/LibKa0s/` and `README.md` changed |
| releasing-§2.W5 | Seed lists checked on the current build | pass | `seeds.py status`: retail `CURRENT 12.1.7.71586 (2026-12-30-retail)`, forever `CURRENT 1.60.1.71619 (2026-12-30-forever)`. Eight new candidates in those bundles have no ruling yet, which is what fails the gate (B4) |
| releasing-§2.W6 | Open MUST deviations graded Low | warn | 5, all open: CM-104 (weak disabled-state test steps), CM-110 (leftover SavedVariables global), CM-111 (six files accepted three releases running), CM-112 (flyout arrow not from the icon catalog), CM-113 (record folder missing from the documentation map) |
| releasing-§2.W7 | Noisy debug output, small gaps | warn | 8 open rows in the addon (3 noise, 5 gaps) and 3 for LibKa0s, listed below. Lines, Retail / Forever: normal session 277 / 275, steady state 301 / 301, report 254 / 267 |

## B8: checks new since 2.2.0-release

- FADE-13 `docs/smoke-tests.md:1096`, cleared 2026-12-29; new since the tag
- FADE-14 `docs/smoke-tests.md:1097`, cleared 2026-12-29; new since the tag
- FADE-15 `docs/smoke-tests.md:1098`, blank; new since the tag

## B11: Lua files changed since 2.2.0-release

Why none is a hot path: the console, the skin picker and the tool windows take their scale when they are shown (`libs/LibKa0s/WidgetsToolScale.lua`); a settings row works out its default when it is hovered in the panel (`libs/LibKa0s/OptionsDefaultLine.lua`); `StepperIndex`, `TooltipBlockRoles`, `Charts`, `Verdict` and the simulator files belong to modules this addon does not use (`CLAUDE.md`). The `OnUpdate` in `OptionsSkinPicker.lua` is outside the diff.

- `defaults/Profile.lua`
- `libs/LibKa0s/CalloutSettings.lua`
- `libs/LibKa0s/Charts.lua`
- `libs/LibKa0s/ChartsHeatmap.lua`
- `libs/LibKa0s/ChartsRender.lua`
- `libs/LibKa0s/DebugLog.lua`
- `libs/LibKa0s/DebugLogWindow.lua`
- `libs/LibKa0s/ExportWindow.lua`
- `libs/LibKa0s/IconBrowser.lua`
- `libs/LibKa0s/OptionsAppearance.lua`
- `libs/LibKa0s/OptionsCompose.lua`
- `libs/LibKa0s/OptionsComposeMaster.lua`
- `libs/LibKa0s/OptionsDefaultLine.lua`
- `libs/LibKa0s/OptionsSkinPicker.lua`
- `libs/LibKa0s/OptionsWidgets.lua`
- `libs/LibKa0s/OptionsWindowTab.lua`
- `libs/LibKa0s/PerfPanel.lua`
- `libs/LibKa0s/SimPanel.lua`
- `libs/LibKa0s/SimPanelRender.lua`
- `libs/LibKa0s/StepperIndex.lua`
- `libs/LibKa0s/TooltipBlockRoles.lua`
- `libs/LibKa0s/Verdict.lua`
- `libs/LibKa0s/VerdictCollect.lua`
- `libs/LibKa0s/VerdictConstants.lua`
- `libs/LibKa0s/VerdictFacts.lua`
- `libs/LibKa0s/VerdictScore.lua`
- `libs/LibKa0s/VerdictSettings.lua`
- `libs/LibKa0s/WaypointArrowSettings.lua`
- `libs/LibKa0s/WidgetsCopyWindow.lua`
- `libs/LibKa0s/WidgetsMarker.lua`
- `libs/LibKa0s/WidgetsToolScale.lua`
- `settings/General.lua`

## B13: doc findings, lines at HEAD

- `docs/ARCHITECTURE.md:452`: `settings/Category.lua` is 1340 lines, not 1323 (corrected, uncommitted)
- `docs/ARCHITECTURE.md:465`: the 1000 to 1500 line band was last measured 2026-12-25 (corrected, uncommitted)
- `docs/performance.md:317`: no note on the ceilings raised at the v1.148.0 re-vendor (added, uncommitted)
- `docs/testing.md:173`: test kit revision 82, now 84 (corrected, uncommitted)
- `docs/smoke-tests.md:976`: says FADE-13 and FADE-14 are owed, but both carry the owner's pass (paragraph removed, uncommitted)
- `docs/ARCHITECTURE.md:361`: the map leaves out `docs/pre-release-checklist/` (question CM-113)
- `.pkgmeta:29`: says seven files, 4.2M in `media/screenshots`; it tracks 64 (question `DOCS:.pkgmeta:seven files, 4.2M`)

## B18: blocking debug rows

- DC-1 `DEBUG:unsafe:core/Bus.lua:StandUp`, `core/Bus.lua:117`: builds text for the refused-message line with logging off
- DC-2 `DEBUG:unsafe:settings/Panel.lua:TraceCaught`, `settings/Panel.lua:221`: builds a name for the caught-error line with logging off
- DC-3 `DEBUG:missing:core/Database.lua:reportMigrations`, `core/Database.lua:379`: a settings upgrade at login is never logged
- DC-4 `DEBUG:missing:modules/Selector.lua:reportSweep`, `modules/Selector.lua:696`: the 30-day sweep at login is never logged
- DC-5 `DEBUG:missing:modules/MacroManager.lua:commitMacro`, `modules/MacroManager.lua:572`: no reason for an owned item passed over; combined macros read item=nil
- DC-6 `DEBUG:missing:modules/MacroBar.lua:applyVisibility`, `modules/MacroBar.lua:513`: the bar's showing and hiding leave no line
- DC-7 `DEBUG:missing:core/ConsumableMaster.lua:OnProfileDeleted`, `core/ConsumableMaster.lua:714`: a deleted profile leaves no line

## W1: older open checks, all blank

- SLASH-19 `docs/smoke-tests.md:104`
- SLASH-20 `docs/smoke-tests.md:106`
- PANEL-36 `docs/smoke-tests.md:180`
- MACRO-25 `docs/smoke-tests.md:300`
- PRIO-34 `docs/smoke-tests.md:392`
- BAR-47 `docs/smoke-tests.md:490`
- BAR-49 `docs/smoke-tests.md:494`
- COMBAT-18 `docs/smoke-tests.md:560`
- DIAG-34 `docs/smoke-tests.md:630`
- DIAG-46 `docs/smoke-tests.md:654`
- SKIN-51 `docs/smoke-tests.md:774`
- POISON-15 `docs/smoke-tests.md:896`
- PROBE-11 `docs/smoke-tests.md:926`

## W7: debug rows that do not block

- Noise: DC-13 `settings/CategoryPools.lua:127`, DC-14 `core/ConsumableMaster.lua:265`, DC-15 `settings/OptionsSetup.lua:202`
- Gaps: DC-8 `core/SlashCommands.lua:409`, DC-9 `core/Diagnostics.lua:252`, DC-10 `core/Diagnostics.lua:441`, DC-11 `modules/Poison.lua:254`, DC-12 `core/SkinSetup.lua:601`
- LibKa0s: `libs/LibKa0s/DebugLogTiming.lua:121`, `libs/LibKa0s/OptionsWidgets.lua:1008`, `libs/LibKa0s/Schema.lua:740`

## Commits since 2.2.0-release, merges left out

- b785d10 2026-12-30 Test and sim re-look 2026-12-30: nothing to fix, 1 question
- 1506f6e 2026-12-30 Debug coverage 2026-12-30: 15 findings, 3 for the library, 18 questions
- fa33a65 2026-12-30 Seeds: freeze 12.1.7.71586 (retail) and 1.60.1.71619 (forever), 19 questions
- bc06254 2026-12-30 Settings review 2026-12-30: coverage, layout and words, 12 questions
- c995162 2026-12-30 Standards audit 2026-12-30: 7 deviations against v2.153.1
- 9c6a92a 2026-12-30 Re-vendor LibKa0s v1.150.0
- 582b8ce 2026-12-30 Docs: quirks catalog at standard v2.153.1, with the right AbbreviateNumbers call
- a8b9d15 2026-12-29 R2-CM: re-vendor LibKa0s v1.149.0 and name this addon's own tool windows
- 5bcb39b 2026-12-29 Smoke: the owner passed the 2 checks of the 2026-12-28 issue batch
- b69f023 2026-12-28 RV-CM: re-vendor LibKa0s v1.148.0 and add Tool window scale
- 96a5364 2026-12-28 Link the README's License, Standard and Tests badges (LibKa0s#174)
- b20097f 2026-12-27 Re-vendor LibKa0s v1.145.0: no change in game
- 4fa7940 2026-12-27 Re-vendor LibKa0s v1.144.0: WebP is binary, no change in game
- e2bc6c6 2026-12-27 Showcase: publish to CurseForge
- c31a62c 2026-12-27 Showcase: render the deck
- 2b48e20 2026-12-27 Re-vendor LibKa0s v1.143.0: no visible change
