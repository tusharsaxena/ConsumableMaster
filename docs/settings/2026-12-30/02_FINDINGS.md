# 02 - Findings (2026-12-30)

Against Ka0s WoW Addon Standard v2.153.1. Nothing was changed. `D-n` is the decision in `03_PROPOSAL.md`.

## Coverage now

| | Covered | Cannot apply | Not covered |
|---|---|---|---|
| Elements (28) | 18 | 2 | 8 |
| Knobs (17) | 4 | 1 | 12 |

An element with one uncovered part counts as not covered. The totals are the same on both clients. Most uncovered ones
are fixed for a good reason that is not written down, because `docs/settings-panel.md` has no `## Fixed by design`
section yet. No CurseForge comment asks for a setting.

## Missing (SC)

| ID | Priority | What is missing | Evidence | Rule | Decision |
|---|---|---|---|---|---|
| SC-1 | P1 | The stack count can only be turned on or off. Its size, corner and offset are fixed. Issue #8 asks for them; the owner put it off with low severity. | `modules/MacroBarButton.lua:650`, `modules/MacroBarFlyout.lua:228` | `options-ui-§25` | D-1 |
| SC-2 | P1 | A button whose macro has nothing to use looks as strong as a ready one. Issue #9 asks for a dimmed look; put off with low severity. | `modules/MacroBarButton.lua:286` | `options-ui-§25` | D-2 |
| SC-3 | P3 | Sixteen other fixed values have no setting and no recorded reason. They are the register draft in `03_PROPOSAL.md`. | `docs/settings-panel.md` (no section) | `options-ui-§27` | D-3 |

## Misplaced (SL)

None. Every tab holds rows for the surface it names, most-used first, and dependent rows sit on their parent's tab. The
arrangement ruled on 2026-12-09 holds. *Show stack count* moves only if D-1 is built, into its own section beside the
new rows.

## Badly worded (SR)

"Fix by" is `wording`, or `definition` when the row's own fields change too.

### Macro Bar > General (D-4)

| ID | Rows | What is wrong | Rule | Fix by |
|---|---|---|---|---|
| SR-1 | all six | no *Default:* sentence; *Enable macro bar* says "On by default" in its own way | §32 | wording |
| SR-2 | *Enable macro bar*, *Combat visibility* | "CM macros", "ConsumableMaster macros" and "Blizzard's secure visibility driver" are the addon's words, not a player's | §32, §33 | wording |
| SR-3 | *Bar opacity*, *Faded opacity* | read 0 to 1, where *Master opacity* reads as a percent | §33 | definition |
| SR-4 | *Faded opacity* | stays live while *Fade unless hovered* is off, and its two endings are in the wrong order | §32 | definition |
| SR-5 | the **Defaults** buttons of General and Macro Bar | do not follow the shared wording for a page's Defaults | §33 | wording |

### Macro Bar > Layout (D-5)

| ID | Rows | What is wrong | Rule | Fix by |
|---|---|---|---|---|
| SR-6 | all eight | no *Default:* sentence | §32 | wording |
| SR-7 | *Horizontal growth*, *Vertical growth* | the shared name is *Growth direction*, and the tooltips describe an edge instead of a direction | §33 | wording |

### Macro Bar > Bar appearance (D-6)

| ID | Rows | What is wrong | Rule | Fix by |
|---|---|---|---|---|
| SR-8 | *Show background* and the two *Use the skin's color* rows | no *Default:* sentence | §32 | wording |
| SR-9 | the three rows under *Show background* | stay live while it is off, and do not say they need it | §21, §32 | definition |

### Macro Bar > Button appearance (D-7)

| ID | Rows | What is wrong | Rule | Fix by |
|---|---|---|---|---|
| SR-10 | *Show background*, *Border offset*, the three Icon rows and the two *Use the skin's color* rows | no *Default:* sentence | §32 | wording |
| SR-11 | the three rows under *Show background* | stay live while it is off, and do not say they need it | §21, §32 | definition |
| SR-12 | *Border offset* | stays live while *Show border* is off, and does not say it needs it | §21, §32 | definition |
| SR-13 | *Show GCD swipe* | opens with what off does | §33 | wording |

### Macro Bar > Text (D-8)

