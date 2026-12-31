# 01 - Inventory (2026-12-31, second review)

- **Addon:** Ka0s Consumable Master 2.2.0, `92ba15f`
- **Vendored LibKa0s:** v1.152.0
- **Standard:** v2.154.0
- **Clients:** retail and forever. The schema has 111 rows on Retail and 109 on Forever. Rows on one client only are
  marked in the Label column. *Skin* and *Empty macro icon* start on a different value on each client.
- **Follows:** `docs/settings/2026-12-31/` (closed, nothing to build).

The standard gained `options-ui-§36` (a settings page has no save box), so every row was read again. The rows were
dumped from the real schema at `53b653b`, the last inventory, and at `92ba15f`, under both client profiles, and
compared field by field: page, tab, section, path, label, tooltip as drawn, default, bounds, conditions and choices.
The two dumps are the same on Retail and on Forever, so the table below is carried over. The elements and knobs were
read again where code changed:

| Change | What it can affect | Read again |
|---|---|---|
| LibKa0s v1.152.0 (`bc0a206`) | text box rows, the page and full resets | all rows and both resets. The schema has no text box row, and the resets restore the same settings. |
| DC-1 to DC-15 (`ad2ebe9`) | debug lines, `/cm diagnostics`, how often a drag is saved | the two new knobs below. No row, label or drawing moved. |
| Profile handler split (`a9a1695`) | what a profile switch applies again | the same steps in the same order, without the save box call |
| Settings docs and smoke rows | the row counts, BAR-63 | they match the panel |

## Settings rows

19 on General, 80 on Macro Bar, 11 on Macros (9 on Forever) and 1 on Stat Priority. The Skin tab is drawn by the
library; the addon's own words on those eight rows are seen only through `/cm`. The two rows on Macro Bar > Buttons,
the map and order rows on Macros, and *Stat priority* are drawn as lists, not as single controls.

