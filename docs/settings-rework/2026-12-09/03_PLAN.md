# Settings rework 2026-12-09 — 03 Plan and ledger

Phase 2b of `/dev-copilot:wow-settings-rework`, run on `feat/2026-12-09-addon-polish` (the run's
branch; no `feat/<date>-settings-rework` branch is cut, per the run's fences). `01_INVENTORY.md`,
`02_PROPOSAL.md` and `APPROVAL.md` are frozen from approval on. Only the ledger below moves.

Standard: v2.128.0. Library: LibKa0s v1.129.0 as vendored. No schema path, default, range, stored
value or schema version moves, so nothing migrates.

## The approved layout

`02_PROPOSAL.md` section 2, with the rulings and amendments of `APPROVAL.md`:

- **General.** Layout unchanged. Defaults tooltip added. `notes.scale` / `notes.alpha` name their
  rows in '<Page> > <Tab>' form.
- **Macros.** *Empty macro icon* leaves every tab's *Macro* section and is drawn once, in a page
  band above the strip, through `O.PageHeader` (Q2 a). Its tooltip ends *Shared by every macro on
  every tab.* The header Defaults resets every tab, behind a confirmation popup that names the
  scope (Q1 a). *Reset category…* stays as the per-tab reset. Defaults tooltip added.
- **Stat Priority.** Layout unchanged. Defaults tooltip added. The banner picker's tooltip names
  each client's own spec-aware tabs (A-5).
- **Macro Bar.** *Show tooltips* is the last line of *Visibility* (Q3 a), so *Enable macro bar*
  leads General alone. *Labels* is renamed *Text*, its first subsection *Content* (Q4 a). The
  flyout's reach is said on the Border block, *Show tooltips* and *Show stack count*. Dependent
  rows carry their `Needs <label>.` tail. Location strings move to '<Page> > <Tab>' form. The
  three background swatches read *Background color*. Defaults tooltip added.
- **Profiles.** Unchanged.

## The owner's answers

| Q | Answer |
|---|---|
| Q1 | (a) page-wide Defaults behind a confirmation popup |
| Q2 | (a) one row in a Macros band via `O.PageHeader`, with the A-3 fallback |
| Q3 | (a) last line of *Visibility* |
| Q4 | (a) rename the tab *Text*, its first subsection *Content* |
| Q5 | (a), with amendment A-1 |

## Claude's calls

- **A-1, per override.** A composed row's tooltip moved onto the composer's `tooltips` field only
  where the canonical words misdescribe the wiring, each with a one-line comment saying why:
  the bar's Border block (*Show border*, *Border style*, *Border thickness (px)*, *Border color*),
  because it also draws the flyout panel's edge, and *Font size* on the Text tab, because the
  canonical words say points and the value is a percentage of the button. Every other decorate-map
  tooltip on a composed row was dropped, and the canonical tooltip came back: the three
  *Background color* swatches, the button border trio, the shaded band swatch, and the Font block's
  face, color, flags and shadow. *Font size (% of button)* reverts to *Font size*, with the unit in
  its tooltip. The decorate map now carries ranges only.
- ***Show border* on Bar appearance** takes a moved tooltip as well, although the proposal named
  only style, thickness and color: the toggle also shows or hides the flyout panel's border
  (D-5), so the canonical *this element* misdescribes it.
- **The flyout panel's border pointer** moved from the *Flyout background color* swatch (now the
  canonical tooltip) to the host row *Show background* on the Flyout tab, so the sentence
  *Its border is Macro Bar > Bar appearance > Border.* survives without a composed-tooltip rewrite.
- **The proposal's `:532` rewrite is moot.** The Font flags tooltip is now the composer's own
  (*… on this addon's Skin tab …*), which does not misdescribe the wiring.
- **The two *Use the skin's color* tooltips that quoted a relabeled swatch** now quote the label
  on screen: *Background color* (three rows) and *Font color* (the label block read *Label color*,
  a label that never existed).
- **A-3, the band.** `O.IconChooser` takes any AceGUI container as its parent, and `O.PageHeader`
  hands the host a plain frame it owns. The chooser is drawn into one AceGUI `SimpleGroup`
  parented to that frame, released at the start of the next render, and relaid out on its own
  resize. It draws headless on v1.129.0, so the Q2(b) fallback was not taken. The in-game check
  is MACRO-24, owed a new sign-off.
- **The page-wide reset's scope** is read off the schema (`panel == "macros"`, one batch), then
  `Selector.ResetAllBuckets` (every spec's added, blocked and pinned items; discovered kept). The
  accept is refused in combat, because a popup can sit open into a pull.
- **The Macros Defaults tooltip** says *Cast on mouseover where a tab has it*, because WoW Forever
  has no targeted category.
- **A-5's list is read off the categories** (`macroOrder`, `specAware`), not written out per
  client.

## Side findings left alone

- **S-4.** The `options-ui-§4` threshold (five sub-pages counting Profiles). No change.
- **S-5.** The Macros strip exceeds eight labels. Permitted; no change.
- **Two prose location strings the proposal did not list** stay as they are:
  `settings/Category.lua` "Change the spec in the Stat Priority page's banner." and "Pick one in
  the Stat Priority page's banner". A banner is not a tab, so the '<Page> > <Tab>' form has no
  slot for it.

S-1, S-2 and S-3 were ruled into the rework by A-1, A-4 and A-5.

## Ledger

| # | Step | Status | Commit |
|---|---|---|---|
| 1 | Plan (this file) | done | `5214987` |
| 2 | Rows: `group`, `subgroup`, declaration order (Show tooltips, Text / Content) | done | `5214987` |
| 3 | Hooks: none moved; the Macros band is new chrome, not a hook | done | `5214987` |
| 4 | Duplicates: the sixteen per-tab Empty macro icon rows become the one band row | done | `5214987` |
| 5 | Words: Defaults tooltips (four pages), location strings, dependent tails, flyout reach, *Background color*, A-1, A-5; the old-layout code comments (A-6) | done | `5214987` |
| 6 | Tests: layout pins updated; A-2 red-under case; band and strip-order pins; Defaults tooltips; inventory and badge regenerated | done | `5214987` |
| 7 | Docs: settings-panel (A-4 counts), schema, smoke rows, module map, macro-bar, skins, README, ARCHITECTURE, debug | done | the `SR: … docs` commit after `5214987` |
| 8 | Gate: luacheck 0/0, both client runs green (1676 passed, 1 skipped), line cap, pytest seeds | done before each commit | |
