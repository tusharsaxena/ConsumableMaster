# Settings rework 2026-12-09 — 01 Inventory and diagnosis

Phase 1 of `/dev-copilot:wow-settings-rework` for Ka0s Consumable Master. Read-only on addon code.
Checked against the Ka0s WoW Addon Standard **v2.128.0 (2026-12-08)**, fetched from
`tusharsaxena/WowAddonStandards@master` (`standards/STANDARDS.md`, then `options-ui`, `skinning`,
`preview-mode`, `launcher`, `savedvariables`, `localization`, `testing`, `documentation` and
`anti-patterns`). Vendored library: LibKa0s v1.129.0 (`CLAUDE.md` provenance line). No earlier
`docs/settings-rework/` bundle exists, so this is the first.

The register in `docs/ARCHITECTURE.md` → `## Documented deviations` holds four rows
(`localization-§4`, `compat`, `toc-file-§2`, `options-ui-§1` route (b)). None of them touches panel
layout, tabs, labels or Defaults, so nothing below is pre-ratified.

## 1.1 Row inventory

Read off the live schema, not `docs/settings-panel.md`: a scratch harness loaded the full addon
under the vendored kit (`tests/_kit/`) and walked `KCM.Settings.Schema` on both clients. **102 rows
on Retail, 100 on WoW Forever.** By page: General 15 (7 Master controls + 8 `skin.*`), Macro Bar 75,
Stat Priority 1, Macros 11 on Retail (9 on Forever). Forever drops `categories.BATTLE_REZ.mouseover`
and swaps the Poison tab's three Retail rows for its own two (listed after the main table).

"Read by" names the modules under `core/` and `modules/` that read the path (grep of `cfg.<leaf>`,
`c.<leaf>` and the path string). "Surface" is what the row actually changes.

