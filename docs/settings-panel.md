# Settings panel

The Blizzard-canvas options UI: how the pages are registered, what each one covers, and how a control
reaches the stored value. The persisted shape those controls write into is [schema.md](./schema.md);
the recompute they trigger is [data-flow.md](./data-flow.md).

## Shape

One `Settings.RegisterCanvasLayoutCategory` **parent** — the landing page — plus one
`RegisterCanvasLayoutSubcategory` **body per page**, of which there are five. AceConfigDialog draws
exactly one of them, the **Profiles** page ([profiles.md](./profiles.md), `options-ui-§3`); the other
four are built from raw AceGUI widgets on a Blizzard canvas (`options-ui-§2`). The canvas shell, the
page registry, the widget makers, the two-column flow engine, the tab strip and the schema
**composers** are all **LibKa0s-Options-1.0's**, wired in `settings/OptionsSetup.lua`;
`settings/Panel.lua` owns registration and the shared header (title + atlas divider) built by
`Helpers.CreatePanel`. The run-time `KCM.Options` surface — `Refresh`, `RequestRefresh`, `Open`, the
refresh debounce and the options layer's three bus receivers — is `settings/OptionsShim.lua`'s, peeled
off `Panel.lua` on 2026-09-16 at `layout-§1`'s 1500-line cap and loaded immediately after it. The
schema's type rules and `Helpers.AddRows` are `settings/PanelRows.lua`'s and the landing page's body is
`settings/About.lua`'s, both peeled off it on 2026-10-31.

Each page module hands a **builder** to `RegisterTab`. Once `Blizzard_Settings` is ready, driven by
its own `PLAYER_LOGIN` / `ADDON_LOADED` bootstrap, `settings/Panel.lua`'s `registerPanel` queues
them with the library's `RegisterOptionsPage` in `KCM.Settings.order` and calls
`UI.CreateOptionsPanel()`, which registers the main canvas (the descriptor's `buildMain`, the About
page) after running the descriptor's `validate`, then builds every page. In combat the library
registers nothing: it parks the request and replays it once on its own `PLAYER_REGEN_ENABLED` frame,
whatever the addon's stand-down state, so a disabled addon still gets its category and its Enable
checkbox. The bootstrap lets go of its events as soon as the request is the library's.

### Every page draws a strip

**All four schema-drawn pages** carry a **pinned tab strip** in the page's chrome band (`options-ui-§13`): only the
active tab's body draws, and the strip wraps onto as many rows as the canvas width needs. That is not
a size threshold and not a choice — a Ka0s page has a strip, so a player who has learned one page has
learned all of them. A page with exactly **one** section draws a **one-tab** strip; the tab that
cannot be clicked is that page's section label.

The only exemptions are pages the host does not render through the flow engine at all, and there
are two: the AceConfig-drawn **Profiles** sub-page (`settings/Profiles.lua`), which AceConfigDialog
draws whole and which carries no schema rows, and the **landing page**, whose body is
`Helpers.BuildAboutContent` (a call to the library's `BuildLandingPage`, which owns the logo's
pooled-frame cleanup) and which declares no sections. `tests/test_settingsui_optionsui.lua`
asserts the Profiles page draws **no** strip, rather than merely skipping it.

The **Macros** page is why the strip exists here at all. Every macro category used to be its own
`RegisterCanvasLayoutSubcategory` entry — fifteen rows in the AddOns sidebar for fifteen variations on
one surface, and eighteen sub-pages in all. They are one page with a tab per category now (sixteen on either client since the poison category), and the sidebar
is down to five entries, the Profiles page among them. The strip is **generated** from `KCM.Categories.LIST` in
`KCM.Settings.macroOrder`, exactly as the fifteen builders were: a new category is a row in
`Categories.LIST` plus a key in `macroOrder`, and it gets a tab for free. There is no hand-written tab
list, for the reason `options-ui-§13` gives against one — a list declared apart from the data goes
stale the first time a category is renamed and nothing says so.

The **Macro Bar** page's seven tabs are its schema rows' `group` values, partitioned in **declaration
order**. That is the same rule, one level down: the tab is the row's own field, so the strip cannot
name a section the rows do not have. It also means a group's rows must be **contiguous** — a row filed
under a group the page has already left draws that tab a second time — which `tests/test_schema_tabs.lua`
pins.

