# ConsumableMaster: owed before the release, 2026-12-31

## The owner, in game

- REL-LOAD-1 `docs/smoke-tests.md:1121` (B7): load this build on **Retail**, log in, then `/reload`; the recorded pass is dated 2026-12-25, before the last tag.
- REL-LOAD-1 on **WoW Forever** (B7): the same, for the same reason.
- FADE-15 `docs/smoke-tests.md:1098` (B8), blank, new since 2.2.0-release: the Tool window scale tooltip, on both clients.

Do these last: answers that change code change the build, and may add checks.

## The owner, a decision

### New seed candidates: the gate stays red until these are ruled and applied

- `SEED:retail:STAT_PRIORITY:15_1496` (`docs/seed-research/2026-12-30-retail/candidates.json:6`; changes files): Leave Witch, a specialization of the new class 15 (Traveler), without a stat priority for now? Recommendation: Yes, reject it. No source for its secondary stats was found, and it may not be a class players can log in on.
- `SEED:retail:STAT_PRIORITY:15_1497` (`docs/seed-research/2026-12-30-retail/candidates.json:15`; changes files): Leave Slayer, a specialization of the new class 15 (Traveler), without a stat priority for now? Recommendation: Yes, reject it. No source for its secondary stats was found, and it may not be a class players can log in on.
- `SEED:retail:STAT_PRIORITY:15_1498` (`docs/seed-research/2026-12-30-retail/candidates.json:24`; changes files): Leave Inquisitor, a specialization of the new class 15 (Traveler), without a stat priority for now? Recommendation: Yes, reject it. No source for its secondary stats was found, and it may not be a class players can log in on.
- `SEED:forever:FOOD:249796` (`docs/seed-research/2026-12-30-forever/candidates.json:4407`; changes files): Leave Hyjal Berries out of WoW Forever's food list? Recommendation: Yes, reject it. The list ships one food per level band, and that band already has Enriched Manna Biscuit.
- `SEED:forever:FLASK:274273` (`docs/seed-research/2026-12-30-forever/candidates.json:5215`; changes files): Add Flask of Natural Accuracy to WoW Forever's flask list as its Stamina flask? Recommendation: Yes, accept it. The rule is one flask per stat per level band. If you prefer one of the other three, name it.
- `SEED:forever:FLASK:274274` (`docs/seed-research/2026-12-30-forever/candidates.json:5235`; changes files): Leave Flask of Natural Aggression out of WoW Forever's flask list? Recommendation: Yes, reject it. The list ships one flask per stat per level band.
- `SEED:forever:FLASK:274275` (`docs/seed-research/2026-12-30-forever/candidates.json:5255`; changes files): Leave Flask of Natural Precision out of WoW Forever's flask list? Recommendation: Yes, reject it. The list ships one flask per stat per level band.
- `SEED:forever:FLASK:274276` (`docs/seed-research/2026-12-30-forever/candidates.json:5275`; changes files): Leave Flask of Natural Swiftness out of WoW Forever's flask list? Recommendation: Yes, reject it. The list ships one flask per stat per level band.

### Debug lines

