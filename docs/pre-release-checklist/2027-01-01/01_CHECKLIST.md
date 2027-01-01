# ConsumableMaster: checklist, 2027-01-01

Standard v2.154.0, moment `check`, HEAD 1f4ccdb.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current branch | pass | `branch.dirty` empty, record folder included. After `git fetch`, `git rev-list --count HEAD..origin/master` printed 0; branch `feat/2026-12-30-pre-release` |
| releasing-§2.B2 | Vendored LibKa0s is the newest tag | pass | `CLAUDE.md:61` v1.152.0 = the newest remote tag. The byte-identity test runs in the suite (B4) |
| releasing-§2.B3 | Standard reference current | pass | TOC `## X-Standard:`, README badge and CLAUDE.md section present; both quirks stamps 2.154.0 = the current standard |
| releasing-§2.B4 | Four-suite battery | pass | **Quick gate at HEAD:** `lua5.1 tests/run.lua` 1804 passed, 0 failed, 1 skipped of 1805 on Retail and with `KA0S_KIT_CLIENT=forever`; the same both ways with `--jobs 4` (`CLAUDE.md` says `--jobs auto`; capped to keep the machine free); `ka0s-bounded luacheck .` 0/0 in 178 files; `pytest tools/seeds` 34 passed. **Battery:** `docs/automated-tests/20270101-130208/manifest.json`, release 2.3.0: lint, tests, perf and complexity `pass`, tests failed 0, complexity warnings 0, `blindFiles` 0, `crashedFiles` 0; the battery ran on 20b2bc0; its `ANALYSIS.md` records the Forever pass at 0 failed; `prerelease.py holds --step tests --version 2.3.0` printed `holds` |
| releasing-§2.B5 | Interface numbers current | pass | `ConsumableMaster.toc:1` `120107, 16001`, the shape for `retail+forever`. Retail 120107 came from the chain (`retail=120107`), not from the owner; Forever 16001 matches clients-§1. `badges_match: true` |
| releasing-§2.B6 | Quirks catalogs current | pass | `docs/midnight-quirks.md` and `docs/forever-quirks.md` present, both stamped 2.154.0 |
| releasing-§2.B7 | Dual-client load check | block | REL-LOAD-1, `docs/smoke-tests.md:1165`, Result `:1169`: `Retail: owner reported pass (2026-12-25); Forever: owner reported pass (2026-12-25)`. The tag is dated 2026-12-26, so neither client is recorded as loading this build |
| releasing-§2.B8 | No smoke debt since the tag | block | 40 checks new or changed since 2.2.0-release: 15 cleared, 25 blank, 0 failed. The blank ones are listed below |
| releasing-§2.B9 | No open critical or high bug | pass | `gh issue list --repo tusharsaxena/ConsumableMaster --state open --label bug` with `severity:critical`, then `severity:high`: both empty, exit 0 |
| releasing-§2.B10 | Changed schema has an upgrade test | n/a | `schema.changed: null`, so the diff of `core/Database.lua` was read: it adds `isNewProfile` and sends the upgrade log line through the at-enable queue. The step table ends at `to = 8` at the tag and at HEAD; no step was added or changed |
| releasing-§2.B11 | Changed hot paths have a fresh capture | n/a | No `OnUpdate`, combat event or tooltip fill handler changed since 2.2.0-release; judged from the diffs below |
| releasing-§2.B12 | Version named everywhere | owed | After the bump: `/dev-copilot:bump-version 2.3.0` |
| releasing-§2.B13 | No doc drift outside the README | pass | No finding. `KCM.Settings.PANEL_TITLE` is gone with its two comments and its `docs/module-map.md` mention (5836944). A scan of every name the addon's Lua publishes found no other export without a reader; what it listed and why none counts is below. Documentation map, relative links, paths and line numbers in comments, and `docs/test-cases.md` (the same as a fresh `--list`) agree with the tree. Only code comments, `docs/module-map.md` and dated records changed since this morning's read |
| releasing-§2.B14 | CurseForge page matches the repo | owed | After the bump: `/dev-copilot:wow-update-curseforge-project apply`. Published (`ConsumableMaster.toc:17` `## X-Curse-Project-ID: 1522944`); `docs/curseforge.json` exists at HEAD |
| releasing-§2.B15 | Test and sim data re-looked at | pass | `docs/automated-tests/20270101-130208/ANALYSIS.md`, *Preview and simulation data*: Refreshed (4a1cc9f). `docs/test-sim/2026-12-31-3/03_FIX_LIST.md`: nothing to fix, no open P1 row. That look predates 79dfdf9 and 5836944, so `prerelease.py holds --step sim` no longer prints `holds`; the analysis read both changes, which remove unused exports and a comment, and made no new look |
| releasing-§2.B16 | README passes the README check | pass | `/dev-copilot:wow-readme` Steps 0 to 2, read-only: no finding. README.md has not changed since this morning's full check; the word counter, the badges and the relative links were read again. 208 lines. Usage: Getting started 99, The macro bar 258, Stat priority 189, The Macros page 238, Poison, combo and Battle Rez macros 165, Skins and fades 255, configuration line 26 (`README.md:106`), total 1230 (caps 300 and 1500); no lead, no table. Tests badge 1804/1804 = the Total of `docs/test-cases.md` |
| releasing-§2.B17 | No open MUST deviation, Medium or above | pass | `docs/audits/2026-12-31/02_DEVIATIONS.md` (standard v2.154.0): 0 High, 0 Medium. Its one MUST row, CM-114, is Low and closed: b4686ae, read at `docs/ARCHITECTURE.md:427` |
| releasing-§2.B18 | Log can explain a bug, no unsafe line | pass | `docs/debug-coverage/2027-01-01-2/03_FIX_LIST.md`: nothing to fix, plan status closed; `prerelease.py holds --step debug` printed `holds` |
| releasing-§2.W1 | Older smoke debt | warn | 11 older checks, all blank, listed below |
| releasing-§2.W2 | Open lesser bugs and enhancements | warn | Medium bugs 0, low bugs 0, enhancements 6: #11 items usable only in certain zones, #9 styling for slots with no pick, #8 cooldown and count styling, #7 per-slot keybindings, #4 checkbox to enable, #3 stat weights |
| releasing-§2.W3 | Screenshots older than the look | warn | `media/screenshots/` last changed 2026-12-27. Since then: 0833c0d (flyout arrow is a chevron), 8523c35 (stack count size and place), 51c5711 (Empty button opacity), b69f023 (Tool window scale), and the settings wording of SET-D4 to SET-D11. Showcase: captured at 3479a06 (2026-12-12), 46 UI commits since. Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots. |
| releasing-§2.W4 | Nothing for players changed | pass | `pkgmeta.nothing_for_players: false`: 74 player files changed |
| releasing-§2.W5 | Seed lists checked on the current build | pass | `seeds.py status`: retail `CURRENT 12.1.7.71586 (2026-12-30-retail)`, forever `CURRENT 1.60.1.71619 (2026-12-30-forever)` |
| releasing-§2.W6 | Open MUST deviations graded Low | pass | None open. CM-114 is closed (B17); CM-106 is a SHOULD the owner answered "not now" on 2026-12-31 |
| releasing-§2.W7 | Noisy debug output, small gaps | warn | No open row in the addon. 3 wait for LibKa0s, already answered: `libs/LibKa0s/DebugLogTiming.lua:121`, `libs/LibKa0s/OptionsWidgets.lua:1002`, `libs/LibKa0s/Schema.lua:739`. Lines, Retail / Forever: normal session 261 / 260, steady state 1 / 1, report 274 / 285 |

