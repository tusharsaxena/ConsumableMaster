# Macro bar

The CM-only action bar. On and unlocked out of the box — see
[Defaults & the v2 / v3 / v4 migrations](#defaults--the-v2--v3--v4-migrations) — with everything
about it living in `db.profile.macroBar`. User-facing description is in [README.md](../README.md#usage); the
control-by-control page reference is [settings-panel.md](./settings-panel.md).

## Files

| File | Frames? | Role |
|------|---------|------|
| [`core/MacroBarLayout.lua`](../core/MacroBarLayout.lua) | no | grid math: slot index → TOPLEFT offset, container size |
| [`core/MacroBarModel.lua`](../core/MacroBarModel.lua) | no | slot order + visibility bookkeeping, order repair, swap |
| [`core/MacroDisplay.lua`](../core/MacroDisplay.lua) | no | what a macro currently resolves to: icon, count, cooldown, tooltip |
| [`modules/MacroBarButton.lua`](../modules/MacroBarButton.lua) | yes | one secure slot: attributes, chrome, drag handlers |
| [`modules/MacroBarFlyout.lua`](../modules/MacroBarFlyout.lua) | yes | per-slot hover flyout: indicator, secure hover snippets, entry pool |
| [`modules/MacroBar.lua`](../modules/MacroBar.lua) | yes | container, apply passes, combat deferral, bus receiver |
| [`settings/MacroBar.lua`](../settings/MacroBar.lua) | yes | the Macro Bar page + every `macroBar.*` schema row |
| [`settings/MacroBarSlots.lua`](../settings/MacroBarSlots.lua) | yes | the Buttons tab's draggable list over `macroBar.order` and `macroBar.shown` |

The split is deliberate: all the logic worth testing is in the three `core/`
files, which `tests/test_macrobar.lua` and its peeled siblings
(`tests/test_macrobar_layout.lua` for `core/MacroBarLayout.lua`'s geometry,
`tests/test_macrobar_display.lua` for `core/MacroDisplay.lua` and the cooldown application,
`tests/test_macrobar_flyout.lua` for the flyout's candidate list and click gating,
`tests/test_macrobar_chrome.lua` for the chrome appliers,
`tests/test_macrobar_tooltips.lua` for where a slot's and a flyout entry's tooltips open) exercise headlessly. The `modules/`
files are a thin apply pass whose behavior is otherwise validated in-game
(see [smoke-tests.md](./smoke-tests.md)) — the one exception is the drag
handle's four tooltips and where they sit, its mark tint, its close mark and
its settings mark, which are plain Lua closures over the lock, the
`macroBar.enabled` write and the settings opener,
hovered and clicked headlessly in `tests/test_macrobar_chrome.lua`.

`core/MacroDisplay.lua` is also used by `modules/KCMMacroDragIcon.lua` — the
per-category drag icon in the settings panel — so icon/tooltip resolution can't
drift between the two surfaces.

### Vendored library

The border-style and label-font pickers are `Ka0sMedia_Border` and `Ka0sMedia_Font`,
the media pickers `LibKa0s-Options-1.0` owns (`libs/LibKa0s/OptionsMedia.lua`). The
library's composers write those names on the rows, the lists come from
LibSharedMedia, and the Skin tab paints them as Dropdowns. Since the owner's ruling
of 2026-11-01 they are the only media pickers in the collection, so this repo no
longer vendors AceGUI-3.0-SharedMediaWidgets and needs no alignment fixup. Another
addon's `LSM30_*` type in the client changes nothing here. The library's dropdown
maker reads the value back after a write, so the closed control names the new value.

## Why the bar is CM-only

A slot's identity is a **category key**, not an arbitrary macro or item. The
secure `macro` attribute is stamped once in `MacroBarButton.Create` and never
rewritten, so:

* nothing outside `KCM.Categories.LIST` can occupy a slot — the drop handler
  resolves the cursor through `MacroBarModel.KeyForMacroName` and silently
  ignores anything that isn't a `KCM_*` macro, leaving the cursor untouched;
* reordering only moves **anchors**, never attributes, which is what keeps the
  combat story simple.

## Buttons

Each slot draws, from the bottom up:

| Layer | What | Frame level |
|-------|------|-------------|
| `backdropTex` | flat fill behind the icon (`buttonBackdrop*`) | button |
| `icon` | the pick's texture, cropped by `iconZoom` (floored at the library's 8% icon crop, `KCM.IconFloor`) through `KCM.CropIcon` | button |
| `cooldown` | `CooldownFrameTemplate` swipe | + `FILL` (1) |
| `indicator` | the flyout's shaded band and arrow ([below](#the-indicator-band)) | + `INDICATOR` (2) |
| `border` | `BackdropTemplate` child, `edgeFile` = an LSM border | + `BORDER` (3) |
| `overlay` | holds the stack count + the label fontstrings | + `OVERLAY` (4) |

The offsets are named once, in `KCM.Constants.LAYERS.LEVEL` (`core/Constants.lua`), and every
level is set relative to the slot. Flyout entries use the same ladder without the indicator, so
every bordered icon button the addon draws layers one way.

Two details worth not re-deriving:

* **The border is its own frame, not a texture on the button.** That's what lets
  `buttonBorderOffset` anchor it *outside* the button's edges. The original
  implementation used the action-button slot art (`UI-Quickslot2`), a fixed 64px
  frame drawn around a 36px icon well — it bled across the icon at every button
  size, which is exactly the bug the offset + LSM border replaced.
* **Count and label live on the `overlay` child, not on the button.** A corner
  fontstring on the button itself renders *below* the border frame and gets
  sliced by a thick edge texture. Explicit frame levels, the swipe's included,
  beat relying on draw layers, because `Cooldown` is a frame rather than a layer,
  and a child left at the default parent + 1 ties with any sibling at + 1.
* **Clicks are pinned to the release.** Slots and flyout entries register for
  `"AnyUp"` only, so each one also sets `useOnKeyDown = false`. Without it,
  Blizzard's `SecureActionButton_OnClick` falls back to the
  `ActionButtonUseKeyDown` cvar, which is on by default and makes the handler
  act only on the *down* half. An up-only button never receives that half, so
  every mouse click was dropped silently: no Lua error, no UI error. Until 1.6.1
  the bar was dead for anyone with the cvar on, and worked for anyone with it
  off. Registering `"AnyDown"` too would honor the cvar instead, but that means
  re-registering on every cvar change, and re-registering is combat-forbidden.

Labels are on by default, anchored just outside the bottom edge so they clear
both the icon and the flyout band on top. `MacroBarLayout.LabelAnchor` turns the 9-way
`labelPoint` + `labelPlacement` (inside / outside) into `point, relPoint, x, y,
justifyH`; `LabelFontSize` derives the point size from the button size so labels
stay proportional, clamped to 6–24pt. With `labelText = "AUTO"` the button sets
the full display name, measures `GetStringWidth()` against the button, and falls
back to the category's `shortName` (from `defaults/Categories.lua`) only if it
doesn't fit — measuring beats guessing a character budget, since the answer
depends on font, size and string. `OUTSIDE` labels skip the measurement: they
have the whole screen to overflow into.

**The borders, the face, the colors and the shadow follow the skin.** While its *Use the skin's …* companion is on
(the default), `BB.Follow` draws the bar's and the flyout panel's edge from the skin's
`bar.borderStyle`, the buttons' and flyout entries' edge and thickness from its icon family
(`icon.borderStyle`, `icon.borderSize`) and the label face from `hud.font`; `None` draws no edge
and `Solid` a flat one. The bar family governs the bar's thickness the same way. The stack count takes `hud.font` and `hud.outline` at its font object's
size, or at the player's `countSize`. With the Skin tab's *Ignore fonts* ticked, the count goes back to the game's number font and
the label to the player's own Font (Macro Bar > Text > Font), live. Each swatch and the label shadow has its own *Use
the skin's …* companion too, and a class color comes first; the stack count takes `hud.text`. Sizes
and the offset stay the player's ([skins.md](./skins.md)).

The stack count is `BB.ApplyCount`'s, for a slot and for a flyout entry alike. `countSize` is its
height in px and is drawn as picked, never scaled by the skin's HUD size; 0 (the default) keeps its
font object's own size, and 1 to 7 draw as 8. `MacroBarLayout.CountAnchor` turns `countPoint`,
`countOffsetX` and `countOffsetY` into the anchor, always inside the icon, and an unknown point is
the shipped bottom-right corner. The last place of each count is kept, so a bag change that moves
nothing re-anchors nothing. Like every layout setting, a change made in combat lands after it.

A slot whose macro has nothing to use draws its icon at `emptyAlpha` (*Empty button opacity*), 1 by
default. `MacroDisplay.IsEmpty` answers it from the picks already stored: a plain macro with no
`lastItemID`, and an AIO macro with no step in its current half, read off its sub-categories' own
macros so nothing is ranked. `BB.FadeEmpty` sets the icon texture's opacity and never the secure
button's, so it runs in combat and the bar's own opacity and fade are untouched. It is asked on every
`RefreshIcon` and again at both edges of a fight (`MB.RefreshEmpty`). A pick used up in combat keeps
its icon and its opacity until combat ends, because its macro is not rewritten before then. The
button is never hidden: that would move the others, which combat forbids (#9).

## The flyout

A shaded band across one edge of each icon carries a small arrow. Hovering
anywhere on that band opens a strip of secure buttons, one per candidate in
that category the player can actually use right now — every owned item and known
spell, **including the one the macro currently points at** — with the top-ranked
entry closest to the button. On by default. This is a bar feature only: a `KCM_*`
macro dragged onto a Blizzard action bar is an ordinary macro with no flyout.

`Selector.ListAvailable(catKey, specKey, scoreCache)` is the source of truth, and
it has three shapes:

| Category | Rule |
|----------|------|
| single-pick | the effective priority list, filtered to what's owned / known |
| per-hand (`WPN_ENCH`) | filtered to enhancements matching an **equipped** weapon's affinity (union of slot 16 + 17, deduped, rank order kept), so nothing unusable on your current weapons is offered |
| composite (`*_AIO`) | concatenation of each **enabled** sub-category's own list, in the composite's configured order (in-combat sections first), deduped — an AIO flyout is the whole health / mana toolkit |

`MacroBarLayout.Flyout` places the entries. One subtlety worth not re-deriving:
`flyoutGap` (the standoff from the button, so a thick or offset button border
can't overlap the first entry) is applied as an inset **inside** the container,
while the container itself stays anchored flush to the button's edge. That keeps
the gap covered by the container's own mouse-enabled area. Anchoring the
container away from the button instead would make the gap dead space, and
crossing dead space fires the secure `_onleave` — the flyout would snap shut just
as the user reached into it.

`MacroBarFlyout.Candidates` then caps the list (`flyoutMax`, itself bounded by
`MacroBarFlyout.MAX_ENTRIES` because the pool can only grow out of combat) and
applies `flyoutInvert`. Truncation emits a debug line rather than silently
dropping entries.

An out-of-combat `MacroBar.Refresh` builds **one** `scoreCache = { fields = {} }`
and hands it to every shown slot's `MacroBarFlyout.Apply` → `Candidates` →
`Selector.ListAvailable`, so a candidate listed by two slots (an `HP_POT` potion
also sits in the `HP_AIO` flyout) is scored once per refresh, not once per slot.
The cache is a local of that one refresh and is never stored, so the next refresh
(a bag change, a spec change) ranks from fresh data. In combat the refresh builds
no flyout and no cache. A caller that passes no cache gets Ranker's uncached path.

Entries are **not** drag-registered: they launch one specific candidate, and
picking one up would just put a bare item on the cursor.

Entries take the **whole** button-appearance block — background, border style /
thickness / offset / color, icon zoom, stack count — so the strip is visibly the
same kind of thing as the bar. The container gets a backdrop (`flyoutBackdrop`, on by default) with the bar's
border style and its own fill color; without it a flyout opening over a second row
of bar buttons is nearly indistinguishable from more bar. That backdrop lives on a
**child frame** (`flyout.bg`), not on the container: combining
`"SecureHandlerEnterLeaveTemplate, BackdropTemplate"` silently dropped the secure
handler's method injection, so `SetFrameRef` came back nil and construction blew
up. **Never combine a secure template with another template** — give the second
concern its own frame, the way the button borders do. `flyoutPadding` insets the entries so that
backdrop reads as a frame rather than sitting flush.

The container is the bar's **HUD popup** tier (`LAYERS.STRATA.HUD_POPUP`, `DIALOG`): one strata
over the bar, so a strip opened over a neighboring bar draws on top of it. `FO.Create` sets it
once, with `SetClampedToScreen(true)`, so a strip opened from a bar at a screen edge stays on
screen; until item 030 the strata was set on every `FO.Apply` and the strip was not clamped.
`flyout.bg` sits at the container's own level (`LEVEL.PANEL`), the entries one above it.

### The indicator band

The band is drawn **inside** the icon, hugging `flyoutPoint`'s edge and spanning
it fully — part of the artwork, not an ornament stuck to the outside. Three
details that were bugs the first time round:

* **The arrow is a square glyph centered on the band**, sized at
  `flyoutArrowScale` percent of the band's thickness — over 100% (the default) it
  deliberately overflows onto the icon, which is what keeps it readable on a
  small button. Stretching a texture across the band's full width is what made
  the first attempt look smeared.
* **The arrow is the LibKa0s catalog's `chevron-right`** (`KCM.Icon`, `library-stack-§8`,
  CM-112), white art that takes the skin's `icon.arrow` exactly. Blizzard's
  `ChatFrameExpandArrow` triangle is the fallback when the library is missing.
* **The arrow texture points RIGHT at rest**, the fallback too. `FLYOUT_EDGES.rotation` turns it to
  face away from the button, so TOP is a quarter turn, not zero. Swap the texture
  for one with a different rest orientation and that table is the thing to fix —
  getting it wrong renders an "up" arrow pointing sideways, which is exactly how
  it shipped the first time.
* **The band is motion-enabled but not click-enabled**
  (`SetMouseClickEnabled(false)` + `SetMouseMotionEnabled(true)`), so hovering it
  opens the flyout while a click passes straight through to the macro underneath.
  The whole icon stays clickable.
* **Frame level is button + `INDICATOR` (2)** — above the cooldown swipe (+1), so
  the arrow reads over a running cooldown, and below the border (+3) and the
  count/label overlay (+4), so those still draw on top. Neither takes mouse
  input, so neither blocks the band's hover. Until item 030 the band sat at +1,
  tied with the swipe, and which of the two drew on top was creation order.

`flyoutIndicatorScale` is a **percentage of the button**, not a pixel count, so
the band keeps its proportions when the bar is resized. `BL.IndicatorThickness`
resolves it and clamps to half the button, so no combination of a deep band and a
small button can swallow the icon.

### Why hover is a secure snippet

Flyout entries have to *use* items, so they're `SecureActionButton`s, so they're
protected frames — and showing a protected frame in combat is forbidden to addon
code. A Lua `OnEnter`/`OnLeave` pair would work on the training dummy and fail
silently the moment a combat potion mattered.

So the hover behavior is handed to the secure environment: the indicator and the
container are `SecureHandlerEnterLeaveTemplate` frames with `_onenter` /
`_onleave` snippets. Both frames hold refs to each other and run the same test —
`if flyout:IsUnderMouse(true) or indicator:IsUnderMouse(true) then keep open` —
so traveling from the arrow into the strip doesn't dismiss it. `MacroBarLayout.Flyout`
deliberately anchors the container flush to the button's edge for the same
reason: a gap would be dead space that closes the flyout mid-journey.

### Closing

Three ways out, and only one of them is compromised in combat:

| Trigger | Mechanism | Works in combat? |
|---------|-----------|------------------|
| `flyoutAutoClose` seconds with the mouse off it | idle poll → `FO.IdleTick` | **no** |
| mouse leaves, with `flyoutAutoClose = 0` | secure `_onleave` snippet | **yes** |
| mouse leaves, **in combat**, any setting | secure `_onleave` snippet | **yes** |
| clicking the macro, or any flyout entry | `PostClick` hook → `FO.Close` | **no** |

The first two rows are one decision, and getting it wrong is what made the
setting look broken: `_onleave` used to hide unconditionally, which pre-empted the
countdown every time, so `flyoutAutoClose` had **no observable effect at all**.
Now leaving hands off to the countdown whenever one is configured.

The snippet needs two facts from the Lua side to make that call, both passed as
attributes because a restricted-environment snippet can read nothing else:

* **`kcmGrace`** — the configured delay, written by `Apply`. Zero means "close on
  leave" and the snippet hides immediately.
* **`kcmCombat`** — `"1"` while in combat, fed by
  `RegisterAttributeDriver(flyout, "kcmCombat", "[combat] 1; 0")`. The snippet has
  no `InCombatLockdown`, and it matters here: the idle poll is insecure and cannot
  hide mid-fight, so if the snippet also declined, the strip would sit open for the
  rest of the fight. In combat it therefore closes on leave regardless of the
  delay. The driver is a secure-side subscription the client keeps evaluating,
  so it does not outlive the addon: `MacroBar.Update`'s disable branch calls
  `FO.StandDown()`, which unregisters it on every built flyout, and the enable
  path calls `FO.StandUp()` to re-arm the same frames (`slash-commands-§7`). The
  frames are kept across the stand-down; nothing is rebuilt.

Everything that hides from Lua funnels through `FO.Close` / `FO.IdleTick`, which
decline while `InCombatLockdown()` is true rather than attempting a hide the client
may refuse.

That's a limit, not an oversight, and it's worth recording why each one is stuck:

* **Click** — `PostClick` runs as ordinary insecure Lua no matter that a hardware
  event fired it, so it has no more authority than a timer does. The obvious
  alternative, wiring a secure `_onclick` snippet, doesn't fit either: the slot
  and the entries are `SecureActionButton`s, not secure *handlers*, so they have
  no `SetFrameRef` and no snippet environment of their own — an earlier attempt
  to use `SecureHandlerWrapScript` here crashed on exactly that. Making them
  handlers as well would put a second owner on their `OnClick`, which is the one
  script Blizzard's action handling needs.
* **Idle close** — there is no timer inside the secure environment at all: no
  `C_Timer`, and macro conditionals have no time predicate, so a state driver
  can't stand in.

`flyoutAutoClose` measures time the mouse has spent **off** the flyout, so any
hover resets it — pointing at the strip must never yank it away. That's why it's
an `OnUpdate` poll (`FO.IdleTick`, started from the container's `OnShow`) and not
a one-shot `C_Timer`: a one-shot would have to re-arm itself on every
expiry-while-hovered, which is unbounded recursion. The poll runs only while a
flyout is open — a second or two at a time.

In practice the gap is narrow, because clicking anything means the cursor is
about to move, and the moment it does the secure `_onleave` fires. `flyoutAutoClose = 0` turns the idle close off entirely.

### What is frozen in combat

Binding an entry writes a secure attribute, and creating one creates a protected
frame. Both are combat-forbidden, so flyout **content** is rebuilt out of combat
only — `MacroBar.Refresh` queues `pendingUpdate` instead when it's called during
a fight, and `FlushPending` picks it up at regen.

The consequence is deliberate: **a flyout's entries are frozen for the duration
of a fight.** Drink your last potion mid-combat and its entry stays listed until
combat ends, where clicking it simply fails — the same staleness any action bar
has. Cooldown swipes are the exception and do keep updating live, because
repainting a `Cooldown` frame is unprotected.

That exception only holds because of *how* the swipe is set. Once a fight
starts, `C_Spell.GetSpellCooldown` returns secret numbers, which a tainted
caller may neither compare nor pass to `SetCooldown`. Both the slots and the
flyout's entries go through `MacroBarButton.ApplyCooldown`, which branches on
the NeverSecret `isActive` and paints from a duration object — the one setter
the client accepts from us mid-combat. See
[midnight-quirks.md](./midnight-quirks.md#secret-values).

### GCD-swipe suppression

`macroBar.showGCD` (default `false`, i.e. suppression is ON out of the box)
hides the ~1.5s global-cooldown swipe that would otherwise flash across every
button on every cast — noise that tells the user nothing, since a REAL
cooldown's swipe is unaffected either way.

The same secret-value problem as above rules out the obvious fix
(`if duration <= 1.5 then hide`): once combat starts, comparing a cooldown's
duration in Lua is a hard error. `MacroBarButton.ApplyCooldown` instead builds
a step-shaped curve once, lazily (0 for remaining ≤ `KCM.GCD_UPPER` [1.6s,
`core/Constants.lua`], 1 above it), and hands it to the duration object's
`EvaluateRemainingDuration` — a C method that accepts a secret-tainted value
and runs the comparison C-side. The result feeds
`SetAlphaFromBoolean(true, value, 0)`, also a C method safe to call with a
secret-derived value. No secret ever reaches Lua.

The pattern (curve, threshold constant, and the lazy-build-once guard) is
copied verbatim from the user's KickCD addon
(`modules/IconGrid_Render.lua`'s `buildGcdSuppressCurve` /
`applyGcdSuppressionAlpha`, `core/Constants.lua`'s `Const.GCD_UPPER`) rather
than shared through LibKa0s — see closed issue [GCD-01](https://github.com/tusharsaxena/ConsumableMaster/issues/26) for why.

**Accepted tail-fade behavior.** The curve evaluates REMAINING duration, which
can't distinguish a lone 1.5s GCD from the last 1.5s of a 60s cooldown — that
would need the TOTAL duration, which is also secret. So a real cooldown's
swipe vanishes for its own final ~1.6s instead of visibly counting down to
zero. This is a deliberate, documented limitation (matching KickCD), not a bug
to engineer around.

`BB.ApplyCooldown` always resets to `SetAlpha(1)` when it isn't suppressing —
load-bearing, since without it a frame faded during a GCD would stay faded
forever the moment the user turns `showGCD` on.

**Bling.** The completion sparkle (`CooldownFrameTemplate`'s "bling") is not
covered by the frame's alpha the way the swipe and edge are — confirmed
in-game, fading the frame suppresses the swipe but the bling still fires — so
`ApplyCooldown` drives it separately via `cd:SetDrawBling(not suppress)`.
Unlike the curve-evaluated alpha, `SetDrawBling` takes a plain boolean, so it
keys off the non-secret `suppress` flag (derived from `cfg.showGCD`) rather
than the curve's secret-tainted output. It is applied even on the `not active`
early-return path, since the setting can change while a cooldown is idle.

**Accepted consequence.** With `showGCD` off, a REAL cooldown also loses its
completion sparkle, not just the GCD's — `SetDrawBling` has no way to tell
"this bling belongs to a GCD" from "this bling belongs to a real cooldown" any
more than the alpha curve above can, and distinguishing them would need the
secret total duration. This is arguably more coherent anyway: the tail-fade
above already makes a real cooldown's swipe vanish over its final ~1.6s, so a
sparkle at completion would appear with no swipe behind it. Deliberate, not a
gap.

### Label clearance

`MacroBarLayout.IndicatorClearance` pushes a button label clear of the indicator
whenever the two share an edge, scaled to the arrow's thickness. It's automatic
rather than a setting because both the label position and the indicator edge are
user-configurable, and the clearance has to hold for every combination. An
`OUTSIDE` label is left alone — it's already past the button edge, where the
user's own offsets are the only sensible answer.

## The drag handle

A full bar has no bare container left to grab — every pixel inside it is a
button, and a button's `OnDragStart` picks the macro up. So unlocking the bar
shows a labeled strip beside it (`KCMMacroBarHandle`, a child of the container)
whose drag scripts call `StartMoving` on the bar. It's sized to the wider of its
own contents and the bar, and hidden again on lock.

**The unlocked bar is this addon's test mode.** Consumable Master has no `/cm test`
and no simulator: options-ui-§15's exception for a display whose unlocked view is
its preview (the *Lock frame* row's `lockIsPreview` tooltip) names this bar. What
it draws is the live bar, sixteen real secure slots with whatever the bags give
them, plus the gold wash and this strip; no placeholder icons, because a secure
button's macro is fixed at creation and a mock slot would show one thing and use
another (see *Why the bar is CM-only*). Unlocking shows the bar **out of combat
whatever General visibility and Combat visibility say**: `ResolveVisibility`
takes the lock as its third argument, *Never*, either *Only in combat* and the
opposed pairs all show out of combat while unlocked, and the in-combat half stays
the player's. Locking hands the screen back to the stored visibility. A bar
switched off (`macroBar.enabled`) or an addon stood down still draws nothing.
The skin picker's eye is the same unlock (`core/SkinSetup.lua`'s `PREVIEW`,
mode `unlock`). On WoW Forever the unlocked bar draws the picks of the talent
tree you play; another tree's order and ranking are previewed on the Stat
Priority page with *Follow my current spec* unticked (its banner and the Macros
page's Stat Food, Flask, Elixir and Scroll tabs), never on the bar, and a tree
change in combat waits for the fight to end. Unlocking **fades the bar in** through
the Window tab's fade under every visibility, out of combat (the in-combat half
stays the secure driver's), and re-locking hides it at once, as a secure frame
never fades out (see the fade row below). Re-looked in `docs/test-sim/2026-12-09/`
(TS-1, TS-8), `docs/test-sim/2026-12-14/` (the talent trees),
`docs/test-sim/2026-12-16/` (the unlock's fade) and `docs/test-sim/2026-12-31/` (the stack
count's settings and *Empty button opacity*, which the unlocked bar draws like the locked one).

**Where the strip sits is the library's** (the place spec, WidgetsDragHandle
minor 18 and WidgetsDragPlace minor 1, LibKa0s#120, adopted by PS-CM at the
v1.124.0 re-vendor). `buildBar` hands the widget `place = { extent = bar, grow =
<getter for macroBar.growthV> }`, and the library centers the strip on the edge
the bar grows away from, `DRAG_HANDLE.GAP` (2 px) clear: on top while
**Vertical growth direction** is Down, the default, and under the bar while it is Up,
where the first row sits. When that edge would put the strip off screen it goes
on the other edge instead. The spec carries no `onDrop` and no `snap`, so
`savePosition` keeps saving the bar's own point and a saved position means what
it always did. Without `onDrop` the library places the strip by itself only on
its own show and hide and on the bar's resize, so every host move calls
`handle:Place()` through one `placeHandle()`: a drag stop (`savePosition`), a
reset (`MB.ResetPosition`) and `applyLock`, which `MB.Update` runs after the
position and the layout, so a layout pass, a skin change and a profile switch
re-place it once, at the new size. Until PS-CM this file anchored the strip
itself, `BOTTOM` on the bar's `TOP` plus `HANDLE_GAP` (2), and refit its width
in `applyLock` (`ApplyWidth`); both are retired. The bar has no sim or test
strip, so the spec's `dock` has nothing to dock. `tests/test_macrobar_chrome.lua`
pins both growths, a growth switch, the flip at the screen's top, every move
path and the saved point. The gold wash over the bar
stays as the "this is unlocked" signal: a mouse-off child frame
(`KCMMacroBarWash`) at bar + `WASH` (30), above every slot's ladder, so it tints
the icons, borders and labels as well as the gaps between them. It was a texture
on the bar until item 030, which drew under every slot and showed only in the
padding and spacing. The strip ignores the bar's alpha (`ignoreParentAlpha`), so
a faded bar never fades the control that moves it. The handle's `OnDragStart` asks the lock
itself, as the bar's own does, so it never moves a locked bar, and both of its
tooltips say to unlock when the bar is locked.

At its right end sits a **help icon** whose tooltip spells out the three drag
gestures (move the bar, swap two slots, drop a macro on an action bar) plus the
two constraints worth knowing (CM macros only; lock to hide the handle). An icon
rather than a second line of hint text, because the bar can be a single button
wide — prose long enough to explain both gestures would either clip or force the
handle wider than the bar it labels, while a 14px icon costs the same at every
width. The handle's own tooltip stays a single line, so hovering it to drag
doesn't dump a wall of text.

In the strip's right corner sits a **close mark** (an X, the widget's `onClose`,
LibKa0s-Widgets 10.3; the corner mark from DragHandle minor 15, LibKa0s v1.107.0,
where the help icon sat). The marks read help, settings, close from left to right,
the window header's order, in the header's tints. Clicking it hides the bar: it writes `macroBar.enabled =
false` through `MB.SetEnabled`, the same write as `/cm bar off` and the Macro
Bar page's Enabled row, so the `[Set]` trace, the row's `onChange` and an open
page all follow. It never touches `profile.enabled` (that would stop the macro
writes the player's action bars rely on), the lock or the position, so
`/cm bar on` brings the bar back where it was. Chat says so in one line, `Macro
bar hidden. /cm bar on brings it back.`, and the X's own tooltip ends with the
same way back and the other one, the Macro Bar page's Enable macro bar row, which
the gear beside it opens (AF-STRIP-CM). In combat the flag is written at once and the hide waits for
`PLAYER_REGEN_ENABLED`, like any other bar-off. The mark widens the strip: the
widget reserves its frame on both sides of the label, so the label stays
centered.

Left of the X, right of the help icon, sits a **settings mark** (DragHandle
minor 14, LibKa0s#86, turned on at AD-86-CM; standard on every strip from minor
15). A left click opens the bar's own page, **Macro Bar**: the strip hands the
widget a function, `openBarSettings`, which calls `KCM.Options.Open("macrobar")`,
the minimap button's opener with the page's panelKey named (AF-STRIP-CM, the
owner's ruling of 2026-11-19 that a strip's gear opens its display's settings;
from AD-86-CM until then `settings = true` opened the addon's root through
LibKa0s-Core-1.0's `OpenSettings(owner)`). In combat the library refuses the
open in its own words. Its art is the declared `settings` icon, its tooltip its
own (`Open settings`, `Click to open the Macro Bar settings.`), and it widens the
strip by one more mark's frame on each side of the label, as the X does.

**Where the tooltips sit.** All four — the strip's, the help icon's, the
X's and the settings mark's — are **attached above the strip**, centered on
it, 2 px over its top edge, and open below it only when the screen has no room
above (AD-92-CM, LibKa0s#92: the strip is the bar's title bar, a chrome element
under standalone-windows' *Tooltip placement*). The widget places them itself,
through LibKa0s-Tooltip-1.0's `PlaceAttached` on the strip, so a mark places by
its strip and the four share one position, in screen units whatever the bar's
scale. The spec hands it no `tooltipPlace` hook and no descriptor names an owner
or an anchor. An unreadable or secret read places them above the strip's
nearest readable ancestor, the bar, by the same absolute point (WidgetsDragHandleTip
minor 3, LibKa0s v1.108.0, LibKa0s#99), and hides them when nothing up the tree
reads; never the cursor and never a point into the strip. From TP-CM-02 until AD-92-CM the hook was
`MB.PlaceTooltipBeside`, which opened them beside the strip; it is retired.

**A slot's and a flyout entry's tooltips** are body tooltips: they open
**beside the whole bar**, outside its right edge (its left when the right has no
room), their top level with the hovered slot's or entry's top, never at the
cursor and never on the slot's corner. The bar, its drag strip and every open
flyout are one window group (`buildBar` registers it with LibKa0s-Tooltip-1.0's
`SetGroup`), so a tooltip clears an open flyout and the strip too.
`core/MacroDisplay.lua`'s `MD.PlaceBody` places them; see
[Tooltip placement](#tooltip-placement).

## Tooltip placement

standalone-windows' *Tooltip placement* (v2.113.0, adopted by AD-92-CM, LibKa0s#92) binds every
tooltip of a HUD display. The macro bar is this addon's one HUD display, and every tooltip it
places itself goes through `LibKa0s-Tooltip-1.0`: owned at `ANCHOR_NONE`, placed after `Show` so
the tooltip's real size is read, never at the cursor and never at a corner offset. The addon has
no `ANCHOR_CURSOR`, no cursor-following `OnUpdate` and no chart.

- **A slot and a flyout entry: body, beside the bar's window group.** `MD.SetTooltip(owner,
  macroName, MD.PlaceBody)` (the slot's `OnEnter`) and `MD.SetTooltipForID` (a flyout entry's)
  fill the tooltip, show it, then `MD.PlaceBody` (`core/MacroDisplay.lua`) calls the library's
  `PlaceOr` (Tooltip minor 2, adopted by RV124A-CM at the v1.124.0 re-vendor; its body kind is
  `PlaceBeside`): the tooltip's `TOPLEFT` `TIP_GAP` (2 px) right of the group's right edge, else its
  `TOPRIGHT` `TIP_GAP` left of its left edge, its top level with the hovered element's top, clamped
  on screen; the client's comparison tooltips open further out on the same side. The **window
  group** is the bar plus the drag strip and every open flyout: `buildBar` (`modules/MacroBar.lua`)
  registers the bar with `SetGroup`, its companions re-read on each hover (the strip and
  `FO.Built()`'s flyouts, the shown ones only), so a tooltip never covers an open flyout or the
  strip. No side is forced: a slot is in the main window, so it opens right, else left; an open
  flyout is a companion docked to the bar, so an entry's tooltip prefers the flyout's side of the
  bar's center, away from the bar (body rule 1), and goes outside the group's other edge when that
  side has no room. A **Flyout side** Left flyout opens its entries' tooltips left of it, a Right
  one right of it, and a Top or Bottom one on whichever side of the bar's center its slot sits.
  Until the AD-92-CM review fixes every member was forced right (`prefer = "right"`), on the
  mistaken ground that a flyout stays inside the bar's span. With no room on
  either side the library attaches the tooltip above the element; with the element unreadable,
  `PlaceOr` attaches it centered above the element (`BOTTOM` on its `TOP`, `TIP_GAP` up), and
  `MD.PlaceBody` does the same itself only when no minor-2 copy of the library is loaded. After
  placing, `MD.PlaceBody` calls `FollowGrowth`, so a tooltip the client refills after `Show` (an
  uncached item) is placed again at its new size while its slot or entry owns it, and stays on
  screen. Every `OnLeave` that hides `GameTooltip` (the slot, the flyout entry and the four
  Settings canvas rows) goes through `MD.HideTooltip`, the library's `HideFor`: it hides only a
  tooltip its own element owns, so crossing a slot with **Show tooltips** off leaves another
  frame's tooltip up. Until AD-92-CM both owned the tooltip at `ANCHOR_RIGHT`, on the slot's
  corner, over the next slot. `tests/test_macrobar_tooltips.lua` pins it on the kit's fake screen.
- **The drag strip: chrome, attached above, placed by the library.** The strip is the bar's title
  bar, so its tooltip and its `?`, X and settings marks' are chrome tooltips: centered on the
  strip, `TIP_GAP` above it, below only without room above. The spec hands the widget no
  `tooltipPlace` hook, so `LibKa0s-Widgets-1.0`'s DragHandle places them through `PlaceAttached`
  (WidgetsDragHandleTip minor 1); a mark places by its strip, and an unreadable or secret read places
  above the strip's nearest readable ancestor, the bar, by the same absolute point (minor 3, LibKa0s
  v1.108.0, LibKa0s#99), or hides the tooltip when nothing up the tree reads. `MB.PlaceTooltipBeside` (TP-CM-02), which put them
  beside the strip, is retired. `tests/test_macrobar_chrome.lua` pins it.

**Left where they are, and why.** Each is outside what this rule binds, or the library's to place:

| Tooltip | Placed by | Why it stays |
|---|---|---|
| The Macros page's drag icon (`modules/KCMMacroDragIcon.lua`, `MD.SetTooltip` with no placer, `ANCHOR_RIGHT`) | this addon, on the Settings canvas | *What it does not bind*: a Settings canvas page |
| A priority row's item or spell tooltip on the Macros page (`modules/KCMItemRow.lua`, `ANCHOR_RIGHT`) | this addon, on the Settings canvas | *What it does not bind*: a Settings canvas page |
| A slot row's tick on the Macro Bar page's Buttons tab (`settings/MacroBarSlots.lua`, `ANCHOR_RIGHT`) | this addon, on the Settings canvas | *What it does not bind*: a Settings canvas page |
| A stat row's tick on the Stat Priority page (`settings/StatPriority.lua`, `ANCHOR_RIGHT`) | this addon, on the Settings canvas | *What it does not bind*: a Settings canvas page |
| Every other settings row, tab, nav, picker and score-button tooltip (General, Macro Bar, Appearance, Profiles, the Skin tab, the Ka0sMedia_* pickers, AceConfigDialog's) | `LibKa0s-Options-1.0` and Ace3, on the Settings canvas | *What it does not bind*: settings canvas pages are options-ui's, not this rule's |
| The launcher's right-click options menu | the client's menu system | *What it does not bind*: a client-placed tooltip |
| The broker row on a LibDataBroker display | the display (Titan Panel, ChocolateBar, ...) | *What it does not bind*: an LDB display places its own tooltip |
| The minimap button | `LibKa0s-Launcher-1.0`, `PlaceLauncher` | bound (launcher-§7), but the library's code; the addon fills no tooltip (no `onTooltipShow`) |
| The debug console and its Copy window, the perf panel, the skin picker | the library's own windows | bound, but the library's to place (LibKa0s v1.105.0) |
| An action-bar button holding a `KCM_*` macro | the client (`#showtooltip`) | *What it does not bind*: a Blizzard frame |

The `ANCHOR_RIGHT` sites above are a closed list: `tests/test_macrobar_tooltips.lua`'s guard holds
the addon's own files to no cursor or corner anchor, and to `ANCHOR_RIGHT` only on one allowed
line in each of those four files, once: in `core/MacroDisplay.lua`, which also serves the HUD, that
line is `MD.SetTooltip`'s no-placer branch, so a HUD path owning at `ANCHOR_RIGHT` there is caught.

## Defaults & the v2 / v3 / v4 migrations

The bar ships **enabled and unlocked**. The reasoning: a bar nobody sees is a bar
nobody configures, and unlocked means the drag handle is right there to place it
on first login. Switching it off hides the container and stops every refresh
path, and nothing is rebuilt until it's re-enabled, so opting out is cheap.

Upgrading profiles are brought to the same starting point by schema **v2**
(`Database.MigrateMacroBarV2`): it forces `enabled = true` + `locked = false`
once. New installs don't need it — AceDB injects the defaults — but a profile
carrying a partial `macroBar` table from an earlier build of this feature does.
The step is **one-shot per profile**: `RunMigrations` bumps that profile's own
`schemaVersion` past it, so a later deliberate "off" or "locked" is never stomped
on the next login or the next switch back. It is per profile rather than per
account because the step writes the profile, and a profile that has never been
switched to has never been walked — so each existing profile meets this step once,
on its first arrival under the build that introduced the profile-scoped stamp.

Schema **v3** (`Database.MigrateLabelFlagsV3`) converts the label's `labelOutline`
boolean into the canonical `labelFlags` string the font group declares
(`options-ui-§16`) — `true` → `"OUTLINE"`, `false` → `""` — and removes the old
key. A stored value changing shape is a migration and not an edit to a defaults
table: without it the panel would meet a boolean where it expects one of five
strings and the player would lose a setting they had already made, silently.

The step is gated on the **old** key being present, which is the only thing that
marks an unmigrated profile. `labelFlags` cannot be used for that, however
natural it reads: AceDB merges the shipped `"OUTLINE"` into the live profile
before any of this addon's code runs, so it is never absent, and a guard on its
absence retires the boolean without converting it — handing a player who had
unticked the outline the default they had turned off.

Schema **v4** (`Database.MigrateHudSkinV4`) is the skinning rollout's one-time reset (O2): it turns
on `barBorderStyleFromSkin`, `buttonBorderStyleFromSkin` and `labelFontFromSkin` through
`Skin.ResetToSkin`, leaving the stored picks where they were. The companions already default
true, so the step is the record that the reset ran, and the stamp keeps a later deliberate "off"
from being stomped. Under Ka0s Default the bar looks different afterwards: no edge on the bar or
the flyout panel unless the player stored a style, which draws under the skin's None since LibKa0s v1.85.0, a flat 2px edge (1px in every skin since LibKa0s v1.85.0's R3-FIX) in the player's color on every button, and labels and counts in
Ka0s Default's HUD face (Oxanium then, Prototype since LibKa0s v1.82.0) ([schema.md](./schema.md#migrations)).

`macroBar.locked` is still stored here, but the control that writes it is the
General page's **Lock frame** row now, on the Master controls tab
(`options-ui-§15`). Only the tab moved; the path did not, so `/cm bar lock` and
`/cm set macroBar.locked` are unchanged.

## Combat contract

Everything here follows from one rule: **buttons are protected frames.**

| Operation | How it's handled |
|-----------|------------------|
| create slots, anchor them, `Show`/`Hide` them, `SetSize`/`SetPoint` the bar | `MacroBar.Update()` early-outs when `InCombatLockdown()`, sets `pendingUpdate`, and `KCM:OnRegenEnabled` calls `MacroBar.FlushPending()` |
| combat-conditional visibility | `RegisterStateDriver(bar, "visibility", <driver>)` — Blizzard's secure environment performs the toggle, so it works mid-fight, taint-free. The driver string comes from `MacroBarModel.ResolveVisibility(db.profile.visibility, macroBar.combatMode, not macroBar.locked)`, which INTERSECTS the addon-wide General visibility with this bar's own Combat visibility: the bar shows only where both say show, and a pair that can never agree answers `"hide"` outright rather than registering a driver that flickers. An **unlocked** bar is the test mode and shows out of combat whatever the two say (see *The drag handle*); `MB.ApplyLock` re-runs this applier, parked for regen in combat |
| hover fade | `SetAlpha`, unprotected and safe in combat. Faded buttons stay clickable by design. Both the hovered and the faded value are multiplied by the addon-wide `db.profile.alpha`, exactly as `SetScale` is multiplied by `db.profile.scale` (`options-ui-§15`) |
| show / hide fade (FF-2, LibKa0s#98) | every `Show` and `Hide` `MacroBar.Update()` makes goes through `LibKa0s-Widgets-1.0`'s fader (`showBar` / `hideBar`), owner this addon's folder, so it follows the General page's **Window** tab. The bar is stated **secure** to the fader (it parents the SecureAction slots): it fades **in** only, from 0 to its resting alpha (`targetAlpha`: Bar opacity, or Faded opacity off-hover, times Master opacity, read at every fade), and hides at once, so no fade delays a protected state change; in combat the fader refuses both calls and a fade-in under way completes when combat starts. The state driver's own toggles are the secure environment's and never fade; out of combat, `applyVisibility` first applies a driver's out-of-combat half through the fader (`showBar` where it ends `; show`, `hideBar` where it ends `; hide`) before registering it, so an unlock under General *Never*, a login or a settings change under a driver visibility fades in rather than the secure environment showing the bar at once (anti-pattern #134; `docs/test-sim/2026-12-16/` TS-1). The bar is built hidden so the first show fades in too. The flyouts are secure popups their snippet opens and the slots are per-update frames: neither is routed |
| lock / unlock | `EnableMouse` + a texture toggle on the unprotected container — safe in combat |
| drag out to a Blizzard bar | `MacroDisplay.Pickup`, shared with the settings-panel drag icon. `PickupMacro` is **protected**, so it is blocked in combat with a chat notice rather than an `ADDON_ACTION_BLOCKED` error; the drop itself is Blizzard's own taint-free `PlaceAction` flow |
| drag-to-swap | blocked in combat with a chat notice (the relayout that follows anchors protected frames) |

`MacroManager` remains the sole caller of `CreateMacro` / `EditMacro` /
`DeleteMacro`; nothing in the bar writes a macro.

## Config shape

`db.profile.macroBar`, seeded from `KCM.dbDefaults` in
[`defaults/Profile.lua`](../defaults/Profile.lua). AceDB merges the
defaults, so adding the table needed no schema migration.

Every scalar has a matching `KCM.Settings.Schema` row registered by
`settings/MacroBar.lua`, which is what gives each one both a widget on the page
and a `/cm get|set macroBar.<field>` path. `enum`s are `type = "string"` rows
with a `values` list; `Helpers.ValidateSchemaValue` rejects anything outside it,
so the dropdown and the CLI can't write a value the renderer can't display. The
two border-style rows and the label-font row declare no `values` of their own at
all: they are composed rows, and since the v1.26.0 re-vendor the composer's own
`O.LSMValues(kind)` closure is what they carry. It is a **function** for the same
reason it always had to be — the list is re-queried at click time, because another
addon can register a border after our schema is declared — and it answers a
self-keyed map rather than the ordered array the hand-written rows here declare,
which is why `Helpers.EnumValues` normalizes both shapes before the validator
counts them. Until v1.26.0 all three rows overrode `values` locally, because the
composer's list came back empty (LibKa0s issue #15).

`macroBar.perRow` has THREE copies of "the managed category count," and all
three once went stale together (13 → 15) when two categories were added: the
`dbDefaults` default (`defaults/Profile.lua`), the settings-page slider `max`
(`settings/MacroBar.lua`), and `core/MacroBarLayout.lua`'s own internal
`perRow` fallback inside `normalize()`, used only when `Grid`/`Dimensions` is
called with no `perRow` in `cfg` at all. Two are derived from
`#KCM.Categories.LIST` now: the default, since the WoW Forever port moved
`defaults/Profile.lua` to load right after `defaults/Categories.lua` (it builds
the buckets and the slot order from `BY_KEY` too), and the slider `max`, because
`settings/` loads after `defaults/`. The layout fallback stays a literal (16) on
purpose, since `normalize()` is a hot pure-math path and the fallback only
ever fires when a caller omits `perRow` entirely. All three are pinned
together by "macrobar defaults: perRow tracks the number of managed
categories" in `tests/test_macrobar.lua`, which fails if any one drifts from
`#KCM.Categories.LIST` — the layout fallback is observed indirectly, via
`Grid`'s reported column count, since `normalize` itself isn't exported.

Two fields are not scalars. Each is a whole-value schema row (`architecture-§5`),
written whole through the schema helper, and the Buttons tab draws both as one
draggable list rather than through the row engine: shown slots first with a drag
handle, a rule, then the hidden ones dimmed and handle-less
([settings-panel.md](./settings-panel.md)):

* `order` — the slot order (type `order`). It is changed by dragging a row on the
  Buttons tab, which is a SPLICE within the shown group, written with the hidden
  slots after it. It is also changed by dropping one slot onto another on the bar
  itself: `MacroBar.SwapSlots` swaps a copy with `MacroBarModel.Swap` and writes
  it through the helper, whose `apply` re-applies the bar. It is restored to the
  default by the Macro Bar page's order reset (`settings/MacroBar.lua`) and its
  Defaults button (`doResetPage`, which writes every page row through the schema
  helper's batch form and leaves `locked` alone). The row's validator normalizes
  every write over the shipped categories. `MacroBarModel.Order()` repairs a saved
  order on read, without writing it back: unknown keys dropped, newly-shipped
  categories appended. `/cm set macroBar.order DRINK,FOOD` names the leading
  slots, and every other slot follows. The default is the cosmetic tab order of the Macros page, `KCM.Settings.macroOrder`,
  duplicated as a literal in `dbDefaults` because `Panel.lua` loads much later —
  `tests/test_macrobar.lua` guards the two against drift.
* `shown` — a flag map (type `map`), written by the Buttons tab's tick and by
  `/cm set macroBar.shown FOOD=off`. The tick also moves the slot, to the top of
  the hidden group or the end of the shown one, so it writes `shown` and then
  `order` as one batch: `[catKey] = false` hides a slot. **Unset means visible**, so a
  category shipped after a profile was written appears rather than vanishing.

## Refresh paths

| Trigger | Path |
|---------|------|
| macro bodies rewritten | pipeline publishes `MSG.MACROBAR_REFRESH`; the bar owns the only receiver and repaints icons + counts |
| profile switched, copied or reset | the profile handler publishes `MSG.PROFILE_CHANGED` after its resync; the bar's receiver runs `Update()`, the whole re-apply, because every `macroBar` field is different at once. A repaint alone left the outgoing profile's anchor, grid, order and shown set on screen until `/reload` ([profiles.md](./profiles.md)) |
| a cooldown starts | `SPELL_UPDATE_COOLDOWN` / `BAG_UPDATE_COOLDOWN` → `KCM:OnCooldownUpdate` → `MacroBar.RefreshCooldowns()`. The swipe animates itself once set, so there is no `OnUpdate` loop. In combat the spell cooldown API goes secret, so the setter is `SetCooldownFromDurationObject` via `MacroBarButton.ApplyCooldown` — see [midnight-quirks.md](./midnight-quirks.md#secret-values) |
| a setting changes | the schema row's `apply` → `MacroBar.Update()` (idempotent, self-deferring) |
| the skin changes (a pick, the Scope, an override, a profile event) | `KCM.Skin.OnLooksChanged` → `MacroBar.Update()` on a bar that is already built, held to `PLAYER_REGEN_ENABLED` in combat like any other restyle |
| login / reload | `KCM:OnPlayerEnteringWorld` → `MacroBar.Update()`, a no-op while disabled |

The only `OnUpdate` in the feature is the hover-fade poll, registered solely
while **Fade unless hovered** is on and throttled to 0.1s. It uses
`IsMouseOver()` rather than an `OnEnter`/`OnLeave` pair so hovering a *slot*
counts as hovering the bar. While the library's fader ramps the bar in after a
show, the poll and `applyAlpha` write nothing (`fading`), and the fader ends the
ramp at the same `targetAlpha` they would have written. The fader's own driver
is the library's one frame, armed only while a fade runs.

## Deliberately not built

Tracked as GitHub issues rather than half-implemented:

* [#7](https://github.com/tusharsaxena/ConsumableMaster/issues/7) — per-slot keybindings,
* [#8](https://github.com/tusharsaxena/ConsumableMaster/issues/8) — configurable cooldown numbers and desaturation (currently stock Blizzard;
  the stack count's size and place are settings since the 2026-12-30 settings review, D-1),
* [#9](https://github.com/tusharsaxena/ConsumableMaster/issues/9) — hiding a slot whose category has no current pick. Fading its
  icon is a setting (*Empty button opacity*, the 2026-12-30 settings review, D-2); hiding it changes the
  bar's layout, which combat forbids.

Flyout entries have no styling of their own beyond size, spacing and padding —
everything else is inherited from the button-appearance block, deliberately, so
the two surfaces can't drift apart.