| Page | Tab | Section | Path | Type | Label | Label chars | Tooltip (as read) | Default | min / max / step | solo / skipRender / disabledIf / shownWhen | Composed by | Read by | Surface it changes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| General | Master controls | (none) | `enabled` | bool | Enable Consumable Master | 24 | Turn the addon off without unloading it. Default: on. | on | n/a | none | `O.MasterControls` | core/LifecycleSetup.lua | the whole addon |
| General | Master controls | (none) | `visibility` | string | General visibility | 18 | When this addon's display is shown at all. Default: Always. | Always | n/a | none | `O.MasterControls` | core/MacroBarModel.lua | when the bar shows |
| General | Master controls | (none) | `scale` | number | Master scale | 12 | Scales the whole addon's display. Multiplies Bar scale (Macro Bar > Layout). Default: 1. | 1 | 0.5 / 2 / 0.05 | none | `O.MasterControls` | modules/MacroBar.lua | the bar, scale |
| General | Master controls | (none) | `alpha` | number | Master opacity | 14 | Opacity of the whole addon's display. Multiplies Bar opacity and Faded opacity (Macro Bar > General). Default: 100%. | 1 | 0 / 1 / 0.05 | none | `O.MasterControls` | modules/MacroBar.lua | the bar, opacity |
| General | Master controls | (none) | `macroBar.locked` | bool | Lock frame | 10 | Stop the frame being dragged. While it is unlocked the display shows placeholder content, or your own content, so it can be seen and placed; this is the addon's test mode. Default: off. | off | n/a | none | `O.MasterControls` | modules/MacroBar.lua | the drag strip and the unlock wash |
| General | Master controls | (none) | `state.debugConsole` | bool | Debug console | 13 | Show this session's developer log window. Default: off. | off | n/a | none | `O.MasterControls` | core/DebugLogSetup.lua | the debug console |
| General | Master controls | (none) | `global.minimap.shown` | bool | Minimap button | 14 | Show this addon's button on the minimap. Default: on. | on | n/a | none | `O.MasterControls` | core/LauncherSetup.lua | the minimap button |
| General | Window | (none) | `general.fade` | bool | Fade windows and displays | 25 | Fade this addon's windows and displays in when they open and out when they close, instead of showing and hiding them at once. Default: on. | on | n/a | none | `O.FadeRows` | LibKa0s Fader | windows and the bar opening and closing |
| General | Window | (none) | `general.fadeIn` | number | Fade-in duration (s) | 20 | How long a window or display takes to fade in, in seconds. 0 shows it at once. Default: 0.2 seconds. | 0.2 | 0 / 1 / 0.05 | disabledIf (composer) | `O.FadeRows` | LibKa0s Fader | windows and the bar opening and closing |
| General | Window | (none) | `general.fadeOut` | number | Fade-out duration (s) | 21 | How long a window or display takes to fade out, in seconds. 0 hides it at once. Default: 0.2 seconds. | 0.2 | 0 / 1 / 0.05 | disabledIf (composer) | `O.FadeRows` | LibKa0s Fader | windows and the bar opening and closing |
| General | Window | (none) | `general.toolScale` | number | Tool window scale | 17 | Scales this addon's debug console, copy, performance, icon and skin picker windows. Separate from Master scale. Default: 1. | 1 | 0.5 / 2 / 0.05 | none | `O.FadeRows` | LibKa0s windows | console and tool windows |
| General | Skin | (none) | `skin.source` | string | Skin source | 11 | Where this addon's look comes from: the Ka0s skin chosen below, or EllesmereUI. | Ka0s skins | n/a | skipRender | host row; the library draws the tab | core/SkinSetup.lua | every painted surface |
| General | Skin | (none) | `skin.skin` | string | Skin | 4 | The Ka0s skin this addon wears. Changes the macro bar and every panel right away. | Ka0s Default | n/a | skipRender | host row; the library draws the tab | core/SkinSetup.lua | every painted surface |
| General | Skin | (none) | `skin.ignorePanel` | bool | Ignore settings panel | 21 | Keep this addon's settings panel in the game's own look. The macro bar still wears the skin. | on | n/a | skipRender | host row; the library draws the tab | core/SkinSetup.lua | every painted surface |
| General | Skin | (none) | `skin.ignoreFonts` | bool | Ignore fonts | 12 | Keep every font in this addon as the game draws it. The skin still colors the text. | off | n/a | skipRender | host row; the library draws the tab | core/SkinSetup.lua | every painted surface |
| General | Skin | (none) | `skin.font` | string | Font | 4 | The font this addon's text uses, over the skin's own. Empty keeps the skin's. | (empty) | n/a | skipRender | host row; the library draws the tab | core/SkinSetup.lua | every painted surface |
| General | Skin | (none) | `skin.texture` | string | Texture | 7 | The texture this addon's bars use, over the skin's own. Empty keeps the skin's. | (empty) | n/a | skipRender | host row; the library draws the tab | core/SkinSetup.lua | every painted surface |
| General | Skin | (none) | `skin.outline` | string | Font outline | 12 | Where the skin outlines this addon's text: all of it, the macro bar's text only, or nowhere. | HUD text only | n/a | skipRender | host row; the library draws the tab | core/SkinSetup.lua | every painted surface |
| General | Skin | (none) | `skin.pickerSeen` | bool | Skin picker seen | 16 | Whether the first-run skin picker was closed on this profile. | off | n/a | skipRender | host row; the library draws the tab | core/SkinSetup.lua | every painted surface |
| Macro Bar | General | (none) | `macroBar.enabled` | bool | Enable macro bar | 16 | Turn the macro bar on. While it is off, the bar is hidden and does no work. Default: on. | on | n/a | none | host | modules/MacroBar.lua | the macro bar |
| Macro Bar | General | Visibility | `macroBar.combatMode` | string | Combat visibility | 17 | When the bar shows, in and out of combat. It changes the moment combat starts or ends. The bar also has to be allowed by General visibility on the General page > Master controls. Default: Always. | Always | n/a | none | host | core/MacroBarModel.lua | when and how strongly the bar shows |
| Macro Bar | General | Visibility | `macroBar.fadeUnlessHover` | bool | Fade unless hovered | 19 | Keep the bar faded until you move the mouse over it. Faded buttons still work; only their opacity changes. Default: off. | off | n/a | none | host | modules/MacroBar.lua | when and how strongly the bar shows |
| Macro Bar | General | Visibility | `macroBar.alpha` | number | Bar opacity | 11 | Opacity of the whole bar when it is not faded out. Default: 100%. Multiplied by Master opacity on the General page > Master controls. | 1 | 0.1 / 1 / 0.05 | none | host | modules/MacroBar.lua | when and how strongly the bar shows |
| Macro Bar | General | Visibility | `macroBar.fadeAlpha` | number | Faded opacity | 13 | Opacity of the bar while it is faded. 0% hides it until you move the mouse over it. Default: 15%. Needs Fade unless hovered. Multiplied by Master opacity on the General page > Master controls. | 0.15 | 0 / 1 / 0.05 | disabledIf (composer) | host | modules/MacroBar.lua | when and how strongly the bar shows |
| Macro Bar | General | Visibility | `macroBar.tooltips` | bool | Show tooltips | 13 | Show the picked item's or spell's tooltip when you hover a bar button or a flyout entry. Default: on. | on | n/a | none | host | modules/MacroBarButton.lua | the hover tooltip |
| Macro Bar | Layout | Arrangement | `macroBar.orientation` | string | Orientation | 11 | Which axis the buttons fill first. Horizontal runs along a row then wraps to the next row; Vertical runs down a column then wraps to the next column. Default: Horizontal (fill rows). | Horizontal (fill rows) | n/a | none | host | core/MacroBarLayout.lua | the bar layout |
| Macro Bar | Layout | Arrangement | `macroBar.perRow` | number | Buttons per row | 15 | How many buttons fit along the axis the bar fills first - a row when the orientation is Horizontal, a column when it is Vertical. The maximum puts every macro on one line. Default: 16. | 16 | 1 / 16 / 1 | none | host | core/MacroBarLayout.lua | the bar layout |
| Macro Bar | Layout | Arrangement | `macroBar.growthH` | string | Horizontal growth direction | 27 | Which way new buttons are added across the bar. Default: Right. | Right | n/a | none | host | core/MacroBarLayout.lua | the bar layout |
| Macro Bar | Layout | Arrangement | `macroBar.growthV` | string | Vertical growth direction | 25 | Which way new buttons are added up and down the bar. Default: Down. | Down | n/a | none | host | core/MacroBarLayout.lua | the bar layout |
| Macro Bar | Layout | Size and spacing | `macroBar.buttonSize` | number | Button size (px) | 16 | Width and height of each button, in pixels. Default: 36 px. | 36 | 16 / 64 / 1 | none | host | core/MacroBarLayout.lua | the bar layout |
| Macro Bar | Layout | Size and spacing | `macroBar.spacing` | number | Button spacing (px) | 19 | Gap between adjacent buttons, in pixels. Default: 4 px. | 4 | 0 / 24 / 1 | none | host | core/MacroBarLayout.lua | the bar layout |
| Macro Bar | Layout | Size and spacing | `macroBar.padding` | number | Bar padding (px) | 16 | Inset between the outer buttons and the edge of the bar's backdrop, in pixels. Default: 4 px. | 4 | 0 / 24 / 1 | none | host | core/MacroBarLayout.lua | the bar layout |
| Macro Bar | Layout | Size and spacing | `macroBar.scale` | number | Bar scale | 9 | Scales this bar, buttons and backdrop together. Default: 1. Multiplied by Master scale on the General page > Master controls. | 1 | 0.5 / 2 / 0.05 | none | host | core/MacroBarLayout.lua | the bar layout |
| Macro Bar | Bar appearance | Background | `macroBar.barBackdrop` | bool | Show background | 15 | Draw a filled backdrop behind the buttons. Default: on. | on | n/a | none | host | modules/MacroBar.lua | the bar background |
| Macro Bar | Bar appearance | Background | `macroBar.barBackdropColor` | color | Background color | 16 | The background color. Not read while Use class color is on, except for its opacity, which always applies. Default: the skin's color. Needs Show background. | 0, 0, 0, 0.5 | n/a | disabledIf (composer) | `H.ColorPair` | modules/MacroBar.lua | the bar background |
| Macro Bar | Bar appearance | Background | `macroBar.useClassColorBarBackdrop` | bool | Use class color | 15 | Take this color from the class color instead of the swatch beside it. Default: off. Needs Show background. | off | n/a | disabledIf (composer) | `H.ColorPair` | modules/MacroBar.lua | the bar background |
| Macro Bar | Bar appearance | Background | `macroBar.barBackdropColorFromSkin` | bool | Use the skin's color | 20 | Fill the bar's backdrop with the skin's color. Background color is not read while this is on. Default: on. Needs Show background. | on | n/a | disabledIf (composer) | host `extra` row | modules/MacroBar.lua | the bar background |
| Macro Bar | Bar appearance | Border | `macroBar.barBorder` | bool | Show border | 11 | Draw a border around the bar and around the flyout panel. Default: on. | on | n/a | disabledIf (composer) | `H.BorderGroup` | modules/MacroBar.lua | the bar's and the flyout's border |
| Macro Bar | Bar appearance | Border | `macroBar.barBorderStyle` | string | Border style | 12 | LibSharedMedia border texture for the bar's and the flyout panel's edge. Any border another addon registers shows up here too. Default: the skin's border. | None | n/a | disabledIf (composer) | `H.BorderGroup` | modules/MacroBar.lua | the bar's and the flyout's border |
| Macro Bar | Bar appearance | Border | `macroBar.barBorderSize` | number | Border thickness (px) | 21 | Thickness of the bar's and the flyout panel's border, in pixels. Default: 4 px. | 4 | 1 / 16 / 1 | disabledIf (composer) | `H.BorderGroup` | modules/MacroBar.lua | the bar's and the flyout's border |
| Macro Bar | Bar appearance | Border | `macroBar.barBorderColor` | color | Border color | 12 | Color and opacity of the bar's and the flyout panel's border. Not read while Use class color is on, except for its opacity, which always applies. Default: the skin's color. | 0.25, 0.25, 0.25, 1 | n/a | none | `H.BorderGroup` | modules/MacroBar.lua | the bar's and the flyout's border |
| Macro Bar | Bar appearance | Border | `macroBar.useClassColorBarBorder` | bool | Use class color | 15 | Draw this border in the class color instead of the swatch beside it. Default: off. | off | n/a | none | `H.BorderGroup` | modules/MacroBar.lua | the bar's and the flyout's border |
| Macro Bar | Bar appearance | Border | `macroBar.barBorderStyleFromSkin` | bool | Use the skin's border | 21 | Draw this border in the skin's border style and thickness. A skin with no border style of its own leaves them to the pickers and Show border. Default: on. | on | n/a | none | `H.BorderGroup` | modules/MacroBar.lua | the bar's and the flyout's border |
| Macro Bar | Bar appearance | Border | `macroBar.barBorderColorFromSkin` | bool | Use the skin's color | 20 | Draw the bar's and the flyout's border in the skin's color. Border color is not read while this is on. Default: on. | on | n/a | none | host `extra` row | modules/MacroBar.lua | the bar's and the flyout's border |
| Macro Bar | Button appearance | Background | `macroBar.buttonBackdrop` | bool | Show background | 15 | Fill each button behind its icon. Visible mainly while an icon is still loading. Default: on. | on | n/a | none | host | modules/MacroBarButton.lua | button background and border |
| Macro Bar | Button appearance | Background | `macroBar.buttonBackdropColor` | color | Background color | 16 | The background color. Not read while Use class color is on, except for its opacity, which always applies. Default: the skin's color. Needs Show background. | 0, 0, 0, 0.6 | n/a | disabledIf (composer) | `H.ColorPair` | modules/MacroBarButton.lua | button background and border |
| Macro Bar | Button appearance | Background | `macroBar.useClassColorButtonBackdrop` | bool | Use class color | 15 | Take this color from the class color instead of the swatch beside it. Default: off. Needs Show background. | off | n/a | disabledIf (composer) | `H.ColorPair` | modules/MacroBarButton.lua | button background and border |
| Macro Bar | Button appearance | Background | `macroBar.buttonBackdropColorFromSkin` | bool | Use the skin's color | 20 | Fill each button with the skin's color. Background color is not read while this is on. Default: on. Needs Show background. | on | n/a | disabledIf (composer) | host `extra` row | modules/MacroBarButton.lua | button background and border |
| Macro Bar | Button appearance | Border | `macroBar.buttonBorder` | bool | Show border | 11 | Draw a border around this element. Default: on. | on | n/a | none | `H.BorderGroup` | modules/MacroBarButton.lua | button background and border |
| Macro Bar | Button appearance | Border | `macroBar.buttonBorderStyle` | string | Border style | 12 | The border texture. Default: the skin's border. | Blizzard Tooltip | n/a | disabledIf `macroBar.buttonBorderStyleFromSkin` | `H.BorderGroup` | modules/MacroBarButton.lua | button background and border |
| Macro Bar | Button appearance | Border | `macroBar.buttonBorderSize` | number | Border thickness (px) | 21 | Border edge width, in pixels. Default: 4 px. | 4 | 1 / 16 / 1 | disabledIf `macroBar.buttonBorderStyleFromSkin` | `H.BorderGroup` | modules/MacroBarButton.lua | button background and border |
| Macro Bar | Button appearance | Border | `macroBar.buttonBorderColor` | color | Border color | 12 | The color the border is drawn in. Not read while Use class color is on, except for its opacity, which always applies. Default: the skin's color. | 0, 0, 0, 1 | n/a | none | `H.BorderGroup` | modules/MacroBarButton.lua | button background and border |
| Macro Bar | Button appearance | Border | `macroBar.useClassColorButtonBorder` | bool | Use class color | 15 | Draw this border in the class color instead of the swatch beside it. Default: off. | off | n/a | none | `H.BorderGroup` | modules/MacroBarButton.lua | button background and border |
| Macro Bar | Button appearance | Border | `macroBar.buttonBorderStyleFromSkin` | bool | Use the skin's border | 21 | Draw this border in the skin's icon border style and thickness. The border style and thickness pickers are not read while this is on. Default: on. | on | n/a | none | `H.BorderGroup` | modules/MacroBarButton.lua | button background and border |
| Macro Bar | Button appearance | Border | `macroBar.buttonBorderOffset` | number | Border offset (px) | 18 | Pushes the border outward, away from the icon. Raise this if a thick border is bleeding over the artwork; 0 draws it centered on the button's edge. Default: 2 px. Needs Show border. | 2 | 0 / 16 / 1 | disabledIf (composer) | host `extra` row | modules/MacroBarButton.lua | button background and border |
| Macro Bar | Button appearance | Border | `macroBar.buttonBorderColorFromSkin` | bool | Use the skin's color | 20 | Draw each button's border in the skin's color. Border color is not read while this is on. Default: on. | on | n/a | none | host `extra` row | modules/MacroBarButton.lua | button background and border |
| Macro Bar | Button appearance | Icon | `macroBar.iconZoom` | number | Icon zoom (%) | 13 | Crops this percentage off each side of the icon. A little zoom trims the dark edge baked into most item icons so it doesn't read as a second border. Default: 8%. | 8 | 8 / 40 / 1 | none | host | modules/MacroBarButton.lua | button and flyout icons |
| Macro Bar | Button appearance | Icon | `macroBar.showGCD` | bool | Show GCD swipe | 14 | Show the short swipe every button makes after you use an ability. While it is off, the last second or so of a real cooldown is hidden too. Default: off. | off | n/a | none | host | modules/MacroBarButton.lua | cooldown swipe |
| Macro Bar | Button appearance | Icon | `macroBar.emptyAlpha` | number | Empty button opacity | 20 | Opacity of a button's icon while its macro has nothing to use. Clicking it still says why. Default: 100%. | 1 | 0.1 / 1 / 0.05 | none | host | modules/MacroBarButton.lua | a button with nothing to use |
| Macro Bar | Button appearance | Stack count | `macroBar.showCount` | bool | Show stack count | 16 | Show how many of the picked item you carry, on each button and flyout entry. Default: on. | on | n/a | none | host | modules/MacroBarButton.lua | stack count on buttons and flyout entries |
| Macro Bar | Button appearance | Stack count | `macroBar.countSize` | number | Count size (px, 0 = game) | 25 | Height of the stack count, in pixels. 0 keeps the game's own size. Default: 0 px. Needs Show stack count. | 0 | 0 / 32 / 1 | disabledIf (composer) | host | modules/MacroBarButton.lua, core/MacroBarLayout.lua | stack count on buttons and flyout entries |
| Macro Bar | Button appearance | Stack count | `macroBar.countPoint` | string | Count anchor point | 18 | The point of the button the stack count is pinned to. Default: Bottom right. Needs Show stack count. | Bottom right | n/a | disabledIf (composer) | host | modules/MacroBarButton.lua, core/MacroBarLayout.lua | stack count on buttons and flyout entries |
| Macro Bar | Button appearance | Stack count | `macroBar.countOffsetX` | number | X offset (px) | 13 | Horizontal offset from the anchor, in pixels. Default: -2 px. Needs Show stack count. | -2 | -20 / 20 / 1 | disabledIf (composer) | host | modules/MacroBarButton.lua, core/MacroBarLayout.lua | stack count on buttons and flyout entries |
| Macro Bar | Button appearance | Stack count | `macroBar.countOffsetY` | number | Y offset (px) | 13 | Vertical offset from the anchor, in pixels. Default: 2 px. Needs Show stack count. | 2 | -20 / 20 / 1 | disabledIf (composer) | host | modules/MacroBarButton.lua, core/MacroBarLayout.lua | stack count on buttons and flyout entries |
| Macro Bar | Text | Content | `macroBar.buttonLabel` | bool | Show button labels | 18 | Label each button with its category name. The text scales with the button size. Default: on. | on | n/a | none | host | modules/MacroBarButton.lua | the button labels |
| Macro Bar | Text | Content | `macroBar.labelText` | string | Label text | 10 | Auto uses the full category name and falls back to a short form only when the full one won't fit inside the button. Default: Always short name. Needs Show button labels. | Always short name | n/a | disabledIf (composer) | host | modules/MacroBarButton.lua | the button labels |
| Macro Bar | Text | Position | `macroBar.labelPoint` | string | Label anchor point | 18 | The point of the button the label is pinned to. Default: Bottom center. Needs Show button labels. | Bottom center | n/a | disabledIf (composer) | host | core/MacroBarLayout.lua | the button labels |
| Macro Bar | Text | Position | `macroBar.labelPlacement` | string | Label placement | 15 | Inside draws the label over the icon; Outside pushes it just beyond that edge of the button. Outside labels can overlap a neighboring button when spacing is tight. Default: Outside the button. Needs Show button labels. | Outside the button | n/a | disabledIf (composer) | host | core/MacroBarLayout.lua | the button labels |
| Macro Bar | Text | Position | `macroBar.labelOffsetX` | number | Label X offset (px) | 19 | Horizontal offset from the anchor, in pixels. Default: 0 px. Needs Show button labels. | 0 | -20 / 20 / 1 | disabledIf (composer) | host | core/MacroBarLayout.lua | the button labels |
| Macro Bar | Text | Position | `macroBar.labelOffsetY` | number | Label Y offset (px) | 19 | Vertical offset from the anchor, in pixels. Default: 3 px. Needs Show button labels. | 3 | -20 / 20 / 1 | disabledIf (composer) | host | core/MacroBarLayout.lua | the button labels |
| Macro Bar | Text | Font | `macroBar.labelFont` | string | Font | 4 | The face this text is drawn in. Default: the skin's font. Needs Show button labels. | Ka0s Prototype | n/a | disabledIf (composer) | `H.FontGroup` | modules/MacroBarButton.lua | the button labels |
| Macro Bar | Text | Font | `macroBar.labelScale` | number | Font size | 9 | Label font size, as a percentage of the button's size (%), so labels stay proportional when you resize the bar. Clamped to a legible 6-24pt. Default: 25. Needs Show button labels. | 25 | 10 / 50 / 1 | disabledIf (composer) | `H.FontGroup` | core/MacroBarLayout.lua | the button labels |
| Macro Bar | Text | Font | `macroBar.labelColor` | color | Font color | 10 | The color the text is drawn in. Not read while Use class color is on, except for its opacity, which always applies. Default: the skin's color. Needs Show button labels. | 1, 0.82, 0, 1 | n/a | disabledIf (composer) | `H.FontGroup` | modules/MacroBarButton.lua | the button labels |
| Macro Bar | Text | Font | `macroBar.useClassColorLabel` | bool | Use class color | 15 | Draw this text in the class color instead of the swatch beside it. Default: off. Needs Show button labels. | off | n/a | disabledIf (composer) | `H.FontGroup` | modules/MacroBarButton.lua | the button labels |
| Macro Bar | Text | Font | `macroBar.labelFlags` | string | Font flags | 10 | Outline and monochrome rendering. From skin follows Font outline on the General page > Skin; any other choice is drawn as picked. Default: From skin. Needs Show button labels. | From skin | n/a | disabledIf (composer) | `H.FontGroup` | modules/MacroBarButton.lua | the button labels |
| Macro Bar | Text | Font | `macroBar.labelShadow` | bool | Font shadow | 11 | Draw a soft shadow behind the text, for legibility over bright art. Default: off. Needs Show button labels. | off | n/a | disabledIf (composer) | `H.FontGroup` | modules/MacroBarButton.lua | the button labels |
| Macro Bar | Text | Font | `macroBar.labelFontFromSkin` | bool | Use the skin's font | 19 | Draw this text in the skin's font. The font picker is not read while this is on. The skin and its font are set on the General page > Skin. Default: on. Needs Show button labels. | on | n/a | disabledIf (composer) | `H.FontGroup` | modules/MacroBarButton.lua | the button labels |
| Macro Bar | Text | Font | `macroBar.labelColorFromSkin` | bool | Use the skin's color | 20 | Draw the button labels in the skin's color. Font color is not read while this is on. Default: on. Needs Show button labels. | on | n/a | disabledIf (composer) | host `extra` row | modules/MacroBarButton.lua | the button labels |
| Macro Bar | Text | Font | `macroBar.labelShadowFromSkin` | bool | Use the skin's shadow | 21 | Draw the skin's shadow behind the labels. Font shadow is not read while this is on. Default: on. Needs Show button labels. | on | n/a | disabledIf (composer) | host `extra` row | modules/MacroBarButton.lua | the button labels |
| Macro Bar | Flyout | Behavior | `macroBar.flyout` | bool | Enable flyout | 13 | Turn the flyout on: a small arrow on each button that opens every item or spell in that category you can use now. While it is off, the buttons have no arrow. Entries look like the bar's buttons (Macro Bar > Button appearance), and the panel's border is Macro Bar > Bar appearance > Border. Default: on. | on | n/a | none | host | modules/MacroBarFlyout.lua | the flyout |
| Macro Bar | Flyout | Behavior | `macroBar.flyoutAutoClose` | number | Auto-close delay (seconds, 0 = off) | 35 | How long to wait before closing an open flyout you are not using. Moving the mouse away or clicking always closes it at once. Default: 1 second. Needs Enable flyout. | 1 | 0 / 30 / 0.5 | disabledIf (composer) | host | modules/MacroBarFlyout.lua | the flyout |
| Macro Bar | Flyout | Behavior | `macroBar.flyoutMax` | number | Maximum flyout entries | 22 | The most entries a flyout shows. With more to offer, it shows the top-ranked ones. Default: 12. Needs Enable flyout. | 12 | 1 / 16 / 1 | disabledIf (composer) | host | modules/MacroBarFlyout.lua | the flyout |
| Macro Bar | Flyout | Behavior | `macroBar.flyoutInvert` | bool | Reverse flyout order | 20 | By default the highest-ranked item sits closest to the button. Turn this on to put it furthest away. Default: off. Needs Enable flyout. | off | n/a | disabledIf (composer) | host | modules/MacroBarFlyout.lua | the flyout |
| Macro Bar | Flyout | Placement | `macroBar.flyoutPoint` | string | Flyout side | 11 | Which edge the arrow sits on, and the direction the flyout grows from there. Default: Top. Needs Enable flyout. | Top | n/a | disabledIf (composer) | host | core/MacroBarLayout.lua | the flyout |
| Macro Bar | Flyout | Placement | `macroBar.flyoutGap` | number | Spacing from button (px) | 24 | Gap between the button and the first flyout entry, in pixels. Raise it if a thick border overlaps the flyout. Default: 4 px. Needs Enable flyout. | 4 | 0 / 20 / 1 | disabledIf (composer) | host | core/MacroBarLayout.lua | the flyout |
| Macro Bar | Flyout | Placement | `macroBar.flyoutScale` | number | Flyout button size (% of button) | 32 | Flyout entry size as a percentage of the main button size. Default: 100%. Needs Enable flyout. | 100 | 40 / 150 / 5 | disabledIf (composer) | host | core/MacroBarLayout.lua | the flyout |
| Macro Bar | Flyout | Placement | `macroBar.flyoutSpacing` | number | Flyout spacing (px) | 19 | Gap between flyout entries, in pixels. Default: 2 px. Needs Enable flyout. | 2 | 0 / 16 / 1 | disabledIf (composer) | host | core/MacroBarLayout.lua | the flyout |
| Macro Bar | Flyout | Placement | `macroBar.flyoutPadding` | number | Flyout padding (px) | 19 | Inset between the flyout's entries and the edge of its panel, in pixels. Default: 3 px. Needs Enable flyout. | 3 | 0 / 16 / 1 | disabledIf (composer) | host | core/MacroBarLayout.lua | the flyout |
| Macro Bar | Flyout | Background | `macroBar.flyoutBackdrop` | bool | Show background | 15 | Draw a panel behind the flyout. Worth keeping on: without it, a flyout opening over a second row of bar buttons looks just like more bar. Its border is Macro Bar > Bar appearance > Border. Default: on. Needs Enable flyout. | on | n/a | disabledIf (composer) | host | modules/MacroBarFlyout.lua | the flyout |
| Macro Bar | Flyout | Background | `macroBar.flyoutBackdropColor` | color | Background color | 16 | The background color. Not read while Use class color is on, except for its opacity, which always applies. Default: the skin's color. Needs Show background. | 0, 0, 0, 0.85 | n/a | disabledIf (composer) | `H.ColorPair` | modules/MacroBarFlyout.lua | the flyout |
| Macro Bar | Flyout | Background | `macroBar.useClassColorFlyoutBackdrop` | bool | Use class color | 15 | Take this color from the class color instead of the swatch beside it. Default: off. Needs Show background. | off | n/a | disabledIf (composer) | `H.ColorPair` | modules/MacroBarFlyout.lua | the flyout |
| Macro Bar | Flyout | Background | `macroBar.flyoutBackdropColorFromSkin` | bool | Use the skin's color | 20 | Fill the flyout's panel with the skin's color. Background color is not read while this is on. Default: on. Needs Show background. | on | n/a | disabledIf (composer) | host `extra` row | modules/MacroBarFlyout.lua | the flyout |
| Macro Bar | Flyout | Indicator | `macroBar.flyoutIndicatorScale` | number | Shaded band thickness (% of icon) | 33 | How deep the shaded strip across the icon is, as a percentage of the button - so it keeps its proportions when you resize the bar. Raise it for an easier hover target; it is capped at half the button, and the button label automatically moves clear when the two share an edge. Default: 33%. Needs Enable flyout. | 33 | 5 / 50 / 1 | disabledIf (composer) | host | core/MacroBarLayout.lua | the flyout |
| Macro Bar | Flyout | Indicator | `macroBar.flyoutArrowScale` | number | Arrow size (% of band) | 22 | Arrow size as a percentage of the shaded band's thickness. Over 100% the arrow deliberately overflows the band onto the icon, which keeps it readable on small buttons. Default: 100%. Needs Enable flyout. | 100 | 25 / 250 / 5 | disabledIf (composer) | host | core/MacroBarLayout.lua | the flyout |
| Macro Bar | Flyout | Indicator | `macroBar.flyoutShadeColor` | color | Shaded band color | 17 | The shaded band color. Not read while Use class color is on, except for its opacity, which always applies. Default: the skin's color. Needs Enable flyout. | 0, 0, 0, 0.8 | n/a | disabledIf (composer) | `H.ColorPair` | modules/MacroBarFlyout.lua | the flyout |
| Macro Bar | Flyout | Indicator | `macroBar.useClassColorFlyoutShade` | bool | Use class color | 15 | Take this color from the class color instead of the swatch beside it. Default: off. Needs Enable flyout. | off | n/a | disabledIf (composer) | `H.ColorPair` | modules/MacroBarFlyout.lua | the flyout |
| Macro Bar | Flyout | Indicator | `macroBar.flyoutShadeColorFromSkin` | bool | Use the skin's color | 20 | Draw the shaded band in the skin's color. Shaded band color is not read while this is on. Default: on. Needs Enable flyout. | on | n/a | disabledIf (composer) | host `extra` row | modules/MacroBarFlyout.lua | the flyout |
| Macro Bar | Buttons | (none) | `macroBar.order` | order | Slot order | 10 | The order the macros sit in on the bar. Drag a button by its handle (Macro Bar > Buttons), or drop one button onto another on the bar itself to swap the two; Reset slot order puts the shipped order back. | the shipped order for this client | n/a | none | host | core/MacroBarModel.lua | button order |
| Macro Bar | Buttons | (none) | `macroBar.shown` | map | Buttons on the bar | 18 | Which macros have a button on the bar. A macro this does not name has one. | every macro | n/a | none | host | core/MacroBarModel.lua | which buttons are on the bar |
| Macros | Battle Rez | (none) | `categories.BATTLE_REZ.mouseover` | bool | Cast on mouseover (Retail only) | 17 | Rez whoever you are hovering (raid frame or corpse), falling back to your target. Turn off to act on your target only. Default: on. | on | n/a | none | host | modules/MacroManager.lua | the macro body |
| Macros | AIO Health | (none) | `categories.HP_AIO.enabled` | map | AIO Health: sub-categories in the macro | 39 | Which sub-categories the composite macro includes. One this does not name is included. | FOOD, HP_POT, HS | n/a | none | host | modules/Selector.lua, modules/MacroManager.lua | the macro body |
| Macros | AIO Health | (none) | `categories.HP_AIO.orderInCombat` | order | AIO Health: In Combat order | 27 | The order the in-combat sub-categories take in the macro body. | HS, HP_POT | n/a | none | host | modules/Selector.lua, modules/MacroManager.lua | the macro body |
| Macros | AIO Health | (none) | `categories.HP_AIO.orderOutOfCombat` | order | AIO Health: Out of Combat order | 31 | The order the out-of-combat sub-categories take in the macro body. | FOOD | n/a | none | host | modules/Selector.lua, modules/MacroManager.lua | the macro body |
| Macros | AIO Mana | (none) | `categories.MP_AIO.enabled` | map | AIO Mana: sub-categories in the macro | 37 | Which sub-categories the composite macro includes. One this does not name is included. | DRINK, MP_POT | n/a | none | host | modules/Selector.lua, modules/MacroManager.lua | the macro body |
| Macros | AIO Mana | (none) | `categories.MP_AIO.orderInCombat` | order | AIO Mana: In Combat order | 25 | The order the in-combat sub-categories take in the macro body. | MP_POT | n/a | none | host | modules/Selector.lua, modules/MacroManager.lua | the macro body |
| Macros | AIO Mana | (none) | `categories.MP_AIO.orderOutOfCombat` | order | AIO Mana: Out of Combat order | 29 | The order the out-of-combat sub-categories take in the macro body. | DRINK | n/a | none | host | modules/Selector.lua, modules/MacroManager.lua | the macro body |
| Macros | (band above the tabs) | (none) | `emptyMacroIcon` | number | Empty macro icon | 16 | The icon every macro shows while it has nothing to use. A macro with a pick always shows that pick's own icon. Shared by every macro on every tab. Default: a cooking pot. | 7704166 | n/a | none | host | modules/MacroManager.lua | the icon of an empty macro |
| Macros | Poison | (none) | `categories.POISON.lethal` | order | Poison: Lethal order (Retail only) | 20 | The order the macro tries the lethal poisons in. The first one you know is kept up (two with Dragon-Tempered Blades). | DEADLY, AMPLIFYING, INSTANT, WOUND | n/a | none | host | modules/Poison.lua | the macro body |
| Macros | Poison | (none) | `categories.POISON.nonLethal` | order | Poison: Non-lethal order (Retail only) | 24 | The order the macro tries the non-lethal poisons in. The first one you know is kept up (two with Dragon-Tempered Blades). | ATROPHIC, NUMBING, CRIPPLING | n/a | none | host | modules/Poison.lua | the macro body |
| Macros | Poison | (none) | `categories.POISON.enabled` | map | Poison: poisons in the macro (Retail only) | 28 | Which poisons the macro may cast. One this does not name may be cast. | none stored | n/a | none | host | modules/Poison.lua | the macro body |
| Macros | Poison | (none) | `categories.POISON.mainHand` | string | Main hand poison (Forever only) | 16 | The poison family this hand takes. The best rank of it you carry is used; with none, the best poison you carry of any family. Default: Instant. | Instant | n/a | none | host | modules/Poison.lua | the macro body |
| Macros | Poison | (none) | `categories.POISON.offHand` | string | Off hand poison (Forever only) | 15 | The poison family this hand takes. The best rank of it you carry is used; with none, the best poison you carry of any family. Default: Deadly. | Deadly | n/a | none | host | modules/Poison.lua | the macro body |
| Stat Priority | Priority | (none) | `statPriority` | map | Stat priority | 13 | Every spec's primary stat and ranked secondary stats, where you have changed them from the shipped ranking. Edited on this page or with /cm stat. | none stored | n/a | none | host | core/SpecHelper.lua | the ranking on spec-aware tabs |