- `DEBUG:unsafe:core/Bus.lua:StandUp` (`core/Bus.lua:117`; blocks the release): DC-1: stop joining the refused-message log line while logging is off? Recommendation: Yes. No visible change.
- `DEBUG:unsafe:settings/Panel.lua:TraceCaught` (`settings/Panel.lua:221`; blocks the release): DC-2: stop building the name for a caught-error log line while logging is off? Recommendation: Yes. No visible change.
- `DEBUG:missing:core/Database.lua:reportMigrations` (`core/Database.lua:379`; blocks the release): DC-3: log a saved-settings upgrade that ran at login? Recommendation: Yes. It only adds to the log or the report.
- `DEBUG:missing:modules/Selector.lua:reportSweep` (`modules/Selector.lua:696`; blocks the release): DC-4: log the 30-day sweep that removes found items at login? Recommendation: Yes. It only adds to the log or the report.
- `DEBUG:missing:modules/MacroManager.lua:commitMacro` (`modules/MacroManager.lua:572`; blocks the release): DC-5: say why an owned item was not picked, and what a combined macro uses? Recommendation: Yes. It only adds to the log or the report.
- `DEBUG:missing:modules/MacroBar.lua:applyVisibility` (`modules/MacroBar.lua:513`; blocks the release): DC-6: log when the macro bar shows or hides, and why? Recommendation: Yes. It only adds to the log or the report.
- `DEBUG:missing:core/ConsumableMaster.lua:OnProfileDeleted` (`core/ConsumableMaster.lua:714`; blocks the release): DC-7: log a deleted profile? Recommendation: Yes. It only adds to the log or the report.
- `DEBUG:missing:core/SlashCommands.lua:say` (`core/SlashCommands.lua:409`; changes files): DC-8: log why the addon refused a priority, stat, aio or bar command? Recommendation: Yes. It only adds to the log or the report.
- `DEBUG:missing:diagnostics:categories` (`core/Diagnostics.lua:252`; changes files): DC-9: show in the diagnostics report why an owned item is not the pick? Recommendation: Yes. It only adds to the log or the report.
- `DEBUG:missing:diagnostics:macro bar` (`core/Diagnostics.lua:441`; changes files): DC-10: show in the diagnostics report what the bar's visibility settings add up to? Recommendation: Yes. It only adds to the log or the report.
- `DEBUG:missing:modules/Poison.lua:recomputeSpells` (`modules/Poison.lua:254`; changes files): DC-11: log when the poison macro is left alone because the applied poisons cannot be read? Recommendation: Yes. It only adds to the log or the report.
- `DEBUG:missing:core/SkinSetup.lua:MaybeShowSkinPicker` (`core/SkinSetup.lua:601`; changes files): DC-12: log when the first-run skin picker waits for combat to end? Recommendation: Yes. It only adds to the log or the report.
- `DEBUG:noise:settings/CategoryPools.lua:listDebug` (`settings/CategoryPools.lua:127`; changes files): DC-13: stop logging every repaint of an unchanged priority list? Recommendation: Yes. It only makes the log shorter.
- `DEBUG:noise:core/ConsumableMaster.lua:traceCalc` (`core/ConsumableMaster.lua:265`; changes files): DC-14: stop logging passes that changed nothing when their cause alternates? Recommendation: Yes. It only makes the log shorter.
- `DEBUG:noise:settings/OptionsSetup.lua:scheduleTimer` (`settings/OptionsSetup.lua:202`; changes files): DC-15: limit how often a dragged color is saved and logged? Recommendation: Yes. The color still follows the drag, in steps of a twentieth of a second.
- `DEBUG:unsafe:LibKa0s/DebugLogTiming.lua:OpenTimer` (`libs/LibKa0s/DebugLogTiming.lua:121`; changes nothing in this addon): LibKa0s: stop formatting the page timer's text while logging is off? Recommendation: Yes, as a LibKa0s issue. Low severity.
- `DEBUG:noise:LibKa0s/OptionsWidgets.lua:throttledCommit` (`libs/LibKa0s/OptionsWidgets.lua:1008`; changes nothing in this addon): LibKa0s: log one line for a color drag, not one per step? Recommendation: Yes, as a LibKa0s issue. Low severity.
- `DEBUG:unsafe:LibKa0s/Schema.lua:ResetCounted` (`libs/LibKa0s/Schema.lua:740`; changes nothing in this addon): LibKa0s: count the changed settings of a full reset only when logging is on? Recommendation: Yes, as a LibKa0s issue. Low severity; it runs once per reset.

### Older seed rulings