| ID | Rows | What is wrong | Rule | Fix by |
|---|---|---|---|---|
| SR-14 | the six host rows and the two "Use the skin's" rows | no *Default:* sentence | §32 | wording |
| SR-15 | every row under *Show button labels* | says it needs the switch, but stays live while the switch is off | §32 | definition |
| SR-16 | *Label position*, the two offsets | an anchor called a position, and "Nudge", which the glossary rules out | §33 | wording |

### Macro Bar > Flyout (D-9)

| ID | Rows | What is wrong | Rule | Fix by |
|---|---|---|---|---|
| SR-17 | the twelve host rows and the two *Use the skin's color* rows | no *Default:* sentence | §32 | wording |
| SR-18 | every row under *Enable flyout* | says it needs the switch, but stays live while the switch is off | §32 | definition |
| SR-19 | *Auto-close after (seconds)*, *Gap from button (px)* | not the shared words for a delay and a spacing; the 0 is not in the label | §21, §33 | wording |
| SR-20 | *Maximum flyout entries*, *Enable flyout* | "Longest flyout to build", a reason about combat no player needs, and "KCM macro" | §32, §33 | wording |

### Macros (D-10)

| ID | Rows | What is wrong | Rule | Fix by |
|---|---|---|---|---|
| SR-21 | *Empty macro icon*, *Cast on mouseover*, and on Forever the two hand poisons | no *Default:* sentence | §32 | wording |
| SR-22 | *Type* in the add box, *Reset category…* | "seed something", "castable spell", "pin overrides" | §32 | wording |
| SR-23 | the page's **Defaults** button | does not follow the shared wording | §33 | wording |

### Stat Priority > Priority (D-11)

| ID | Rows | What is wrong | Rule | Fix by |
|---|---|---|---|---|
| SR-24 | *Reset this spec's stat priority* | the tooltip names a Lua file, the Ranker and a "seed default" | §32 | wording |

## Upstream items

| ID | What | Rule | Decision |
|---|---|---|---|
| U-1 | The library's border block draws *Show border* and four or more rows under it. While *Show border* is off, those rows stay live and none says "Needs Show border." The addon cannot add it, because the block's `needs` field would also mark *Show border* itself (`libs/LibKa0s/OptionsCompose.lua:874`). It shows on Bar appearance and Button appearance. | §32 | D-12 |

Known already and not asked again here: the Skin tab has no default sentences, some composed tooltips say only their own
label, and *Minimap button* does not say it is shared by every profile. The 2026-12-30 settings bundles of KickCD,
Absorb Tracker and Panel Master ask about those.

## Side findings

- The faded bar reads the profile ten times a second and the swipe reads *Show GCD swipe* on each cooldown event
  (`modules/MacroBar.lua:180`, `modules/MacroBarButton.lua:360`). Both rows are older than `options-ui-§29`, and the
  perf suite holds them inside budget.
- Three tab budgets have little room: Layout at 70069 of 70100 bytes, Flyout at 146269 of 146900, Text at 126149 of
  127000. Longer tooltips or new `disabledIf` functions on those tabs may need the ceiling explained and moved.
- The comment at `settings/MacroBar.lua:58` says nothing here sets `disabledIf`. D-4 and D-6 to D-9 make it out of date.

## Taste notes

Recorded, never asked.

- *Combat visibility* lists "Only out of combat" before "Only in combat", the other way round from other addons. Kept on
  2026-12-09, because `/cm set` prints the same order.
- *Icon zoom (%)* is *Icon crop (%)* in KickCD. The glossary has no entry for it yet.
- Several tooltips use a long dash inside a sentence.
- The Stat Priority **Defaults** button resets one spec, so it says so instead of using the shared page wording.

## For another part

- Audit rows CM-104, CM-106, CM-110, CM-111, CM-112 and CM-113 are open and belong to the fixes step. CM-112 is the
  flyout arrow's picture. None is repeated here.

## Carried forward

- Ruled on 2026-12-09 and kept: sixteen Macros tabs, five sub-pages, *Show tooltips* last in *Visibility*, the tab name
  *Text*, *Empty macro icon* in the band above the tabs, *Font size* as a percent of the button, the flyout sharing the
  bar's border.
- Put off by the owner and still open, each a feature and not a missing setting: #3 stat weights, #4 a checkbox per item,
  #7 key bindings per button, #11 items that work only in some zones.
