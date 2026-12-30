# Pipeline

The recompute path: how events become macro writes. Coalescing, the per-pass score cache, combat deferral, and the events that drive the whole thing.

## Pull-based, frame-coalesced

```
event ──▶ bus:SendMessage(KCM.MSG.RECOMPUTE, reason)
            │  the pipeline owns the only subscriber; it forwards to ↓
            ▼
          RequestRecompute(reason)
            │  sets _recomputePending, schedules KCM.After(0, ...)
            │  multiple events in the same frame collapse to one run
            ▼
          Recompute(reason)
            │  enabled = not KCM.IsStoodDown()      -- the LATCH, not the raw
            │                                       -- flag: the perf hold gates
            │                                       -- the write pass too. While
            │                                       -- DISABLED nothing gets this
            │                                       -- far -- the bus subscription
            │                                       -- that carries RECOMPUTE is
            │                                       -- unregistered.
            │  if enabled:
            │      scoreCache = { fields = {} }          -- fresh per pass
            │      for each cat in Categories.LIST:
            │          pcall(RecomputeOne, cat.key, scoreCache, reason)
            │             if cat.composite:
            │                 MacroManager.SetCompositeMacro(cat, scoreCache)
            │                 (resolves each enabled ref via
            │                  Selector.PickBestForCategory under the hood)
            │             elseif cat.perHand:
            │                 mh = Selector.PickBestForSlot(cat.key, 16, scoreCache)
            │                 oh = Selector.PickBestForSlot(cat.key, 17, scoreCache)
            │                 MacroManager.SetWeaponEnchantMacro(cat, mh, oh)
            │                 (each hand filtered to entries whose
            │                  tt.weaponAffinity matches WeaponSlots.SlotAffinity;
            │                  a slot answering "other" -- a bow, gun or wand --
            │                  takes "any" oils and neither stone, and only a nil
            │                  answer means there is no weapon to enhance)
            │             else:
            │                 pick = Selector.PickBestForCategory(cat.key, nil, scoreCache)
            │                 MacroManager.SetMacro(cat.macroName, pick, cat.key)
            │  else:
            │      KCM.Debug("Calc", "skipped writes (disabled): reason=%s", reason)
            │                                                -- macros keep last-written body
            │  bus:SendMessage(KCM.MSG.PANEL_REFRESH)    -- always: panel rebuild
            │                                            -- (options receiver debounces).
            │                                            -- No recompute runs while the
            │                                            -- addon is stood down: there a
            │                                            -- [Loading] row hydrates itself
            │                                            -- (KCM.HydrateItem, one-shot
            │                                            -- LoadItem per id, #40)
            ▼
          per-category:
              Selector.GetEffectivePriority(catKey, specKey, scoreCache)
                  candidates = BuildCandidateSet(catKey)                    -- pure
                  sorted     = Ranker.SortCandidates(cat, cands, ctx, cache) -- pure
                  final      = mergePins(sorted, bucket.pins)               -- pure
              walk final, return first id BagScanner.HasItem says you own
              (items) or IsPlayerSpell confirms (spell sentinels)
```

## Coalescing — `RequestRecompute`

Event handlers don't call the pipeline directly — they publish `KCM.MSG.RECOMPUTE` onto `KCM.bus`. The pipeline owns the single subscriber (on its own `NewBusTarget()`) and forwards to `RequestRecompute`. Defined in `core/ConsumableMaster.lua` (`KCM.Pipeline.RequestRecompute`):

```lua
function P.RequestRecompute(reason)
    KCM._recomputePending = true
    KCM._recomputeReason  = reason or KCM._recomputeReason or "unknown"
    if KCM._recomputeScheduled then return end
    KCM._recomputeScheduled = true
    KCM.After(0, function()
        KCM._recomputeScheduled = false
        if KCM._recomputePending then
            local r = KCM._recomputeReason
            KCM._recomputePending = false
            KCM._recomputeReason  = nil
            P.Recompute(r)
        end
    end, function() KCM._recomputeScheduled = false end)
end
```

`KCM.After(0, ...)` (`core/Namespace.lua`, a `C_Timer.NewTimer` whose handle a stand-down cancels; the third argument clears the scheduled flag when it does) defers to end-of-frame, which collapses a flurry of events (e.g. multiple `BAG_UPDATE_DELAYED` during loot) into a single pipeline run. Event handlers publish `KCM.MSG.RECOMPUTE` (which lands in `RequestRecompute`), never `Recompute` directly — except the rare direct paths (the profile-callback resync that follows a switch, copy or reset, `/cm resync`, `/cm rewritemacros`) where the write should land this tick.

