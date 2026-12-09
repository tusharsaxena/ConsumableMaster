# 02 Candidates

Sources, never memory: `git -C ../LibKa0s log --oneline v1.129.0..v1.130.0` (base from 3a), the v1.130.0
`CHANGELOG.md` block (LG-01 to LG-13), the `O41` / OptionsHeader 2 / W48 / OptionsCompose 22 rows of
`docs/api/Options/version-41.5.48.4.7.2.9.18.3.2.4.22.2.13.7.5.8.8.12.2.1.2.5.2-docs.md`, and
`docs/api/testkit/version-73-docs.md`. The run's gap list, Ka0sAddonsCommonTasks
`docs/2026-12-09-ADDON_POLISH/GAPS.md`, names this addon in the consumer lists of G-22, G-23, G-29, G-36 and G-37, each
of which the run lead's ruling adopts.

## Class A: reached the addon on the copy alone (delivered, not offered)

| Item | Evidence | Why nothing is owed |
|---|---|---|
| The skin tooltips name *the General page > Skin* (LG-05) | CHANGELOG v1.130.0, LG-05; `LibKa0s/OptionsCompose.lua` minor 22 | The Macro Bar page's `FontGroup` (`settings/MacroBar.lua:466`) composes `fromSkin` and `flagsFromSkin`, so its *Font flags* and *Use the skin's font* tooltips take the options-ui-§21 location form with no host edit |
| The flow engine reports a stray no-subgroup row (LG-09) | CHANGELOG v1.130.0, LG-09; `LibKa0s/OptionsFlow.lua:122-136` | No page carries one (01_DELTA 3g, `LG09: none` on both profiles); the check guards the pages from here on |
| Kit revision 73's prose gate skips `docs/test-sim/`, `docs/settings-rework/`, `docs/seed-research/` (LG-13, kit half) | CHANGELOG v1.130.0, LG-13; `tests/_kit/prose_lists.lua` | The addon keeps no `skipDirs` waiver for them, so nothing restates the kit |
| The Sim document's corrected host contract (LG-01) | CHANGELOG v1.130.0, LG-01 | `Sim` is not consumed here |

## Class B: host change required (candidates)

### B1. `O.RefuseInCombat` for the settings-page confirmations (LG-07, G-37)

- **What:** the library's combat refusal published for a host-owned act it cannot see, a settings-page StaticPopup's
  press and its `OnAccept`.
