# Test and sim mode re-look 2026-12-09 — 02 Coverage and standards check

Rows come from 01 § 1.1; columns from 01 § 1.2. The addon has no test-mode data set, no scenario and no
showcase, so the sources are: the **unlock preview** (per client), the **skin picker's eye** (the same
unlock, reached from the picker), the **suites** (run under both kit profiles, so a `K` holds for both
clients) and the **smoke rows**.

## Legend

| Mark | Meaning |
|---|---|
| `U` | The unlock preview draws it, whatever the bags hold: chrome, or a configuration the player sets. |
| `U*` | The unlock preview draws it **only when live data produces it** (the bags hold the item, a cooldown is running, the category has candidates). The preview is the live bar, so this is the most it can do; a player with empty bags sees only empty-state icons. Counted apart from `U`. |
| `P` | The skin picker's eye draws it (it enters the same unlock). |
| `K:<file>:<case>` | Only a headless case covers it. |
| `M:<ID>` | A smoke row checks it in game. |
| `—` | **Not covered.** A gap. |
| `n/a` | Cannot apply, with the reason in the note. |

The **Class** column sums each row for the totals: **V** visible on demand (`U` or `P`), **L** visible
only from live data (`U*`), **K** headless only, **C** a combat-only state (`K`/`M` at best, by
construction), **G** a gap (`—` where a player-visible source is owed, or a combat path with only
plain-number cases, 1.5), **NA** not applicable.

## 1.3 The matrix — the macro bar