## B8: blank checks new since 2.2.0-release

- DISC-10 `docs/smoke-tests.md:324`, blank, new since tag: The 2026-12-30 seed additions classify where they were seeded
- DISC-11 `docs/smoke-tests.md:326`, blank, new since tag: Both qualities of each Vantus Rune work
- PRIO-36 `docs/smoke-tests.md:400`, blank, new since tag: The words of the Macros and Stat Priority pages
- BAR-49 `docs/smoke-tests.md:500`, blank, id line changed since tag: The strip sits on the edge the bar grows away from
- BAR-54 `docs/smoke-tests.md:510`, blank, new since tag: The flyout arrow is the shared chevron
- BAR-55 `docs/smoke-tests.md:512`, blank, new since tag: The stack count's size and place
- BAR-56 `docs/smoke-tests.md:514`, blank, new since tag: An empty button's opacity
- BAR-57 `docs/smoke-tests.md:516`, blank, new since tag: The words of the General tab
- BAR-58 `docs/smoke-tests.md:518`, blank, new since tag: The words of the Layout tab
- BAR-59 `docs/smoke-tests.md:520`, blank, new since tag: The Background rows of Bar appearance follow their switch
- BAR-60 `docs/smoke-tests.md:522`, blank, new since tag: The words of the Button appearance tab
- BAR-61 `docs/smoke-tests.md:524`, blank, new since tag: The Text tab follows Show button labels
- BAR-62 `docs/smoke-tests.md:526`, blank, new since tag: The Flyout tab follows Enable flyout
- BAR-63 `docs/smoke-tests.md:528`, blank, new since tag: The count and empty-button settings on the unlocked bar, at their ends
- DIAG-47 `docs/smoke-tests.md:682`, blank, new since tag: A login upgrade and sweep wait for logging
- DIAG-48 `docs/smoke-tests.md:684`, blank, new since tag: The log says why an item was passed over
- DIAG-49 `docs/smoke-tests.md:686`, blank, new since tag: The log says whether the bar shows
- DIAG-50 `docs/smoke-tests.md:688`, blank, new since tag: A deleted profile is logged
- DIAG-51 `docs/smoke-tests.md:690`, blank, new since tag: A color drag is limited and ends right
- DIAG-52 `docs/smoke-tests.md:692`, blank, new since tag: Retail: poisons that cannot be read
- DIAG-53 `docs/smoke-tests.md:694`, blank, new since tag: An open settings list is quiet
- DIAG-54 `docs/smoke-tests.md:696`, blank, new since tag: The AIO and Poison tabs are quiet while open
- FOREVER-28 `docs/smoke-tests.md:902`, blank, new since tag: The Stamina flask seed classifies and ranks
- PROBE-12 `docs/smoke-tests.md:970`, blank, new since tag: An update keeps the probe's records
- FADE-15 `docs/smoke-tests.md:1142`, blank, new since tag: The scale tooltip names this addon's own windows