## Per-category isolation — `pcall`

```lua
for _, cat in ipairs(KCM.Categories.LIST) do
    local ok, err = pcall(P.RecomputeOne, cat.key, scoreCache, reason)
    if not ok and KCM.State and KCM.State.debug then
        KCM.Debug("Macro", "%s recompute failed: %s", cat.key, tostring(err))
    end
end
```

A bad scorer in one category can no longer break the other fifteen macros. The `pcall` cost is negligible (16 per recompute — one per `Categories.LIST` row — and recompute fires at most once per frame).

## Score cache — H-4

`scoreCache` is a single Lua table created at the top of `Pipeline.Recompute` and threaded through `RecomputeOne` → `PickBestForCategory` → `SortCandidates` → `Score`. It memoizes:

- `scoreCache.fields[id]` — the `KCM.Compat.GetItemInfo` (quality, item level) + `TooltipCache.Get` lookup. Shared across categories so an item appearing in multiple candidate sets isn't re-parsed.
- `scoreCache[catKey][id]` — the per-category score. Spell entries short-circuit and don't populate this; item scores are full Ranker output.

The same `scoreCache` is also handed to `MacroManager.SetCompositeMacro`, which calls `Selector.PickBestForCategory(refKey, nil, scoreCache)` for each enabled sub-cat. Items that appear in both a single-pick category's macro write and a composite's reference resolution share the cache hit.

### Lifetime