| # | Feature or state | Unlock (Retail) | Unlock (Forever) | Picker eye | Suites | Smoke | Class | Note |
|---|---|---|---|---|---|---|---|---|
| 1 | Unlock wash over every slot | U | U | P | K:test_macrobar_layers:"the unlock wash is a mouse-off child frame over every slot band" | M:BAR-33, BAR-9 | V | |
| 2 | Drag strip: label and the ?, gear and X marks | U | U | P | K:test_macrobar_chrome:"the strip carries a settings mark left of the X" (+ mark cases) | M:BAR-9, BAR-40, BAR-43, GLYPH-1 | V | Forever smoke missing (TS-6) |
| 3 | Strip edge: growing down, growing up, flipped at the screen top | U | U | P | K:test_macrobar_chrome:"growing up, the strip sits under the bar…", "a bar against the screen's top edge flips its strip…" | M:BAR-49 | V | |
| 4 | Strip at the smallest and largest scale, Buttons per row 1 | U | U | P | K:test_macrobar_chrome:"a layout pass while unlocked refits the strip at the new scale and width" | M:BAR-38 | V | |
| 5 | Strip and mark tooltips | U | U | P | K:test_macrobar_chrome:"mid-screen, the strip's tooltip sits centered above the strip" | M:BAR-9 | V | |
| 6 | Strip stays opaque on a faded bar | U | U | P | K:test_macrobar_layers:"the drag handle ignores the bar's alpha" | M:BAR-35 | V | |
| 7 | X hides the bar; the gear and a right-click open the Macro Bar page | U | U | P | K:test_macrobar_chrome:"the X hides the bar through macroBar.enabled…", "a right-click on the strip…" | M:BAR-10, BAR-44, BAR-46 | V | |
| 8 | Orientation Horizontal / Vertical | U | U | P | K:test_macrobar_layout:"VERTICAL orientation fills columns first" | M:BAR-11 | V | |
| 9 | Growth Left / Right, Up / Down | U | U | P | K:test_macrobar_layout:"growth LEFT mirrors the columns", "growth UP mirrors the rows" | M:BAR-11 | V | |
| 10 | Buttons per row 1 to 16 | U | U | P | K:test_macrobar_layout:"perRow below 1 is clamped…"; test_macrobar:"perRow tracks the number of managed categories" | M:BAR-11 | V | |
| 11 | Button size 16–64, spacing, padding, bar scale | U | U | P | K:test_macrobar_layout (grid cases) | M:BAR-6, BAR-11, BAR-33 | V | |
| 12 | Master scale and opacity multiply the bar's | U | U | P | K:test_macrobar:"Master scale and Master alpha MULTIPLY the bar's own" | — | V | in-game check is a P3 at most; not filed (cheap, signed rows cover the bar's own sliders) |
| 13 | Labels on / off; Label text Full, Short | U | U | P | K:test_macrobar:"every category supplies both a full and a short label" | M:BAR-13 | V | |
| 14 | Label text Auto: the full name, or the short one when it does not fit inside | U | U | P | — | M:BAR-13 | V | no case pins the measurement fallback (`applyLabelText`, `modules/MacroBarButton.lua:420-441`) (TS-4) |
| 15 | Label position (9) × inside / outside, offsets | U | U | P | K:test_macrobar:"inside anchors…", "outside flips…", "every declared label position resolves" | M:BAR-13 | V | |
| 16 | Label font, flags, shadow, color, class color | U | U | P | K:test_macrobar:"the font FACE, FLAGS and SHADOW reach the FontString", "the class-color companion repaints the label" | M:BAR-13, BAR-45 | V | |
| 17 | Bar backdrop and border (on/off, style, thickness, color, class color, skin companions) | U | U | P | K:test_macrobar_chrome; test_skin_hud | M:BAR-12, BAR-29, BAR-30 | V | |
| 18 | Button backdrop, border, border offset, icon zoom | U | U | P | K:test_macrobar_chrome | M:BAR-12 | V | |
| 19 | Every skin on the bar (nine; WoW Forever the Forever default) | U | U | P | K:test_skin_hud; test_skin_flip | M:SKIN-4, SKIN-32, FOREVER-15 | V | |
| 20 | All slots hidden: an empty backdrop | U | U | P | K:test_macrobar:"VisibleKeys hides only slots explicitly set to false" | M:BAR-18 | V | |
| 21 | The client's sixteen categories | U | U | P | K:test_forever; test_categories | M:FOREVER-3, FOREVER-18 | V | the sets differ (01 § 1.4) |
| 22 | Empty pick: the client's empty-state icon | U* | U* | P | K:test_forever:"an empty macro's icon is the note Forever ships…", "Retail: an empty macro's icon stays the cooking pot" | M:BAR-25, FOREVER-19, MACRO-24 | L | every slot of a fresh character |
| 23 | Item pick with its stack count | U* | U* | P | K:test_macrobar_display:"an item pick resolves to the item's icon and count" | M:INSTALL-2 | L | |
| 24 | Spell pick, no count | U* | U* | P | K:test_macrobar_display:"a spell pick resolves to the spell icon and has no count" | M:COMBAT-10 | L | |
| 25 | The largest plausible count (four digits) on the smallest button | U* | U* | — | — | — | G | a 1000-plus food or water stack at Button size 16 (TS-7) |
| 26 | Cooldown swipe running; cooldown numbers | U* | U* | — | K:test_macrobar_display:"an active cooldown paints from the duration object" | M:BAR-14 | L | |
| 27 | GCD swipe suppressed or shown (Show GCD), the completion bling | U* | U* | — | K:test_macrobar_display:"showGCD false hides the swipe…", "showGCD false disables the completion bling" | — | L | no in-game row reads it (TS-5) |
| 28 | A slot whose macro does not exist yet (account pool full) | U* | U* | — | K:test_macromanager:"SetMacro errors out when the account macro quota is full" | M:BAR-25 | L | |
| 29 | Flyout indicator band and arrow | U* | U* | P | K:test_macrobar_flyout:"the indicator band sits inside the icon's edge", "each side rotates the arrow…" | M:BAR-19, BAR-31 | L | the band draws only on a slot with candidates |
| 30 | Flyout open, a typical list | U* | U* | — | K:test_macrobar_flyout (candidate list cases) | M:BAR-19, BAR-21 | L | hover |
| 31 | Flyout over Max entries: truncated to the top ranks | — | — | — | K:test_macrobar_flyout:"the list is capped to flyoutMax, keeping the top ranks", "a flyout cap is logged once while it holds…" | — | K | the default cap is 12; few bags exceed it (see TS-2) |
| 32 | Flyout empty: no band | U* | U* | — | K:test_macrobar_flyout:"an empty flyout still reports a usable frame size" | M:BAR-21 | L | |
| 33 | Flyout side ×4, invert, at the screen edge | U* | U* | — | K:test_macrobar_flyout:"every flyout side resolves geometry" | M:BAR-34 | L | |
| 34 | Flyout auto-close 0 to n | U* | U* | — | K:test_macrobar_flyout:"auto-close is configurable and 0 means never" | M:BAR-20 | L | |
| 35 | Slot tooltip, tooltips on / off | U* | U* | — | K:test_macrobar_tooltips | M:BAR-41, BAR-48 | L | |
| 36 | Flyout entry tooltip | U* | U* | — | K:test_macrobar_tooltips:"a flyout entry's tooltip follows its growth too" | M:BAR-42 | L | |
| 37 | A late-filling tooltip (uncached item) | — | — | — | K:test_macrobar_tooltips:"a tooltip that grows after Show is placed again" | M:BAR-47 | K | uncached only on a fresh login |
| 38 | Bar switched off, then unlocked: nothing drawn, the line says so | n/a | n/a | n/a | K:test_launcher:"Locked on a switched-off bar says what /cm unlock says" | M:STATE-8 | NA | the player turned the bar off; `core/SlashCommands.lua:984-985` says how to bring it back |
| 39 | Addon stood down: the unlock refused, *Locked* grayed | n/a | n/a | n/a | K:test_disabled:"Disabled 8" | M:STATE-7 | NA | the disabled state is total (slash-commands-§7) |
| 40 | **General visibility *Never*, unlocked** | — | — | — | K:test_macrobar:"General visibility = never takes the bar off screen" (pins the hide on an unlocked bar) | — | G | TS-1 |
| 41 | **General visibility *Only in combat*, or Combat visibility *Only in combat*, unlocked out of combat** | — | — | — | K:test_macrobar:"General visibility is INTERSECTED…" (truth table only) | — | G | TS-1 |
| 42 | **Opposed halves (*Only in combat* × *Hide in combat*), unlocked** | — | — | — | K:test_macrobar:"General visibility is INTERSECTED…" | — | G | TS-1 |
| 43 | Fade unless hovered with Faded opacity 0, unlocked | U | U | P | K:test_macrobar_layers:"the drag handle ignores the bar's alpha" | M:BAR-35 | V | the strip shows and the bar draws on hover, so it can be placed; TS-1 decision D-2 |
| 44 | The picker's eye: unlock on show, toggle, restore on every close | n/a | n/a | P | K:test_skin_picker:317, 337, 351, 383 | M:SKIN-46, SKIN-17 | V | Retail smoke only (TS-6) |
| 45 | **The picker over a bar that visibility hides** | — | — | — | — | — | G | the eye lights and nothing appears (TS-1) |
| 46 | Profile switch while unlocked: the incoming profile's lock and layout | U | U | P | K:test_skin_picker:399; test_profiles | M:PROFILE-3, SKIN-46 | V | |
| 47 | Spell cooldown secret in Retail combat → duration object | n/a | n/a | n/a | K:test_macrobar_display:"restricted cooldowns are never compared or set as numbers" (addon stand-in secret) | M:COMBAT-10 | C | Forever: no secret values; the kit's simulator would trap more (TS-3) |
| 48 | **GCD-suppress curve output, secret in Retail combat** | n/a | n/a | n/a | plain-number duration objects only | M:COMBAT-10 (swipe, not the curve) | G | 1.5: `—` when only plain-number cases exist (TS-3) |
| 49 | Visibility drivers switching mid-fight | n/a | n/a | n/a | K:test_macrobar:"General visibility is INTERSECTED…" | M:COMBAT-12 | C | |
| 50 | Bar changes in combat deferred to regen | n/a | n/a | n/a | K:test_macrobar_chrome:"in combat the X stores the flag and the bar hides at combat end" | M:COMBAT-13 | C | |
| 51 | Flyout frozen in combat, closes at once | n/a | n/a | n/a | K:test_macrobar_flyout:"the idle clock stands down in combat" | M:COMBAT-11 | C | |
| 52 | Restriction lifting rewrites the macros | n/a | n/a | n/a | K:test_events:"a non-combat restriction lifting marks every macro stale and recomputes" | M:COMBAT-15, COMBAT-16 | C | Retail instances |
| 53 | An unlocked bar across a pull; a picker restore parked in combat | n/a | n/a | n/a | K:test_skin_picker:419 | M:SKIN-46 | C | allowed: combat ends the *explicit* test mode only |
| 54 | Poison macro on a secret aura read (rogue) | n/a | n/a | n/a | K:test_poison:285 (addon stand-in secret) | — | C | macro content, not a bar render; listed for 1.5 |
| 55 | The unlock preview and the eye on WoW Forever, in game | n/a | U | P | K (the suite under `KA0S_KIT_CLIENT=forever`) | — | V | FOREVER-13/15/16 do not unlock or press the eye (TS-6) |