Stored without a row, on purpose: the added, blocked, pinned and discovered items of each category (the lists on the
Macros page edit them), `macroState` (what each macro was last written with), the bar's dragged position, and
`skin.fullSkinReset` (a one-time migration mark).

## Elements

Marks: `R:` a settings row, `T:` a skin token, `L:` a library field, `/:` a slash option, `-` nothing yet,
`F` a row of `docs/settings-panel.md` > *Fixed by design*, `n/a` cannot apply. `hot` marks a value read on a path that runs often.

| Element | Where | Value today | Kind | Reached by |
|---|---|---|---|---|
| Macro bar: whether it shows | core/MacroBarModel.lua | always, both conditions agree | what shows | `R:macroBar.enabled`, `combatMode`, `R:visibility` |
| Macro bar: scale, opacity, faded opacity | modules/MacroBar.lua | 1, 100%, fade off | size, look | `R:macroBar.scale`, `alpha`, `fadeUnlessHover`, `fadeAlpha`, `R:scale`, `R:alpha`; `hot` |
| Macro bar: position | modules/MacroBar.lua | center of the screen | position | dragged while *Lock frame* is off; *Reset position*, `/:bar reset` |
| Macro bar: arrangement, button size, spacing, padding | core/MacroBarLayout.lua | one row, 36 px, 4 px, 4 px | size and position | `R:macroBar.orientation`, `perRow`, `growthH`, `growthV`, `buttonSize`, `spacing`, `padding` |
| Macro bar: background and border | modules/MacroBar.lua | the skin's | look | `T:bar.bg`, `T:bar.border`, `R:macroBar.barBackdrop*`, `barBorder*` |
| Macro bar: layer | core/Constants.lua | MEDIUM, flyout DIALOG | position | `F` |
| Which buttons are on the bar, and their order | core/MacroBarModel.lua | every macro, shipped order | what shows | `R:macroBar.shown`, `R:macroBar.order` |
| Button: background, border, icon crop | modules/MacroBarButton.lua | the skin's, 8% | look | `T:cm.buttonBg`, `T:cm.buttonBorder`, `R:macroBar.buttonBackdrop*`, `buttonBorder*`, `iconZoom` |
| Button: pressed and highlight art | modules/MacroBarButton.lua | the client's | look | `n/a`: game art (skinning-§9) |
| Stack count: shown | modules/MacroBarButton.lua | on | what shows | `R:macroBar.showCount` |
| Stack count: size, corner and offset | modules/MacroBarButton.lua (`BB.ApplyCount`), core/MacroBarLayout.lua | the game's number size, bottom right, -2 and 2 px | size and position | `R:macroBar.countSize`, `countPoint`, `countOffsetX`, `countOffsetY`; its face and color are `T:hud.*` |
| Cooldown swipe during the global cooldown | modules/MacroBarButton.lua | hidden | what shows | `R:macroBar.showGCD`; `hot` |
| Cooldown numbers | modules/MacroBarButton.lua | the game's own option | what shows | `F`: the game's *Show numbers for cooldowns* reaches it |
| Button with nothing to use | modules/MacroBarButton.lua (`BB.FadeEmpty`), core/MacroDisplay.lua (`IsEmpty`) | the empty icon at full strength | look | `R:emptyMacroIcon` for the picture, `R:macroBar.emptyAlpha` for how strongly it is drawn |
| Button labels: text, place, font, color | modules/MacroBarButton.lua, core/MacroBarLayout.lua | short name, bottom, outside, 25% | look, what shows | `R:macroBar.buttonLabel`, `label*` (15 rows), `T:hud.font` |
| Flyout: panel, side, entry size, gaps | modules/MacroBarFlyout.lua | above, 12 entries | look, size and position | `R:macroBar.flyout*` (18 rows), `T:cm.flyoutBg`, `T:cm.flyoutShade` |
| Flyout: border | modules/MacroBarFlyout.lua | the bar's border | look | `R:macroBar.barBorder*` (shared by an earlier ruling, and said in the tooltips) |
| Flyout arrow: picture and color | modules/MacroBarFlyout.lua | the library's `chevron-right` mark | look | `T:icon.arrow`, `R:macroBar.flyoutArrowScale`; the picture `L:Icons` (the shared catalog) |
| Tooltip over a button or entry: shown | core/MacroDisplay.lua | on | what shows | `R:macroBar.tooltips` |
| Tooltip over a button: contents and place | core/MacroDisplay.lua | the game's item or spell tooltip, beside the bar | what shows | contents `n/a`: the game's; place `L:Tooltip` |
| Drag strip and unlock wash | modules/MacroBar.lua | library strip, `menu.hover` wash | window | `R:macroBar.locked`, `L:DragHandle`, `T:menu.hover` |
| Macros page: item rows, add box, list rows | modules/KCMItemRow.lua, settings/Category*.lua | 26 to 28 px rows | window | colors `T:`; sizes `F` |
| Macros page: faded rows and buttons | modules/KCMItemRow.lua, modules/KCMIconButton.lua, modules/KCMScoreButton.lua | 40% and 50% | look | `F` |
| Buttons and Stat Priority lists | settings/MacroBarSlots.lua, settings/StatPriority.lua | 28 px rows, 18 px glyphs | window | colors `T:`; sizes `F` |
| Empty macro icon | modules/MacroManager.lua | one per client | look | `R:emptyMacroIcon` |
| Skin, console, skin picker, tool windows | core/SkinSetup.lua, core/DebugLogSetup.lua | the library's | window | `R:skin.*`, `R:general.toolScale`, `R:state.debugConsole`, `L:DebugLog` |
| Minimap button and its tooltip | core/LauncherSetup.lua | shown | launcher | `R:global.minimap.shown`, `L:Launcher` |
| Chat lines, and the line an empty macro prints | defaults/Categories.lua, modules/MacroManager.lua | printed as they happen | chat | `F` |