- **Evidence:** CHANGELOG v1.130.0, LG-07; Options document line 46 (*What a consumer owes*: "ConsumableMaster
  (`settings/Category.lua`, the Macros page's reset) ... replace their own check and sentence with
  `if O.RefuseInCombat("<kind>", "<subject>") then return end` on the press and in `OnAccept`") and line 2752 (the `O41`
  row). Standard v2.129.0: options-ui-§2 *A host confirmation is refused in combat too* (MUST from this re-vendor),
  anti-pattern #132, which names this addon's Macros-page reset as a measured case.
- **Touches:** `settings/Category.lua` (`resetMacrosPage`, the page's `defaultsAction`, `KCM_RESET_CATEGORY` and its
  press `promptResetCategory`), `settings/General.lua` (`KCM_RESET_PRIORITIES` and the *Reset all priorities* press),
  `settings/OptionsSetup.lua` (the degraded stub), tests.
- **Recommendation: adopt.** It is a MUST from this re-vendor, it fixes three phrasings of one refusal to the library's
  once-per-combat notice, and it closes the two confirmations that today do not refuse in combat at all (the press of
  *Reset category...* and *Reset all priorities*, and `KCM_RESET_CATEGORY`'s accept).
- **Blast radius:** replaces host-owned code (the host's own check and sentence), small.

### B2. `needs` on the composed rows under a feature switch (LG-04, G-29)

- **What:** `ColorPair`, `FontGroup` (and the other composers) take `spec.needs` and end every emitted row's tooltip with
  options-ui-§21's ` Needs <label>.`
- **Evidence:** CHANGELOG v1.130.0, LG-04 ("Adopter: ConsumableMaster passes `needs = "Enable flyout"` to its flyout
  `ColorPair`"); `LibKa0s/OptionsCompose.lua:86-90` and `needsTail` at `:286`. Standard: options-ui-§21 *Dependent rows*,
  options-ui-§16 (a tail goes through `needs`, never `tooltips`).
- **Touches:** `settings/MacroBar.lua` (the flyout *Shaded band color* and *Background color* pairs, the label
  `FontGroup`, and the host-written skin companions passed as their `extra`), tests.
- **Recommendation: adopt.** Every hand-written row beside these blocks already ends with its tail; the composed rows are
  the only ones that cannot say so today.
- **Blast radius:** additive (tooltip text only, no `disabledIf`, no path moves).

### B3. `O.PageHeader{ layout = "Flow" }` for the Macros page's Empty macro icon band (LG-06, G-36)

- **What:** the page band hands its builder an AceGUI `SimpleGroup` the library parents, shows, sizes, re-flows and
  releases one render late.
- **Evidence:** CHANGELOG v1.130.0, LG-06 ("Adopters: ConsumableMaster ... replace their hand-built band
  `SimpleGroup`"); Options document lines 52-57 and the `PageHeader` row at line 2783; `LibKa0s/OptionsHeader.lua:84-107`
  (`bandGroup`) and `:137-185`.
- **Touches:** `settings/Category.lua` (`buildEmptyIconBand`, `releaseEmptyIconBand`, `renderEmptyIconBand`),
  `tests/test_empty_macro_icon.lua`.
- **Recommendation: adopt.** It deletes the host's bridge (its own resize hook, release and width plumbing) for the
  library's, which also re-shows a group AceGUI's pool hands back hidden.
- **Blast radius:** replaces host-owned code. The group is acquired by the library through `AceGUI:Create` rather than
  `KCM.SkinAcquire`; a `SimpleGroup` draws nothing of its own to skin, and the chooser inside it is skinned by the
  library as before.

### B4. `Kit.expose` carries the secret simulator (LG-12, G-22)

- **What:** kit revision 73's `Kit.expose` publishes `SECRET_ERROR`, `secret`, `isSecret`, `reveal`,
  `installSecretValue` and `installSecretType` on the runner's table.
- **Evidence:** CHANGELOG v1.130.0, LG-12; `docs/api/testkit/version-73-docs.md`; `tests/_kit/framework.lua`
  (`Kit.expose`). GAPS.md G-22 lists ConsumableMaster under *Optional cleanup at next re-vendor*.
- **Touches:** `tests/test_macrobar_display.lua:318-323`, which `dofile`s `tests/_kit/secrets.lua` onto a local table.
- **Recommendation: adopt.** Two lines retire a second load path into the kit for the one `_G.KCM_TEST` the file
  already holds.
- **Blast radius:** test-only, replaces two lines.

### B5. Name `docs/settings-rework/` in the Documentation map's out-of-scope sentence (LG-13, G-23)

- **What:** the kit and the standard (v2.129.0, documentation-§3) now name `docs/test-sim/` and `docs/settings-rework/`
  as frozen stores; each addon keeping them names both in its map's sentence.
- **Evidence:** CHANGELOG v1.130.0, LG-13 (*What a consumer owes*); GAPS.md G-23 consumer list. `docs/ARCHITECTURE.md:334`
  names `docs/test-sim/` and not `docs/settings-rework/`, which this addon keeps (the 2026-12-09 settings rework).
- **Touches:** `docs/ARCHITECTURE.md`.
- **Recommendation: adopt.** One sentence; the store exists and the map does not name it.
- **Blast radius:** docs only.

### B6. `O.Section(ctx, label, { parent })` (LG-08)

- **What:** a section heading drawn into a bespoke editor's AceGUI container.
- **Evidence:** CHANGELOG v1.130.0, LG-08 (adopter: PanelMaster only).
- **Touches:** none found. Every heading here is `H.Section(ctx, ...)` on the page itself (`settings/Category.lua:552`,
  `:977`, `CategoryComposite.lua:144`, ...); `settings/MacroBarSlots.lua:363`'s `Heading` is a blank rule under the last
  shown slot, not a section heading.
- **Recommendation: decline** (nothing to serve).

### B7. The composed *Test mode* row's `default = false` (LG-03)

- **Evidence:** CHANGELOG v1.130.0, LG-03.
- **Touches:** none. `settings/General.lua:183` passes no `testModePath`; the unlocked bar is this addon's preview.
- **Recommendation: decline** (not applicable; recorded so a later run does not re-offer it).

## Class C: whole-module adoption

| Major | Moved here | This addon | Recommendation |
|---|---|---|---|
| `Sim` (Sim 8: `panel.close = "session"`, LG-02) | yes | not consumed; the addon has no simulator (its test mode is the unlocked bar, `docs/test-sim/2026-12-09/`) | settled decline: nothing to serve |
| `Callout` (Callout 8: the tag line, LG-10) | yes | not consumed; no call-out surface | settled decline |
| `WaypointArrow` (WaypointArrow 4: `sampleStrip`, LG-11) | yes | not consumed; no arrow | settled decline |