### Totals

55 rows (Retail and Forever share every row; rows 21, 22 and 55 differ per client as noted).

| Class | Rows | Count |
|---|---|---|
| **V** visible on demand (`U`/`P`) | 1–21, 43, 44, 46, 55 | **25** |
| **L** visible only from live data (`U*`) | 22–24, 26–30, 32–36 | **13** |
| **K** headless only | 31, 37 | **2** |
| **C** combat-only, `K`/`M` | 47, 49–54 | **7** |
| **G** gap (`—`) | 25, 40, 41, 42, 45, 48 | **6** |
| **NA** | 38, 39 | **2** |

Per client: the Retail and Forever columns agree on every row. Row 47's and row 48's secrets are Retail
only (Forever has no secret values, `forever-quirks`); row 55 is the Forever smoke gap.

### Event-driven features with no scenario step

The addon ships no simulator (preview-mode, *The in-game simulator*, is a **MAY**), so no event-driven
feature has a step. Why not, each:

| Feature | A step that would exercise it | Why no scenario |
|---|---|---|
| A looted consumable becomes the pick | a simulated `BAG_UPDATE_DELAYED` over a seam-answered bag | the player triggers it any time by moving an item in the bags; the real event *is* the demo |
| Using one starts the swipe | a simulated cooldown answer | the same: one click on a slot shows it |
| A weapon swap flips Weapon Enchant | a simulated `PLAYER_EQUIPMENT_CHANGED` | the player swaps a weapon out of combat; BAR-21 reads it |
| A spec change re-ranks | a simulated `PLAYER_SPECIALIZATION_CHANGED` | the player changes spec; FOREVER-26 and STATP rows read it |
| Leaving combat flushes writes | a simulated combat edge | a target dummy; COMBAT-1/13 read it |
| A restriction lifting rewrites | a simulated `ADDON_RESTRICTION_STATE_CHANGED` | instance-only; COMBAT-15/16 read it |
| A profile switch re-applies | none needed | the Profiles page does it live |
| A poison application moves the macro | a simulated aura read | the rogue applies a poison; POISON rows read it |

