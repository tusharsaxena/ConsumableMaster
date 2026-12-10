# MacroManager

The only module that calls Blizzard's protected macro APIs (`CreateMacro` / `EditMacro`). Everything else stays pure so the pipeline can run in combat without taint risk.

## Public surface

```lua
KCM.MacroManager.SetMacro(macroName, id, catKey)         -> "created" | "edited" | "unchanged" | "deferred" | "error"
KCM.MacroManager.SetCompositeMacro(cat, scoreCache)      -> same result codes
KCM.MacroManager.SetWeaponEnchantMacro(cat, mhPick, ohPick) -> same result codes  -- per-hand (perHand categories)
KCM.MacroManager.FlushPending()                          -> applied:int    -- on PLAYER_REGEN_ENABLED
KCM.MacroManager.BuildBody(catKey, id)                   -> string         -- pure helper
KCM.MacroManager.BuildCompositeBody(cat, pickFor)        -> string|nil     -- pure helper, exposed for /cm dump pick
KCM.MacroManager.CompositeDisplayPick(cat, inCombat, pickFor) -> id|nil   -- the step #showtooltip shows, for the bar tooltip
KCM.MacroManager.CompositeConfig(cat)                    -> enabled, orderIn, orderOut | nil  -- the composite config rule; nil with no saved bucket. Selector's flyout list walks it too
KCM.MacroManager.EmptyIcon()                             -> fileID         -- the empty-state icon: profile.emptyMacroIcon, else KCM.EMPTY_ICON (IC-CM)
KCM.MacroManager.IsFileId(v)                             -> bool           -- a plain positive integer FileDataID; the Empty macro icon row's validate asks it
KCM.MacroManager.InvalidateState()                       -- clears macroState + pendingUpdates + oversize warnings + give-up record + stale marks
KCM.MacroManager.MarkAllStale()                          -- owes every stored macro one write past the early-out; keeps the fingerprints
KCM.MacroManager.PendingSnapshot()                       -> { {name, catKey, itemID, attempts, composite, bytes}, ... }  -- read-only copy, sorted by name
KCM.MacroManager.WriteTracking()                         -> { oversized = {catKey, ...}, gaveUp = { {name, attempts}, ... } }  -- read-only copies
```

`PendingSnapshot` and `WriteTracking` are read-only accessors for the diagnostics report (debug-logging-§14). The combat queue, the oversized-warning gate and the give-up record are file-local, so the report reads fresh sorted copies of them and can never change the write path. A queued body is reported by its size in bytes, not its text.

## Body builders

### Single-pick body

| Pick kind | Body |
|-----------|------|
| Item (positive id) | `#showtooltip\n/use item:<id>` |
| Spell (negative id) | `#showtooltip\n/cast <Spell Name>` |
| `nil` (ownership miss) | category's `emptyText`, no `#showtooltip` |

The `item:<id>` form lets `/use` fire even if the item name is localized differently on the client. `/cast` requires the localized spell name (English here); `spellNameFor(spellID)` walks `C_Spell.GetSpellName` → `C_Spell.GetSpellInfo` → legacy `GetSpellInfo` for resilience.

### Empty-state body

Uses `/run print('|cff00ffff[CM]|r no <category> in bags')` — a `/run` line so clicking the macro still does *something* (a chat message) when the player has no qualifying item, rather than silently failing.

**Why no `#showtooltip` here:** with `#showtooltip` present and the stored icon set to `?` (`DYNAMIC_ICON`, used for active macros), WoW tries to resolve the icon from the first `/use` or `/cast` — but the empty body is a plain `/run` line, so the action bar would fall back to the `?` icon instead of the cooking-pot fallback. Dropping `#showtooltip` pairs with `iconFor(nil)` → `DEFAULT_ICON` so the cooking pot renders for empties.

## Per-hand weapon-enchant body

`SetWeaponEnchantMacro(cat, mhPick, ohPick)` handles `perHand` categories (today only `WPN_ENCH`). The picks arrive already affinity-filtered from `Selector.PickBestForSlot(catKey, 16 | 17, scoreCache)` — MacroManager does no filtering of its own.

Body shape (`buildWeaponEnchantBody`, exposed as `M._buildWeaponEnchantBody` for tests):

