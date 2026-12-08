# Settings rework 2026-12-09 — 02 Proposal

Phase 2a of `/dev-copilot:wow-settings-rework`. Checked against the Ka0s WoW Addon Standard
**v2.128.0**, against LibKa0s v1.129.0 as vendored, and against `01_INVENTORY.md` in this folder.
Nothing here edits addon code. Phase 2b runs only once the owner approves.

**Summary.** The panel is mostly sound. The 2026-09 tab collapse and the 2026-10 layout pass did
the heavy lifting. This proposal changes three placements, renames one tab and one subsection, and
rewrites words. **No schema path, default, range or stored value moves**, and no page is added or
removed. It changes only `group`, `subgroup`, declaration order, where one bespoke widget draws,
one page's Defaults scope, and words.

## 1. What is confusing now

| # | Where | Evidence | What it actually changes |
|---|---|---|---|
| D-1 | Macros page, header **Defaults** | `settings/Category.lua:1119-1122`: `promptResetCategory(activeCategory(ctx))` | Only the category on the visible tab, the same as that tab's own *Reset category…* button. No button resets the page. |
| D-2 | All four schema pages, header **Defaults** | `settings/Panel.lua:432-441` never forwards `defaultsTooltip`; `libs/LibKa0s/Options.lua:742` attaches a nil body | Four different sets (`01_INVENTORY.md`, *Host tabs, hooks, Defaults*), and none of them is stated |
| D-3 | Macro Bar > General, first line | `settings/MacroBar.lua:138-157`: `macroBar.enabled` and `macroBar.tooltips` carry no `subgroup` | *Show tooltips* (bar buttons and flyout entries) sits unheaded beside the bar's master switch |
| D-4 | Macros > every tab > *Macro* > **Empty macro icon** | `settings/Category.lua:515`, `CategoryComposite.lua:197`, `CategoryPoison.lua:243` | A data source shared by every macro on every tab, plus the bar's unwritten-slot fallback, drawn sixteen times inside per-category content |
| D-5 | Macro Bar > Bar appearance > *Border*; > General > *Show tooltips*; > Button appearance > *Show stack count* | `modules/MacroBarButton.lua:110-123`, `modules/MacroBarFlyout.lua:235`, `411`, `430-450`, `470-478` | The flyout as well as the bar. Only *Enable flyout*, *Flyout background color* and one *Use the skin's color* row say so |
| D-6 | Flyout tab (11 host rows), Labels tab (5 host rows), *Faded opacity* | No `Needs ` tail anywhere in `settings/` | Nothing while *Enable flyout* / *Show button labels* / *Fade unless hovered* is off |
| D-7 | Eight strings (`01_INVENTORY.md`, *Location strings*, the "prose" rows) | e.g. `settings/MacroBar.lua:532` "the Font outline setting on the Skin tab" from a page with no Skin tab | Wording only |
| D-8 | Macro Bar > **Labels** | `settings/MacroBar.lua:813`; `options-ui-§16` (U-10d) "A tab styling a surface's text is named *Text*" | Wording only (`group` string) |

## 2. The proposed layout

Rows marked **moves** change placement. Rows marked **words** change label or tooltip only.
Everything not named stays where it is.

### General (unchanged layout)

`Master controls` | `Maintenance` | `Skin`. No row moves.

- **words:** the header Defaults tooltip (D-2), proposed text: *Restore this page's settings to
  their defaults: every Master controls row except Minimap button, and the Skin tab. Your macros'
  lists, stat priorities and the Macro Bar page are not changed.* (No `O.KEYBINDS_UNCHANGED`
  tail: the addon ships no bindings.)
- **words:** `notes.scale` becomes *Multiplies Bar scale (Macro Bar > Layout).* and `notes.alpha`
  becomes *Multiplies Bar opacity and Faded opacity (Macro Bar > General).* (D-7; still the host's
  one sentence through `notes`, `options-ui-§15`).

### Macros