- Created at the top of `Pipeline.Recompute`.
- Discarded when `Pipeline.Recompute` returns.
- **The macro bar's flyout rebuild** keeps a pass of its own: an out-of-combat `MacroBar.Refresh` builds one `{ fields = {} }` and shares it across every shown slot's `MacroBarFlyout.Apply` → `Candidates` → `Selector.ListAvailable`, discarded when the refresh returns ([macro-bar.md](./macro-bar.md#the-flyout)).
- **Panel-only renders** (Options panel building rows, `/cm dump pick`) pass `nil` and fall back to direct computation. Ranker tolerates a nil cache. This preserves the live-data view — panel rows always reflect current state, never a stale snapshot.

### Why one pass, not persistent

Tooltip / bag / spec state can shift between events. A persistent cache would serve stale picks. The per-pass cache is just enough to deduplicate work *within one recompute*.

## Events

Declared in `KCM.EVENTS` and wired in `OnEnable` (`core/ConsumableMaster.lua`), nineteen pairs in all. Four carry a `clients` field and are gated at registration (`KCM.ClientEvents`, clients-§4): `TRAIT_CONFIG_UPDATED` → `OnTalentsChanged` is `{ "retail" }`, and the three talent events behind `OnTalentTreeChanged` are `{ "forever" }`, so Retail registers sixteen and WoW Forever eighteen. The recompute-driving handlers publish `KCM.MSG.RECOMPUTE` onto the bus rather than calling the pipeline directly — the pipeline's own subscriber turns that into `RequestRecompute` (shown below as the effect):

| Event | Handler | What it does |
|-------|---------|--------------|
| `PLAYER_ENTERING_WORLD` | `OnPlayerEnteringWorld` | Run `discoverAndSweep` (published as `Pipeline.DiscoverAndSweep`): `runAutoDiscovery`, then `Selector.SweepStaleDiscovered(time())`. Then publish `RECOMPUTE` → `RequestRecompute`. Sweep runs after discovery so bumped timestamps are seen, and before recompute so the cleaned-up set feeds the first pick. Finally `MacroBar.Update()`, which builds / re-shows the macro bar (a no-op if the user switched it off). |
| `BAG_UPDATE_DELAYED` | `OnBagUpdateDelayed` | `runAutoDiscovery` + publish `RECOMPUTE`. |
| `PLAYER_SPECIALIZATION_CHANGED` | `OnSpecChanged` | Player only: a groupmate's respec (any `unit` other than `"player"`; a nil unit passes) is ignored. `runAutoDiscovery("spec_changed")` first, because discovery is filed per spec and the new spec's buckets have not seen what is already in bags; then publish `RECOMPUTE`, plus `SPEC_CHANGED` so the Stat Priority page retracks. |
| `PLAYER_REGEN_ENABLED` | `OnRegenEnabled` | `MacroManager.FlushPending()` — applies queued combat-deferred writes — then, on WoW Forever, replay a talent event the fight held (`OnTalentTreeChanged`, CM-51), then publish one `RECOMPUTE` for the pass a fight deferred (`"regen_deferred:<reasons>"`, PF-CM-01) and, when `KCM.Poison.AuraChanged()` says Retail's poison macro's next cast moved while its auras could not be read, for that too (`"regen_poison"`, appended to the same reason when both); then `MacroBar.FlushPending()`, which applies any macro-bar build / relayout / restyle deferred because slots are protected frames. A settings-category registration parked in combat is not replayed here: `LibKa0s-Options-1.0` parks and replays it on its own frame, whatever the stand-down state. |
| `PLAYER_REGEN_DISABLED` | `OnRegenDisabled` | `MacroBar.RefreshEmpty(true)`: the bar's empty buttons are asked again, for an AIO macro whose in-combat half has nothing (*Empty button opacity*, settings review 2026-12-30, D-2). It writes an icon texture's opacity and nothing else, and nothing at all at 100%. The way back is `OnRegenEnabled`'s replay, with `false`. |
| `GET_ITEM_INFO_RECEIVED` | `OnItemInfoReceived` | `TooltipCache.Invalidate(id)`, then the seed probe's re-capture hook (`KCM.SeedProbe.OnItemInfoReceived`, which queues the id only when a probe is waiting on it), then split: bag items → `discoverOne` + publish `RECOMPUTE`; non-bag items → publish `PANEL_REFRESH` only (which the options layer debounces into a rebuild). See [GIIR bag/non-bag split](#giir-bagnon-bag-split). |
| `LEARNED_SPELL_IN_SKILL_LINE` | `OnLearnedSpell` | Publish `RECOMPUTE` (`"learned_spell"`). Closes the window where `spellNameFor()` returned nil because the spell book hadn't hydrated yet, but the spell becomes known later in the same session without a spec change or bag event. |
| `PLAYER_EQUIPMENT_CHANGED` | `OnEquipmentChanged` | Ignored except for slot 16 (main hand) / 17 (off hand); on a main-hand or off-hand swap, publish `RECOMPUTE` (`"equip"`) so `KCM_WPN_ENCH` re-derives each hand's weapon-type affinity (`core/WeaponSlots.lua`) and re-picks per hand. |
| `ADDON_RESTRICTION_STATE_CHANGED` | `OnRestrictionChanged` | Acts only on a lift (`state == 0`) of a non-combat restriction type; type `0`, combat, is left to `PLAYER_REGEN_ENABLED`. `MacroManager.MarkAllStale()` owes every stored macro one write past the fingerprint early-out, then publish `RECOMPUTE` (`"restriction_lifted"`). The write is what makes the client re-resolve a `#showtooltip` icon left blank by a `/reload` or relog mid-key. |
| `SPELL_UPDATE_COOLDOWN`, `BAG_UPDATE_COOLDOWN` | `OnCooldownUpdate` | `MacroBar.RefreshCooldowns()`, gated on the bar being enabled — slots and their flyout entries alike. Bar-only and cheap: these exist to catch the *start* of a cooldown, since the `Cooldown` frame animates itself once set. Repainting a `Cooldown` is unprotected, so unlike flyout *content* this works mid-fight — provided the swipe is set from a duration object, because the spell cooldown numbers themselves go secret in combat (`MacroBarButton.ApplyCooldown`; see [midnight-quirks.md](./midnight-quirks.md#secret-values)). No pipeline involvement. |
| `UNIT_AURA` (Retail rogues only; a player-only unit-filter frame, `KCM.AuraFilterUp`, not `KCM.EVENTS`) | `OnUnitAura` | Player only, filtered by the registration itself. Publish `RECOMPUTE` (`"unit_aura"`) only when `KCM.Poison.AuraChanged()` says the poison macro's next cast moved since it was last built (a poison applied or worn off); every other aura change costs a handful of out-of-combat `GetPlayerAuraBySpellID` reads and no pass. In combat it reads nothing. |
| `TRAIT_CONFIG_UPDATED` (Retail only) | `OnTalentsChanged` | A talent loadout was saved: publish `RECOMPUTE` (`"talents"`), since Dragon-Tempered Blades and the talented poisons change what the poison macro may cast. |
| `TRAIT_CONFIG_UPDATED`, `PLAYER_TALENT_UPDATE`, `CHARACTER_POINTS_CHANGED` (WoW Forever only) | `OnTalentTreeChanged` | WoW Forever's spec is the talent tree with the most points (CM-51). Out of combat: read the current tree, drop the kept reading (`SpecHelper.InvalidateTree`), read it again, and run the `OnSpecChanged` path (discovery, `RECOMPUTE`, `SPEC_CHANGED`) only when the tree moved, so a point spent in the leading tree costs one talent read. In combat: hold the event for `OnRegenEnabled` and read nothing. |
| `MERCHANT_SHOW`, `MERCHANT_CLOSED`, `AUCTION_HOUSE_SHOW`, `AUCTION_HOUSE_CLOSED` | `OnProbeEvent` | The seed probe's window flags (`KCM.SeedProbe.OnEvent`, `core/SeedProbe.lua`); `AUCTION_HOUSE_SHOW` also starts an armed `/cm probe seed auction` scan. No pipeline involvement ([seed-probe.md](./seed-probe.md)). |

**Standing back up** (`standUp`, `core/LifecycleSetup.lua`) runs the same discovery pass and stale sweep, `Pipeline.DiscoverAndSweep("stand_up")`, before its `RequestRecompute("stand_up")`. `BAG_UPDATE_DELAYED` was unregistered while the addon was down and `PLAYER_ENTERING_WORLD` does not fire again on a re-enable, so without it a consumable looted while disabled would not be a candidate until the next bag update.

`Pipeline.Recompute` publishes `MACROBAR_REFRESH` alongside `PANEL_REFRESH` at the end of every pass; the macro bar owns the only receiver and repaints slot icons + counts. Unlike the panel refresh it is not debounced — a live on-screen bar should track the macro it just rewrote.

A profile switch, copy or reset adds one more message. After its resync the profile handler publishes `PROFILE_CHANGED`, and the bar's receiver runs `MacroBar.Update()`. That is the whole re-apply: anchor, grid, slot order, shown slots, lock and visibility, none of which a repaint touches ([profiles.md](./profiles.md)).

### GIIR bag/non-bag split

`OnItemInfoReceived` is the hottest event by frequency on first panel open. Opening Options hydrates ~150 priority-list items that aren't in bags, each fires this event as data arrives, and a full `Pipeline.Recompute` per fire (160+ tooltip parses × dozens of events / sec) tanks FPS for 5–10 seconds. Non-bag items can never affect a macro pick — macros only select from bag items — so the recompute is pure waste.

The split:

```
TooltipCache.Invalidate(itemID)
SeedProbe.OnItemInfoReceived(itemID)             -- re-capture an item a probe waits on
if BagScanner.HasItem(itemID):
    discoverOne(itemID, "item_info_received")     -- retry classification
    Pipeline.RequestRecompute("item_info_received")
else:
    bus:SendMessage(KCM.MSG.PANEL_REFRESH)        -- panel-only; the options layer
                                                  --   debounces it into one rebuild
```

The retry exists because `Classifier.Match` returns false while a tooltip is pending; without it, items present in bags from `/reload` silently skip discovery on the first pass and never re-enter the candidate set until bags change.

## Combat deferral

```
BAG_UPDATE_DELAYED in combat:
    runAutoDiscovery (pure)
    Pipeline.RequestRecompute("bag_update_delayed")
        → Recompute: InCombatLockdown() true → no category walk; the reason
          joins the deferred set ([Calc] deferred to regen: reason=…)
        → MACROBAR_REFRESH + PANEL_REFRESH still published (counts stay live)
PLAYER_REGEN_ENABLED:
    MacroManager.FlushPending()   -- bounded retries
    Pipeline.TakeDeferred() → RECOMPUTE("regen_deferred:<reasons joined by +>")
```

**The scoring walk waits for regen (PF-CM-01).** The 2026-12-10 Forever capture caught three ~7 ms passes mid-fight, each longer than a frame, whose every write could only be queued. So `Pipeline.Recompute` skips the walk under lockdown and keeps the request's reason (each distinct reason once, in arrival order; a repeating reason's debug line is change-gated). What a pass feeds that is seen in combat stays live: the bar's icon reads `macroState[...].lastItemID`, which only a landed write stamps, so it could not move in combat anyway; its count is read from the bags on the `MACROBAR_REFRESH` repaint, which still goes out; flyout content is frozen in combat by the bar itself. `OnRegenEnabled` asks for the one deferred pass (folding in `regen_poison` when the poison macro also moved); a regen while stood down drops it, since the stand-up recomputes on its own. `/cm diagnostics` shows `recompute deferred to regen: <reasons|none>`. The queue below is now filled only by a write made under lockdown outside a pass (a flush retry, a direct `SetMacro`).

No protected API is called during combat. Selector, Ranker, Classifier, BagScanner, TooltipCache, SpecHelper are pure and combat-safe. Only `MacroManager.SetMacro` / `SetCompositeMacro` reach `EditMacro` / `CreateMacro`, and they early-out on `InCombatLockdown()`. The combat gate is `InCombatLockdown()` itself — no separate flag.

`pendingUpdates[macroName]` carries `{ body, itemID, catKey, attempts }` for single picks or `{ body, itemID=nil, catKey, cat, attempts }` for composites — composite entries carry `cat` so `FlushPending` can dispatch back to `SetCompositeMacro`; every other entry replays its queued `body` through `commitMacro` rather than being rebuilt, so a per-hand weapon-enchant body keeps its `/use 16` and `/use 17` lines. Last-write-wins: if the body changes again before `PLAYER_REGEN_ENABLED`, only the final version is applied. See [macro-manager.md](./macro-manager.md#flush-retry).

## First-run / defaults seeding

`OnInitialize` (`core/ConsumableMaster.lua`):

1. `self.db = LibStub("AceDB-3.0"):New("ConsumableMasterDB", KCM.dbDefaults, true)`, then `core/Database.lua`'s `RunMigrations()`, then `KCM.ApplySkinChoice()`, so the profile's skin is worn before anything is built ([skins.md](./skins.md)).
2. `db.global.schemaVersion` is seeded at `0` from `dbDefaults` (the pre-migration floor, never a real version, so AceDB's logout strip cannot erase a stamp the runner wrote — `savedvariables-§1`) and then walked forward by `RunMigrations` to `Database.CURRENT_SCHEMA` (`7`); every step is idempotent, so a genuinely fresh account passes through them as a no-op that just stamps the version. The steps that write the **profile** are gated on `db.profile.schemaVersion` instead, which is not a shipped default and is written by `RunMigrations` the first time it walks that profile — including a profile arriving on a switch, which is the only moment it can be walked. See [schema.md](./schema.md#migrations).
3. Defaults files are Lua constants (`KCM.SEED.<CAT> = { ... }`), **not** copied into SavedVariables. The candidate set is computed at recompute time as `(seed ∪ added ∪ discovered) − blocked`.
4. Stat-priority defaults follow the same model: `KCM.SEED.STAT_PRIORITY[<spec>]`. Only user overrides go into SavedVariables.
5. The first recompute happens after `PLAYER_ENTERING_WORLD`, post-discovery and post-sweep.

## Performance budget

Hot paths: PEW (login + reload), `BAG_UPDATE_DELAYED` storms, `GET_ITEM_INFO_RECEIVED` bursts, Options panel open / refresh.

Per-recompute cost:

1. **`BagScanner.Scan`** — one pass, ~5 bags × ~30 slots. ~1 ms.
2. **Score cache** — on a full 16-category recompute covering ~50 total candidates, TooltipCache + scorer work is incurred once per `(catKey, id)`. Estimated 3–5× reduction vs no-cache on warm cache, 8–10× on cold cache.
3. **`BagScanner.HasItem`** — single `C_Item.GetItemCount` call. `GET_ITEM_INFO_RECEIVED` bursts during first panel open are near-free.
4. **`MacroManager.SetMacro`** — early-returns "unchanged" when body matches; M-5 dedupe also clears redundant queued pending writes.
5. **Pipeline `pcall` guard** — 16 per recompute. Negligible.

Per-render cost on the Options panel: each item row's crafting-quality glyph is memoized per item ID for the session (`modules/KCMItemRow.lua`, #12), so a `PANEL_REFRESH` repaint asks `C_TradeSkillUI` once per item rather than once per render. A not-yet-loaded link and a client with no `C_TradeSkillUI` are not memoized; `/cm resync` and the Force resync button drop the memo (`KCM.ResetQualityAtlasMemo`) beside `TooltipCache.InvalidateAll()`.

Recompute is frame-coalesced to ≤1 per frame. End-to-end target is ~3 ms per recompute under normal conditions, dropping below 1 ms when the score cache is warm.