## Knobs

| Knob | Where | Value today | Unit | Used by | Reached by |
|---|---|---|---|---|---|
| How often the faded bar checks for the mouse | modules/MacroBar.lua | 0.1 | seconds | the bar's own update, only while *Fade unless hovered* is on | `F` `hot` |
| Longest cooldown treated as the global cooldown | core/Constants.lua | 1.6 | seconds | the swipe curve | `F` `hot` |
| Flyout auto-close | modules/MacroBarFlyout.lua | 1, row runs 0 to 30 | seconds | an open flyout | `R:macroBar.flyoutAutoClose` |
| Most flyout entries | modules/MacroBarFlyout.lua | 12, never over 16 | entries | building a flyout | `R:macroBar.flyoutMax`; the ceiling of 16: the row's own maximum |
| Smallest and largest label text | core/MacroBarLayout.lua | 6 and 24 | points | the label size | `F`, and said in the *Font size* tooltip |
| What each macro tries, and in what order | modules/Selector.lua, modules/Ranker.lua | per category | n/a | every recompute | the lists on the Macros page, `R:statPriority`, `R:categories.*` |
| When a heal-over-time potion beats an instant one | modules/Ranker.lua | 20% stronger | percent | ranking potions | `F` |
| What the ranking weighs besides stats | modules/Ranker.lua | conjured first, then percent food, quality | n/a | ranking | `F` (the *Rank score* button explains each one) |
| Longest buff that still counts as a combat potion | core/Classifier.lua | 60 | seconds | sorting an item into a category | `F` |
| How long a discovered item is remembered | modules/Selector.lua | 30 | days | entering the world | `F` |
| When a macro is written, and how often a failed write is retried | modules/MacroManager.lua | out of combat, 3 tries, 255 characters, 120 macros | n/a | writing macros | `F`, the client's limits |
| How long the settings page waits before it redraws after a bag change | settings/OptionsShim.lua | 1, at most 3 | seconds | an open page | `F` |
| Rows a Macros list draws at once | settings/Category.lua | 8, then 3 a step | rows | opening a tab | `F` `hot` |
| Skin picker delay after login | core/ConsumableMaster.lua | 2 | seconds | the first login | `F` |
| Seed probe pacing | core/SeedProbe.lua | 25 and 500 a frame, 60 s | n/a | `/cm probe seed` | `F`; `/:probe seed`, a developer tool |
| Window fade | LibKa0s Fader | 0.2, 0.2 | seconds | windows and the bar | `R:general.fade`, `fadeIn`, `fadeOut` |
| How often a dragged slider or color is saved | settings/OptionsSetup.lua (`scheduleTimer`), LibKa0s OptionsWidgets | 0.05, and once more when the drag ends | seconds | dragging a control on a page | `n/a`: the library's own limit, the same in every addon |
| How many passed-over items the debug log and `/cm diagnostics` name | core/ConsumableMaster.lua, core/Diagnostics.lua | 10, the rest counted | lines | a report for a bug, never an ordinary display | `n/a`: a developer report |
| Sound | none in the addon | n/a | n/a | n/a | `n/a`: the addon plays no sound |

