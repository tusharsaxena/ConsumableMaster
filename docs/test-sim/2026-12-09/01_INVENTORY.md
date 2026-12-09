# Test and sim mode re-look 2026-12-09 — 01 Inventory

Phase 1 of `/dev-copilot:wow-test-sim-mode-data` for Ka0s Consumable Master, read-only on addon code.
Checked against the Ka0s WoW Addon Standard **v2.128.0 (2026-12-08)**, fetched from
`tusharsaxena/WowAddonStandards@master` (`standards/STANDARDS.md`, then, by its Sections list,
`preview-mode`, `options-ui`, `launcher`, `slash-commands`, `skinning`, `standalone-windows`,
`frame-layering`, `compat`, `clients`, `client-quirks`, `forever-quirks`, `events-frames-taint`,
`localization`, `savedvariables`, `library-stack`, `testing`, `automated-tests`, `documentation` and
`anti-patterns`). Vendored library: LibKa0s **v1.129.0** (`CLAUDE.md` provenance line). Vendored Sim
minors: `libs/LibKa0s/Sim.lua` 7, `SimPanel.lua` 12; the Sim document at that tag is
`docs/api/Sim/version-7.3.12.5-docs.md` (`git -C ../LibKa0s show v1.129.0:…`). The addon does not
consume the Sim major (root `CLAUDE.md`: `Sim` "ship[s] in the payload unused"), so only the
document's *Sample characters* part bears on it.

**Clients:** `retail+forever` (`scripts/roster_clients.py ConsumableMaster`), so the matrix carries a
Retail and a Forever column where a source can differ.

**Earlier answers.** No `docs/test-sim/` bundle exists, so this is the first deep re-look. No
`docs/automated-tests/<run>/ANALYSIS.md` carries `## Preview and simulation data`: the last release,
`1.8.0-release` (2026-10-09), predates the rule's commencement (standard v2.87.0, 2026-10-23;
preview-mode, *Kept current at every release*), so no release has owed the section yet and the next
one does. Nothing is carried forward as Deferred.

**Ratified deviations.** `docs/ARCHITECTURE.md` → `## Documented deviations` holds four rows
(`localization-§4`, `compat`, `toc-file-§2`, `options-ui-§1` route (b)). None touches a preview
surface. The register's retired `preview-mode` row (CM-67, retired 2026-09-24,
`docs/ARCHITECTURE.md:402`) records that `/cm test` existed at `87ed204` and was reversed at
`9c45eff`, and that the standard's test-mode exception now names this addon.

