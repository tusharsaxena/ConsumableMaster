# 03 - Proposal (2026-12-30)

Nothing here is built. Each decision is one question in `docs/pre-release-checklist/attempt.json`.

## Target panel

Pages and tabs do not change. `+` is new, `~` is changed, everything not named stays.

| Page > Tab | Change |
|---|---|
| General > Master controls, Window, Maintenance, Skin | none, but for the page's **Defaults** tooltip (D-4) |
| Macro Bar > General | ~ *Bar opacity* and *Faded opacity* as percents; new words (D-4) |
| Macro Bar > Layout | ~ new words (D-5) |
| Macro Bar > Bar appearance | ~ *Background* grays with its switch (D-6) |
| Macro Bar > Button appearance | ~ *Background* and *Border offset* gray with their switches (D-7); + *Empty button opacity* (D-2); + section *Stack count* (D-1) |
| Macro Bar > Text | ~ the tab grays below *Show button labels* (D-8) |
| Macro Bar > Flyout | ~ the tab grays below *Enable flyout* (D-9) |
| Macro Bar > Buttons | none |
| Macros, every tab | ~ words (D-10) |
| Stat Priority > Priority | ~ one tooltip (D-11) |

Macro Bar > Button appearance, with D-1 and D-2 built:

```
Icon
[ ~ Icon zoom (%)                8 ] [ x Show GCD swipe              ]
[ + Empty button opacity      100% ]

Stack count
[ x Show stack count              ]
[ + Count size (px, 0 = game)    0 ] [ + Count anchor point: Bottom right v ]
[ + X offset (px)               -2 ] [ + Y offset (px)                  2 ]
```

At the smallest count size (8) the number is still readable at 36 px buttons; at 32 it covers most of the icon. An empty
button at 10% is barely there but can still be clicked.

## Decisions

### D-1 Size and place of the stack count

`SETTINGS:gap:modules/MacroBarButton.lua:stack-count`. Settles SC-1. **Recommended: build.**

| Field | |
|---|---|
| Element | the count on each button (`modules/MacroBarButton.lua:650`) and flyout entry (`modules/MacroBarFlyout.lua:228`) |
| Kind | four rows; font, color and outline stay with the skin |
| Control | two sliders for the offsets, one for the size, one dropdown of the nine points *Text* already offers |
| Label and tooltip | *Count size (px, 0 = game)*: "Height of the stack count, in pixels. 0 keeps the game's own size. Default: 0 px. Needs Show stack count." *Count anchor point*: "The point of the button the stack count is pinned to. Default: Bottom right. Needs Show stack count." *X offset (px)* and *Y offset (px)*: the shared offset words, "Default: -2 px." and "Default: 2 px." |
| Default | 0, BOTTOM_RIGHT, -2, 2: today's look |
| Range and units | 0 to 32 px, where 1 to 7 draw as 8; offsets -20 to 20 px; step 1 |
| Scope | profile |
| Placement | Macro Bar > Button appearance, a new last section *Stack count*, led by *Show stack count* |
| Hot path | no: read when the bar is laid out |
| Apply | live, through the bar's shared apply |
| Stored key | `macroBar.countSize`, `countPoint`, `countOffsetX`, `countOffsetY`; new, so no migration |
| Test | the defaults set the same font height and anchor as today, on a button and on a flyout entry; bounds through `/cm set` |
| Smoke | move the count to the top left and make it larger: buttons and flyout entries both follow |
| Clients | both |
| Follow-ups | *Show stack count* no longer says "bottom-right corner"; `docs/schema.md`, `docs/settings-panel.md`, `docs/macro-bar.md`; #8 stays open for cooldown numbers and desaturation |

### D-2 A fainter look for a button with nothing to use

`SETTINGS:gap:modules/MacroBarButton.lua:empty-button`. Settles SC-2. **Recommended: build.**

| Field | |
|---|---|
| Element | a bar button whose macro has no pick (`modules/MacroBarButton.lua:286`) |
| Kind | one row |
| Control | a percent slider |
| Label and tooltip | *Empty button opacity*: "Opacity of a button's icon while its macro has nothing to use. Clicking it still says why. Default: 100%." |
| Default | 100%, today's look |
| Range and units | 10% to 100%, step 5% |
| Scope | profile |
| Placement | Macro Bar > Button appearance > Icon |
| Hot path | no: read when a button's icon is refreshed |
| Apply | live. It fades the icon texture and not the secure button, so it is safe in combat |
| Stored key | `macroBar.emptyAlpha`; new, so no migration |
| Test | 100% leaves the icon as it is; 40% fades an empty button and not a full one; the icon comes back when an item is picked up; the two AIO macros store no pick, so they count as empty when the current half resolves to nothing |
| Smoke | set it to 40%, use up the last food: the Food button fades, and returns when food is looted |
| Clients | both |
| Follow-ups | `docs/schema.md`, `docs/settings-panel.md`, `docs/macro-bar.md`; #9 narrows to hiding the button, which changes the bar's layout and cannot happen in combat |