| Path | Page | Tab (`group`) | Subsection (`subgroup`) | Type | solo / skipRender / disabledIf / shownWhen / other | Read by | Surface it changes |
|---|---|---|---|---|---|---|---|
| `enabled` | General | Master controls | (none) | bool | startsLine | core/LifecycleSetup (the latch), core/ConsumableMaster, modules/MacroManager, modules/MacroBar | a decision: the whole addon on/off |
| `visibility` | General | Master controls | (none) | string | - | core/MacroBarModel (ResolveVisibility), modules/MacroBar | a frame: the macro bar (addon-wide multiplier) |
| `scale` | General | Master controls | (none) | number | startsLine | modules/MacroBar | a frame: the macro bar (addon-wide multiplier) |
| `alpha` | General | Master controls | (none) | number | - | modules/MacroBar | a frame: the macro bar (addon-wide multiplier) |
| `macroBar.locked` | General | Master controls | (none) | bool | startsLine | modules/MacroBar (ApplyLock), core/LauncherSetup | a frame: the macro bar (drag / preview) |
| `state.debugConsole` | General | Master controls | (none) | bool | sessionOnly | the row's own get/set (KCM.DebugLog) | a window: the debug console |
| `global.minimap.shown` | General | Master controls | (none) | bool | startsLine, neverReset | the row's own get/set (LibDBIcon store), core/LauncherSetup | a frame: the minimap button |
| `skin.source` | General | Skin (`Appearance`) | (none) | string | skipRender |  | every surface: the bar and the panel (skin owner, core/SkinSetup) |
| `skin.skin` | General | Skin (`Appearance`) | (none) | string | skipRender |  | every surface: the bar and the panel (skin owner, core/SkinSetup) |
| `skin.ignorePanel` | General | Skin (`Appearance`) | (none) | bool | skipRender |  | every surface: the bar and the panel (skin owner, core/SkinSetup) |
| `skin.ignoreFonts` | General | Skin (`Appearance`) | (none) | bool | skipRender |  | every surface: the bar and the panel (skin owner, core/SkinSetup) |
| `skin.font` | General | Skin (`Appearance`) | (none) | string | skipRender |  | every surface: the bar and the panel (skin owner, core/SkinSetup) |
| `skin.texture` | General | Skin (`Appearance`) | (none) | string | skipRender |  | every surface: the bar and the panel (skin owner, core/SkinSetup) |
| `skin.outline` | General | Skin (`Appearance`) | (none) | string | skipRender |  | every surface: the bar and the panel (skin owner, core/SkinSetup) |
| `skin.pickerSeen` | General | Skin (`Appearance`) | (none) | bool | skipRender |  | none (first-run picker memory) |
| `macroBar.enabled` | Macro Bar | General | (none) | bool | - | core/Diagnostics core/MacroBarModel core/SlashCommands core/SlashDump modules/MacroBar modules/MacroManager | a frame: the macro bar on/off |
| `macroBar.tooltips` | Macro Bar | General | (none) | bool | - | modules/MacroBarButton modules/MacroBarFlyout | the tooltip: bar buttons AND flyout entries |
| `macroBar.combatMode` | Macro Bar | General | Visibility | string | startsLine | core/Diagnostics modules/MacroBar | a frame's look: the macro bar |
| `macroBar.fadeUnlessHover` | Macro Bar | General | Visibility | bool | - | core/Diagnostics modules/MacroBar | a frame's look: the macro bar |
| `macroBar.alpha` | Macro Bar | General | Visibility | number | startsLine | modules/MacroBar | a frame's look: the macro bar |
| `macroBar.fadeAlpha` | Macro Bar | General | Visibility | number | - | modules/MacroBar | a frame's look: the macro bar |
| `macroBar.orientation` | Macro Bar | Layout | Arrangement | string | startsLine | core/MacroBarLayout | a frame's look: the macro bar |
| `macroBar.perRow` | Macro Bar | Layout | Arrangement | number | - | core/MacroBarLayout | a frame's look: the macro bar |
| `macroBar.growthH` | Macro Bar | Layout | Arrangement | string | - | core/MacroBarLayout | a frame's look: the macro bar |
| `macroBar.growthV` | Macro Bar | Layout | Arrangement | string | - | core/MacroBarLayout | a frame's look: the macro bar |
| `macroBar.buttonSize` | Macro Bar | Layout | Size and spacing | number | startsLine | core/MacroBarLayout modules/MacroBarButton | a frame's look: the macro bar |
| `macroBar.spacing` | Macro Bar | Layout | Size and spacing | number | - | core/MacroBarLayout | a frame's look: the macro bar |
| `macroBar.padding` | Macro Bar | Layout | Size and spacing | number | - | core/MacroBarLayout | a frame's look: the macro bar |
| `macroBar.scale` | Macro Bar | Layout | Size and spacing | number | - | modules/MacroBar | a frame's look: the macro bar |
| `macroBar.barBackdrop` | Macro Bar | Bar appearance | Background | bool | startsLine | modules/MacroBar | a frame's look: the macro bar |
| `macroBar.barBackdropColor` | Macro Bar | Bar appearance | Background | color | startsLine | modules/MacroBar | a frame's look: the macro bar |
| `macroBar.useClassColorBarBackdrop` | Macro Bar | Bar appearance | Background | bool | - | modules/MacroBar | a frame's look: the macro bar |
| `macroBar.barBackdropColorFromSkin` | Macro Bar | Bar appearance | Background | bool | - | modules/MacroBar | a frame's look: the macro bar |
| `macroBar.barBorder` | Macro Bar | Bar appearance | Border | bool | startsLine, disabledIf | modules/MacroBar modules/MacroBarButton | a frame's look: the bar's edge AND the flyout panel's edge |
| `macroBar.barBorderStyle` | Macro Bar | Bar appearance | Border | string | startsLine, disabledIf | core/Database modules/MacroBarButton | a frame's look: the bar's edge AND the flyout panel's edge |
| `macroBar.barBorderSize` | Macro Bar | Bar appearance | Border | number | disabledIf | modules/MacroBarButton | a frame's look: the bar's edge AND the flyout panel's edge |
| `macroBar.barBorderColor` | Macro Bar | Bar appearance | Border | color | startsLine | modules/MacroBar modules/MacroBarFlyout | a frame's look: the bar's edge AND the flyout panel's edge |
| `macroBar.useClassColorBarBorder` | Macro Bar | Bar appearance | Border | bool | - | modules/MacroBar modules/MacroBarFlyout | a frame's look: the bar's edge AND the flyout panel's edge |
| `macroBar.barBorderStyleFromSkin` | Macro Bar | Bar appearance | Border | bool | startsLine | modules/MacroBarButton | a frame's look: the bar's edge AND the flyout panel's edge |
| `macroBar.barBorderColorFromSkin` | Macro Bar | Bar appearance | Border | bool | - | modules/MacroBar modules/MacroBarFlyout | a frame's look: the bar's edge AND the flyout panel's edge |
| `macroBar.buttonBackdrop` | Macro Bar | Button appearance | Background | bool | startsLine | modules/MacroBarButton | a frame's look: bar buttons AND flyout entries (FO bindEntry calls the bar appliers) |
| `macroBar.buttonBackdropColor` | Macro Bar | Button appearance | Background | color | startsLine | modules/MacroBarButton | a frame's look: bar buttons AND flyout entries (FO bindEntry calls the bar appliers) |
| `macroBar.useClassColorButtonBackdrop` | Macro Bar | Button appearance | Background | bool | - | modules/MacroBarButton | a frame's look: bar buttons AND flyout entries (FO bindEntry calls the bar appliers) |
| `macroBar.buttonBackdropColorFromSkin` | Macro Bar | Button appearance | Background | bool | - | modules/MacroBarButton | a frame's look: bar buttons AND flyout entries (FO bindEntry calls the bar appliers) |
| `macroBar.buttonBorder` | Macro Bar | Button appearance | Border | bool | startsLine | modules/MacroBarButton | a frame's look: bar buttons AND flyout entries (FO bindEntry calls the bar appliers) |
| `macroBar.buttonBorderStyle` | Macro Bar | Button appearance | Border | string | startsLine, disabledIf | core/Database modules/MacroBarButton | a frame's look: bar buttons AND flyout entries (FO bindEntry calls the bar appliers) |
| `macroBar.buttonBorderSize` | Macro Bar | Button appearance | Border | number | disabledIf | modules/MacroBarButton | a frame's look: bar buttons AND flyout entries (FO bindEntry calls the bar appliers) |
| `macroBar.buttonBorderColor` | Macro Bar | Button appearance | Border | color | startsLine | modules/MacroBarButton | a frame's look: bar buttons AND flyout entries (FO bindEntry calls the bar appliers) |
| `macroBar.useClassColorButtonBorder` | Macro Bar | Button appearance | Border | bool | - | modules/MacroBarButton | a frame's look: bar buttons AND flyout entries (FO bindEntry calls the bar appliers) |
| `macroBar.buttonBorderStyleFromSkin` | Macro Bar | Button appearance | Border | bool | startsLine | modules/MacroBarButton | a frame's look: bar buttons AND flyout entries (FO bindEntry calls the bar appliers) |
| `macroBar.buttonBorderOffset` | Macro Bar | Button appearance | Border | number | - | modules/MacroBarButton | a frame's look: bar buttons AND flyout entries (FO bindEntry calls the bar appliers) |
| `macroBar.buttonBorderColorFromSkin` | Macro Bar | Button appearance | Border | bool | - | modules/MacroBarButton | a frame's look: bar buttons AND flyout entries (FO bindEntry calls the bar appliers) |
| `macroBar.iconZoom` | Macro Bar | Button appearance | Icon | number | startsLine | modules/MacroBarButton | a frame's look: bar buttons AND flyout entries (FO bindEntry calls the bar appliers) |
| `macroBar.showCount` | Macro Bar | Button appearance | Icon | bool | - | modules/MacroBarButton modules/MacroBarFlyout | a frame's look: bar buttons AND flyout entries |
| `macroBar.showGCD` | Macro Bar | Button appearance | Icon | bool | - | modules/MacroBarButton | a frame's look: bar buttons |
| `macroBar.buttonLabel` | Macro Bar | Labels | Text | bool | startsLine | modules/MacroBarButton | a frame's look: bar button labels |
| `macroBar.labelText` | Macro Bar | Labels | Text | string | - | modules/MacroBarButton | a frame's look: bar button labels |
| `macroBar.labelPoint` | Macro Bar | Labels | Position | string | startsLine | core/MacroBarLayout | a frame's look: bar button labels |
| `macroBar.labelPlacement` | Macro Bar | Labels | Position | string | - | core/MacroBarLayout modules/MacroBarButton | a frame's look: bar button labels |
| `macroBar.labelOffsetX` | Macro Bar | Labels | Position | number | - | core/MacroBarLayout | a frame's look: bar button labels |
| `macroBar.labelOffsetY` | Macro Bar | Labels | Position | number | - | core/MacroBarLayout | a frame's look: bar button labels |
| `macroBar.labelFont` | Macro Bar | Labels | Font | string | startsLine, disabledIf | core/Database modules/MacroBarButton | a frame's look: bar button labels |
| `macroBar.labelScale` | Macro Bar | Labels | Font | number | - | modules/MacroBarButton | a frame's look: bar button labels |
| `macroBar.labelColor` | Macro Bar | Labels | Font | color | startsLine | modules/MacroBarButton | a frame's look: bar button labels |
| `macroBar.useClassColorLabel` | Macro Bar | Labels | Font | bool | - | modules/MacroBarButton | a frame's look: bar button labels |
| `macroBar.labelFlags` | Macro Bar | Labels | Font | string | - | core/Database modules/MacroBarButton | a frame's look: bar button labels |
| `macroBar.labelShadow` | Macro Bar | Labels | Font | bool | disabledIf | modules/MacroBarButton | a frame's look: bar button labels |
| `macroBar.labelFontFromSkin` | Macro Bar | Labels | Font | bool | startsLine | modules/MacroBarButton | a frame's look: bar button labels |
| `macroBar.labelColorFromSkin` | Macro Bar | Labels | Font | bool | - | modules/MacroBarButton | a frame's look: bar button labels |
| `macroBar.labelShadowFromSkin` | Macro Bar | Labels | Font | bool | - | modules/MacroBarButton | a frame's look: bar button labels |
| `macroBar.flyout` | Macro Bar | Flyout | Behavior | bool | startsLine | core/MacroBarLayout modules/MacroBar modules/MacroBarFlyout | a frame's look / behavior: the flyout |
| `macroBar.flyoutAutoClose` | Macro Bar | Flyout | Behavior | number | - | modules/MacroBarFlyout | a frame's look / behavior: the flyout |
| `macroBar.flyoutMax` | Macro Bar | Flyout | Behavior | number | startsLine | modules/MacroBarFlyout | a frame's look / behavior: the flyout |
| `macroBar.flyoutInvert` | Macro Bar | Flyout | Behavior | bool | - | modules/MacroBarFlyout | a frame's look / behavior: the flyout |
| `macroBar.flyoutPoint` | Macro Bar | Flyout | Placement | string | startsLine | core/MacroBarLayout | a frame's look / behavior: the flyout |
| `macroBar.flyoutGap` | Macro Bar | Flyout | Placement | number | - | core/MacroBarLayout | a frame's look / behavior: the flyout |
| `macroBar.flyoutScale` | Macro Bar | Flyout | Placement | number | startsLine | core/MacroBarLayout | a frame's look / behavior: the flyout |
| `macroBar.flyoutSpacing` | Macro Bar | Flyout | Placement | number | - | core/MacroBarLayout | a frame's look / behavior: the flyout |
| `macroBar.flyoutPadding` | Macro Bar | Flyout | Placement | number | startsLine | core/MacroBarLayout | a frame's look / behavior: the flyout |
| `macroBar.flyoutBackdrop` | Macro Bar | Flyout | Background | bool | startsLine | modules/MacroBarFlyout | a frame's look / behavior: the flyout |
| `macroBar.flyoutBackdropColor` | Macro Bar | Flyout | Background | color | startsLine | modules/MacroBarFlyout | a frame's look / behavior: the flyout |
| `macroBar.useClassColorFlyoutBackdrop` | Macro Bar | Flyout | Background | bool | - | modules/MacroBarFlyout | a frame's look / behavior: the flyout |
| `macroBar.flyoutBackdropColorFromSkin` | Macro Bar | Flyout | Background | bool | - | modules/MacroBarFlyout | a frame's look / behavior: the flyout |
| `macroBar.flyoutIndicatorScale` | Macro Bar | Flyout | Indicator | number | startsLine | core/MacroBarLayout | a frame's look / behavior: the flyout |
| `macroBar.flyoutArrowScale` | Macro Bar | Flyout | Indicator | number | - | core/MacroBarLayout | a frame's look / behavior: the flyout |
| `macroBar.flyoutShadeColor` | Macro Bar | Flyout | Indicator | color | startsLine | modules/MacroBarFlyout | a frame's look / behavior: the flyout |
| `macroBar.useClassColorFlyoutShade` | Macro Bar | Flyout | Indicator | bool | - | modules/MacroBarFlyout | a frame's look / behavior: the flyout |
| `macroBar.flyoutShadeColorFromSkin` | Macro Bar | Flyout | Indicator | bool | - | modules/MacroBarFlyout | a frame's look / behavior: the flyout |
| `macroBar.order` | Macro Bar | Buttons | (none) | order | - | core/MacroBarModel core/SlashCommands | a frame: which bar slots exist, in what order |
| `macroBar.shown` | Macro Bar | Buttons | (none) | map | - | core/MacroBarModel core/SkinSetup | a frame: which bar slots exist, in what order |
| `statPriority` | Stat Priority | Priority | (none) | map | - | core/SpecHelper, modules/Ranker (via SpecHelper) | a decision: the spec-aware categories' ranking (Macros page) |
| `categories.BATTLE_REZ.mouseover` | Macros | Battle Rez | (none) | bool | - | modules/MacroManager | a decision: that category's macro body |
| `categories.HP_AIO.enabled` | Macros | AIO Health | (none) | map | - | modules/Selector, modules/MacroManager (SetCompositeMacro) | a decision: that category's macro body |
| `categories.HP_AIO.orderInCombat` | Macros | AIO Health | (none) | order | - | modules/Selector, modules/MacroManager (SetCompositeMacro) | a decision: that category's macro body |
| `categories.HP_AIO.orderOutOfCombat` | Macros | AIO Health | (none) | order | - | modules/Selector, modules/MacroManager (SetCompositeMacro) | a decision: that category's macro body |
| `categories.MP_AIO.enabled` | Macros | AIO Mana | (none) | map | - | modules/Selector, modules/MacroManager (SetCompositeMacro) | a decision: that category's macro body |
| `categories.MP_AIO.orderInCombat` | Macros | AIO Mana | (none) | order | - | modules/Selector, modules/MacroManager (SetCompositeMacro) | a decision: that category's macro body |
| `categories.MP_AIO.orderOutOfCombat` | Macros | AIO Mana | (none) | order | - | modules/Selector, modules/MacroManager (SetCompositeMacro) | a decision: that category's macro body |
| `emptyMacroIcon` | Macros | every category tab (drawn by renderEmptyIcon) | (none) | number | - | modules/MacroManager (EmptyIcon) | a data source: every empty-state macro's icon, on every category, and the bar's unwritten-slot fallback |
| `categories.POISON.lethal` | Macros | Poison | (none) | order | - | modules/Poison | a decision: that category's macro body |
| `categories.POISON.nonLethal` | Macros | Poison | (none) | order | - | modules/Poison | a decision: that category's macro body |
| `categories.POISON.enabled` | Macros | Poison | (none) | map | - | modules/Poison | a decision: that category's macro body |