## Density

Ceilings: 12 rows a section, 6 sections a tab (`options-ui-§34`). Retail counts.

| Page | Tab | Rows | Sections | Rows per section |
|---|---|---|---|---|
| General | Master controls | 7 | 1 | no heading 7 |
| General | Window | 4 | 1 | no heading 4 |
| General | Skin | 8 | 1 | no heading 8 |
| Macro Bar | General | 6 | 2 | no heading 1, Visibility 5 |
| Macro Bar | Layout | 8 | 2 | Arrangement 4, Size and spacing 4 |
| Macro Bar | Bar appearance | 11 | 2 | Background 4, Border 7 |
| Macro Bar | Button appearance | 20 | 4 | Background 4, Border 8, Icon 3, Stack count 5 |
| Macro Bar | Text | 15 | 3 | Content 2, Position 4, Font 9 |
| Macro Bar | Flyout | 18 | 4 | Behavior 4, Placement 5, Background 4, Indicator 5 |
| Macro Bar | Buttons | 2 | 1 | no heading 2 |
| Stat Priority | Priority | 1 | 1 | no heading 1 |
| Macros | Battle Rez | 1 | 1 | no heading 1 |
| Macros | AIO Health | 3 | 1 | no heading 3 |
| Macros | AIO Mana | 3 | 1 | no heading 3 |
| Macros | Poison | 3 | 1 | no heading 3 |