Cleared: MACRO-24, BAR-2, BAR-3, BAR-11, BAR-13, BAR-19, BAR-20, BAR-22, BAR-35, BAR-36, BAR-50, COMBAT-11, PROBE-9, FADE-13, FADE-14.

## W1: older blank checks

- SLASH-19 `docs/smoke-tests.md:104`: A feature verb refuses during a perf capture
- SLASH-20 `docs/smoke-tests.md:106`: `/cm gc` sweeps the discovered set on demand
- PANEL-36 `docs/smoke-tests.md:180`: Follow my current spec
- MACRO-25 `docs/smoke-tests.md:300`: The setting from the CLI and across profiles
- PRIO-34 `docs/smoke-tests.md:396`: The glyph key sits one row gap above its list
- BAR-47 `docs/smoke-tests.md:496`: A late-filling tooltip stays beside the bar and on screen
- COMBAT-18 `docs/smoke-tests.md:586`: A recompute asked for in combat waits for regen, and the bar stays live
- DIAG-34 `docs/smoke-tests.md:656`: A dungeon of looting is not a wall of lines
- DIAG-46 `docs/smoke-tests.md:680`: The held-pass count is the library's
- SKIN-51 `docs/smoke-tests.md:816`: A new profile whose player only closes the skin picker keeps the client's default skin
- POISON-15 `docs/smoke-tests.md:940`: Client: Retail. `UNIT_AURA` is watched for the player alone, and only on a rogue

## B13: names with no reader that are not findings