WoW Forever's Poison rows (in place of `categories.POISON.lethal`, `nonLethal` and `enabled`):

| Path | Page | Tab (`group`) | Subsection (`subgroup`) | Type | Flags | Read by | Surface it changes |
|---|---|---|---|---|---|---|---|
| `categories.POISON.mainHand` | Macros | Poison | (none) | string | - | modules/Poison | a decision: that category's macro body |
| `categories.POISON.offHand` | Macros | Poison | (none) | string | - | modules/Poison | a decision: that category's macro body |

No row anywhere carries `solo` or `shownWhen`. The `disabledIf` rows are all composer-emitted (the
skin-follow graying of the border and font blocks, `options-ui-§16`).

### Library drop-ins

| Drop-in | Where it lands | Takes page, group and words from |
|---|---|---|
| `MasterControls` (`settings/General.lua:183-237`) | General > Master controls, plus the closing *Reset position* / *Reset all settings* pair (`masterTail`, the group's `afterGroup`) | `page = "general"`; the group name and every label and tooltip are the composer's. Host words only through `notes.scale` / `notes.alpha` (`settings/General.lua:212-215`) and `lockIsPreview = true` |
| `O.AppearanceTab` (`settings/General.lua:527-529`) | General > Skin (key `Appearance`), a host tab placed last | Library tab label and all words; the eight `skin.*` rows are `skipRender` host rows stamped `group = "Appearance"` (`settings/General.lua:451-456`) |
| `ColorPair` x4, `BorderGroup` x2, `FontGroup` x1 (`settings/MacroBar.lua`) | Macro Bar: Bar appearance, Button appearance, Labels and Flyout | Host passes `page`, `group`, `subgroup`, `label` (swatches) and `extra` rows; canonical labels otherwise. Tooltips (and one label, `labelScale`) are then replaced through `RegisterRows`' decorate map (`settings/MacroBar.lua:318-329`, `393-404`, `516-537`) |
| `O.IconChooser` (`settings/Category.lua:494-510`) | Macros: every category tab's *Macro* section, under the drag icon | Library row words; host `label` / `tooltip` (`settings/Category.lua:263-264`) |
| `O.IdInput` (`settings/CategoryAddByID.lua`) | Macros: every single-category tab's *Add an item or spell* section | Host strings table (`settings/CategoryAddByID.lua:173-178`) |
| `O.PageBanner` with one act (`settings/StatPriority.lua`, ~800-830) | Stat Priority band: viewed-spec picker and *Follow my current spec* | Host words |
| `ReorderList` x3 | Macros priority lists and composite sections; Stat Priority list; Macro Bar > Buttons | Host row contents; library chrome |

### Host tabs, hooks, Defaults

| Page | Strip drawn by | Host tabs | Hooks | Defaults action | Defaults tooltip |
|---|---|---|---|---|---|
| General | `RenderTabbedSchema` (`settings/General.lua:546-549`) | Maintenance (`before = Appearance`), Skin (`O.AppearanceTab`) | `afterGroup["Master controls"] = masterTail` | `doResetGeneralPage`: every Master controls row but `global.minimap.shown` (`neverReset`) and every Skin row but `skin.pickerSeen`, then the console to its login state (`settings/General.lua:360-385`) | **none** |
| Macros | host `H.TabStrip`, generated from `KCM.Settings.macroOrder` | none | none | **the visible tab's category only**: `promptResetCategory(activeCategory(ctx))` (`settings/Category.lua:1113-1124`) | **none** |
| Stat Priority | host `H.TabStrip` (one tab, *Priority*) under `O.PageBanner` | none | none | `doResetStatPriority`: the banner's viewed spec's override (`settings/StatPriority.lua:868-873`) | **none** |
| Macro Bar | host `H.TabStrip` over `KCM.Settings.MACROBAR_TABS` (`settings/MacroBar.lua:808-817`, `836-850`) | none (Buttons is a `TABS` entry with its own `draw`) | none; each tab draws `RenderRows(groupRows[group], nil, nil, { noHeadings = true })` (`settings/MacroBar.lua:778-782`) | `doResetPage`: every `panel == "macrobar"` row, then `MacroBar.ResetPosition()` (`settings/MacroBar.lua:705-729`) | **none** |
| Profiles | AceConfigDialog (exempt) | — | — | none (no `defaultsAction`) | — |

`Helpers.CreatePanel` (`settings/Panel.lua:432-441`) forwards `isMain`, `pageKey` and
`defaultsButton` to the library's `UI.CreatePanel` and never a `defaultsTooltip`, so the library
attaches the button's tooltip with a title and a nil body (`libs/LibKa0s/Options.lua:602`, `742`).

No page's builder sits inside an `if Library then … end`: each `Build` returns nil only when
`Settings.RegisterCanvasLayoutSubcategory` is missing, and on a library-absent load the whole
panel is not registered (`docs/settings-panel.md`, *`Helpers` is a live view*).

### Duplicates

- **The Empty macro icon row is drawn on all sixteen Macros tabs** (`settings/Category.lua:515`,
  `settings/CategoryComposite.lua:197`, `settings/CategoryPoison.lua:243`; one row, one path,
  `emptyMacroIcon`). `git log -S EMPTY_ICON_LABEL` finds `82b4ad3` (IC-CM). The owner's ruling of
  2026-12-01 asked for "one profile setting on the Macros page"
  (`Ka0sAddonsCommonTasks/docs/2026-12-01-REVENDOR_LIBKA0S_V1_124/00_PLAN.md:74`); drawing it on
  every tab was the implementation's choice, not part of the ruling.
- **No second Keybindings tab** (the addon ships no `Bindings.xml`), and *Lock frame* / *Reset
  position* exist only on Master controls (their Macro Bar copies were deleted in an earlier pass).

### Location strings

Every settings string that names another page, tab or banner (grep of `locales/`, `settings/`,
`core/`, `modules/`):

| Where | String (abridged) | Form |
|---|---|---|
| `settings/MacroBar.lua:171`, `183`, `189`, `253` | "... on the General page > Master controls." | `options-ui-§21` form |
| `settings/General.lua:431` | "... use Reset all settings on the General page > Master controls." | `options-ui-§21` form |
| `settings/General.lua:213-214` | "Multiplies the Macro Bar page's Bar scale." / "... Bar opacity and Faded opacity." | prose, no ` > ` path |
| `settings/MacroBar.lua:532` | "From skin follows the Font outline setting on the Skin tab" | prose, and the Skin tab is on another page |
| `settings/MacroBar.lua:550`, `620` | "everything on the Button appearance tab applies to them" / "the Bar appearance tab's border" | prose, same page |
| `settings/MacroBar.lua:669` | "Drag a button by its handle on the Buttons tab" | prose, same page |
| `settings/Category.lua:519`, `788` | "Change the spec in the Stat Priority page's banner." / "Pick one in the Stat Priority page's banner" | prose; a banner is not a tab |
| `settings/StatPriority.lua:805`, `819` | "... the Macros page's Flask, Combat Potion, Stat Food and Weapon Enchant tabs." / "the Macros page's spec-aware tabs" | prose |
| `modules/MacroBar.lua:329` | "Or tick Enable macro bar on the Macro Bar settings page (/cm config, then Macro Bar)." | prose |

Dependent-row tails (`Needs <label>.`): **none anywhere** in `settings/` or `locales/`.

## 1.2 The renderer's rules, read from LibKa0s v1.129.0

- **Tab order.** `RenderTabbedSchema` (General only) partitions the page's rows by `group` in
  declaration order, then places host tabs: an entry with `before` goes ahead of the tab it names,
  otherwise last (`libs/LibKa0s/OptionsTabbed.lua:82-95`). General's strip is therefore Master
  controls (first declared group), Maintenance (`before = Appearance`), Skin. The other three pages
  draw `O.TabStrip` (`libs/LibKa0s/OptionsTabs.lua:1025`) from a host list, so their order is the
  list's: `macroOrder` (Macros), `MACROBAR_TABS` (Macro Bar).
- **Subsection headings.** `O.Section(row.subgroup)` is drawn whenever a row's `subgroup` differs
  from the last one drawn (`libs/LibKa0s/OptionsFlow.lua:108-111`), and the tracker resets at a group
  boundary (`OptionsFlow.lua:87`). A subgroup that comes back after another draws its heading twice,
  so each subgroup's rows must stay contiguous.
- **Rows with no `subgroup`** draw no heading (`OptionsFlow.lua:108` returns early). That is how a
  master switch leads a tab unheaded, and it is also how Macro Bar > General's second row,
  *Show tooltips*, ends up unheaded.
- **Hooks.** `afterGroup[group]` fires once per render after that group's last row is flushed;
  `afterSubgroup[name]` fires after a subgroup's last row, before any `afterGroup`
  (`OptionsFlow.lua:160-190`, `240-258`). The only hook in this addon is General's `masterTail`.
- **Host tabs** land where `before` puts them, else after every schema tab
  (`OptionsTabbed.lua:82-88`).

## 1.3 Diagnosis

### D-1. The Macros page's Defaults button resets only the tab on screen

`settings/Category.lua:1119-1122` scopes the header Defaults to `activeCategory(ctx)`, with a
comment arguing the strip "says which one". `options-ui-§13` says the per-page Defaults button
stays page-wide and "its blast radius MUST NOT narrow to the visible tab". It is also a duplicate:
every tab already ends in its own *Reset category…* button, which runs the same `promptResetCategory`.
So a player has two buttons that do the same thing, and no button resets the page. No deviation row
covers it.

### D-2. No page's Defaults button says what it resets

All four `defaultsAction` pages draw a Defaults button whose tooltip has a title and no body
(`settings/Panel.lua:432-441` never passes `defaultsTooltip`). `options-ui-§13`: "Its tooltip says
what it resets". The sets are not obvious. General's Defaults leaves *Minimap button* alone and
reaches the Skin tab. Macro Bar's also moves the bar back to its anchor, although *Reset position*
lives on General. Stat Priority's resets only the spec in the banner. Macros' resets only the
visible tab (D-1).

### D-3. Macro Bar > General leads with two unheaded setting rows

`macroBar.enabled` and `macroBar.tooltips` both carry no `subgroup` (`settings/MacroBar.lua:138-157`),
so `[Enable macro bar] [Show tooltips]` sits above the *Visibility* heading. `options-ui-§7`: one
master switch may lead a tab unheaded, and "It is the only **setting** row that may (U-05b)". *Show
tooltips* is a second setting row there. `docs/settings-panel.md` describes the line as "the one
unheaded lead switch the rule allows", which is half right.

### D-4. One profile-wide control drawn on sixteen tabs

*Empty macro icon* (`emptyMacroIcon`) sets every empty-state macro's icon, across all categories,
and the macro bar's fallback for an unwritten slot (`modules/MacroManager.lua`, `EmptyIcon`). It is
drawn inside each tab's *Macro* section, between per-category content (the drag icon and the
spec-aware line), where it reads as a per-category setting. The tooltip says "every macro", but the
placement says "this one". A pick on Food shows up on Battle Rez. `options-ui-§14`: "Controls that
apply to every tab MUST sit in that band too, above the strip — never in the scroll below it." It
is also the duplicate-surface pattern (1.1, *Duplicates*). And the per-tab Defaults (D-1) never
resets it, so today only the global reset reaches it.