- `SEED:retail:STAT_FOOD:242274` (`tools/seeds/retail_rulings.json:254`; changes files): Add Champion's Bento to Retail's stat food list? Recommendation: Yes, accept it. It fits the list's rule, a cooked stat meal in its base tier. Without it, the addon finds the meal only in the player's bags.
- `SEED:retail:STAT_FOOD:255848` (`tools/seeds/retail_rulings.json:382`; changes files): Add Flora Frenzy to Retail's stat food list? Recommendation: Yes, accept it. It fits the list's rule, a cooked stat meal in its base tier. Without it, the addon finds the meal only in the player's bags.
- `SEED:retail:STAT_FOOD:275258` (`tools/seeds/retail_rulings.json:394`; changes files): Add Venom-Spiced Cutlets to Retail's stat food list? Recommendation: Yes, accept it. It fits the list's rule, a cooked stat meal in its base tier. Without it, the addon finds the meal only in the player's bags.
- `SEED:retail:STAT_FOOD:275260` (`tools/seeds/retail_rulings.json:402`; changes files): Add Puffer Plate to Retail's stat food list? Recommendation: Yes, accept it. It fits the list's rule, a cooked stat meal in its base tier. Without it, the addon finds the meal only in the player's bags.
- `SEED:retail:STAT_FOOD:275261` (`tools/seeds/retail_rulings.json:406`; changes files): Add Sweet-And-Sour Skewers to Retail's stat food list? Recommendation: Yes, accept it. It fits the list's rule, a cooked stat meal in its base tier. Without it, the addon finds the meal only in the player's bags.
- `SEED:retail:WPN_ENCH:243737` (`tools/seeds/retail_rulings.json:490`; changes files): Add Smuggler's Enchanted Edge (the lower quality) to Retail's weapon enhancement list? Recommendation: Yes, accept it. The list covers the Enchanting oils of the last two expansions.
- `SEED:retail:WPN_ENCH:243738` (`tools/seeds/retail_rulings.json:494`; changes files): Leave the higher quality of Smuggler's Enchanted Edge out of Retail's weapon enhancement list? Recommendation: Yes, keep it rejected. The list ships one quality tier per item, and the other oils use the lower one.
- `SEED:retail:VANTUS:245879` (`tools/seeds/retail_rulings.json:418`; changes files): Add the lower quality of Vantus Rune: Radiant to Retail's Vantus Rune list? Recommendation: Yes, accept it. The list normally ships one quality because the bags supply the rest, and that does not work for Vantus Runes.
- `SEED:retail:VANTUS:272194` (`tools/seeds/retail_rulings.json:422`; changes files): Add Vantus Rune: Tides (the lower quality) to Retail's Vantus Rune list? Recommendation: Yes, accept it, if that raid is open on the live game. The data cannot confirm that; you can.
- `SEED:retail:VANTUS:272195` (`tools/seeds/retail_rulings.json:426`; changes files): Add Vantus Rune: Tides (the higher quality) to Retail's Vantus Rune list? Recommendation: Yes, accept it, if that raid is open on the live game. The data cannot confirm that; you can.
- `SEED:retail:AUG_RUNE:274797` (`tools/seeds/retail_rulings.json:14`; changes files): Leave Tidesworn Augment Rune out of Retail's Augment Rune list? Recommendation: Yes, keep it rejected. It looks like an event or special-mode copy.

### Audit