### D-3 Write down what is fixed on purpose

`SETTINGS:gap:docs/settings-panel.md:fixed-by-design`. Settles SC-3. **Recommended: fixed.** The sixteen rows below
become a new `## Fixed by design` section at the end of `docs/settings-panel.md`. No code changes. Any row can be taken
out and built as a setting instead.

### D-4 to D-11 Words, one decision per tab

Each is **recommended: fix**. No stored value changes and `/cm` keeps every path. A row that does nothing is grayed.
"Default: ..." follows what the row does, then "Needs ...", then "Multiplied by ...".

| Decision | Id | Findings | What a player notices |
|---|---|---|---|
| D-4 | `SETTINGS:words:Macro Bar/General` | SR-1 to SR-5 | both opacities read as a percent; *Faded opacity* grays while fading is off |
| D-5 | `SETTINGS:words:Macro Bar/Layout` | SR-6, SR-7 | the two growth rows are renamed |
| D-6 | `SETTINGS:words:Macro Bar/Bar appearance` | SR-8, SR-9 | the background rows gray while *Show background* is off |
| D-7 | `SETTINGS:words:Macro Bar/Button appearance` | SR-10 to SR-13 | the background rows and *Border offset (px)* gray with their switches |
| D-8 | `SETTINGS:words:Macro Bar/Text` | SR-14 to SR-16 | the tab grays below *Show button labels* while labels are off |
| D-9 | `SETTINGS:words:Macro Bar/Flyout` | SR-17 to SR-20 | the tab grays below *Enable flyout* while the flyout is off; two rows are renamed |
| D-10 | `SETTINGS:words:Macros/all tabs` | SR-21 to SR-23 | wording only |
| D-11 | `SETTINGS:words:Stat Priority/Priority` | SR-24 | wording only |

Words that change beyond a default or a "Needs" sentence:

| Row | New words |
|---|---|
| Enable macro bar | "Turn the macro bar on. While it is off, the bar is hidden and does no work. Default: on." |
| Combat visibility | "When the bar shows, in and out of combat. It changes the moment combat starts or ends. The bar also has to be allowed by General visibility on the General page > Master controls. Default: Always." |
| Faded opacity | "Opacity of the bar while it is faded. 0% hides it until you move the mouse over it. Default: 15%. Needs Fade unless hovered. Multiplied by Master opacity on the General page > Master controls." |
| Horizontal growth direction | "Which way new buttons are added across the bar. Default: Right." |
| Vertical growth direction | "Which way new buttons are added up and down the bar. Default: Down." |
| Show GCD swipe | "Show the short swipe every button makes after you use an ability. While it is off, the last second or so of a real cooldown is hidden too. Default: off." |
| Label anchor point | "The point of the button the label is pinned to. Default: Bottom center. Needs Show button labels." |
| Label X offset (px), Label Y offset (px) | "Horizontal offset from the anchor, in pixels." and "Vertical offset from the anchor, in pixels.", each with its default and "Needs Show button labels." |
| Enable flyout | "Turn the flyout on: a small arrow on each button that opens every item or spell in that category you can use now. While it is off, the buttons have no arrow. Entries look like the bar's buttons (Macro Bar > Button appearance), and the panel's border is Macro Bar > Bar appearance > Border. Default: on." |
| Auto-close delay (seconds, 0 = off) | "How long to wait before closing an open flyout you are not using. Moving the mouse away or clicking always closes it at once. Default: 1 second. Needs Enable flyout." |
| Maximum flyout entries | "The most entries a flyout shows. With more to offer, it shows the top-ranked ones. Default: 12. Needs Enable flyout." |
| Spacing from button (px) | "Gap between the button and the first flyout entry, in pixels. Raise it if a thick border overlaps the flyout. Default: 4 px. Needs Enable flyout." |
| Type (Macros, the add box) | "Whether the ID is an item or a spell. Items in your bags are found on their own; use this for one you do not carry, or for a spell." |
| Reset category… | "Clear this category's added, blocked and pinned items. Discovered items are kept." with "(viewed spec only)" where it applies |
| Reset this spec's stat priority | "Put this spec's stats back in the shipped order. Other specs are not changed." |
| The Defaults buttons of General, Macro Bar and Macros | "Restore every <Page> setting on this profile to its default: <what it covers>." with today's list of what is covered and what is kept |

`<Page>` and `<what it covers>` are filled in per page.

### D-12 The library's border rows do not follow *Show border*

`SETTINGS:words:LibKa0s/border block`. Settles U-1. A library finding: nothing changes here. **Recommended:** report it on
LibKa0s, so every addon with a *Show border* switch gets it at its next re-vendor.

## Standards check