### D-5. Rows that reach the flyout are filed, and worded, as bar-only

The flyout panel's border is drawn from the Bar appearance tab's Border block, using the bar's
style, thickness and color, and Show border (`modules/MacroBarButton.lua:110-123` `BB.BarEdge`,
`modules/MacroBarFlyout.lua:470-478`). Flyout entries take the whole Button appearance tab
(`modules/MacroBarFlyout.lua:430-450`: `ApplyIconZoom`, `ApplyBackdropTex`, `ApplyBorder`).
*Show tooltips* and *Show stack count* gate the flyout entries too (`modules/MacroBarFlyout.lua:235`,
`411`). The Flyout tab says so twice: *Enable flyout*'s tooltip and the *Flyout background color*
tooltip. The rows themselves mostly do not. *Border style*, *Border thickness (px)* and *Border
color* on Bar appearance say "the bar's edge" / "the bar's border". *Show tooltips* says "when you
hover a button". *Show stack count* says "each button". A player tuning the bar's border changes
the flyout's without being told. The *Use the skin's color* row on that block is the one exception
(`settings/MacroBar.lua:316-317`).

The layout itself is defensible. The flyout is drawn as "the same kind of thing as the bar it
hangs off" (`modules/MacroBarFlyout.lua:434-437`), and splitting one border into two rows would be
a schema change. So the fix is in the words, not the layout (see the proposal).