```
[band, one row]  Empty macro icon  [preview] [Choose icon...] [Reset icon]
[strip]          Food · Drink · Healing Potion · Mana Potion · Healthstone · AIO Health · AIO Mana ·
                 Flask · Combat Potion · Stat Food · Weapon Enchant · Poison · Augment Rune ·
                 Vantus Rune · Bloodlust · Battle Rez        (Forever: its own sixteen, unchanged)
[each tab]       Macro (drag icon, spec line / Cast on mouseover / composite or poison text)
                 Add an item or spell · legend · Priority list · Reset category…   (unchanged)
```

- **moves:** `emptyMacroIcon`. It leaves every tab's *Macro* section and is drawn **once**, in a
  one-row page band above the strip, through `O.PageHeader` (D-4, open decision Q2). The row keeps
  `page = "macros"`, its path and its CLI. Its tooltip gains *Shared by every macro on every tab.*
- **Defaults becomes page-wide** (D-1, open decision Q1): every Macros row (`emptyMacroIcon`,
  `categories.BATTLE_REZ.mouseover`, both composites' three rows, the Poison rows) and every
  category's added, blocked and pinned items, for every spec. It runs behind a confirmation popup,
  because the lists are the player's curation. *Reset category…* stays on each tab as the per-tab
  reset. Proposed tooltip: *Restore every tab on this page to its defaults: every category's added,
  blocked and pinned items (all specs), both AIO macros' choices and order, the Poison lists, Cast
  on mouseover and Empty macro icon. Discovered items and stat priorities are kept. To reset one
  category, use Reset category… on its tab.*
- The strip stays at sixteen tabs (see trade-offs).

### Stat Priority (unchanged layout)

Banner (spec picker and *Follow my current spec*) over one tab, *Priority*.

- **words:** Defaults tooltip: *Restore the stat priority of the spec in the banner to the shipped
  ranking. Other specs are not changed.*

### Macro Bar

| # | Tab | Layout after the rework |
|---|---|---|
| 1 | **General** | `[Enable macro bar]` alone, unheaded · *Visibility*: `[Combat visibility] [Fade unless hovered]` / `[Bar opacity] [Faded opacity]` / `[Show tooltips]` |
| 2 | **Layout** | unchanged |
| 3 | **Bar appearance** | unchanged rows; **words** on the Border block |
| 4 | **Button appearance** | unchanged rows; **words** on *Show stack count* |
| 5 | **Text** (was *Labels*) | *Content* (was *Text*): `[Show button labels] [Label text]` · *Position* · *Font* (unchanged) |
| 6 | **Flyout** | unchanged rows; **words** (dependent tails) |
| 7 | **Buttons** | unchanged |

- **moves:** `macroBar.tooltips` takes `subgroup = Visibility` and is declared after
  `macroBar.fadeAlpha`, with `startsLine` (D-3, open decision Q3). The *Visibility* rows stay
  contiguous. `macroBar.enabled` is then the one unheaded lead (`options-ui-§7`, U-05b) and draws
  alone on its line.
- **renames:** `group` `Labels` becomes `Text`, and `subgroup` `Text` becomes `Content` on
  `macroBar.buttonLabel` / `labelText` (D-8, open decision Q4). `MACROBAR_TABS` and the locale
  keys follow. A `group` is not a stored path, so nothing migrates.
- **words, the flyout's reach (D-5):** *Border style*, *Border thickness (px)* and *Border color*
  on Bar appearance say *the bar's and the flyout panel's edge* (or border). *Show tooltips* says
  *a bar button or a flyout entry*. *Show stack count* says *each button and flyout entry*. The
  three border rows are composed (`BorderGroup`), so the new words go through the composer's
  `tooltips` field, which `options-ui-§16` allows "when the canonical tooltip misdescribes the
  host's wiring". The rows' current decorate-map override is side finding S-1 (open decision Q5).
- **words, dependent tails (D-6), host rows only:** *Needs Enable flyout.* on `flyoutAutoClose`,
  `flyoutMax`, `flyoutInvert`, `flyoutPoint`, `flyoutGap`, `flyoutScale`, `flyoutSpacing`,
  `flyoutPadding`, `flyoutBackdrop`, `flyoutIndicatorScale` and `flyoutArrowScale`. *Needs Show
  button labels.* on `labelText`, `labelPoint`, `labelPlacement`, `labelOffsetX` and
  `labelOffsetY`. *Needs Fade unless hovered.* on `fadeAlpha`. All of them share their parent's
  tab, so no location tail is needed. The composed rows that depend on a switch (the Flyout
  swatches, the Font block) get no tail, because `options-ui-§16` allows no composed-tooltip
  rewrite for this purpose. That is filed as a standard gap (section 5).
- **words, location strings (D-7):** `settings/MacroBar.lua:532` becomes *From skin follows Font
  outline (the General page > Skin)*. `:550` becomes *everything on Macro Bar > Button appearance
  applies to them. The flyout panel's border is Macro Bar > Bar appearance > Border.* `:620`
  becomes *Its border is Macro Bar > Bar appearance > Border.* `:669` becomes *Drag a button by its
  handle (Macro Bar > Buttons)*. `modules/MacroBar.lua:329` becomes *Or tick Enable macro bar
  (Macro Bar > General): /cm config, then Macro Bar.*
- **words, labels (Claude's call):** the three background swatches *Bar background color*,
  *Button background color* and *Flyout background color* become *Background color*, under their
  *Background* heading on their own tab (`options-ui-§16`, U-10b). The three *Use the skin's color*
  tooltips that quote them change in step.
- **words:** Defaults tooltip: *Restore every tab on this page to its defaults and move the bar back
  to its default position. Lock frame and the other Master controls (General page) are not
  changed.*

### Profiles

Unchanged (AceConfigDialog, exempt).

## 3. Why it stays inside the standard

| Check | Section | After the rework |
|---|---|---|
| Landing page | `options-ui-§5` | Untouched (`BuildLandingPage`). |
| General page, *Master controls* first, canonical set | `options-ui-§15`, anti-pattern #68 | Untouched. Composer rows; `lockIsPreview = true`; no Test mode or Sim mode row (unlocked bar is the preview; no simulator). `notes` stay the host's only words. |
| Keybindings tab | `options-ui-§20`, anti-pattern #98 | Not owed: no `Bindings.xml`. |
| Profiles page | `options-ui-§3` | Untouched; rows vetoed from the global reset as before. |
| Tab strip | `options-ui-§13`, anti-pattern #69 | Every page keeps a strip; every row keeps a `group`. Macros' Defaults becomes page-wide, which is the change this check asks for. Every Defaults tooltip says what it resets. Active tab stays session state. Tab counts: General 3, Macros 16 (wraps, SHOULD ceiling of eight exceeded, see trade-offs), Stat Priority 1, Macro Bar 7. Each Macro Bar tab holds at least two lines. |
| Page band | `options-ui-§14` | Macros gains one band row holding the one page-wide control (D-4), and no picker, so no banner rule applies. Stat Priority's band is unchanged (picker and one act on one row). At most one chrome block per page. |
| Subsection headings | `options-ui-§7`, anti-pattern #71 | Macro Bar > General leads with one unheaded master switch. *Content* does not restate *Text*. No subgroup restates its tab. Every subgroup stays contiguous. No one-row subsection is created. |
| Lazy loading | `options-ui-§4` | Five sub-pages counting Profiles, unchanged. The rework adds none. See S-4 and the standard gap. |
| Labels | `options-ui-§21` | Location strings move to '<Page> > <Tab>' form, with 'the General page' where a General tab exists. Dependent tails added on host rows. Sentence case kept. |
| Hidden sections | `options-ui-§22` | No selector picks a mode with its own rows; nothing to hide. |
| Class-color companion | `options-ui-§17` | Unchanged; every swatch keeps its companion and `classColorSource = "player"`; no swatch gains `disabledIf`. |
| Reorder lists | `options-ui-§18`, anti-pattern #75 | Unchanged (three `ReorderList`s). |
| Control groups | `options-ui-§16` | Blocks unchanged; the tab rename follows U-10d; *Background color* follows U-10b; the border tooltips move onto the composer's `tooltips` field. |
| Skin tab | `skinning` (`skinning-§3`) | Still the General page's last tab, no Keybindings tab after it. |
| Test mode switch | `preview-mode` | Unchanged (the unlocked bar is the preview; `options-ui-§15` exemption). |
| Default keys | `launcher` | No bindings shipped; the minimap row keeps `neverReset` (`launcher-§3`), and the General Defaults tooltip now says so. |
| Defaults | `savedvariables` | No path, default or schema version moves. No migration. |
| Case inventory and badge | `testing` | Case names and counts move (section 4, *Test churn*); `docs/test-cases.md` and the README badge are regenerated in the same commit. |
| Doc homes | `documentation` | `docs/settings-panel.md`, `docs/smoke-tests.md`, `docs/test-cases.md` and the README carry the result; this bundle is frozen once approved. |

Nothing in the proposal deviates. Q1 option (b) and Q4 option (b) would each need a row in
`## Documented deviations`, and the questions say so.

## 4. Trade-offs

- **Macros Defaults page-wide vs per-tab.** Page-wide is what `options-ui-§13` requires, and it is a
  big button: it wipes sixteen categories of curation. The per-tab behavior is safer, but it
  duplicates *Reset category…* and breaks the MUST. **Call: page-wide behind a confirmation popup
  whose text names the scope**, with *Reset category…* kept as the per-tab reset. Cosmetic rows do
  not share this page's reset with costly data, apart from *Empty macro icon*, which is a
  macro-level setting and belongs with the macros.
- **The icon row in a band vs on each tab.** The band costs one row of height on all sixteen tabs
  and moves the row away from the drag icon whose empty look it sets. In return it is drawn once,
  reads as page-wide, and follows `options-ui-§14`. **Call: band.** If 2b finds that `O.IconChooser`
  will not draw into an `O.PageHeader` frame on this library tag, the row stays on every tab, gains
  the *Shared by every macro on every tab.* sentence, and the gap is filed upstream (it is not
  worked around in `libs/`).
- **Sixteen Macros tabs vs the eight-label SHOULD.** Merging categories would put two lists on one
  tab. The nav rail is reserved for a banner-picked instance. A wrapped strip is permitted.
  **Call: keep sixteen.**
- **Show tooltips under *Visibility*.** The *Visibility* heading is the `options-ui-§21` family name
  for when the bar shows and how it fades, and a tooltip is a lesser fit. The alternatives are a
  one-row *Tooltips* subsection (`options-ui-§7` says a one-row subsection SHOULD merge) or moving
  the row to Button appearance, which undoes item 020's CON-L04. **Call: Visibility, last line.**
- **Label words reaching two surfaces vs splitting the rows.** Giving the flyout its own border rows
  would be a schema change and a migration. **Call: words only.**
- **Library-owned words.** `MasterControls`, `AppearanceTab`, `IconChooser`, `KeybindingsTab` and
  the composers' labels are not rewritten. The border tooltips use the documented `tooltips` field.
- **Cross-addon consistency.** *Text* matches the tab name U-10d gives every addon. *Background
  color* matches U-10b. Neither makes this addon differ from a sibling.
- **Test churn.** Moderate. These suites pin the moved things:
  `tests/test_schema_tabs.lua` (Macro Bar row counts, `:126`, and subsection words, `:387`),
  `tests/test_settings_layout.lua`, `tests/test_settingsui_category.lua` (the Macros Defaults at
  `:465`), `tests/test_empty_macro_icon.lua` ("every Macros tab draws the chooser", `:175`) and
  `tests/test_locale.lua` (unused keys: *Labels*, the old *Text* subsection, the three old swatch
  labels). One case per changed page pins its strip order, with a `-- red under:` comment.
- **Smoke rows owed.** PANEL-15, PANEL-16, BAR-24 (Defaults tooltips), PANEL-24 / MACRO-24 (the
  icon row in the band), BAR-1 / BAR-2 / BAR-3 / BAR-13 / BAR-36 (General and Text layout), and a
  rewritten Macros Defaults row. Results stay unfilled for the owner.

## 5. Side findings (reported, not changed unless the owner says so)

- **S-1. Composed tooltips and one label replaced through the decorate map.** Tooltips are set
  through `RegisterRows`' second argument rather than the composers' `tooltips` field, on
  `macroBar.barBorderStyle` / `barBorderSize` / `barBorderColor` (`settings/MacroBar.lua:318-329`),
  the button border trio (`:393-404`), every swatch's tooltip (`:288-292`, `:351-355`, `:618-622`,
  `:647-651`), and the Font block (`:516-537`), which also relabels `labelScale` to *Font size (% of
  button)*. `options-ui-§16`: "Any other replacement of a composed group's tooltip is
  **anti-pattern #106**", and "The label stays canonical". Some of these may be exactly the
  "misdescribes the host's wiring" case. They would then be legal through `tooltips`, but not
  through decorate. Q5 asks whether 2b moves them all.
- **S-2. `docs/settings-panel.md` row counts are stale.** It says 101 rows on Retail and 99 on
  Forever, and 10 / 8 on the Macros page. The live schema has **102 / 100** and **11 / 9**: the
  `emptyMacroIcon` row (IC-CM, `82b4ad3`) was never counted. Left for `/dev-copilot:sync-docs`.
- **S-3. The banner picker's tooltip lists Retail's spec-aware tabs on both clients.**
  `settings/StatPriority.lua:805` names "Flask, Combat Potion, Stat Food and Weapon Enchant". On
  WoW Forever, Elixir and Scroll are spec-aware too (`docs/settings-panel.md`, *The page banner*).
- **S-4. `options-ui-§4` threshold.** The addon has five options sub-pages counting Profiles, which
  meets §4's "≥5" SHOULD for a LoadOnDemand options addon, while the same bullet says "None of the
  current Ka0s addons need this". No change proposed; filed as a standard gap.
- **S-5. The Macros strip exceeds eight labels** (sixteen on either client). It is a SHOULD, a
  wrapped strip is permitted, and section 4 explains why it stays. Recorded so an audit does not
  rediscover it as new.

## 6. Open decisions

Each question has a recommendation. Everything else above is decided.

- **Q1 — Macros Defaults scope (D-1).** (a) **Recommended:** page-wide behind a confirmation
  popup, as section 2 words it. (b) Keep it per-tab and ratify an `options-ui-§13` row in
  `## Documented deviations` until the standard rules on per-instance tab pages (filed as a
  standard gap for v2.129.0).
- **Q2 — Empty macro icon (D-4).** (a) **Recommended:** draw it once, in a Macros band via
  `O.PageHeader`. (b) Keep it on every tab with a *Shared by every macro on every tab.* sentence,
  and ratify an `options-ui-§14` row.
- **Q3 — Show tooltips (D-3).** (a) **Recommended:** last line of *Visibility*. (b) Its own
  one-row *Tooltips* subsection. (c) Button appearance > *Icon*.
- **Q4 — the Labels tab (D-8).** (a) **Recommended:** rename the tab *Text* and its first
  subsection *Content*. (b) Keep *Labels* and ratify an `options-ui-§16` row.
- **Q5 — composed-tooltip overrides (S-1).** (a) **Recommended:** in the same rework, move every
  decorate-map tooltip on a composed row onto the composer's `tooltips` field, and restore the
  canonical *Font size* label with the unit moved into its tooltip. (b) Move only the three border
  rows the rework touches, and leave the rest for a later pass.