- `CM-110` (`ConsumableMaster.toc:15`; changes files): Remove the leftover third SavedVariables global, ConsumableMasterProbeDB, and the one-time move that reads it (05_EXECUTION_PLAN.md row 1, toc-file-§2, Low, MUST)? Recommendation: Yes. Only a development checkout last run before 2026-12-08 could lose old probe records.
- `CM-104` (`tests/test_disabled.lua:471`; changes files): Strengthen the two weak steps of the disabled-state test, 'Disabled 6' and 'Disabled 8' (05_EXECUTION_PLAN.md row 2, slash-commands-§7, Low, MUST)? Recommendation: Yes. It is test-only and small.
- `CM-111` (`docs/automated-tests/RESULTS.md:188`; changes files): Settle the six files the complexity watch list has accepted for three or more releases (05_EXECUTION_PLAN.md row 3, automated-tests-§4, Low, MUST NOT)? Recommendation: Yes: split settings/Category.lua and track the test files under this ID.
- `CM-112` (`modules/MacroBarFlyout.lua:48`; changes files): Draw the macro bar's flyout arrow with the LibKa0s chevron instead of Blizzard's chat arrow (05_EXECUTION_PLAN.md row 4, library-stack-§8, Low, MUST)? Recommendation: Yes, with an in-game look at small button sizes. If you prefer the triangle, answer no and a register row records it.
- `CM-113` (`docs/ARCHITECTURE.md:361`; changes files): Name docs/pre-release-checklist/ in the documentation map's list of record folders (05_EXECUTION_PLAN.md row 5, documentation-§3, Low, MUST)? Recommendation: Yes. It is a one-line documentation change.
- `CM-106` (`docs/ARCHITECTURE.md:272`; changes files): Shorten docs/ARCHITECTURE.md by moving detail into topic docs (05_EXECUTION_PLAN.md row 6, documentation-§3, Low, SHOULD)? Recommendation: Not now is fine. It is documentation only, and no section is over its own limit.

### Settings panel