```
#showtooltip
/use item:<mhPick>
/use 16
/use item:<ohPick>
/use 17
```

Each hand contributes an **application pair** — `/use item:<id>` puts the enhancement on the cursor, `/use <slot>` applies it to that weapon. A hand with a nil pick (no weapon equipped, or nothing owned whose `tt.weaponAffinity` matches that weapon's type — note a ranged weapon matches oils, not stones) contributes **no lines at all**; it is never given the other hand's pick.

- Both picks nil → `buildWeaponEnchantBody` returns nil and the caller falls through to `buildEmptyBody(cat)` with `iconItemID = nil`, so the empty icon (`M.EmptyIcon()`: the profile's **Empty macro icon**, else `KCM.EMPTY_ICON`, Retail's cooking pot or Forever's note) renders.
- Otherwise the stored icon follows `mhPick or ohPick`, so the bar shows the main-hand enhancement when there is one.

Dual-wielding a bladed and a blunt weapon legitimately yields two *different* enhancements (whetstone + weightstone) in one body. Both pairs are unconditional — there are no `[combat]` conditionals here, unlike the composites.

WoW Forever's **POISON** writes the same body through the same function (issue #47), reused rather than forked: `KCM.Poison.PickForHand(16 | 17)` hands it each hand's pick, chosen by the hand's poison family instead of by weapon affinity (`modules/Poison.lua`).

## Retail's poison body

`SetPoisonMacro(cat, pick, idle)` writes Retail's POISON macro. `pick` is the poison spell `KCM.Poison.NextCast()` chose — the first wanted poison whose buff is missing — and goes through `SetMacro`, so the body is an ordinary spell pick (`#showtooltip` + `/cast <Poison>`). With no pick, `idle = true` (every wanted poison is up) writes the category's `idleText` (`[CM] all poisons applied`), and `idle = false` (the character knows none, as any non-rogue) its `emptyText`. Both no-pick bodies are `/run` lines with the empty-state icon.

In combat the poison recompute reads no aura. `Pipeline.Recompute` defers an in-combat pass to regen (PF-CM-01), so a forced rewrite (`MarkAllStale`) is rewritten in the regen pass with the others; the recompute's re-say of the last answer it built only guards a direct in-combat call, and before any answer it leaves the macro alone. A poison that fell off mid-fight is caught by `OnRegenEnabled`, which asks `KCM.Poison.AuraChanged()` and requests one pass when the next cast moved.

## Composite body assembly

`SetCompositeMacro` resolves picks via `Selector.PickBestForCategory(refKey, nil, scoreCache)` for each enabled sub-cat in the configured order. The body has two halves:

### In-combat half

Every enabled in-combat sub-cat with a resolvable pick is folded into one `/castsequence` line:

```
/castsequence [combat] reset=combat <token>, <token>, ...
```

Tokens: items become `item:<id>`; spells use the localized spell name. `/castsequence` walks the list across clicks and rewinds to step 1 when the player leaves combat (`reset=combat`).

### Out-of-combat half

One `/use [nocombat]` (or `/cast [nocombat]`) line per enabled out-of-combat sub-cat with a resolvable pick:

```
/use [nocombat] item:<id>
/cast [nocombat] <Spell Name>
```

Multiple lines act as a fallback chain: `#showtooltip` resolves to the first usable line; subsequent lines no-op against the GCD if a higher-priority line already fired.

### Empty-step handling

Sub-categories with no current pick (item not in bags, spell not learned) are dropped from the body so `/castsequence` doesn't jam on an unusable token.

### Asymmetric-empty fallback

If exactly one combat-state side ends up empty but the other has picks, an extra `/run` line emits a chat-print fallback for the empty side:

```
/run if not InCombatLockdown() then print("|cff00ffff[CM]|r no AIO Health option out of combat") end
```

The Lua-conditional gate is necessary because `/run` doesn't accept `[combat]` / `[nocombat]` macro conditionals — those are evaluated by the secure-macro parser, which only attaches them to `/use` / `/cast` / `/castsequence` / `/click` / `/target` / etc.

If both sides end up empty, the body falls through to `buildEmptyBody` and the empty icon (`M.EmptyIcon()`) renders.

## Action-bar icon convention

Two stored-icon constants in `modules/MacroManager.lua`, and one reader over the profile:

```lua
local DEFAULT_ICON = KCM.EMPTY_ICON   -- per client: 7704166 cooking pot (Retail), 134328 inv_misc_note_02 (Forever)
local DYNAMIC_ICON = 134400    -- the `?` fileID
function M.EmptyIcon()         -- profile.emptyMacroIcon when it is a plain FileDataID, else DEFAULT_ICON
```

`iconFor(itemID)` returns `DYNAMIC_ICON` when the body is active (`itemID ~= nil`) and `M.EmptyIcon()` when the body is empty. `M.EmptyIcon()` reads `emptyMacroIcon`, the **Empty macro icon** row every Macros tab draws (`O.IconChooser` with `fileIdOnly`, IC-CM, LibKa0s v1.124.0; [schema.md](./schema.md), [settings-panel.md](./settings-panel.md)). Anything that is not a plain FileDataID (a path a hand-edited SavedVariables left, a zero) reads as `DEFAULT_ICON`. It is the key's only reader: the composite's empty sentinel (`resolveIcon`) and `MacroDisplay.Texture`'s last fallback go through it, and an active body never stores it.

### The `?` sentinel rule

WoW (and action-bar addons that render via `GetActionTexture` — ElvUI, Bartender, etc.) only let `#showtooltip` drive the action-bar button's icon when the macro's stored icon is the `?` file (fileID `134400`). Any other stored icon overrides `#showtooltip` on the action bar.

So:

- **Active body** stores `DYNAMIC_ICON`. Body keeps `#showtooltip` and either `/use item:N` or `/cast <Spell>`. Action bar adopts the picked item's / spell's icon.
- **Empty body** stores `M.EmptyIcon()`: the player's chosen icon, or by default `DEFAULT_ICON` (Retail's cooking pot, Forever's note: `KCM.EMPTY_ICON`, picked once per client in `core/Compat.lua`, because the Forever client has no file 7704166 and drew the missing-texture fill). Body has no `#showtooltip`. The static icon renders directly.

**Never store the empty icon on an active body** — you'll see the cooking pot (or the chosen icon) on the action bar instead of the picked flask.

The Options panel's `KCMMacroDragIcon` widget is exempt — it resolves to `GetItemIcon(lastItemID)` / `C_Spell.GetSpellTexture(spellID)` directly, since the `?` sentinel looks meaningless on a static UI widget.

## Internal flow per call

```
SetMacro(name, id, catKey):
    body = BuildBody(catKey, id)
    if #body > 255:
        body = empty-state stub
        emit one-shot oversize warning to chat + [Macro]-tagged KCM.Debug(...)
        effectiveItemID = nil       -- so iconFor returns M.EmptyIcon()
    icon = iconFor(effectiveItemID)
    state   = macroState[name]
    pending = pendingUpdates[name]
    if not stale[name] and state.lastBody == body and state.lastIcon == icon and liveBody(name) == body and (pending == nil or pending.body == body):
        clear pendingUpdates[name] if redundant
        return "unchanged"
    if InCombatLockdown():
        pendingUpdates[name] = { body, itemID = effectiveItemID, catKey, attempts = pending.attempts or 0 }
        return "deferred"
    result = doEdit(name, icon, body, catKey)   -- CreateMacro if new, else EditMacro
    persist macroState[name] = { lastItemID = id, lastBody = body, lastIcon = icon, lastCat = catKey }
    pendingUpdates[name] = nil
    stale[name] = nil
    return result
```

**The fingerprint is a cache, and the live macro is the truth.** `macroState` records this profile's own last write, but `KCM_*` macros are account-wide: another character on a different profile may have written its own body to the same macro since, or the player may have deleted it. So before the "unchanged" early-out, `alreadyApplied` re-reads the live body through `liveBody(macroName)` (`GetMacroIndexByName` then the third return of `GetMacroInfo`, both unprotected reads that are safe in combat) and trusts the fingerprint only when the live body still equals it. A missing macro or a different live body falls through to the ordinary path: queued in combat, otherwise written by `doEdit`, which creates a missing macro, and the fingerprint stored again. The live icon is not compared, because `GetMacroInfo` returns a texture rather than the stored icon key. This is what makes "each character rewrites on arrival" ([scope.md](./scope.md)) and the README's profile answer true (CM-R-01).

`SetCompositeMacro` **is** that ladder — it builds its body from `buildCompositeBody(cat, pickFor)` instead of `BuildBody` and then calls `commitMacro` (F-006). It used to re-implement all five steps inline, and the two copies had drifted in the oversize wording, the icon decision and the pending-entry shape. `commitMacro`'s `opts` carries the whole of the remaining difference:

| opt | why a composite needs it |
|---|---|
| `cat` | the empty-state body, and the field `FlushPending` dispatches on. A single-category write leaves it nil, which **is** the distinction `FlushPending` reads. |
| `active` | whether the body is the built one rather than the empty-state one; feeds `resolveIcon`, and is forced false when the oversize fallback swaps the body. |
| `resolveIcon` | a composite's icon is a sentinel chosen by whether the body is active, not by an item, so it cannot come from `iconFor`. |
| `oversizeDebugFmt` / `oversizeSay` | the two oversize wordings, which differ only in the noun. A deferral has no wording of its own: no line is written per queued macro, and `M.TraceHeld` reports the queue once per change after the pass ([debug.md](./debug.md#coverage)). |

`SetCompositeMacro` passes `iconItemID = nil`, which is what makes the stored `lastItemID` and the deferred entry's `itemID` come out nil. With no stored pick, the macro bar's tooltip used to fall back to the raw body text. `core/MacroDisplay.lua` now asks `CompositeDisplayPick(cat, inCombat)` instead. That walks the same `compositeConfig` and drops the same unresolvable picks as the builders, and answers the head of the `/castsequence` in combat or the first `[nocombat]` line out of it. That is step 1 either way, because the client's position in the sequence can't be read from Lua.

## Combat deferral

`pendingUpdates[macroName] = { body, itemID, catKey, attempts }` for single picks; `{ body, itemID=nil, catKey, cat, attempts }` for composites.

**Last write wins.** If the body changes again before `PLAYER_REGEN_ENABLED`, only the final version is applied — that's the documented goal of coalescing bag flurries into a single macro write. The `attempts` counter is preserved across re-queues during a single combat window so a bad `EditMacro` doesn't reset its retry counter on every new pipeline run before regen fires.

## Flush retry

`FlushPending` runs on `PLAYER_REGEN_ENABLED`:

```
FlushPending():
    for name, entry in pairs(pendingUpdates):
        if entry.cat and entry.cat.composite:
            ok, result = pcall(SetCompositeMacro, entry.cat, nil)
        else:
            ok, result = pcall(commitMacro, name, entry.body, entry.itemID, entry.catKey)
        if ok and result not in {"error", "deferred"}:
            applied += 1
        elif result == "deferred":
            still[name] = entry            -- combat re-entered; preserve as-is
        else:
            entry.attempts += 1
            if entry.attempts >= 3:
                print one-time chat warning "[CM] gave up on <name>"
            else:
                still[name] = entry
    pendingUpdates = still
    return applied, count(still)       -- [Event] PLAYER_REGEN_ENABLED … flushed=<applied> held=<still>
```

A single-category entry **replays the body it queued** through `commitMacro`, the one write tail; it is not rebuilt through `SetMacro`. `SetMacro` only knows the single-item shape, so a rebuild turned a deferred per-hand `KCM_WPN_ENCH` body (two `/use item` + `/use 16` / `/use 17` pairs) into one `/use item` line (ConsumableMaster-R-01). The queued `itemID` is the post-oversize icon item, so a replayed empty-state body carries a nil icon item exactly as the live write would. A composite is re-run through `SetCompositeMacro`, which re-reads its picks.

Bounded to **3 attempts** before giving up, with a one-time chat notice. The give-up is also recorded (macro name and attempts) for `WriteTracking`, until `InvalidateState` clears it. Prevents an infinite re-queue loop across regen cycles when something — usually a Blizzard bug or another addon tainting the macro APIs — persistently rejects the write.

## Edge cases and error handling

| Edge case | Handling |
|-----------|----------|
| Macro pool full (120 account-wide already exist) | `CreateMacro` returns 0; `doEdit` returns `"error"` with `"account macro quota full (120)"`. Existing `KCM_*` macros continue. |
| `EditMacro` returns 0 | `doEdit` returns `"error"`. `FlushPending` increments `attempts`; bounded retry (3) before give-up. |
| User adds a non-existent ID | The Add-by-ID line's resolver (`resolveAddByID` in `settings/CategoryAddByID.lua`) refuses it (item: `C_Item.GetItemInfoInstant`; spell: `C_Spell.GetSpellName`) and the line's status says so; `Selector.AddItem` is never called with an invalid id. |
| Item classifies into no category | Allowed — user knows best. Enters candidate set with score=0 from `Ranker`; sorted last. |
| Spec-aware category without a current spec | `GetEffectivePriority` returns `{}`; `PickBestForCategory` returns nil; empty-state body written. No-op edge. |
| Tooltip never loads | `TooltipCache.Get` returns the `pending=true` marker; Ranker scores 0 until `GET_ITEM_INFO_RECEIVED` fires the retry. |
| Body > 255 bytes | Falls back to empty-state stub; emits one-shot chat warning + a `[Macro]`-tagged `KCM.Debug(...)` line naming the category. Silent truncation is gone — it corrupted `/use` lines in v1.0.x. |
| Spell name unresolvable | `buildActiveBody` writes `"#showtooltip\n/run print('|cff00ffff[CM]|r spell %d name unavailable')"`. `PLAYER_SPECIALIZATION_CHANGED` / `BAG_UPDATE_DELAYED` / `GET_ITEM_INFO_RECEIVED` / `LEARNED_SPELL_IN_SKILL_LINE` will retrigger recompute when state changes. |
| Locked items in bags (mailing / splitting / equipping) | `BagScanner.Scan` counts them — lock is transient ownership, not absence. Macro does not flap. |
| Drag-icon tooltip for spell pick | `KCMMacroDragIcon` reads `macroState.lastItemID` and forks on `KCM.ID.IsSpell` to call `SetSpellByID` vs `SetItemByID`. |
| User renames a `KCM_*` macro | Next recompute can't find the name; addon creates a fresh one in a free account-wide slot. The renamed macro is left alone — the addon never deletes. |
| `/cm resync` during combat | Prints a notice that macro writes are deferred until regen; the rescan + recompute still run (pure modules are combat-safe). |

## InvalidateState — `/cm rewritemacros`

Clears `macroState` + `pendingUpdates` + the oversized-warning gate. The next pipeline run re-issues every macro unconditionally because the early-out fingerprints are gone. Used by `/cm rewritemacros` (and the Force rewrite macros button in General settings) when an action-bar icon looks stale and you want a fresh `EditMacro` call even though the body hasn't changed.

The profile handler calls it too, on every profile **switch** and **copy** (`KCM.RegisterProfileCallbacks`, `core/ConsumableMaster.lua`). `macroState` is per profile while the macros are account-wide, so an incoming profile's fingerprint can match the body that profile would write while the live macro holds the outgoing profile's. Trusting it would skip the write. See [profiles.md](./profiles.md#why-the-fingerprints-are-forgotten).

## MarkAllStale — a restriction lifting

Flags every macro in `macroState` as stale. `commitMacro` skips its "unchanged" early-out for a stale macro and clears the flag when the write lands, so the next pipeline pass issues one `EditMacro` per macro even when the body is identical. It is called from `KCM:OnRestrictionChanged` (`core/ConsumableMaster.lua`) when a non-combat addon restriction lifts (an encounter, a key or a match ending), followed by a recompute.

The reason is the icon: after a `/reload` or relog mid-key the action bar drew every `KCM_*` macro's `#showtooltip` icon blank, and every later pass found the body unchanged and wrote nothing, so the icons stayed blank until the next `/reload`. Only a write makes the client re-resolve the icon. Unlike `InvalidateState` it keeps the fingerprints, the combat queue and the once-per-session warnings, so the macro bar keeps drawing its picks while a combat-deferred write waits. The stale marks live only in memory; `InvalidateState` clears them too.