**The shape, in one paragraph.** Consumable Master has **no explicit test mode and no simulator**. Its
one positionable display is the macro bar, and **unlocking the bar is its test mode** under the
exception in preview-mode's test-mode bullet and options-ui-§15's *Test mode* and *The unlocked view as
the test mode* bullets (`settings/General.lua:207`, `lockIsPreview = true`). The unlocked view draws
the **live** bar, the real macros bound to secure buttons, plus the unlock chrome (the gold wash and the
library's drag strip). It never draws placeholder data of its own. The skin picker's preview is that same
unlock (`core/SkinSetup.lua:534`, `mode = "unlock"`).

## 1.1 What the addon draws

Sources: `docs/module-map.md`, `docs/scope.md`, `docs/macro-bar.md`, the README's feature list, and the
render code under `core/` and `modules/` (read, not trusted from the docs).

### Surfaces

| Surface | Positionable display? | Render code | In this matrix |
|---|---|---|---|
| **Macro bar**: container, sixteen secure slots (backdrop, icon, cooldown swipe, flyout band, border, count, label), the unlock wash, the drag strip and its marks | **yes** | `modules/MacroBar.lua`, `modules/MacroBarButton.lua`, `core/MacroBarLayout.lua`, `core/MacroBarModel.lua`, `core/MacroDisplay.lua` | rows 1–55 |
| **Flyout** per slot (indicator band and arrow, entry strip, entry tooltips) | rides the bar | `modules/MacroBarFlyout.lua` | rows 29–36 |
| **Slot and flyout tooltips** | ride the bar | `modules/MacroBar.lua` (tooltip window group), `core/MacroDisplay.lua` | rows 35–37 |
| The sixteen **`KCM_*` macros** on the player's own action bars | no (Blizzard draws them) | `modules/MacroManager.lua` | only the empty-state icon, row 22 |
| **Skin picker** (first run, `/cm skin`), its eye | library window | `core/SkinSetup.lua` → `O.SkinPicker` | rows 44–45 |
| Settings pages (General, Macros and its sixteen tabs, Stat Priority, Macro Bar, About, Profiles), the icon chooser and icon browser | no | `settings/*.lua` | n/a: configuration UI over real data, not a display preview-mode covers |
| Debug console, copy window, perf panel, diagnostics report | library tool windows | `core/DebugLogSetup.lua`, `core/PerfSetup.lua`, `core/Diagnostics.lua` | n/a: developer tools drawing real log lines, not placeholder displays |
| Launcher tooltip and right-click menu | no | `core/LauncherSetup.lua` | n/a, but checked as a preview *surface* (the *Locked* entry) in 02 |
| Chat lines (`[CM] …`) | no | `core/CoreSetup.lua` (`KCM.Say`) | n/a; the unlock line is checked in 02 (TS-1) |

### Options that change how the bar renders

Every `macroBar.*` row a render path reads (`defaults/Profile.lua:228-361`; schema in
`settings/MacroBar.lua`), plus the three addon-wide rows (`visibility`, `scale`, `alpha`,
`defaults/Profile.lua:170`) and the skin:

- **Visibility:** `enabled`; General visibility `always | inCombat | outOfCombat | never`; Combat
  visibility `ALWAYS | HIDE_IN_COMBAT | ONLY_IN_COMBAT`, intersected in one pure function
  (`core/MacroBarModel.lua:76-92`); `fadeUnlessHover` with `fadeAlpha` 0.0–1.0
  (`settings/MacroBar.lua:176`); bar `alpha` 0.1–1.0 (`settings/MacroBar.lua:170`).
- **Lock:** `locked` (the preview switch).
- **Geometry:** `orientation` H/V, `growthH` L/R, `growthV` U/D, `perRow` 1–16, `buttonSize` 16–64
  (`settings/MacroBar.lua:225`), `spacing`, `padding`, `scale`, the master scale.
- **Chrome:** bar and button backdrop and border (on/off, LSM style, thickness, color, class color,
  *Use the skin's …* companions), `buttonBorderOffset`, `iconZoom`.
- **Content:** `showCount`, `showGCD`, `tooltips`, `shown` (per-slot map), `order`.
- **Labels:** `buttonLabel`, `labelText` `AUTO | FULL | SHORT`, `labelPoint` (9-way),
  `labelPlacement` inside/outside, `labelScale`, offsets, font, flags, shadow, color, class color.
- **Flyout:** `flyout`, `flyoutPoint` ×4, `flyoutInvert`, `flyoutMax` (capped by `FO.MAX_ENTRIES`,
  `modules/MacroBarFlyout.lua:52`, `:601`), spacing, padding, gap, scale, indicator and arrow scales,
  backdrop and shade colors, `flyoutAutoClose`.
- **Skin:** the nine skins; WoW Forever is the Forever default (`skinning-§2`).

### States per surface (macro bar)

- **Amount:** sixteen slots on each client; all slots hidden (an empty backdrop, BAR-18); an empty
  flyout (no band); a typical flyout; a flyout **over** `flyoutMax` (truncated to the top ranks).
- **Values:** an empty pick (the client's empty-state icon, `core/Compat.lua:97`: Retail 7704166,
  Forever 134328); an item pick with a count; a spell pick (no count); the largest plausible count (a
  four-digit stack) on the smallest button; a macro that does not exist yet (account pool full); an
  uncached item (late-filling tooltip). Labels are category names, not data: no long or non-ASCII
  name enters from outside.
- **Variety:** the client's sixteen categories (`defaults/Categories.lua`, rows gated by
  `clients = { … }`); the class color for the class-color companions (player-scoped only).
- **Time:** a cooldown running, a GCD (suppressed or shown), a cooldown ending (bling on/off).
- **Mode:** locked; **unlocked**; bar switched off; addon stood down; the skin picker up; every skin;
  faded.
- **Client:** the category set and the empty-state icon differ; the skin default differs; everything
  else is shared code.
- **Combat:** visibility drivers switching mid-fight; changes deferred to regen; the flyout frozen; the
  spell cooldown API secret; the GCD-suppress curve output secret; the instance restriction.

### Event-driven features

In the player's words: a looted or bought consumable **becomes the pick** and the bar's icon and count
change (`BAG_UPDATE_DELAYED` → recompute → `MSG.MACROBAR_REFRESH`); **using one starts the swipe**
(`SPELL_UPDATE_COOLDOWN` / `BAG_UPDATE_COOLDOWN`); **swapping a weapon flips** the Weapon Enchant
flyout (`PLAYER_EQUIPMENT_CHANGED`); **changing spec re-ranks** the stat-keyed categories
(`PLAYER_SPECIALIZATION_CHANGED`); **leaving combat flushes** deferred macro writes and bar changes
(`PLAYER_REGEN_ENABLED`); **a restriction lifting** (a boss kill, a key's end) rewrites the macros
(`ADDON_RESTRICTION_STATE_CHANGED`); **switching profile** re-applies the whole bar
(`MSG.PROFILE_CHANGED`); on a rogue, **applying a poison** moves the Poison macro (aura read).

## 1.2 Inventory of test and sim data

Discovery ran both of the command's queries over tracked files outside `libs/`, `Libs/`,
`tests/_kit/` and `docs/`. By name: `tests/mock_menu.lua`, `tests/test_database.lua`,
`tests/test_sample_names.lua`, `tests/wow_mock.lua`, all headless fixtures. By code: only
`core/LauncherSetup.lua:190` (a comment saying there is **no** `isTestMode`), `core/SkinSetup.lua:534`
(`PREVIEW`), and test files. No `Mock*`/`Sample*` builder, no seeded PRNG, no session-only sample
store exists in shipped code.

### A. Test mode

**None as a separate mode.** No *Test mode* row (the composer gets no `testModePath`;
`settings/General.lua:197-207`), no `test` verb (`core/SlashCommands.lua`, `settings/Slash.lua`: no
`"test"`/`"preview"`), and no launcher *Test mode* entry (`core/LauncherSetup.lua:190-197`, pinned by
`tests/test_launcher.lua:637`, `t.eq(seen.isTestMode, nil, …)`). Under the exception the switch is
*Lock frame*; see B. No data set exists to be deterministic or not.

### B. The unlock preview

- **Switch, one handler.** `macroBar.locked`, written through the Schema seam by `MB.SetLocked`
  (`modules/MacroBar.lua:699`, `writeFlag` `:691-696`). Reached by `/cm unlock` / `/cm lock` and
  `/cm bar unlock|lock` (`runLock`, `core/SlashCommands.lua:971-988`, published `V.RunLock`), the
  Master-controls *Lock frame* row (`settings/General.lua:207`, `keys = { locked = "macroBar.locked" }`;
  its apply calls `MB.ApplyLock`, `settings/General.lua:330-331`), the launcher's *Locked* entry
  (`core/LauncherSetup.lua:194-200`, `isLocked` and `V.RunLock`) and the skin picker's eye (below, D).
- **What it draws.** `applyLock` (`modules/MacroBar.lua:446-466`): the bar takes the mouse, the gold
  wash (`frame.moveHint`, a mouse-off child over every slot, `:240-254`, painted from the skin's
  `menu.hover`) shows, and the library's `DragHandle` strip shows and is placed by its place spec.
  The slots draw whatever the live macros resolve to.
- **What it does not do.** It does not touch visibility. `applyVisibility`
  (`modules/MacroBar.lua:472-497`) reads only `MacroBarModel.IsEnabled()` and
  `ResolveVisibility(p.visibility, c.combatMode)`, never `c.locked`. So under General visibility
  *Never*, or *Only in combat* (General or the bar's own) out of combat, an unlocked bar stays hidden.
  `MB.ApplyLock` (`:681`) re-runs only `applyLock`. `runLock` still prints
  `macro bar unlocked — drag it, then /cm lock` (`core/SlashCommands.lua:987`); only a switched-off bar
  gets the honest line (`:984-985`). This is TS-1.
- **What turns it off.** Its own switch only. Re-locking clears the wash and the strip; combat does not
  re-lock (`settings/General.lua:204-206`: honored in combat, unprotected container work). A stood-down
  addon refuses the unlock (STATE-7; the verbs are feature verbs, `docs/slash-dispatch.md:159-160`).
  *Reset all settings* and a profile reset restore the shipped `locked = false`.
- **State words:** none (no test verb).

### C. The simulator

**None.** No setup file wraps `KCM.Compat`, no `LibKa0s-Sim-1.0` session, no `sim` verb, no
*Sim mode* row (PANEL-35 pins its absence) and no launcher *Sim mode* entry. The Sim major ships unused in
the payload.

### D. One-shot previews and showcases

- **The skin picker's unlock preview.** `core/SkinSetup.lua:534-546`: `mode = "unlock"`, `enter`/`exit`
  through `previewLock` → `MB.SetLocked` (the lock's own seam), `isActive` and `isShown` both
  `barUnlocked()` (a locked bar counts as hidden), a per-showing profile guard (`:504-532`). Draws exactly
  what B draws.
- **The icon chooser's preview** on the Macros page's *Empty macro icon* row (IC-CM) draws the chosen
  empty-state icon in the panel: a setting preview, not display data.
- **The media pickers' per-row previews** (fonts, borders, textures; options-ui-§23): library-drawn, not
  display data.
- No `debug hold`, no showcase screen.

### E. Sample people

**None.** The addon draws consumables, not people. `tests/test_sample_names.lua` (header `:4-9`:
"THIS ADDON DRAWS NO SAMPLE PERSON") asserts no `Sample…`/`Mock…` person literal lives outside
`tests/` (`:96`) and that its own matcher is falsifiable (`:75`). No real realm, no `Name-Realm` pair.

### F. Suites

| Area | Cases (file) | What they assert | Would they go red if the preview stopped drawing? |
|---|---|---|---|
| Lock reaches the frame | `tests/test_macrobar.lua:220` "locking and unlocking reaches the bar frame, whichever surface asked" | every surface's write reaches `EnableMouse`/wash/strip | yes |
| Ships unlocked | `tests/test_macrobar.lua:147` | the default is on and unlocked | yes |
| Unlock chrome | `tests/test_macrobar_layers.lua` (wash is a mouse-off child over every slot band; the strip ignores the bar's alpha); `tests/test_macrobar_chrome.lua` (~30 `macrobar handle:` cases: placement down/up/flip, refit, tooltips, marks, X, gear, right-click, combat X) | wash and strip geometry, levels, tooltips, clicks | yes |
| Visibility | `tests/test_macrobar.lua:486` (truth table), `:510` ("General visibility = never takes the bar off screen", run on the **default, unlocked** bar) | the driver and the frame's hide | they pin the hide, including while unlocked; they are the cases TS-1 changes |
| Picker preview | `tests/test_skin_picker.lua:60, 317, 337, 351, 383, 399, 419` | unlock on show, eye toggle, every close restores, profile and combat guards | yes |
| Launcher | `tests/test_launcher.lua` ("the Locked entry runs /cm lock's handler", "Locked on a switched-off bar says what /cm unlock says", `:637` no `isTestMode`) | one handler, honest line when off | yes |
| Stood down | `tests/test_disabled.lua` "Disabled 8" | Locked grayed, nothing written | yes |
| Slot content | `tests/test_macrobar_display.lua` (item/spell/empty picks, cooldowns, GCD curve, bling), `tests/test_empty_macro_icon.lua`, `tests/test_forever.lua` (empty icon per client) | the live render path's answers | yes (they drive the same path the preview shows) |
| Flyout | `tests/test_macrobar_flyout.lua` (cap to `flyoutMax`, pool ceiling, sides, band, clearance, auto-close, combat idle clock); the cap log line | candidate list and geometry | yes |
| Sample names | `tests/test_sample_names.lua` | no person literal outside `tests/` | yes, falsifiable by its own planted case |

### G. Smoke rows

All Retail unless named. Every row below reads `Result: pass` or `Passed` (owner sign-offs of
2026-10-10, 2026-10-24 and 2026-11-27; the 2026-11-27 blanket sign-off at `docs/smoke-tests.md:984`):
INSTALL-2 (fresh install, unlocked), BAR-9 (moving the bar), BAR-10/BAR-40/BAR-43/BAR-44/BAR-46 (strip
marks), BAR-33 (wash), BAR-35 (strip on a faded bar), BAR-38 (strip width), BAR-49 (strip edge),
STATE-6 (the lock's four doors), STATE-7 (unlock refused while disabled), STATE-8 (unlocking a
switched-off bar), SKIN-46 (the picker's eye is the unlock), SKIN-17 (first-run picker with the eye),
GLYPH-1 (the strip's help mark). **WoW Forever:** FOREVER-13 (panel and bar, no unlock step),
FOREVER-15 (skins, no picker step), FOREVER-16 (launcher *Locked* "as on Retail"); **no Forever row
unlocks the bar or presses the picker's eye** (TS-6). No row unlocks a bar that visibility hides.

### H. Docs

- `docs/scope.md:18` — "on and unlocked by default".
- `docs/slash-dispatch.md:60`, `:139-160` — `lock`/`unlock` and `bar lock`/`bar unlock`, refused while
  disabled.
- `docs/macro-bar.md` → *The drag handle* (`:371`) — the strip; **nowhere says the unlocked bar is the
  addon's test mode, or what it shows** (TS-8).
- `docs/skins.md` — the picker; `docs/ARCHITECTURE.md:402` — the retired preview row.
- README *Usage* — the bar, the skin picker; no test-mode line (none is owed: there is no test verb).
- `docs/testing.md` — no test-mode or preview section (none owed beyond the suite rows).

## 1.4 The client split

| | Retail | WoW Forever |
|---|---|---|
| Unlock preview exists | yes (same code) | yes (same code) |
| Category set drawn | sixteen, with Vantus, Augment Rune, Bloodlust, Battle Rez (`defaults/Categories.lua:115,227,238,248`) | sixteen, with Bandage, Elixir, Protection Potion, Scroll (`:104,138,162,186`) |
| Empty-state icon | 7704166, the cooking pot | 134328, `inv_misc_note_02` |
| Default skin | Ka0s Default | WoW Forever |
| Identity shape | n/a: no sample person | n/a |
| Suites | `lua tests/run.lua` | `KA0S_KIT_CLIENT=forever lua tests/run.lua`, same cases |
| Smoke | the rows in G | FOREVER-3/13/15/16/18/19; no unlock or eye row |

**Currency.** The preview draws **no addon-authored game ids**: every icon and count is the live pick,
whose seeds are the validate-seeds contract's (`docs/validate-seeds.md`), not this command's. The only
ids the preview path carries itself are the two empty-state icons (`core/Compat.lua:97`). Both are
pinned per client by `tests/test_forever.lua` ("an empty macro's icon is the note Forever ships, never
Retail's cooking pot"; "Retail: an empty macro's icon stays the cooking pot") and read in game by
FOREVER-19 and MACRO-24/BAR-25, all signed off. No season content (dungeon lists, item-level ranges)
appears in any preview.

## 1.5 Secret values and combat

The unlock preview is not ended by combat: the lock is honored in combat, and a bar unlocked before a
pull stays unlocked through it. That is allowed: the combat ending and the combat refusal are the
*explicit* test mode's lifetime (preview-mode; options-ui-§15's *Test mode* bullet), and the exception
names *Lock frame* as the switch. It also means **no placeholder ever covers real data**, because the
preview *is* the real data.

| Path that renders in Retail combat | Secret in combat | Headless case | With a secret? |
|---|---|---|---|
| Spell cooldown → swipe (`MD.Cooldown`, `BB.ApplyCooldown`, `modules/MacroBarButton.lua:355-401`) | `startTime`, `duration` of `C_Spell.GetSpellCooldown` (`client-quirks-§2`) | `tests/test_macrobar_display.lua` "restricted cooldowns are never compared or set as numbers", "a restricted spell still reports whether it is running" | **yes, but the addon's own stand-in** (`tests/wow_mock.lua:111-131`, `M.secret`), which traps comparison and arithmetic only; the kit's `tests/_kit/secrets.lua` (`Kit.secret`, `Kit.installSecretValue`) also traps `..`, indexing, length and calls and is not used by any case (TS-3) |
| GCD-suppress curve → `SetAlphaFromBoolean(true, durationObject:EvaluateRemainingDuration(curve), 0)` (`:392-394`) | the curve's output | "showGCD false hides the swipe via the curve-evaluated duration" | **no**: fed `makeDuration` plain numbers (`tests/test_macrobar_display.lua`), so the cell is `—` (TS-3) |
| Macro count in the diagnostics report | `GetNumMacros` | `tests/test_diagnostics.lua:279` | yes (`mock.secret`) |
| Poison aura read (rogue) | aura fields | `tests/test_poison.lua:285` "a secret or raising aura read leaves the macro as it is" | yes (addon stand-in) |
| Visibility drivers | none (secure state driver) | `tests/test_macrobar.lua:486` | n/a |

**Combat transition.** No test mode to end at combat, and no simulation to refuse. Covered: bar changes
in combat are deferred and flushed at regen ("in combat the X stores the flag and the bar hides at
combat end"; COMBAT-13), the flyout freezes and closes at once (COMBAT-11), the picker's restore under
`InCombatLockdown()` is parked and asked again (`tests/test_skin_picker.lua:419`; SKIN-46).

**Restriction model.** The instance restriction is driven headlessly by "a non-combat restriction
lifting marks every macro stale and recomputes" and in game by COMBAT-15/COMBAT-16.

## 1.7 Baseline

Run 2026-12-09 on `feat/2026-12-09-addon-polish` at `f0b1393`, output in the session scratchpad, all
through `~/.claude/dev-copilot/bin/ka0s-bounded`:

| Gate | Result |
|---|---|
| `luacheck .` | 0 warnings / 0 errors in 170 files |
| `lua tests/run.lua` (Retail) | 1676 passed, 0 failed, 1 skipped, 1677 total |
| `KA0S_KIT_CLIENT=forever lua tests/run.lua` | 1676 passed, 0 failed, 1 skipped, 1677 total |
| `python3 -m pytest -q tools/seeds` | 34 passed |

Green. Phase 2 is not blocked by the baseline.