- `SETTINGS:gap:modules/MacroBarButton.lua:stack-count` (`modules/MacroBarButton.lua:650`; changes files): Add settings for the size, corner and offset of the stack count on the bar's buttons (D-1, issue #8, low)? Recommendation: Yes. Cooldown numbers stay with the game's own option, and #8 stays open for them.
- `SETTINGS:gap:modules/MacroBarButton.lua:empty-button` (`modules/MacroBarButton.lua:286`; changes files): Add a setting that fades a bar button while its macro has nothing to use (D-2, issue #9, low)? Recommendation: Yes. It is one slider, and it works in combat.
- `SETTINGS:gap:docs/settings-panel.md:fixed-by-design` (`docs/settings/2026-12-30/03_PROPOSAL.md`; changes files): Accept the 16 values listed in 03_PROPOSAL.md as fixed on purpose, and write them down in docs/settings-panel.md (D-3)? Recommendation: Yes. Name any row you would rather have as a setting.
- `SETTINGS:words:Macro Bar/General` (`settings/MacroBar.lua:134`; changes files): Fix the wording on Macro Bar > General (D-4)? Recommendation: Yes. No stored value changes.
- `SETTINGS:words:Macro Bar/Layout` (`settings/MacroBar.lua:195`; changes files): Fix the wording on Macro Bar > Layout (D-5)? Recommendation: Yes.
- `SETTINGS:words:Macro Bar/Bar appearance` (`settings/MacroBar.lua:264`; changes files): Fix the background rows on Macro Bar > Bar appearance (D-6)? Recommendation: Yes.
- `SETTINGS:words:Macro Bar/Button appearance` (`settings/MacroBar.lua:330`; changes files): Fix the wording and the dead rows on Macro Bar > Button appearance (D-7)? Recommendation: Yes.
- `SETTINGS:words:Macro Bar/Text` (`settings/MacroBar.lua:420`; changes files): Fix the wording and the dead rows on Macro Bar > Text (D-8)? Recommendation: Yes. The perf ceiling for this tab may need a small, explained raise.
- `SETTINGS:words:Macro Bar/Flyout` (`settings/MacroBar.lua:530`; changes files): Fix the wording and the dead rows on Macro Bar > Flyout (D-9)? Recommendation: Yes. The perf ceiling for this tab may need a small, explained raise.
- `SETTINGS:words:Macros/all tabs` (`settings/CategoryAddByID.lua:363`; changes files): Fix the wording on the Macros page (D-10)? Recommendation: Yes. Wording only.
- `SETTINGS:words:Stat Priority/Priority` (`settings/StatPriority.lua:857`; changes files): Reword the tooltip on Reset this spec's stat priority (D-11)? Recommendation: Yes. Wording only.
- `SETTINGS:words:LibKa0s/border block` (`libs/LibKa0s/OptionsCompose.lua:874`; changes nothing in this addon): Report on LibKa0s that its border rows stay live and unexplained while Show border is off (D-12)? Recommendation: Yes.

### Sample data and docs

- `SIM:2026-12-09:TS-2` (`docs/test-sim/2026-12-30/03_FIX_LIST.md:12`; changes files): Show sample stack counts, cooldown swipes and flyout entries on the unlocked macro bar when the player's bags do not produce them (P2)? Recommendation: No, leave it as it is. The real buttons are secure, so a sample icon on one would show one item and use another, and a separate sample bar is a second drawing path to maintain.
- `DOCS:.pkgmeta:seven files, 4.2M` (`.pkgmeta:29`; changes files): Correct the comment in .pkgmeta that counts the files in media/screenshots? Recommendation: Yes. Only the comment changes; the folder stays out of the package either way.

### The version and the warnings

- The version: 2.3.0 (minor). See `03_VERSION.md`.
- W1: 13 older blank smoke checks (`01_CHECKLIST.md`).
- W2: enhancements #11, #9, #8, #7, #4 and #3 are open.
- W3: the screenshots predate the Tool window scale row.
- W6: five Low audit rows (CM-104, CM-110, CM-111, CM-112, CM-113), asked above.
- W7: eight debug rows that do not block and three for LibKa0s, asked above.

## A command

- Commit the docs step's four edits and the attempt file (B1, B13): `docs/ARCHITECTURE.md`, `docs/performance.md`, `docs/smoke-tests.md`, `docs/testing.md`, `docs/pre-release-checklist/attempt.json`. The gate must be green for the four docs.
- `/dev-copilot:wow-pre-release`, once the questions are answered. It runs the rest:
  - `/dev-copilot:wow-validate-seeds` applies the seed rulings, which turns the gate green (B4).
  - `/dev-copilot:wow-debug-coverage fix` builds the accepted rows of DC-1 to DC-7 (B18).
  - `/dev-copilot:wow-apply-fixes` makes the accepted audit fixes (W6).
  - `/dev-copilot:sync-docs` finishes the doc findings (B13):
    - `docs/ARCHITECTURE.md:452`: `settings/Category.lua` is 1340 lines, not 1323 (corrected, uncommitted)
    - `docs/ARCHITECTURE.md:465`: the 1000 to 1500 line band was last measured 2026-12-25 (corrected, uncommitted)
    - `docs/performance.md:317`: no note on the ceilings raised at the v1.148.0 re-vendor (added, uncommitted)
    - `docs/testing.md:173`: test kit revision 82, now 84 (corrected, uncommitted)
    - `docs/smoke-tests.md:976`: says FADE-13 and FADE-14 are owed, but both carry the owner's pass (paragraph removed, uncommitted)
    - `docs/ARCHITECTURE.md:361`: the map leaves out `docs/pre-release-checklist/` (question CM-113)
    - `.pkgmeta:29`: says seven files, 4.2M in `media/screenshots`; it tracks 64 (question `DOCS:.pkgmeta:seven files, 4.2M`)
  - `/dev-copilot:wow-automated-tests release=2.3.0 commit` records the battery and the sample data re-look (B4, B15).
- `/dev-copilot:wow-screenshot-showcase`, if you want the screenshots refreshed (W3).

The README check found nothing (B16). One remark for the README step: `README.md:104` describes General → Window without the new Tool window scale row.

## The bump

- B12: `/dev-copilot:bump-version 2.3.0`, after the record reads ready.

## After the bump is merged and pushed

- B14: `/dev-copilot:wow-update-curseforge-project apply` (releasing-§4 step 6), then `/dev-copilot:wow-release-checklist after-bump commit`.