A simulator would need `LibKa0s-Sim-1.0` adopted, a seam over the bag, item, cooldown and aura reads in
`KCM.Compat`, and the macro writes guarded so a session never calls `EditMacro`
(events-frames-taint-§4's firewall would have to answer the seam). For a macro manager whose every event
is one the player can cause in seconds, that cost buys nothing a player cannot already watch. **No
scenario is proposed.**

## 1.6 The standards check

Each rule as it reads in v2.128.0. "Compliant" means the code shows it; the evidence is in 01.

### preview-mode, the test mode

| Rule | Verdict | Evidence |
|---|---|---|
| A positionable display MUST ship a test mode, or, under the exception, unlocking that already shows the display with its placeholder content is the test mode and *Lock frame* its switch, with no separate row or `test` verb | **Compliant in shape** (no row, no verb, no launcher entry, `lockIsPreview = true`); **not met in three stored configurations**, where unlocking shows nothing: TS-1 | `settings/General.lua:207`; `tests/test_launcher.lua:637`; `modules/MacroBar.lua:472-497` |
| The preview fed through the same render path as live data (SHOULD) | Compliant: it *is* the live path | `modules/MacroBar.lua:446-466` |
| Cleared when the display is re-locked (the exception) | Compliant: the wash and the strip go | `applyLock`; STATE-6 |
| The marker, the strip and *Where the strip sits* (anti-patterns #97, #118) | **Not applicable**: they bind the explicit test mode only (preview-mode, "The rule covers the explicit test mode only"), and no simulated data is drawn | preview-mode § test mode |
| The launcher's right-click drives the same switch, its *Locked* entry, grayed while disabled (launcher-§2) | Compliant | `core/LauncherSetup.lua:194-200`; "Disabled 8" |
| The skin picker enters the mode (skinning-§10): mode `unlock`, enter/exit through the write seam, every close restores, combat refusals respected (anti-pattern #111) | Compliant in mechanism; **inherits TS-1**: over a bar visibility hides, `enter` unlocks and the eye lights while nothing appears | `core/SkinSetup.lua:524-546`; `tests/test_skin_picker.lua` |
| options-ui-§15: no *Test mode* row in an unlock-preview addon; *Lock frame* takes the library's `lockIsPreview` tooltip ("While it is unlocked the display shows placeholder content, so it can be seen and placed"); no anti-pattern #80 | Compliant in shape; the tooltip's promise fails in TS-1's configurations | `settings/General.lua:202-207`; PANEL-33 |
| options-ui-§15: no *Sim mode* row without a simulator (anti-pattern #112 does not apply) | Compliant | PANEL-35 |

### preview-mode, the simulator

**Not applicable**: no simulator. The refusals, the seam, `Unwrapped()`, the step panel on every start
route (anti-pattern #126) and the three surfaces (anti-pattern #112) bind only an addon that ships one.

### preview-mode, the sample characters

**Not applicable as data, compliant as a guard.** The addon draws no sample person. Rule 6 (anti-pattern
#128) binds from the re-vendor of `LibKa0s v1.113.0`; the addon is on v1.129.0 and keeps no list:
`tests/test_sample_names.lua:96` asserts none lives outside `tests/`, which is the SHOULD the rule's
closing paragraph names.

### preview-mode, *Kept current at every release*

- **Coverage:** the matrix above. The preview draws every chrome and configuration row; live-data rows
  are `U*` by the exception's design; six gaps (TS-1, TS-3, TS-7).
- **Currency:** no addon-authored game id in the preview path except the two empty-state icons, pinned
  per client and signed off in game (01 § 1.4). No season content. **Current.**
- **Fidelity:** no field the bar stopped reading, no removed option, no step (none exist). The skin
  picker's spec still names `mode = "unlock"` and the lock seam. **Current.**
- **The release record:** the next release (after 1.8.0) is the first that owes `## Preview and
  simulation data` in its run's `ANALYSIS.md` (automated-tests-§5). This bundle's inventory is a complete
  files-reviewed list for that answer, and its Phase 2 commits, if any, are the *Refreshed* commits.

### Neighbors

| Rule | Verdict | Evidence |
|---|---|---|
| slash-commands-§8: `lock`/`unlock` aliases onto `bar lock`/`bar unlock`, one lockable frame | Compliant | `core/SlashCommands.lua:971-988`; `docs/slash-dispatch.md:139-160` |
| slash-commands-§7: the unlock refused while stood down | Compliant | STATE-7; "Disabled 8" |
| events-frames-taint-§2: no protected-frame work in combat from the preview | Compliant: `applyLock` touches only the unprotected container and a mouse-off child; layout and visibility defer to regen | `modules/MacroBar.lua:446-466`, `:592` |
| events-frames-taint-§11: nothing sent under a test or sim mode | Not applicable: neither sends, and no chat send exists in the preview path | |
| localization: the unlock lines and strip strings through `L` | Compliant | `modules/MacroBar.lua:353`, `:374` |
| savedvariables: no session-only store needed (the lock is a stored setting, which skinning-§10's *Unlock is a stored setting* allows) | Compliant | `defaults/Profile.lua:230` |
| testing-§12: the preview's cases can fail | Compliant (each named case in 01 § F goes red if the preview stops reaching the frame) | |
| testing-§5: the case inventory and badge | Current: 1676 passing of 1677 with one declared skip, and the badge reads `1676/1676` | baseline; README badge |
| documentation-§3: `docs/test-sim/` registered once in the Documentation map | **Owed at Phase 2b**, with the first fix that lands (TS-8) | `docs/ARCHITECTURE.md:334` lists the other frozen stores |