| Rule | Result |
|---|---|
| *Master controls* first, with its set (§15) | untouched |
| Tabs and headings (§7, §13) | no tab added; *Stack count* has five rows, *Icon* three |
| Class-color companion beside each swatch, never grayed for it (§17) | holds. Graying a swatch under its section's own switch is a different parent |
| Font size as a percent of the button (§16) | kept, ruled 2026-12-09 |
| Look stays with the skin (§25) | D-1 adds no font or color row |
| Defaults keep today's look (§26) | D-1 and D-2 start on today's values |
| Migration (`savedvariables-§1`) | none needed |
| Density (§34) | Button appearance goes from 15 rows to 20 in four sections, longest 8 |

## Trade-offs

- D-1 leaves cooldown numbers to the game. Styling them here would mean a second way to turn on the same thing.
- D-2 fades and does not hide. Hiding would move the other buttons, which the game forbids in combat.
- D-6 to D-9 gray rows instead of hiding them, so a player can still see what a switch controls.
- Other tabs of the Macro Bar page stay live while *Enable macro bar* is off, so the bar can be set up before it is shown.

## Fixed by design, draft

| Element | Where | Fixed value | Why | Re-open when | Ruled |
|---|---|---|---|---|---|
| Layer the bar and its flyouts draw in | `core/Constants.lua` `LAYERS.STRATA` | bar MEDIUM, flyout DIALOG | A value a setting would break: the flyout has to open over the bar and over other bars. | A player asks for the bar above or below another addon's frame | pending |
| Cooldown numbers on the buttons | `modules/MacroBarButton.lua` | follow the game | The game's own *Show numbers for cooldowns* option already turns them on and off for every action button. | A player asks for numbers on this bar only (#8 stays open for it) | pending |
| How often a faded bar checks for the mouse | `modules/MacroBar.lua:55` | every 0.1 seconds | No player meaning: faster shows nothing new, slower feels late. | The fade moves to mouse events | pending |
| Longest cooldown treated as the global cooldown | `core/Constants.lua:34` | 1.6 seconds | No player meaning: it only tells the global cooldown from a real one. *Show GCD swipe* is the player's control. | The client changes the length of the global cooldown | pending |
| Smallest and largest label text | `core/MacroBarLayout.lua:318` | 6 and 24 points | A value a setting would break: smaller is unreadable and larger does not fit the largest button. | The largest button size changes | pending |
| When a heal-over-time potion beats an instant one | `modules/Ranker.lua:75` | when it restores over 20% more | No player reaches for the number: moving an item in the category's list overrides it. | A player asks for the choice, or potions change | pending |
| What the ranking weighs besides stats | `modules/Ranker.lua:44` | conjured items first, then percent food, quality, item level | The weights only mean something together. The list order, blocking and *Stat Priority* are the player's controls, and *Rank score* explains each result. | #3 (stat weights) is taken up | pending |
| Longest buff that still counts as a combat potion | `core/Classifier.lua:157` | 60 seconds | No player meaning: it sorts potions from flasks. | A combat potion ships with a longer buff | pending |
| How long a discovered item is remembered | `modules/Selector.lua:633` | 30 days after it was last in the bags | No player meaning: the item comes back the moment it is carried again, and added items are never dropped. | A player reports a list entry going missing | pending |
| Macro names, and the limits on writing them | `defaults/Categories.lua`, `modules/MacroManager.lua:19` | `KCM_*`; 255 characters, 120 account macros, out of combat, 3 tries | Client limits, and action bars hold the macros by name. | The client lifts a limit | pending |
| The chat line an empty macro prints | `defaults/Categories.lua:45` | one line per press | It says why nothing happened. | A player reports it as noise | pending |
| How long an open page waits before it redraws | `settings/OptionsShim.lua:87` | 1 second after the last bag change, 3 at most | No player meaning: it keeps the list still while looting. | A player reports a stale list | pending |
| Rows a Macros list draws at once | `settings/Category.lua:877` | 8, then 3 at a time | A performance value held by the perf suite. | A budget moves | pending |
| Row, icon and button sizes in the settings lists | `modules/KCMItemRow.lua:40`, `modules/KCMMacroDragIcon.lua:37`, `settings/Category.lua:66`, `settings/MacroBarSlots.lua:75`, `settings/StatPriority.lua:128` | rows 26 to 40 px, icons 18 to 36 px | Complex window geometry (`options-ui-§25`): the drag math is sized to it. | A player asks for denser rows | pending |
| How faded an entry you cannot use looks in a list | `modules/KCMItemRow.lua:60`, `modules/KCMIconButton.lua`, `modules/KCMScoreButton.lua` | 40%, and 50% for a disabled button | No player meaning beyond "not available". | The skins gain a value for it | pending |
| Seed probe pacing and the skin picker's delay | `core/SeedProbe.lua:39`, `core/ConsumableMaster.lua:859` | batches per frame; 2 seconds after login | A developer tool, and a window shown once. | LibKa0s changes when the picker opens | pending |
