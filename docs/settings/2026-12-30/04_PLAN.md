Status: closed
Lenses: coverage, layout, words

# Settings review plan: Ka0s Consumable Master, 2026-12-30

## Rulings

The owner answered all twelve on 2026-12-31 with "yes, as recommended". The answers are in
`docs/pre-release-checklist/attempt.json` under the `settings` step.

| Decision | Question id | Recommended | Ruling |
|---|---|---|---|
| D-1 | `SETTINGS:gap:modules/MacroBarButton.lua:stack-count` | build | build |
| D-2 | `SETTINGS:gap:modules/MacroBarButton.lua:empty-button` | build | build |
| D-3 | `SETTINGS:gap:docs/settings-panel.md:fixed-by-design` | fixed | fixed, all sixteen rows |
| D-4 | `SETTINGS:words:Macro Bar/General` | fix | fix |
| D-5 | `SETTINGS:words:Macro Bar/Layout` | fix | fix |
| D-6 | `SETTINGS:words:Macro Bar/Bar appearance` | fix | fix |
| D-7 | `SETTINGS:words:Macro Bar/Button appearance` | fix | fix |
| D-8 | `SETTINGS:words:Macro Bar/Text` | fix | fix |
| D-9 | `SETTINGS:words:Macro Bar/Flyout` | fix | fix |
| D-10 | `SETTINGS:words:Macros/all tabs` | fix | fix |
| D-11 | `SETTINGS:words:Stat Priority/Priority` | fix | fix |
| D-12 | `SETTINGS:words:LibKa0s/border block` | report | report. The main session files it on LibKa0s; nothing changes here |

## Final layout

Pages, tabs and their order do not change. Only Macro Bar > Button appearance gains rows, 15 to 20:

| Section | Rows | Lines |
|---|---|---|
| Background | 4 | unchanged |
| Border | 8 | unchanged |
| Icon | 3 | *Icon zoom (%)*, *Show GCD swipe* / *Empty button opacity* |
| Stack count | 5 | *Show stack count* / *Count size (px, 0 = game)*, *Count anchor point* / *X offset (px)*, *Y offset (px)* |

| Tab of Macro Bar | Before | After |
|---|---|---|
| General | 6 | 6 |
| Layout | 8 | 8 |
| Bar appearance | 11 | 11 |
| Button appearance | 15 | 20 |
| Text | 15 | 15 |
| Flyout | 18 | 18 |
| Buttons | 2 | 2 |
| **Page** | **75** | **80** |
| **Addon, Retail** | **106** | **111** |
| **Addon, WoW Forever** | **104** | **109** |

## Claude's calls

- The bar's position counts as covered: it is dragged, and *Reset position* puts it back.
- The bar's other tabs stay live while *Enable macro bar* is off, so the bar can be set up first.
- Cooldown numbers go on the register and not into D-1, because the game's own option already controls them.
- #3, #4, #7 and #11 are features the owner put off, so they are carried forward and not asked.
- Taste notes and side findings are recorded and not asked.
- A picked *Count size* is drawn as picked. The skin's HUD size scales only the game's own size (0), so the number on
  the slider is the number on screen.
- "Nothing to use" for *Empty button opacity* is a macro with no stored pick, so a potion used up in combat keeps its
  button at full until combat ends, as it keeps its icon. The two AIO macros read their sub-categories' stored picks and
  rank nothing. They are asked again when a fight starts and ends, which added one event, `PLAYER_REGEN_DISABLED`.
- Retail's poison macro counts as empty while both poisons are already on, because it has nothing to cast then.
- A host row types its default sentence. The library can add one only to a row it composes, and one test holds every
  typed sentence against the shipped default. *Icon zoom (%)* and the "(% of ...)" sliders say the percent sign, which
  the library's own sentence leaves out.
- Older smoke rows that named a changed label or value were reworded and keep their results. Each says so.

## Ledger

One commit per item, named by its subject.

| Item | Commit | Test | Smoke |
|---|---|---|---|
| D-1 | `SET-D1` | `tests/test_macrobar_count.lua` | BAR-55 |
| D-2 | `SET-D2` | `tests/test_macrobar_count.lua`, `tests/test_events.lua` | BAR-56 |
| D-3 | `SET-D3` | `docs/settings-panel.md`, *Fixed by design* | none |
| D-4 | `SET-D4` | `tests/test_settings_layout.lua` | BAR-57 |
| D-5 | `SET-D5` | `tests/test_settings_layout.lua`, `tests/test_settingsui.lua` | BAR-58 |
| D-6 | `SET-D6` | `tests/test_settings_layout.lua`, `tests/test_schema_tabs.lua`, `tests/test_skin_flip.lua` | BAR-59 |
| D-7 | `SET-D7` | `tests/test_settings_layout.lua` | BAR-60 |
| D-8 | `SET-D8` | `tests/test_settings_layout.lua`, `tests/test_settingsui.lua`, `tests/test_skin_flip.lua`, `tests/test_skin_hud.lua` | BAR-61 |
| D-9 | `SET-D9` | `tests/test_settings_layout.lua`, `tests/test_settingsui.lua` | BAR-62 |
| D-10 | `SET-D10 + SET-D11` | `tests/test_settings_layout.lua` | PRIO-36 |
| D-11 | `SET-D10 + SET-D11` | `tests/test_settings_layout.lua` | PRIO-36 |
| D-12 | none here | the main session's report on LibKa0s | none |

Every item is built. The smoke rows are the owner's to run.