### D-6. Dependent rows do not say what they depend on

Thirteen Flyout rows (Auto-close through the Indicator block) do nothing while *Enable flyout* is
off. The Labels rows do nothing while *Show button labels* is off, and *Faded opacity* does nothing
while *Fade unless hovered* is off. None of their tooltips carries the `options-ui-§21`
*Dependent rows* tail ("Needs <exact row label>."). Every one sits on its parent's tab, so the tail
needs no location.

### D-7. Location strings out of form

These are the "prose" rows of the location table above. `options-ui-§21` says location strings
read '<Page> > <Tab>[ > <Subsection>]', with 'the General page > ...' wherever the addon also has
a General tab (this one does: Macro Bar > General). The worst case is `settings/MacroBar.lua:532`,
which sends the player to "the Skin tab" from a page that has none.

### D-8. The Labels tab's name

`options-ui-§16` (U-10d, XC-20): "A tab styling a surface's text is named *Text*". Macro Bar >
Labels holds the labels' content toggles, their position and their Font block. Under that rule it
is the *Text* tab, and its first subsection, also called *Text* today, would then restate the tab
(`options-ui-§7`), so it needs another name.

### What is not confusing (checked, left alone)

- **The page set.** General, Macros, Stat Priority, Macro Bar and Profiles each answer a different
  question. The Stat Priority page feeds the spec-aware Macros tabs. Folding it into Macros as a
  tab was considered and rejected. Its banner picker is page-wide state, which would then govern
  one tab of sixteen. Its per-spec weights are costly user data that a cosmetic Defaults must not
  share a page with. And the spec-aware tabs already state the spec and point at the banner
  (`settings/Category.lua:519`).
- **Macro Bar's seven tabs.** Each tab changes one surface, apart from D-5's documented reach. The
  item 020 pass (2026-10-24) already paired the rows and named the subsections. *Bar appearance*
  and *Button appearance* keep their qualifiers because both surfaces have a background and a
  border.
- **The Macros strip's sixteen tabs** exceed `options-ui-§13`'s eight-label SHOULD and wrap. A
  wrapped strip "is permitted and is not a defect". The tabs cannot merge, because each tab is one
  category's list. The nav rail does not fit either: `options-ui-§13` allows it on a page that
  edits one instance chosen by a banner picker, and "the rail is not a picker" (`options-ui-§14`).
- **No name collision** between page and tab labels after the 2026-10 renames (*Bar* became
  General, *Contents* became Buttons), and no page is named for a code module.