**Who draws each strip.** The **General** page hands its whole strip to the library's
`RenderTabbedSchema` (LibKa0s-Options-1.0, OptionsTabs minor 4): the page's schema rows declare two
groups, **Master controls**, which becomes the first tab, and **Window** (the three fade rows and Tool window scale the
library's `O.FadeRows` composes, `options-ui-§24`), the second; **Maintenance** is a *host tab* passed in
`opts.tabs`, placed after them and filled by `drawMaintenance`, and the library's **Skin** tab
(`O.AppearanceTab`, key `Appearance`) is the second host tab, placed last. The other three pages build their strip
with `H.TabStrip` themselves, and [#41](https://github.com/tusharsaxena/ConsumableMaster/issues/41)
records why: Macros and Stat Priority have no schema rows for the library to partition, and every
reorder list (the Macro Bar's Buttons tab among them) must be released *before* the scroll is cleared,
which `RenderTabbedSchema`'s own tab click gives the host no hook to do.

**The strip's geometry does not depend on which tab is selected** (`options-ui-§13`,
anti-patterns #70). The strips here wrap — sixteen tabs on Macros, seven on Macro Bar —
and the reserved chrome band and every wrapped row's offset are the same numbers for every value of
the selection. The pitch is measured once, from the **unselected** tab art, which no click can
change. Every strip is the library's `O.TabStrip`, so that is the library's to get right, and its own
suite pins it (`tests/test_options_tabs.lua`, under a mock that answers a *different* height for the
selected-state atlas). This addon's copy of that case was deleted as a duplicate (CM-20, `testing-§8`);
what stays here is which tabs each page draws, in what order.

**A page never loses its strip for some state.** The Stat Priority page used to return before drawing
anything when no spec could be resolved; the strip is drawn first now and the empty state is content
inside the page. The Macros page had the same shape one step further in — it returned before the strip
whenever the category list came back empty — and it is gone for the same reason: the guard was
unreachable in the shipped configuration (`Categories.LIST` is a constant of sixteen), but
*unreachable today* is not *cannot render strip-less*, and the second is the rule. With no tabs the
library's own `#spec.tabs > 0` guard declines to draw one, because a zero-tab strip is not a strip;
the decision is the library's on the same terms for every addon rather than a host branch that
also skipped the page's whole body.

### The page banner

**Stat Priority** carries a page **banner** *and* a strip: the viewed-spec picker, pinned above the
scroll, naming what the page is editing (`options-ui-§14`). It was a `Selection` section inside the
scroll before, which put the control that governs the dropdowns below it out of sight the moment you
scrolled to them.

On WoW Forever the picker lists talent trees, not specs (CM-51, issue #51): every class's **General**
row (the class-wide order, for no points spent or a tie) and its three trees, named from
`KCM.SEED.STAT_TREES` and listed for every class through `SpecHelper.AllSpecs`, with no spec icon.
The current spec is the tree with the most points spent.

Beside the picker, on the band's one row, sits a **Follow my current spec** checkbox, the banner's
one act (`O.PageBanner`'s `acts`, issue #13). It shows and sets the page's mode: ticked, the viewed spec
follows the player through a respec; unticked, it stays pinned, the current spec included. Picking
another spec unticks it, picking the current spec leaves it as it is, and ticking it jumps the picker
to the current spec. It is session view state like the viewed spec itself (`KCM.Options._viewedSpecAuto`,
never saved, so a `/reload` starts ticked), not a schema row, so no Defaults button resets it. It is a
mode switch, not a second picker.

The banner's picker is the **only** picker for that state, which is `options-ui-§14`'s rule — a banner replaces a picker, it never
mirrors one. The spec-aware tabs on the Macros page (Flask, Combat Potion, Stat Food, Weapon Enchant, and Elixir and Scroll on WoW Forever)
therefore **state** the viewed spec as a sentence and offer no second picker of their own; two
controls over one piece of session state is a synchronization problem the design would have invented
and then owned forever.

### `Helpers` is a live view, not a snapshot

`KCM.Settings.Helpers` is the addon's own half of the framework **and** the published view of the
LibKa0s-Options-1.0 instance: `settings/OptionsSetup.lua` creates the table and installs the instance
as its `__index`, so every library member resolves off the **live** instance at call time rather than
off a snapshot taken at file load. That is the whole point of the indirection. The copy-across this
replaced re-exported eleven members by hand, and any member the list forgot — or any member bound
while `UI` was still `nil` — read back `nil` at the call site with no way to tell it apart from a
member the library never had (`options-ui-§1`). The addon's own wrappers stay as **own** keys and
shadow the library's same-named function, which is what lets `Section` and `CreatePanel` call the
instance's version without recursing into themselves. `LSMValues` was a third wrapper until `M4-C1`
retired it: it flattened the library's deferred hash into an ordered array for one caller, and that
caller was the LibKa0s issue #15 workaround `M3-04` deleted. `Helpers.LSMValues` still resolves, but
straight through `__index` to the library's, so it hands back the **deferred closure over a hash**
the library documents; anything wanting an array puts it through `Helpers.EnumValues`.

With the library **absent** the panel is not registered at all, and the degradation stub publishes
the members a page file touches *at file load*: the four composers (`MasterControls`,
`ColorPair`, `FontGroup`, `BorderGroup`), answering an empty row list. It publishes a fifth composer,
`PositionBlock`, the same way: no page calls it yet, but the stub owes every public member. `LSMValues`
was named here too, and the stub never published it even then — `settings/Panel.lua` defined it
unconditionally, on both arms. `M4-C1` removed it outright, and no page file evaluates it at file
load any more, so the list above is complete as it stands. The composed
rows are therefore missing on that arm, deliberately — a host copy of a composer is precisely the
duplicate the library was extracted to end (`options-ui-§1`, anti-patterns #47) — and it costs nothing
reachable, because with no panel and no `/cm list|get|set` there is no surface left that could read
them. `tests/test_settingsui.lua` **measures** that gap on both arms rather than assuming it.

### Combat gate

Opening is refused in combat, not deferred (`options-ui-§2`). The `O.Open` slash path
(`settings/OptionsShim.lua`) calls the library's `OpenOptionsPanel`, which prints its one canonical
gray `COMBAT_REFUSED` line through the descriptor's printer and answers `false`, never a protected
category switch and never a silent no-op; `O.Open` answers `false` in turn and says nothing more. Out
of combat the library opens the category and expands the parent in the sidebar. A **tab click** is not gated: redrawing widgets inside an already-open panel was
never a protected action (`options-ui-§13`).

## Page | Covers

Display order is `KCM.Settings.order` (`settings/Panel.lua`) — five pages, in the order a player meets
them: the addon-wide controls, the macros themselves, the ranking the spec-aware categories sort by,
the optional bar that displays the finished macros, and last the Profiles page, which is AceDBOptions'
own UI and last in every Ka0s addon that ships one.

| Page | Strip | Covers |
|---|---|---|
| **General** | 4 tabs, drawn by `RenderTabbedSchema` | **Master controls** (the canonical set, `options-ui-§15`; the page's first schema group), **Window** (the fade, `options-ui-§24`: *Fade windows and displays*, *Fade-in duration (s)*, *Fade-out duration (s)*, at `general.fade`, `general.fadeIn`, `general.fadeOut`; on, 0.2, 0.2; the library's `O.FadeRows`, the sliders gray while the fade is off; and *Tool window scale*, `general.toolScale`, 1; [below](#the-general-pages-window-tab)), **Maintenance** (Force resync, Force rewrite macros, Reset all priorities…; a host tab with no rows) and **Skin** (the library's tab over the seven `skin.*` rows, last; [below](#the-general-pages-skin-tab)). Maintenance was a subsection under the canonical block until 2026-09-09; it is its own tab now, which `options-ui-§15` permits because it forbids splitting only the *canonical set* and these three were never in it. Master controls stays first, which `options-ui-§15` does require. |
| **Macros** | 16 tabs + band | One tab per macro category — the per-category priority list, add-by-ID, and the discovered/added/blocked/pinned sets. The whole subject of the addon. Above the strip, the page band holds the one setting every tab shares, *Empty macro icon* ([below](#the-macros-strip-in-tab-order)) |
| **Stat Priority** | 1 tab + banner | Per-spec stat ordering: the spec picker in the page banner, then the primary stat and the draggable secondary list (Retail), or one draggable list over every Forever stat (WoW Forever) |
| **Macro Bar** | 7 tabs, host-built ([#41](https://github.com/tusharsaxena/ConsumableMaster/issues/41)) | The optional on-screen macro bar — 80 of the addon's 111 schema rows (109 on WoW Forever) live here |
| **Profiles** | none (`options-ui-§13` exemption) | AceDBOptions' create / switch / copy / reset / delete and the scope choices, drawn by AceConfigDialog. No schema rows and no Defaults button. Every stored setting on the four pages above but *Minimap button* is in the profile, so a switch moves all the rest ([profiles.md](./profiles.md)) |

**Every Defaults button says what it resets** (`options-ui-§13`; the settings rework of 2026-12-09,
D-2). `Helpers.CreatePanel` forwards each page's `defaultsTooltip` to the library, which draws it as
the button's tooltip body. General, Macros and Macro Bar open it with the shared words (`options-ui-§33`): *Restore
every <Page> setting on this profile to its default:*, then what the button covers and what it keeps.

| Page | The Defaults button resets |
|---|---|
| General | every Master controls row except *Minimap button* (`neverReset`, `launcher-§3`), and the Skin tab. Macro lists, stat priorities and the Macro Bar page are not changed. No key-binding tail: the addon ships no bindings |
| Macros | every tab, behind a confirmation popup (below) |
| Stat Priority | the stat priority of the spec in the banner, back to the shipped ranking. Other specs are not changed |
| Macro Bar | every tab, and the bar's position. *Lock frame* and the other Master controls are not changed |

### The General page's Master controls tab

The **first** tab on the page, named exactly `Master controls`, and its rows are **composed** by
`H.MasterControls` rather than typed out — every addon emits the same set from one declaration, so
they cannot drift into orders of their own (`options-ui-§15`).

| | |
|---|---|
| Enable Consumable Master | General visibility |
| Master scale | Master opacity |
| Lock frame | Debug console |
| Minimap button | |
| *Reset position* | *Reset all settings* |

**Minimap button** opens its own line rather than pairing. The composer's fourth line is
`[Minimap button] [Test mode]`, and the always-present row takes column 1 precisely so an addon
without a test mode does not draw a hole in the first column with a lone control beside it. This
addon has no test mode (see below), so column 2 is empty.

The last row is the tab's closing **button pair**, not two schema rows: they are acts rather than
settings.

There is **no Test mode row** and no `/cm test` verb. Unlocking the bar already shows everything a
preview would: the gold wash over its extent and the drag handle. The standard (v2.49.0,
`options-ui-§15`) exempts an addon whose unlocked view is its preview, so here **Lock frame** is the
switch, and the spec passes `lockIsPreview = true` (compose minor 9): Lock frame's tooltip is the
library's one sentence for that case, with no host rewrite and no combat clause, because the lock is
honored in combat (`MacroBar.ApplyLock` touches only the unprotected container) and combat never
re-locks it. *Master scale* and *Master opacity* carry one `notes` sentence each, naming the Macro Bar
rows they multiply (*Bar scale*; *Bar opacity* and *Faded opacity*); those rows end with the reverse,
"Multiplied by Master … on the General page > Master controls." (item 020, CON-L15 / CON-L30).

Four of the rows are **new** and three moved:

| Row | Stored path | Where it came from |
|---|---|---|
| Enable Consumable Master | `enabled` | moved from `settings/Panel.lua`'s hand-written row |
| General visibility | `visibility` | **new** — `always` / `inCombat` / `outOfCombat` / `never` |
| Master scale | `scale` | **new**, addon-wide |
| Master opacity | `alpha` | **new**, addon-wide (labeled *Master alpha* until LibKa0s v1.77.0; only the label moved) |
| Lock frame | `macroBar.locked` | moved from Macro Bar → General (the tab moved, the storage did not) |
| Debug console | `state.debugConsole` | replaces the bespoke `SessionCheckbox`; session-only, stored by the row's own `get` / `set` |
| Minimap button | `global.minimap.shown` | **new** at LibKa0s v1.39.0 (`launcher-§3`). See below — it is the one row in the block whose store is neither the profile nor the session; the path says *shown*, the stored key is still LibDBIcon's `hide` |
| *Reset position* | — | moved from Macro Bar → General |
| *Reset all settings* | — | `options-ui-§12`'s global reset, verbatim wording. Its tooltip names the equivalence: *Reset the current profile to its defaults — the same thing Profiles → Reset Profile does. Your other profiles are not affected.* |

### The General page's Window tab

The fade (LibKa0s#98; `options-ui-§24`, standalone-windows *Fading in and out*), since the LibKa0s
v1.134.0 re-vendor (FF-2). Four rows the library composes (`H.FadeRows{ base = "general", toolScale = TOOL_SCALE }`, the
library's `O.FadeRows`), so the words are the library's and no host string is involved:

| Row | Path | Default |
|---|---|---|
| Fade windows and displays | `general.fade` | on |
| Fade-in duration (s) | `general.fadeIn` | 0.2 (0 to 1 in 0.05 steps; 0 = no fade) |
| Fade-out duration (s) | `general.fadeOut` | 0.2 (the same range) |
| Tool window scale (LibKa0s#167) | `general.toolScale` | 1 (0.5 to 2 in 0.05 steps) |

Stored per profile (`defaults/Profile.lua`'s `general` block, new keys, no migration) and read by the
fader at every show and hide through the config `core/ConsumableMaster.lua`'s `OnInitialize` registers
for the addon's folder, so the rows carry no `apply`. The two duration sliders gray while the fade is off (the
rows' `owner`, the descriptor's `addonName`). What they govern: the macro bar (it fades in on every
show and hides at once, because it parents secure buttons) and the library's windows (the debug
console and its copy window and the perf panel fade both ways; the icon browser and the skin picker
fade in). Tool window scale sizes those library windows, separate from Master scale: a write resizes the
open ones at once, each around its own center, and the fade switch does not gray it. Its tooltip is composed
from the windows `settings/General.lua`'s `TOOL_SCALE` names (LibKa0s#179): "Scales this addon's debug console, copy,
performance, icon and skin picker windows. Separate from Master scale." The tab is a schema group declared after Master controls, so it sits second, ahead of the
Maintenance and Skin host tabs. The page's Defaults button walks its four rows. With LibKa0s absent
`H.FadeRows` is the stub's empty list and the tab does not exist.

### The General page's Skin tab

The **last** tab on the page (skinning-§3: before Keybindings, or last on a page that has none,
as this one has none). It is the library's `O.AppearanceTab`, labeled **Skin** (its key stays
`Appearance`), drawn for the owner `core/SkinSetup.lua` registers, and it reads and writes through
that file's seams, so a pick lands through `KCM.Schema:Set` like every other setting. Top to bottom:
**Skin source** (*Ka0s skins* or *EllesmereUI*), the nine skins with their swatches under a **Look**
heading, **Font and texture** (the two overrides, each led by *Skin's default*, their *Reset font* and *Reset
texture* buttons and the *Font outline*: *All text*, *HUD text only* or *Off*, LibKa0s v1.82.0), the **Scope** (*Ignore
settings panel*, ticked in a new profile, and *Ignore fonts*), **Copy to every Ka0s addon…** and the
library's note. The *Font* and *Texture* pull-outs, like every media picker in the panel (LibKa0s
v1.83.0), draw each entry as a preview of itself. The tab's seven rows are `skin.*` schema rows with `skipRender` (the tab draws them, the
row engine does not), so the General page's **Defaults** and the global reset reach them and `/cm
get|set skin.skin` validates against the registered skins. `skin.pickerSeen` is an eighth row
drawn by nothing: the page's Defaults leaves it, and the global reset clears it.

What the skin reaches on the other pages is in [skins.md](./skins.md):
the library's chrome and rows (stock while *Ignore settings panel* is on), the AceGUI widgets
this addon acquires (through `KCM.SkinAcquire`), the four `KCM*` widgets and the raw reorder rows
(painted from `KCM.Skin` through the panel helpers, so they too stay stock while *Ignore settings
panel* is on), and the Profiles tree. The first-run skin picker's gear opens this tab, and `/cm skin` opens that picker on demand.

### The Minimap button row — shown says one thing, the store says the other

The row is `global.minimap.shown`, and five things about it are deliberate.

**Its path reads in the row's own sense; its store key does not move.** The path is what
`/cm get` / `/cm set` / `/cm reset` name, and it says *shown* like the label and like the answer
(`true` means the button is on the minimap). The store is still LibDBIcon's
`db.global.minimap.hide`: the row's `get` / `set` invert onto it, so the rename moved no
SavedVariables, needs no migration and no schema-version bump, and no `shown` key is ever written
beside `hide` (anti-pattern #81). Before the rename the path ended in `.hide`; that path
is no row any more and answers *Setting not found*.

**Its store is LibDBIcon's OWN table, not a key beside it.** `db.global.minimap` is the table this
addon hands straight to `LibDBIcon:Register`, and `hide` is the boolean LibDBIcon writes itself when
the player uses the button's own right-click menu — `minimapPos` lands in the same table when they
drag it. A parallel `minimap.show` would be a second record of one state that a library also writes,
and the day they disagree the button and the checkbox disagree (anti-pattern #81).

**Its scope is GLOBAL, and that is the decision rather than where it landed.** A minimap button
belongs to the installation, not to a profile. Switching profiles must not move the player's
buttons, and the global store is where LibDBIcon's own `minimapPos` has to live for exactly the same
reason — which is why the two are one table.

**It SURVIVES EVERY RESET, and that is a property of the setting rather than a consequence of the
store.** Whether the button is shown is a per-installation display preference, in the same class as
the position the player dragged it to, which sits in the very same table and which no reset touches.
`launcher-§3` therefore requires it to survive **both** `options-ui-§12`'s *Reset all settings* **and**
a page-scoped **Defaults** button. This addon ships both, and only one of them was already safe:

- ***Reset all settings*** never reached it. `KCM.ResetAllToDefaults` is the session sweep plus
  `db:ResetProfile()`; `settings/OptionsSetup.lua`'s `vetoedFromResetAll` keys the sweep on
  `row.sessionOnly` and this row is **stored**, not session, so the sweep skips it — and
  `db:ResetProfile()` cannot reach `db.global` at all.
- **The General page's *Defaults* button did.** `settings/General.lua`'s `doResetGeneralPage` walks
  `masterRows` and rewrites every row carrying a `default`, and the composer emits this one with
  `default = true`. A player who had hidden the button got it back, at LibDBIcon's default angle,
  from a click about the master controls. Carved out since `launcher-§3` stated the property.

The exemption is one row flag, `neverReset`, stamped on the row by `settings/General.lua`'s
`decorate` map and read through `settings/OptionsSetup.lua`'s `VetoedFromEveryReset` — the same file
that names the global reset's veto, so there is one register rather than a second list per page.
`vetoedFromResetAll` reads it first, so both doors ask one question. What it deliberately does not
cover is `/cm reset global.minimap.shown`: that is the player naming the row out loud, which is the
checkbox by another door. Every arm is pinned by cases in `tests/test_launcher.lua` that run the
real reset and assert on the store.

**Its label says SHOWN and its stored key says HIDDEN, so the row inverts.** That inversion lives in
the row's own store and nowhere else — the `get` / `set` `settings/General.lua` stamps on the
row, which the single write seam calls. The `set` writes `hide = not value` and then calls
`KCM.Launcher:SetShown(value)`, so the button follows the checkbox immediately rather than at the
next reload.

The button itself, and the broker plugin that is the same object, are
[module-map.md → LibKa0s adoption](./module-map.md#libka0s-adoption)'s `Launcher-1.0` row. Its
**left click** opens this panel, in either state, and its **right click** opens the options menu
(`launcher-§2`, `LibKa0s-Launcher-1.0` minor 4), whose entries are this addon's two toggles, then the library's own actions:

```
Ka0s Consumable Master
[x] Enabled     isEnabled + setEnabled   /cm enable | disable's own handler (Verbs.SetEnabled)
[ ] Locked      isLocked  + toggleLock   /cm lock | unlock's own handler (Verbs.RunLock) — the
                                         same seam the Lock frame checkbox drives
Open settings       openSettings             the left click's act
Open skin selector  openSkinPicker           /cm skin's own handler (KCM.RunSkinVerb)
```

No *Test mode* (the unlocked bar is the preview) and no *Show window* (no standalone window). While
the addon is disabled, **Locked** reads `Locked (enable the addon first)` and is grayed, and so is
**Open skin selector**; a click on either reaches no handler. **Enabled** and **Open settings** stay live.

**Hovering the button shows the status tooltip, and the library draws it** (`launcher-§1`,
`LibKa0s-Launcher-1.0` minor 3, hints fixed at minor 4), including while the addon is disabled. This addon only answers its
questions, each asked on every hover:

```
Ka0s Consumable Master  v<the TOC's ## Version>
Enabled: Yes|No                          the disabled hold, as the menu's gray reads it
Locked: Yes|No                           macroBar.locked — the Lock frame row's own value
Left-click: Open settings
Right-click: Options menu
```

There is **no Test mode line**: the unlocked bar is this addon's preview (the `options-ui-§15`
exemption above), so it passes `isLocked` and not `isTestMode`, and it passes no `onTooltipShow`,
having no line of its own to add. The hints are the library's, the same on every Ka0s addon.

**The master rows are not the macro bar's.** `Master scale` / `Master opacity` / `General visibility`
govern the whole addon; the bar keeps its own `Bar scale`, `Bar opacity` and `Combat visibility`, and
the two **compose** — the scales and the opacities multiply, and the two visibilities are
**intersected** by `MacroBarModel.ResolveVisibility` so the bar shows only where both say show. An
unlocked bar is the test mode (`Lock frame`'s tooltip) and shows out of combat whatever either says
(preview-mode, *Placement outranks a visibility rule out of combat*, standard v2.129.0); in combat
the stored visibility governs again.
Conflating them would make one of the two sliders do nothing at one end of the other's range.

**The two resets are different acts.** *Reset all settings* is the profile reset — the same act
`Profiles → Reset Profile` performs, behind the collection's one wording. It raises
`KCM_CONFIRM_RESET` (`core/SlashCommands.lua`), the same popup `/cm resetall` raises; there is no
second global-reset popup, and the combat refusal and the repaint are `KCM.ResetAllToDefaults`' own,
so neither door adds anything the other lacks ([slash-dispatch.md](./slash-dispatch.md)). The
*Reset all priorities…* tooltip points at it by location: *use Reset all settings on the General page
> Master controls*. *Reset all priorities…*, in
the **Maintenance** tab, clears every category's added / blocked / pinned items and every spec's
stat-priority override and leaves everything else standing, behind its own, narrower confirmation.
The button that used to sit on this page said the second and did the first.

**The global reset is two halves, not one.** `KCM.ResetAllToDefaults` restores every **session-only**
schema row by hand *first*, then calls `db:ResetProfile()`. The sweep is an `options-ui-§12` MUST and it is the
half a profile reset by construction cannot do: a session-only row's storage is its own `set()`
(stamped in `settings/General.lua`), not the db, so `Debug console` survived a reset that took everything around it.
It is written off the `sessionOnly` **flag** rather than off that one path, so a second such row is
covered the day it is declared — which is also why the composed row is given an explicit
`debugConsole = false` default in `settings/General.lua`: three separate resets key on
`default ~= nil` before they will touch a row, and `OptionsCompose` emits that row without one.
Both halves, the combat refusal ahead of them and the repaint after, live behind the one function
so the button and `/cm resetall` cannot drift.

Which rows the sweep writes is **one predicate's** call, `KCM.Settings.VetoedFromResetAll`
(`settings/OptionsSetup.lua`): it refuses the Profiles page's rows (`options-ui-§3`) and every
profile-resident row (`options-ui-§12`), which leaves the session rows. The same function is the library
descriptor's `skipRestoreAll`, so the rule is named once and shared rather than restated.

**The tooltip comes from the descriptor, not from this page.** The button is the composer's, and
the composer is the only writer of its text (`options-ui-§15`). Since LibKa0s-Options-1.0 minor 18 it
picks the wording from the Options descriptor, so `settings/OptionsSetup.lua` declares what the reset
is: `resetProfile`, which is the same `db:ResetProfile()` `KCM.ResetAllToDefaults` calls, and
`profilesPage = true`, because the Profiles page is registered. Without `resetProfile` the tooltip
reads *Restore every setting in this addon to its default.*, which overstates a reset that leaves the
other profiles alone. The library's `RestoreAllDefaults` is the only other reader of `resetProfile`,
and nothing in this addon calls it, so the two fields change the tooltip and nothing else. The
button still raises `KCM_CONFIRM_RESET` and the popup still runs `KCM.ResetAllToDefaults`.

### The Macros strip, in tab order

**Above the strip, the page band** (`options-ui-§14`) holds one row: **Empty macro icon**
(IC-CM, LibKa0s v1.124.0), `LibKa0s-Options-1.0`'s `O.IconChooser` with `fileIdOnly`, so the preview,
**Choose icon...** (the library's icon browser with no Markers or Glyphs tab, leased on the first
click) and **Reset icon**, and no color swatch. It is one profile-wide setting, the `emptyMacroIcon`
row, shared by every macro on every tab, and its tooltip says so. It chooses only the icon an
empty-state macro stores; a macro with a pick keeps `134400` so `#showtooltip` draws the pick
([schema.md](./schema.md)). The band is drawn through `O.PageHeader` (the band, not the banner: there
is no picker), before the strip, with `layout = "Flow"`: the library hands the builder its own AceGUI
`SimpleGroup`, parented to the band's frame, shown, sized, re-flowed on resize and released one render
late (OptionsHeader minor 2, since the LibKa0s v1.130.0 re-vendor), and the chooser is drawn into it.
Until that re-vendor the page built and released that group itself. It sat inside every tab's
*Macro* section until the settings rework of 2026-12-09 (D-4), where a setting shared by every macro
read as per-category. A library copy without `O.IconChooser` or `O.PageHeader` draws no band, and
`/cm set emptyMacroIcon <fileID>` still writes it.

**The page's Defaults resets every tab**, behind a confirmation popup that names the scope
(`KCM_RESET_MACROS_PAGE`): every row the page declares (`panel == "macros"`: *Empty macro icon*,
*Cast on mouseover*, both composites' flags and section orders, the Poison rows) as one batch, then
every category's added, blocked and pinned items for every spec (`Selector.ResetAllBuckets`).
Discovered items and stat priorities are kept, and the accept is refused in combat. The button's
tooltip says all of that, the curated lists first. Each tab's **Reset category…** is the per-tab
reset, confirmed the same way. That is the shape `options-ui-§13` requires from standard v2.129.0 (*A
page Defaults that reaches player-curated data confirms first*). Until the settings
rework of 2026-12-09 (D-1) the header button reset only the tab on screen, the same act as that tab's
*Reset category…*, which `options-ui-§13` forbids.

**The three confirmations refuse in combat through the library** (`options-ui-§2`, since the LibKa0s
v1.130.0 re-vendor): the Macros page's `KCM_RESET_MACROS_PAGE`, each tab's `KCM_RESET_CATEGORY` and
Maintenance's `KCM_RESET_PRIORITIES` each ask `O.RefuseInCombat` at the top of `OnAccept`, and the
*Reset category…* and *Reset all priorities…* buttons ask it again before `StaticPopup_Show` (the
page's Defaults press is refused by the library at the control). A refused act writes nothing; the
player reads the library's gray notice once a combat and the log gets one `[Cfg] … refused (in
combat)` line, with no sentence of this addon's own. `KCM_CONFIRM_RESET` is not one of them: it is
also the popup `/cm resetall` raises, and `KCM.ResetAllToDefaults` keeps the slash verb's own rule.

`KCM.Settings.macroOrder`. The basic consumables first, because they are what a player opens the page
for; the two AIO composites next, after the categories they aggregate; then the spec-aware set plus
Augment Rune; then the three that are set once per tier and left.

| # | Tab | |
|---|---|---|
| 1-5 | **Food** · **Drink** · **Healing Potion** · **Mana Potion** · **Healthstone** | Per-category priority list, add-by-ID, and the discovered/added/blocked/pinned sets |
| 6-7 | **AIO Health** · **AIO Mana** | The two composite buckets, which draw their members from the tabs above |
| 8-11 | **Flask** · **Combat Potion** · **Stat Food** · **Weapon Enchant** | Spec-aware categories — the same per-category surface, resolved against the spec named in the Stat Priority banner |
| 12 | **Poison** | The rogue poison tab (issue #47); its shape is the client's model, below |
| 13-16 | **Augment Rune** · **Vantus Rune** · **Bloodlust** · **Battle Rez** | Remaining categories, same surface |

That is Retail's strip. The run in `settings/Panel.lua` names every client's categories and is
filtered by `KCM.Categories.BY_KEY`, so WoW Forever's sixteen tabs are **Food** · **Drink** ·
**Healing Potion** · **Mana Potion** · **Healthstone** · **Bandage**, then **AIO Health** ·
**AIO Mana**, then **Flask** · **Elixir** · **Combat Potion** · **Protection Potion** · **Stat Food** ·
**Scroll** · **Weapon Enchant** · **Poison**: each Forever-only category beside its nearest kin, and no Vantus,
Augment Rune, Bloodlust or Battle Rez tab.

**The Poison tab is per client** (`settings/CategoryPoison.lua`, which also declares the tab's rows
for the running model only). On **WoW Forever** it is a single-category tab with one row more under
**Macro**: two dropdowns, *Main hand poison* and *Off hand poison*, over the five vanilla families
(the `categories.POISON.mainHand` / `offHand` rows), and a line saying how a hand picks. The priority
list below is the ranks the hands pick from, and its legend is the per-hand one (*picked (MH/OH) in
macro*) without Weapon Enchant's affinity line, because a poison fits any weapon. On **Retail** the
file draws the whole tab, in the composite tabs' shape: **Macro** (the drag icon, a sentence on what
the macro casts and the *known / not known* key), then **Lethal** and **Non-lethal**, each its own
draggable list of the poison spells with an **In macro** check box per row (the
`categories.POISON.lethal` / `nonLethal` order rows and the `enabled` flag map), then **Reset
category…**, which puts the model's rows back to the shipped values (and, on Forever, clears the
list's own edits as every single tab's reset does).

Tabs are labeled with each category's `displayName`, never its `shortName`: `shortName` exists for
the macro bar's 32px buttons, where "Brez" and "Rune" are the only thing that fits, and a tab reading
"Rune" two places from one reading "Vantus" would say nothing about which rune it meant.

Every single-category tab renders **Macro** (the drag icon; on the spec-aware tabs the line
"Spec-aware. Showing the list for <spec>. Change the spec in the Stat Priority page's banner."; on
Battle Rez *Cast on mouseover*), then **Add an item or spell**, the **glyph legend**, then the
**Priority list**, which is a draggable list, and **Reset category…** (it raises a confirmation, hence
the ellipsis). The two composite tabs render **Macro** (the drag icon, the description and the
legend), then **In combat** / **Out of combat**, each of which is its **own** draggable list — see
*Reorder lists* below — with an **In macro** checkbox per row. A tab's tooltip follows its type:
"Add-by-ID and the priority list for the %s macro." on a single tab, "Which categories the %s macro
uses, in and out of combat, and their order." on a composite (item 020).

**The legend is on every tab, in the flavor that tab can draw.** A single-category tab keys three
glyphs — *in bags*, *not in bags*, *picked in macro* (and the per-hand tabs a fourth line naming the
MH/OH affinity). A composite tab keys **two**: its rows pass `isPick = false`, because every row on
it is a category whose pick goes into the macro and a star on all of them would say nothing, so a
key naming the star would name a glyph that cannot appear on the page it heads. The composite tabs
carried no key at all until this pass, which left a player who had not opened *Food* first looking
at a red cross beside *Healthstone* with nothing on the page explaining it. The key sits one row gap
(the library's `ROW_VSPACER`, 8) above the list it keys, as does the Poison tab's hand note on WoW
Forever and its *known / not known* key on Retail; it was a copied 4 until the LibKa0s v1.129.0
re-vendor (LibKa0s#127). The Buttons tab's note and the Stat Priority lists' notes take the same
constant where they copied its 8.

### The Macro Bar strip, in tab order

`KCM.Settings.MACROBAR_TABS`, and each tab's name is the `group` its rows declare. Every
schema-drawn tab covers more than one subject and therefore carries **subsection headings**
(`options-ui-§7`), listed here as *italics*. General's first line is the one unheaded lead switch
the rule allows, alone on its line.

| # | Tab | Rows | Subsections |
|---|---|---|---|
| 1 | **General** | 6 | `[Enable macro bar]` unheaded · *Visibility*: `[Combat visibility] [Fade unless hovered]` / `[Bar opacity] [Faded opacity]` / `[Show tooltips]` |
| 2 | **Layout** | 8 | *Arrangement*: `[Orientation] [Buttons per row]` / `[Horizontal growth direction] [Vertical growth direction]` · *Size and spacing*: `[Button size (px)] [Button spacing (px)]` / `[Bar padding (px)] [Bar scale]` |
| 3 | **Bar appearance** | 11 | *Background* (Show background + swatch + companion, then *Use the skin's color*) · *Border* (the composed four, led by its Show border toggle, then *Use the skin's border* and *Use the skin's color*) |
| 4 | **Button appearance** | 20 | *Background* (Show background + swatch + companion, then *Use the skin's color*) · *Border* (the Show border toggle, the composed four, *Use the skin's border*, border offset, and *Use the skin's color*) · *Icon*: `[Icon zoom (%)] [Show GCD swipe]` / `[Empty button opacity]` · *Stack count*: `[Show stack count]` / `[Count size (px, 0 = game)] [Count anchor point]` / `[X offset (px)] [Y offset (px)]` |
| 5 | **Text** | 15 | *Content* (show, label text) · *Position* (Label anchor point, placement, Label X offset (px), Label Y offset (px)) · *Font* (the composed six, then *Use the skin's font*, *Use the skin's color* and *Use the skin's shadow*) |
| 6 | **Flyout** | 18 | *Behavior*: `[Enable flyout] [Auto-close delay (seconds, 0 = off)]` / `[Maximum flyout entries] [Reverse flyout order]` · *Placement*: `[Flyout side] [Spacing from button (px)]` / `[Flyout button size (% of button)] [Flyout spacing (px)]` / `[Flyout padding (px)]` · *Background* (Show background + swatch + companion, then *Use the skin's color*) · *Indicator* (band, arrow, shade swatch + companion, then *Use the skin's color*) |
| 7 | **Buttons** | 2 | `macroBar.order` and `macroBar.shown`, drawn as one draggable list (below), a length no schema knows, with **Reset slot order** under it |

**The 2026-10-24 layout pass (item 020) moved rows, never storage.** Visibility was a three-row tab;
its rows are General's *Visibility* block now, with *Bar opacity* beside *Faded opacity* (the two
ends of one fade) and *Show tooltips* beside the bar's on/off switch (a bar-wide hover behavior that
also gates the flyout entries' tooltips). *Reset slot order* moved from General to under the list it
resets. Layout and Flyout gained headings and re-paired their rows; *Labels > Layout* became
*Position* and *Flyout > Icon* became *Indicator*, so no heading reads as the *Layout* tab or as
*Button appearance > Icon*. *Combat visibility*'s value texts are *Always* / *Only out of combat* /
*Only in combat*, General visibility's words; the stored values (`ALWAYS` / `HIDE_IN_COMBAT` /
`ONLY_IN_COMBAT`) and their declared order did not move, because `/cm set`'s refusal prints them in
that order. Every stored path, default and range is pinned by `tests/test_schema.lua`'s layout-pass
guard.

**The settings rework of 2026-12-09 moved rows and words, never storage**
([settings-rework/2026-12-09/](./settings-rework/2026-12-09/)). *Show tooltips* left the master
switch's line for the last line of *Visibility*, because `options-ui-§7` (U-05b) lets only the master
switch lead a tab unheaded (D-3). *Labels* became **Text** and its first heading *Text* became
*Content*, because a tab styling a surface's text is named *Text* (`options-ui-§16`, U-10d) and a
heading must not restate its tab (D-8). The rows that also reach the flyout say so: the bar's Border
block (*the bar's and the flyout panel's edge*), *Show tooltips* (*a bar button or a flyout entry*)
and *Show stack count* (*each button and flyout entry*) (D-5). Every host row that does nothing while
its switch is off ends with the `options-ui-§21` tail: *Needs Enable flyout.* on the Flyout tab's host
rows, *Needs Show button labels.* under *Content* and *Position*, and *Needs Fade unless hovered.* on
*Faded opacity* (D-6). Since the LibKa0s v1.130.0 re-vendor the composed blocks say it too, through
the composer's `needs` (OptionsCompose minor 22, never `tooltips`): every row of the *Shaded band color*
pair ends *Needs Enable flyout.*, every row of the flyout's *Background color* pair *Needs Show
background.*, and every row of the *Font* block under Text *Needs Show button labels.*; the
host-written *Use the skin's color* / *Use the skin's shadow* companions passed as those blocks'
`extra` carry the same tail in their own words, since the composer gives `extra` rows none. Location strings read '<Page> > <Tab>' (D-7). The three background swatches
read **Background color** under their own *Background* heading (`options-ui-§16`, U-10b). The page's
Defaults tooltip says what it resets: every tab, and the bar's position.

**The settings review of 2026-12-30 gave the stack count its own section**
([settings/2026-12-30/](./settings/2026-12-30/), D-1). *Show stack count* moved from *Icon* to lead
*Stack count*, with four new rows under it: the count's height, its anchor point and its two offsets.
They reach the bar's buttons and the flyout's entries alike, their defaults draw the count where it
always sat, and they are gray while *Show stack count* is off (`disabledIf`, through `offIf` in
`settings/MacroBar.lua`). Its font, color and outline stay with the skin. *Empty button opacity* (D-2) joined *Icon*:
it fades the icon of a button whose macro has nothing to use, from 10% to 100%, and 100% is the default.

**The same review reworded the page (D-4 to D-9) and moved no stored value.** Every host row says its
default after what it does, then *Needs …*, then *Multiplied by …* (`options-ui-§32`);
`tests/test_settings_layout.lua` holds each typed default against the shipped one. A row that does
nothing while a switch is off is gray until it is on again (`options-ui-§22`). *Bar opacity* and
*Faded opacity* read as percents, over the same stored 0 to 1. Layout's two growth rows are *Horizontal growth direction* and
*Vertical growth direction*, and their tooltips name the direction (D-5). Bar appearance's *Background* rows are gray while *Show
background* is off (D-6). Its *Border* rows still are not under *Show border*: they are the library's,
so that is reported there (D-12). Button appearance's *Background* rows and *Border offset (px)* do
the same (D-7), and every row of Text below *Show button labels* does it under that switch (D-8), where
*Label position* is now *Label anchor point*. Flyout's rows are gray below *Enable flyout*, its *Background* rows under
either switch, and two rows are renamed: *Auto-close delay (seconds, 0 = off)* and *Spacing from button
(px)* (D-9).

`Lock position` and `Reset position` are **not** on this page any more — they moved to Master controls
and were deleted here. Two controls over one setting is exactly what `options-ui-§15` removes.

**The Buttons tab is one draggable list, in MultiMeters' Columns shape.** Each row is the library's
drag handle, a tick and the button's name. The shown buttons come first, in the bar's order, then a
rule, then the hidden ones, dimmed and with no handle. `boundary` is the shown count, so a drag cannot
cross the rule. The list is the stored `macroBar.order` partitioned into shown and hidden, each keeping
its stored order, so neither row changes shape.
- **A drag** within the shown group is a splice, not a swap. It writes `macroBar.order` once: the new
  shown order, followed by the hidden buttons in their existing order. That is one `[Set]` line.
- **A tick** is a move too. Unticking sends a button to the top of the hidden group, and ticking a
  hidden one sends it to the end of the shown group. It writes `macroBar.shown` and then
  `macroBar.order` as one batch through `KCM.Schema:SetMany`: two `[Set]` lines, one bar re-apply
  and one page rebuild.

Every button may be hidden, as the checkboxes this list replaced allowed. Both acts are refused in
combat, like the bar's own swap, and a refused act writes and repaints nothing. Dropping one button
onto another on the bar itself still swaps the two. The list is a pooled `ReorderPool`, built once
and parked at the top of every render (`options-ui-§18`, [Reorder lists](#reorder-lists)).

Three tabs have been renamed. *Labels* became **Text** in the settings rework of 2026-12-09 (above).
Two were renamed in the earlier redesign. *Bar* became **General**: on a page called Macro Bar
the word carried nothing, and it collided with *Bar appearance* two tabs along. *Macros on the bar*
became **Contents**, for the same reason — every tab on the page is about the bar — and **Contents**
is now **Buttons**, which names the things on screen rather than the abstraction and is the word the
page already uses two tabs along (*Button appearance*). *Bar appearance*
and *Button appearance* **keep** their qualifiers, because two surfaces coexist on this page and each
has a backdrop and a border of its own; there the word is doing real work.

A `subgroup` names the **subject** under it and never a word of the tab it sits on. The first
heading on *Bar appearance* was once `Bar`, which named the tab back at the reader (it became
*Opacity*, and the layout pass then moved that one row to General's *Visibility* block).
`tests/test_schema_tabs.lua` compares the two word by word — the whole-string comparison it used to make
is what let `Bar` through.

### The Stat Priority page

One tab, **Priority**, under the spec banner.

**The page's shape is per client** (issue #48). It reads `SpecHelper.STATS` (`core/SpecHelper.lua`,
picked once by `KCM.PerClient`) and never asks which client it is on. On **Retail** it is the primary
dropdown and the four secondaries below. On **WoW Forever** there is no primary dropdown: a **Stats**
section holds ONE draggable list over all seventeen Forever stats (Strength, Agility, Intellect,
Stamina, Spirit, Attack Power, Spell Damage, Fire/Frost/Shadow Spell Damage, Healing, Hit Chance,
Critical Strike, Armor, Maximum Health, Maximum Mana, Mana per 5 sec), the shipped order first and the
excluded stats in the dimmed tail. Rows, glyphs, drag and the boundary are the same widget and the same
rules as Retail's secondary list; a write stores `{ ranked = { ... } }`.

- **Primary stat** — one dropdown spanning **both** columns. It used to be a half-cell paired with an
  invisible one, which is `wide` written out by hand.
- **The four secondary stats** — **one draggable list**, replacing the four `Secondary stat #N`
  dropdowns. Order is the setting, so dragging is how it is said (`options-ui-§18`).

  The semantics are **order-only**: dragging changes the order and nothing else, because
  `writeStatPriority` already compacts blanks and duplicates on every write. Whether a stat counts at
  all is the per-row **tick/cross glyph** — the affordance the old `(none)` dropdown value carried,
  and an `Include` checkbox before that — and an excluded stat drops to a **dimmed, undraggable tail**
  below the boundary, because its position among the others is not stored and offering a gesture that
  cannot be saved is worse than offering none.

  **The row is MultiMeters-shaped**, and that is the point of it (`options-ui-§8`, `options-ui-§18`): every
  draggable list in the collection is meant to read the same, so a player learns one row once. The
  row is

  ```
  [handle gutter] [tick/cross] ............................... [Stat name]
  ```

  a **pooled raw frame**, not AceGUI widgets in a Flow group — the name is held against the row's
  right edge and the glyph is a `Button` with two textures, neither of which Flow can express. Three
  things this fixed, all of them visible side by side with MultiMeters' column list:

  1. **The box went round the gutter, not the row.** `spec.parent` was the handle's 30px slot, so the
     library painted its fill and 1px edge there and the row itself had no background at all. The
     spec's `parent` defaults to the registered frame; the fix was to stop overriding it.
  2. **Rows touched.** `stride` was the row height. It is `ROW_H + 4` now, and the 4 is the gap.
  3. **The glyph sat flush against the handle.** The gutter is the library's `ROW_BOX.HANDLE_W`; the
     12px after it is this page's, and it is what the contents start beyond.

  The two textures are the ones MultiMeters' blocks and the Macros page's *in bags* / *not in bags*
  swatches already wear — one glyph vocabulary across the collection. The rows are pooled and
  released on `cancelReorder` for the reason MultiMeters' `settings/ColumnBlocks.lua` documents at length: a raw
  frame parented to an AceGUI container rides that container into the process-wide pool when
  `ResetScroll` releases it, and turns up on the next thing to ask for a `SimpleGroup`. Every script
  reads the stat off the frame at fire time, never off an upvalue captured when the row was built.

## Control groups and the class-color companion

**Every color swatch has a `Use class color` companion immediately to its right** (`options-ui-§17`),
default off. There are seven swatches and seven companions:

| Swatch | Companion | Scope |
|---|---|---|
| `macroBar.barBackdropColor` | `macroBar.useClassColorBarBackdrop` | player |
| `macroBar.barBorderColor` | `macroBar.useClassColorBarBorder` | player |
| `macroBar.buttonBackdropColor` | `macroBar.useClassColorButtonBackdrop` | player |
| `macroBar.buttonBorderColor` | `macroBar.useClassColorButtonBorder` | player |
| `macroBar.labelColor` | `macroBar.useClassColorLabel` | player |
| `macroBar.flyoutBackdropColor` | `macroBar.useClassColorFlyoutBackdrop` | player |
| `macroBar.flyoutShadeColor` | `macroBar.useClassColorFlyoutShade` | player |

Every one is `classColorSource = "player"`: this addon paints one bar that belongs to the player and
tracks no unit, so there is no other class any of them could mean. The declaration is what an audit
reads — the path prefix decides nothing.

- **No companion grays the swatch.** Its **alpha** is still read under class color, so graying it
  for that would tell the player something untrue (anti-patterns #74); the swatch's tooltip says it in
  words instead. It is gray only while the switch of its own section is off, with its companions,
  because nothing reads any part of it then (`options-ui-§17`, v2.122.0; the settings review of 2026-12-30).
- **One resolver.** `KCM.SwatchColor` (`core/CoreSetup.lua`) decodes the stored positional
  `{ r, g, b, a }` with that surface's own four-channel fallback and hands it to
  `LibKa0s-Core-1.0`'s `ResolveColor` with a `nil` unit. An unresolvable class falls through to the
  stored swatch — never to white, never to a substitute hue.
- **One decoder, and it invents nothing.** `KCM.ColorDecode` (`core/CoreSetup.lua`) is the only
  reader of the stored `{ r, g, b, a }` shape. It answers `nil` for a channel the stored table does
  not carry and takes the fallback from its **caller**, which is why a per-surface default belongs
  in `KCM.SwatchColor` rather than in the codec. The panel (`settings/OptionsSetup.lua`'s
  `Helpers.ColorDecode`), the CLI (`settings/Slash.lua`'s `colorDecode`) and `KCM.FormatSchemaValue`
  all read through it. The panel is the one surface that supplies numbers — AceGUI's color picker
  hands `SetColor`'s arguments straight to `SetVertexColor`, which raises on a `nil` — and the four
  it supplies are `LibKa0s-Slash-1.0`'s own `COLOR_KEYS` values, so the swatch and `/cm get` cannot
  disagree about a color they both read. Before this the panel answered `or 1` and the CLI `or 0`:
  one stored value, white on one surface and black on the other.

**The bar's chrome is a BACKGROUND group, not a bar group** (`options-ui-§16`). The macro bar is a
button container with a backdrop and no fill texture, so it takes a swatch and its companion and
nothing else; a texture picker there would be a control wired to nothing, which is why `H.BarGroup` is
not called anywhere in this addon.

The **border** blocks (bar and button) and the label **font** block are composed by `H.BorderGroup`
and `H.FontGroup`; `keys` and `defaults` keep the stored paths and values exactly what they were. The
font block is what gave the labels a **font face**, a real **font flags** string and a **font shadow**
— all three new, all three honored in `modules/MacroBarButton.lua`'s `applyLabel`. `labelOutline`
(a boolean) became `labelFlags` (a string) in the same change, as schema **v3** in
`core/Database.lua`, because a stored value changing shape is a migration and not an edit to a
defaults table.

**The two border blocks and the font block follow the skin** (skinning-§6, the composers'
`fromSkin`). Each emits one more row after its canonical ones: `macroBar.barBorderStyleFromSkin`
and `macroBar.buttonBorderStyleFromSkin` (*Use the skin's border*) and `macroBar.labelFontFromSkin`
(*Use the skin's font*), default on. While one is ticked its picker is disabled and shows the
skin's value; the button block's companion (`fromSkin = "icon"`, the skin's icon border family)
governs the thickness slider too, and so does the bar block's since FS-CM-FLIP (`fromSkin = "bar"`).
The bar block is the exception to the graying, from LibKa0s v1.85.0: under a skin whose bar border
style is None its rows stay live, because the stored style is what draws, and a real style grays
them and **Show border** too. The stored pick is kept, so unticking it brings the pick back.

**So do the swatches and the shadow** (FS-CM-FLIP). Each block carries a host row in its `extra`,
*Use the skin's color* or *Use the skin's shadow*, default on. Through OptionsCompose minor 19 no
composer drew these; from minor 20 (LibKa0s v1.108.0, LibKa0s#97) the composers emit the same
companions at the same paths, and skip one an `extra` row already declares, so the host rows (with
this addon's tooltips) stand and nothing is drawn twice:
`macroBar.barBackdropColorFromSkin`, `barBorderColorFromSkin`, `buttonBackdropColorFromSkin`,
`buttonBorderColorFromSkin`, `labelColorFromSkin`, `labelShadowFromSkin`,
`flyoutBackdropColorFromSkin` and `flyoutShadeColorFromSkin`. A companion puts no `disabledIf` on a swatch
(options-ui-§17): it stays live and keeps its value, and the row's tooltip says it is not read.
**Font shadow** is a toggle, not a swatch: from OptionsCompose minor 20 the composer grays it while
*Use the skin's shadow* is ticked, and keeps its stored value. The
class-color companions above come first and are unchanged. Schema v6 turned all eleven on in every
existing profile, once ([schema.md](./schema.md#migrations)).

## Reorder lists

Every draggable list is `LibKa0s-Widgets-1.0`'s pooled `ReorderPool` (`options-ui-§18`; minor 2,
LibKa0s v1.139.0). No list is on `ReorderList` any more: the Stat Priority list moved at the v1.138.0
re-vendor (LibKa0s#161, IR-R-ConsumableMaster) and the rest in FU-CM-LISTS (the owner's C6 of the
2026-12-22 IR follow-ups). [ARCHITECTURE.md → Reorder lists](./ARCHITECTURE.md#reorder-lists) has the
table of sites. The handle, the gutter it sits in, the bounded row box, the carried copy, the
insertion line and the index arithmetic are all the widget's; the row **contents** are ours. A list
is built once, kept on its page's ctx and bound again on every render, so a repaint makes no row.
The gutter's width is `lib.ROW_BOX.HANDLE_W`, **read** at each call site and never restated: no list
here passes `handleSize`, so nothing but the library decides how wide a Ka0s drag handle is.
`settings/CategoryPools.lua`'s and `settings/MacroBarSlots.lua`'s `handleGutter()` read that
constant, so the cell the row reserves and the handle drawn into it cannot disagree.

| List | Lists | Boundary | Move |
|---|---|---|---|
| Macros → a single category's **Priority list** | 1 a tab (`prio:<KEY>`) | none | `Selector.MoveTo` |
| Macros → a composite's **In combat** / **Out of combat** | **2**, one a section (`aio:<orderField>`) | none on either | `Selector.MoveCompositeRef` |
| Macros → Retail **Poison**'s two spell sections | **2**, one a section (`poison:<orderField>`) | none on either | `Selector.MoveCompositeRef` |
| Macro Bar → the **Buttons** tab | 1, with a `slot` kind and a fixed `rule` kind | `#shown` | splice + `macroBar.order` |
| Stat Priority → the **secondary stats** | 1 | `#included` | splice + `writeStatPriority` |

The Macros page's rows keep the AceGUI widgets they had (the gutter slot, KCMItemRow, the score and
Remove buttons or the In macro check box), made once in each pooled row's Flow "hold" and re-dressed
on each bind. A single tab's list builds 8 rows in the click's frame and 3 a frame after, through the
pool's stepped first build. The Buttons tab's rule is a row of its own: it carries the page's 12 px
Heading, has no handle and no box, and is never a drop target.

**Every list draws the same row**, which is the point of the shared widget (`options-ui-§8`): the
library's fill and 1px edge behind the WHOLE row, and a stride wider than the box so consecutive rows
do not touch. The earlier controllers all got that wrong the same way (`spec.parent` named the
handle's 30px SLOT, so the box was painted around the gutter and the row itself had no background),
and the pooled lists keep the fix: the box is the pooled row's own. Each list's holder is its
`Height()` plus one gap tall, so the content below sits where the stacked rows put it.

The composite and Poison sections are **separate stored arrays** and a sub-category is locked to its
section, so each section is its own flat list rather than one with a boundary: a drag cannot cross
between them because there is no array for it to cross into. The secondary-stat list and the Buttons
list are the other shape: one array with a divide, so one list with a `boundary`.

**Every list is parked at the TOP of the render, before the scroll is cleared**:
`settings/Category.lua`'s `cancelReorder` (which calls `settings/CategoryPools.lua`'s `ParkPools`),
`settings/MacroBarSlots.lua`'s `Cancel` and `settings/StatPriority.lua`'s render. A list's frame sits
on an AceGUI holder, and clearing the scroll hands that holder back to AceGUI's process-wide pool;
parked, the list keeps every row it built, ends a drag in flight and stops a stepped build, which
its next render takes up again. The stand-down (`O.CancelListBuild`) cancels a build in flight. The
Macros page keeps its lists by name (`ctx.kcmPools`) because a composite page draws two.

**Paired up/down arrows are gone** from both the priority rows and the composite sections
(anti-patterns #75). Without the library there is no handle and no box and the list is not
reorderable; that is an accepted cosmetic degradation and no arrows come back as a fallback.

## How a control reaches the value

Two different paths, and the difference is what a row shape can express.

**Schema-backed controls** are rows in `KCM.Settings.Schema` — an ordered array published by
`settings/Panel.lua` and appended to by the page files. One row is simultaneously three things: the
widget on its page, the `/cm list|get|set|reset <path>` CLI entry (`settings/Slash.lua` hands the
whole array to LibKa0s-Slash-1.0 as `allRows`), and the validator applied on write by the
`SetAndRefresh` → LibKa0s-Schema-1.0 seam (`Helpers.schema`). There are **111** on Retail (**109** on WoW Forever): 80 `macroBar.*` rows on the Macro Bar page, 19 on the
General page (7 in its Master controls block, the 4 Window tab rows and the 8 `skin.*` rows), 11 on the Macros page on Retail
(9 on Forever: no `categories.BATTLE_REZ.mouseover`, and the Poison tab's 2 rows from
`settings/CategoryPoison.lua` instead of 3; both counts include `emptyMacroIcon`, which earlier
counts here missed) and 1 on the Stat Priority page. The eight `skin.*` rows are `skipRender`: the library's Skin tab draws seven
of them and nothing draws `skin.pickerSeen`. Fourteen more
on Retail (twelve on WoW Forever) are drawn by bespoke controls rather than by the row engine: the whole-value `order` and
`map` rows (the bar's slot order and visibility, stat priority, each composite's flags and section
orders), the Battle Rez mouseover bool, the Poison tab's rows, and `emptyMacroIcon`, which the Macros band's icon
chooser draws. They are still rows, so those controls write through the
helper and `/cm get|list|reset` reach them. That count is no longer greppable — a composed block declares
its rows from one call — so read it off `#KCM.Settings.Schema`, which is what the suite does. Adding a
row gains all three surfaces at once — never write a parallel mutator for a path that already has one.

Composed rows are spliced in by `Helpers.RegisterRows`, which stamps the fields the composers cannot
know: `panel`, `section`, this addon's `apply`, and the ordered `{ value =, text = }` media lists
it declares where the library declares a hash.

**Bespoke controls** are everything a `{ path, type }` row cannot describe, and they are deliberate,
not gaps:

- The **per-category priority lists** are a collection, not a scalar. They are the addon's one
  structural registry, and `modules/Selector.lua` is their registry writer (`architecture-§5`, named
  in [schema.md → Settings schema](./schema.md#settings-schema)). No row shape describes
  them, which is also why `/cm resetall` stays host-owned rather than adopting the library's
  `Sl:CliResetAll` (closed issue [LIBKA0S-12](https://github.com/tusharsaxena/ConsumableMaster/issues/27)).
  The **per-spec stat priorities** used to sit here too. They are a preference, not a registry, so
  since 2026-09-12 they are one whole-value row, `statPriority`, still edited by the page's own
  list and dropdown ([#35](https://github.com/tusharsaxena/ConsumableMaster/issues/35)).
- The **Add-by-ID line** takes free text, not a scalar. It is `LibKa0s-Options-1.0`'s `IdInput`
  (minor 16): an edit box, an **Add** button and a status line under both, drawn under the page's own
  **Type** dropdown (Item / Spell). The widget never writes a path. `settings/CategoryAddByID.lua` — the Macros page's
  Add-by-ID line, peeled off `settings/Category.lua` on 2026-09-16 at `layout-§1`'s 1500-line cap —
  hands it a host kind whose `resolve` is `resolveAddByID`, which reads the dropdown at the moment of the add
  and tries four things in order:
  1. digits (a bare number is unambiguous and must never reach a link matcher);
  2. the selected kind's own `fromLink` parser, so a **shift-clicked item or spell link** is
     accepted as readily as a typed ID. ITEM goes through the `KCM.Item` seam onto
     `LibKa0s-Item-1.0`'s `ItemIDFromLink`; SPELL parses the spell link it alone can receive;
  3. a **name**, through the library's `ResolveId` with this category's **candidates**. First the
     client's own lookup (`C_Spell.GetSpellInfo(name)` / `C_Item.GetItemInfoInstant(name)`), which
     knows an item only if the player carries it or carried it this session. Then a case-insensitive
     exact name over the IDs the category already knows: `Selector.BuildCandidateSet` (seed, added
     and discovered, less blocked), item IDs under Type=Item and spell IDs under Type=Spell; under
     Type=Item the items in the bags (`KCM.BagScanner.Scan`) join them. The client has no item-name
     search, so a name reaches nothing else. A name two of these IDs share, such as the three
     crafted-quality ranks of *Potion of the Hushed Zephyr* when the tab lists them or the player
     carries two, is refused as ambiguous (`Several items share the name '<text>': pick one from the
     list, or use the ID.`). One rank is never added for the player, and neither are all of them. A
     rank that is neither listed nor carried is outside the check: with one rank carried and the rest
     unknown, the client's answer is the only match, and that rank resolves;
  4. the kind's existence check, which every result must pass.

  **Suggestions.** As the player types, the library lists up to ten matching IDs from the same
  candidates under the box, every rank of a shared name its own row, told apart by its gray ID. The
  rows are the ranks the tab lists or the bags carry, so a refused shared name's list shows those
  and no others; the library adds no client source for a host kind, which is why the bags are
  candidates here. Each row is icon, name, rank, then the gray ID. The kind names the library kind
  its ids are as `base` (`"item"` under Type=Item, `"spell"` under Type=Spell, LibKa0s v1.35.0), so
  the rows wear that kind's decorations: an item's name in its quality color and its
  crafted-quality (or reagent) tier icon, so the three Zephyr ranks read tier 1, 2 and 3; a spell's
  subtext ("Racial"). `base` brings no name lookup and no bags or spellbook, so what is listed and
  what resolves stay this addon's candidates and resolver.
  A click, or Up/Down and Enter, picks a row. Because the kind is based, the library asks the
  resolver about the picked ID (as its digits) before `onAdd`: a refusal adds nothing, keeps the
  typed text and says why on the status line (`No item matches '<id>'.`). `onAdd` runs the
  existence check once more. Enter with no row picked submits the typed text, so a shared name is
  still refused. The host kind declares `info` (a
  row's name and icon) and, for items, `loads`, so drawing the line asks the client for up to 200
  uncached candidates and a typed name waits for them before it is refused (up to about two seconds
  when one never loads). A spec-aware tab with no spec gets no `info` and no candidates, so no list
  goes up, and its tooltip offers no list and no name hint: it says a spec is missing. Changing
  **Type** redraws the page a frame later: the list is built once per render, and an item row left
  under Spell would be filed as a spell. The typed text is carried across that redraw. While the box
  has focus or holds text (`O.AddByIDBusy`), the debounced page rebuild (`PANEL_REFRESH`) waits,
  because a rebuild releases the box and the library's `OnRelease` would drop a pending lookup and
  clear the text without a word. The tooltip and `notFound` end in the kind's hint, `Names work for items you carry
  (or carried this session) and ones this list knows; otherwise use the ID or shift-click a link.`
  (the spell hint names the spellbook).

  `onAdd` stores a spell through `KCM.ID.AsSpell` and hands the ID to `Selector.AddItem`, so the
  stored shape (`added[id] = true`, spells negative) is what it always was. A link of the *wrong*
  kind is refused rather than cross-filed, because an item link read as a spell would store an
  itemID behind the opaque spell sentinel and collide with a real spell ID. A refusal says why on the
  status line (`No item matches '<text>'.` followed by the kind's hint) and keeps the typed text. A spec-aware tab with no
  active spec refuses every entry the same way, in the resolver and before anything is looked up
  (`No active spec, so this spec-aware category has nowhere to put '<text>'.`), so the text stays
  there too. A check made in `onAdd` would come too late: the widget has already cleared the box
  before `onAdd` runs, and reads `onAdd` returning as a success. The page rebuild after an add
  waits a frame (`C_Timer.After(0, …)`). Through LibKa0s v1.34.0 the widget cleared its edit box and
  status line after `onAdd` returned, onto widgets a rebuild inside `onAdd` had already released to
  AceGUI's pool. Since v1.35.0 it clears both before `onAdd` and touches neither after a clean one,
  so the wait is no longer load-bearing. It is kept as the order that is safe under either behavior.
- The **Debug console** row is a schema row now, not a bespoke checkbox — the composer emits it and
  the row's own `get` / `set` (stamped in `settings/General.lua`) map its `state.debugConsole` path
  to the console window's show/hide. It never touches the session debug flag `KCM.State.debug`, exactly like a bare
  `/cm debug` (`debug-logging-§5`); logging is armed separately, via the in-window `Debug: ON/OFF`
  toggle or `/cm debug on|off`. `KCM.State.debug` is session-only and never persisted, so it still has
  no path to declare.

## Layout rules

- **Two-column paired grid** (`options-ui-§6`). Consecutive rows pair into left/right cells.
  `H.RenderRows(ctx, rows, afterGroup, pairWith, opts)` draws a block of schema rows and reads the
  pairing off the rows themselves: `startsLine` flushes the pending line before a row (which is what
  keeps a color pair together), `wide` renders a row alone at full width, and `solo` renders it alone
  in the left half. `H.Grid(ctx, { … })` remains for lists whose length no schema knows.
- **Sections** are introduced by `H.Section(ctx, label)`, never a bare bold line. On a tabbed page the
  tab strip replaces the group heading it used to draw — a heading under a tab of the same name says
  the same thing twice — but a **`subgroup`** heading inside a mixed tab is *not* suppressed, because
  there is no tab left to name each block with (`options-ui-§7`).
- **Tab strips** come from `H.TabStrip(ctx, { tabs, value, onSelect })` (`options-ui-§13`), or on the
  General page from `H.RenderTabbedSchema(ctx, "general", afterGroup, nil, { tabs = … })`, and the page
  banner from `H.PageBanner(ctx, { label, list, order, value, onSelect, acts })` (`options-ui-§14`). Both are the
  library's, both live in the page's chrome band above the scroll, and the banner is drawn first
  because it reserves the share of the band the strip then places itself under.
- **Action buttons** use `H.ButtonPair` / `H.Button`, and a destructive one is confirm-gated through a
  `StaticPopup` — *Reset all settings* raises `KCM_CONFIRM_RESET` and *Reset all priorities…* raises
  `KCM_RESET_PRIORITIES`, rather than either acting on click.
- User-visible strings route through `L[…]` (`localization-§1`), and `tests/test_locale.lua` is what
  holds that: it lexes `settings/` and the `modules/KCM*` widgets for prose literals and fails on any
  that is neither a subscript of `L` nor recorded, with a class, in its residue register. It is a gate
  on the surface GROWING a bare literal — the register is a complete inventory of the seventy this page
  and the settings CLI already carry, most of them chat diagnostics, degraded-install tails and the
  `/cm` verb list. Read that register before assuming a string here is translatable. The composers'
  labels are the library's own English literals, which is what makes them identical across the
  collection.

## Fixed by design

What the addon draws or does at a set value on purpose, with no setting for it. The owner ruled each row
in the 2026-12-30 settings review ([settings/2026-12-30/](./settings/2026-12-30/), D-3). A review does not
ask about one again unless its *Re-open when* has happened.

| Element | Where | Fixed value | Why | Re-open when | Ruled |
|---|---|---|---|---|---|
| Layer the bar and its flyouts draw in | `core/Constants.lua` `LAYERS.STRATA` | bar MEDIUM, flyout DIALOG | A value a setting would break: the flyout has to open over the bar and over other bars. | A player asks for the bar above or below another addon's frame | 2026-12-31, settings/2026-12-30 |
| Cooldown numbers on the buttons | `modules/MacroBarButton.lua` | follow the game | The game's own *Show numbers for cooldowns* option already turns them on and off for every action button. | A player asks for numbers on this bar only (#8 stays open for it) | 2026-12-31, settings/2026-12-30 |
| How often a faded bar checks for the mouse | `modules/MacroBar.lua` `FADE_THROTTLE` | every 0.1 seconds | No player meaning: faster shows nothing new, slower feels late. | The fade moves to mouse events | 2026-12-31, settings/2026-12-30 |
| Longest cooldown treated as the global cooldown | `core/Constants.lua` `GCD_UPPER` | 1.6 seconds | No player meaning: it only tells the global cooldown from a real one. *Show GCD swipe* is the player's control. | The client changes the length of the global cooldown | 2026-12-31, settings/2026-12-30 |
| Smallest and largest label text | `core/MacroBarLayout.lua` `LabelFontSize` | 6 and 24 points | A value a setting would break: smaller is unreadable and larger does not fit the largest button. | The largest button size changes | 2026-12-31, settings/2026-12-30 |
| When a heal-over-time potion beats an instant one | `modules/Ranker.lua` `HOT_OVER_IMMEDIATE_PCT` | when it restores over 20% more | No player reaches for the number: moving an item in the category's list overrides it. | A player asks for the choice, or potions change | 2026-12-31, settings/2026-12-30 |
| What the ranking weighs besides stats | `modules/Ranker.lua` `CONJURED_BONUS`, `PCT_WEIGHT`, `QUALITY_WEIGHT` | conjured items first, then percent food, quality, item level | The weights only mean something together. The list order, blocking and *Stat Priority* are the player's controls, and *Rank score* explains each result. | #3 (stat weights) is taken up | 2026-12-31, settings/2026-12-30 |
| Longest buff that still counts as a combat potion | `core/Classifier.lua` | 60 seconds | No player meaning: it sorts potions from flasks. | A combat potion ships with a longer buff | 2026-12-31, settings/2026-12-30 |
| How long a discovered item is remembered | `modules/Selector.lua` `DISCOVERED_TTL_SEC` | 30 days after it was last in the bags | No player meaning: the item comes back the moment it is carried again, and added items are never dropped. | A player reports a list entry going missing | 2026-12-31, settings/2026-12-30 |
| Macro names, and the limits on writing them | `defaults/Categories.lua`, `modules/MacroManager.lua` `MACRO_BODY_LIMIT`, `MAX_ACCOUNT_MACROS`, `MAX_FLUSH_ATTEMPTS` | `KCM_*`; 255 characters, 120 account macros, out of combat, 3 tries | Client limits, and action bars hold the macros by name. | The client lifts a limit | 2026-12-31, settings/2026-12-30 |
| The chat line an empty macro prints | `defaults/Categories.lua` `emptyMacro` | one line per press | It says why nothing happened. | A player reports it as noise | 2026-12-31, settings/2026-12-30 |
| How long an open page waits before it redraws | `settings/OptionsShim.lua` `REFRESH_DEBOUNCE_SEC`, `REFRESH_MAX_WAIT_SEC` | 1 second after the last bag change, 3 at most | No player meaning: it keeps the list still while looting. | A player reports a stale list | 2026-12-31, settings/2026-12-30 |
| Rows a Macros list draws at once | `settings/Category.lua` `FIRST_ROWS`, `STEP_ROWS` | 8, then 3 at a time | A performance value held by the perf suite. | A budget moves | 2026-12-31, settings/2026-12-30 |
| Row, icon and button sizes in the settings lists | `modules/KCMItemRow.lua`, `modules/KCMMacroDragIcon.lua`, `settings/Category.lua`, `settings/MacroBarSlots.lua`, `settings/StatPriority.lua` | rows 26 to 40 px, icons 18 to 36 px | Complex window geometry (`options-ui-§25`): the drag math is sized to it. | A player asks for denser rows | 2026-12-31, settings/2026-12-30 |
| How faded an entry you cannot use looks in a list | `modules/KCMItemRow.lua` `NOT_APPLICABLE_ALPHA`, `modules/KCMIconButton.lua`, `modules/KCMScoreButton.lua` | 40%, and 50% for a disabled button | No player meaning beyond "not available". | The skins gain a value for it | 2026-12-31, settings/2026-12-30 |
| Seed probe pacing and the skin picker's delay | `core/SeedProbe.lua` `FILL_BATCH`, `core/ConsumableMaster.lua` (`KCM:OnPlayerEnteringWorld`) | batches per frame; 2 seconds after login | A developer tool, and a window shown once. | LibKa0s changes when the picker opens | 2026-12-31, settings/2026-12-30 |