- The stubs in `settings/SchemaStub.lua`, `core/SkinSetup.lua` and `settings/OptionsSetup.lua` (`SkinNotice`) mirror the library's surface for a build without it.
- `KCM._optionsBusTarget` (`settings/OptionsShim.lua:248`) is the handle to a live receiver, kept like its two siblings.
- `ctx.kcmSlotHolder` (`settings/MacroBarSlots.lua:489`) is written on a page's own context and read nowhere. It is a field, not an export on the addon table, and no document names it.
- `lastScan` (`core/SeedProbeStore.lua:288`) is a value in the stored probe records, documented in `docs/seed-probe.md`.
- Names only the tests read are left alone: they are the tests' way in.

## B11: what changed, and why none of it is a hot path

- `core/ConsumableMaster.lua`: a new `PLAYER_REGEN_DISABLED` handler (`OnRegenDisabled`), once per fight, which returns at once while *Empty button opacity* is 100%, the default. The passed-over and `[Calc]` lines run only while logging is on. The `UNIT_AURA` frame is outside the diff.
- `modules/Poison.lua`: `traceUnreadable` runs in the macro pass and returns first while logging is off. `P.AuraChanged`, the `UNIT_AURA` side, is outside the diff.
- `modules/MacroBar.lua`, `modules/MacroBarButton.lua`: `FadeEmpty`, `ApplyCount` and `traceVisibility` run on a macro pass, a restyle or a combat edge. `MB.RefreshCooldowns`, the path that runs often in combat, and `fadeTick` are outside the diff.
- `modules/MacroBarFlyout.lua`: the arrow's texture and the count's place. The `OnUpdate` idle poll is outside the diff.
- `modules/Ranker.lua`, `core/SeedProbe.lua`: 79dfdf9 removed export lines only.
- `settings/OptionsSetup.lua`, `settings/Panel.lua`: 5836944 removed one export line and reworded comments.
- `libs/LibKa0s/`: no added or removed line sets an `OnUpdate` or registers an event. `TooltipBlockRoles.lua` gains tooltip functions (`Header`, `Gap`, `Hint`) this addon never calls.

Lua files changed since the tag:

- `core/Bus.lua`
- `core/Classifier.lua`
- `core/ConsumableMaster.lua`
- `core/Database.lua`
- `core/Diagnostics.lua`
- `core/MacroBarLayout.lua`
- `core/MacroBarModel.lua`
- `core/MacroDisplay.lua`
- `core/Namespace.lua`
- `core/SeedProbe.lua`
- `core/SeedProbeStore.lua`
- `core/SkinSetup.lua`
- `core/SlashCommands.lua`
- `core/TooltipCache.lua`
- `defaults/Defaults_Flask.lua`
- `defaults/Defaults_StatFood.lua`
- `defaults/Defaults_Vantus.lua`
- `defaults/Defaults_WpnEnch.lua`
- `defaults/Profile.lua`
- `libs/LibKa0s/CalloutSettings.lua`
- `libs/LibKa0s/Charts.lua`
- `libs/LibKa0s/ChartsHeatmap.lua`
- `libs/LibKa0s/ChartsRender.lua`
- `libs/LibKa0s/DebugLog.lua`
- `libs/LibKa0s/DebugLogWindow.lua`
- `libs/LibKa0s/ExportWindow.lua`
- `libs/LibKa0s/IconBrowser.lua`
- `libs/LibKa0s/Options.lua`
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
- `libs/LibKa0s/WidgetsSaveBox.lua`
- `libs/LibKa0s/WidgetsToolScale.lua`
- `modules/MacroBar.lua`
- `modules/MacroBarButton.lua`
- `modules/MacroBarFlyout.lua`
- `modules/MacroManager.lua`
- `modules/Poison.lua`
- `modules/Ranker.lua`
- `modules/Selector.lua`
- `settings/Category.lua`
- `settings/CategoryAddByID.lua`
- `settings/CategoryPoison.lua`
- `settings/CategoryPools.lua`
- `settings/CategoryReset.lua`
- `settings/General.lua`
- `settings/MacroBar.lua`
- `settings/MacroBarSlots.lua`
- `settings/OptionsSetup.lua`
- `settings/Panel.lua`
- `settings/StatPriority.lua`