No tab or section is over a ceiling. *Button appearance* grew from 15 rows to 20. The longest label is 39 characters of 40, and it is one a list draws, so no player
sees it. The sixteen Macros tabs are over the eight of `options-ui-§13`, which the owner kept on 2026-12-09.

## The renderer's rules, as read

- `group` makes the tabs, in declaration order. `subgroup` draws a heading each time it changes. A row with no subgroup
  draws no heading.
- General is drawn by the library's `RenderTabbedSchema`. Maintenance is a host tab and the Skin tab is the library's.
- Macro Bar, Macros and Stat Priority build their own strips, because a drag in progress has to be canceled before the
  page is cleared (`settings/MacroBar.lua`, #41).
- `disabledIf` is a path (disabled while it is true) or a function of the row.
- The library adds "Default: ..." to a row it composes, before any "Needs ..." ending. It adds none to a row the host
  wrote, nor to a host row passed in a block's `extra`.

## Baseline

At `92ba15f`, with this bundle written.

| Check | Result |
|---|---|
| `luacheck .` | 0 warnings, 0 errors in 178 files |
| `tests/run.lua`, Retail | 1802 passed, 0 failed, 1 skipped, plain and sharded |
| `tests/run.lua`, Forever | the same counts |
| `pytest tools/seeds` | 34 passed |
