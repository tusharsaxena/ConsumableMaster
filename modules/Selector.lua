-- Selector.lua — candidate-set construction, effective priority, and best-owned
-- item picking. Pure over (KCM.SEED, KCM.db.profile.categories, bag state,
-- optional ranking ctx). No Blizzard protected APIs; safe to call in combat.
--
-- Backing data model (see docs/ARCHITECTURE.md and defaults/Profile.lua):
--   seed[cat]      : flat array of itemIDs in KCM.SEED[catKey]
--   added[cat]     : set  KCM.db.profile.categories[cat].added[itemID] = true
--   blocked[cat]   : set  KCM.db.profile.categories[cat].blocked[itemID] = true
--   discovered[cat]: map  KCM.db.profile.categories[cat].discovered[itemID] = unixTimestamp
--                    (v1.0.0 stored `true`; reader treats both as "present")
--   pins[cat]      : array of { itemID = X, position = N }
--
-- Spec-aware categories (STAT_FOOD, CMBT_POT, FLASK, WPN_ENCH) swap the four fields for
-- a bySpec[<classID>_<specID>] sub-table holding the same shape.

local _, NS = ...
local KCM = NS
KCM.Selector = KCM.Selector or {}
local S = KCM.Selector

-- ---------------------------------------------------------------------------
-- Bucket resolution
-- ---------------------------------------------------------------------------
-- Returns the { added, blocked, pins, discovered } table for `catKey`, lazily
-- initializing the spec sub-table for spec-aware categories. `specKey`
-- defaults to the current spec for spec-aware categories; ignored for
-- non-spec-aware categories.
--
-- Returns nil if the category doesn't exist or if a spec-aware category is
-- asked for with no resolvable spec (e.g. low-level character under level 10).

local BUCKET_FIELDS = { "added", "blocked", "pins", "discovered" }

local function emptyBucket()
    return { added = {}, blocked = {}, pins = {}, discovered = {} }
end

-- AceDB defaults guarantee these fields exist, but be defensive. Fills them on
-- the LIVE table and returns it — callers mutate the bucket in place, so this
-- must never hand back a copy.
local function ensureBucketFields(t)
    for _, f in ipairs(BUCKET_FIELDS) do
        t[f] = t[f] or {}
    end
    return t
end

-- The category row and its saved-variables root, or nil when either is missing.
local function categoryRoot(catKey)
    local cat = KCM.Categories and KCM.Categories.Get and KCM.Categories.Get(catKey)
    if not cat then return nil end
    local root = KCM.db and KCM.db.profile and KCM.db.profile.categories
        and KCM.db.profile.categories[catKey]
    if not root then return nil end
    return cat, root
end

-- The caller's spec key, or the character's current one. nil when no spec can
-- be resolved (e.g. a character under level 10).
local function currentSpecKey(specKey)
    if specKey then return specKey end
    if KCM.SpecHelper and KCM.SpecHelper.GetCurrent then
        local _, _, key = KCM.SpecHelper.GetCurrent()
        return key
    end
    return nil
end

function S.GetBucket(catKey, specKey)
    local cat, root = categoryRoot(catKey)
    if not cat then return nil end

    if not cat.specAware then
        return ensureBucketFields(root)
    end

    -- Spec-aware: resolve spec key, lazy-init sub-table.
    specKey = currentSpecKey(specKey)
    if not specKey then return nil end

    root.bySpec = root.bySpec or {}
    local bucket = root.bySpec[specKey]
    if not bucket then
        bucket = emptyBucket()
        root.bySpec[specKey] = bucket
    end
    return ensureBucketFields(bucket)
end

-- ---------------------------------------------------------------------------
-- Candidate set
-- ---------------------------------------------------------------------------
-- Returns an array of itemIDs forming (seed ∪ added ∪ discovered) − blocked.
-- Order inside the returned array is seed-first (stable, by seed order), then
-- added/discovered in numeric order for determinism. Ranking is a separate
-- step — this function's only job is set membership.

function S.BuildCandidateSet(catKey, specKey)
    local bucket = S.GetBucket(catKey, specKey)
    if not bucket then return {} end

    local blocked = bucket.blocked or {}
    local seen = {}
    local result = {}

    local function push(id)
        if not id or blocked[id] or seen[id] then return end
        seen[id] = true
        table.insert(result, id)
    end

    local seed = KCM.SEED and KCM.SEED[catKey] or {}
    for _, id in ipairs(seed) do push(id) end

    local extras = {}
    for id in pairs(bucket.added or {}) do table.insert(extras, id) end
    for id in pairs(bucket.discovered or {}) do
        if not bucket.added or not bucket.added[id] then
            table.insert(extras, id)
        end
    end
    table.sort(extras)
    for _, id in ipairs(extras) do push(id) end

    return result
end

-- ---------------------------------------------------------------------------
-- Pin merge
-- ---------------------------------------------------------------------------
-- See docs/module-map.md (Selector). Given an auto-ranked list and a pins array of
-- { itemID, position } entries, produce a final list where each pin lands at
-- its requested 1-based position and non-pinned items fill the remaining
-- slots in auto-rank order.
--
-- Rules:
--   - Pins for items not in the candidate set are ignored (set by autoSet).
--   - If two pins collide on the same position, ties are broken by the order
--     they appear in the pins array (stable).
--   - Positions past the end clamp to the last available slot.

--- The pins whose item is still a candidate and that carry a position, sorted by
--- position with ties in listing order. Empty when none survive.
local function activePins(autoSet, pins)
    local active = {}
    for i, p in ipairs(pins) do
        if p.itemID and autoSet[p.itemID] and p.position then
            table.insert(active, { itemID = p.itemID, position = p.position, _order = i })
        end
    end
    table.sort(active, function(a, b)
        if a.position == b.position then return a._order < b._order end
        return a.position < b.position
    end)
    return active
end

--- autoRanked with every pinned ID stripped, order preserved.
local function unpinned(autoRanked, active)
    local pinnedSet = {}
    for _, p in ipairs(active) do pinnedSet[p.itemID] = true end
    local rest = {}
    for _, id in ipairs(autoRanked) do
        if not pinnedSet[id] then table.insert(rest, id) end
    end
    return rest
end

--- Fill slots 1..n: the next pin when its position is this slot, otherwise the
--- next unpinned item; stop early when the unpinned items run out. Answers the
--- indices of the next unused pin and unused unpinned item.
local function fillSlots(result, n, active, rest)
    local pinIdx, restIdx = 1, 1
    for slot = 1, n do
        local pin = active[pinIdx]
        if pin and pin.position == slot then
            table.insert(result, pin.itemID)
            pinIdx = pinIdx + 1
        elseif restIdx <= #rest then
            table.insert(result, rest[restIdx])
            restIdx = restIdx + 1
        else
            -- ran out of non-pinned items; remaining pins go after.
            break
        end
    end
    return pinIdx, restIdx
end

--- Append the pins from index `from` on, then the unpinned items from `restFrom` on.
local function appendLeftovers(result, active, from, rest, restFrom)
    for i = from, #active do table.insert(result, active[i].itemID) end
    for i = restFrom, #rest do table.insert(result, rest[i]) end
end

local function mergePins(autoRanked, pins)
    if not pins or #pins == 0 then return autoRanked end

    local autoSet = {}
    for _, id in ipairs(autoRanked) do autoSet[id] = true end

    -- Copy + sort pins by position ascending, dropping any pin whose item
    -- isn't a candidate anymore.
    local active = activePins(autoSet, pins)
    if #active == 0 then return autoRanked end

    -- Interleave: fill slot 1..N, inserting a pin when its position matches,
    -- otherwise the next unpinned item. Pins whose position overshoots (or that
    -- no slot ever equals) are appended at the end, then any unpinned leftover
    -- (only possible when one item is pinned twice).
    local rest = unpinned(autoRanked, active)
    local result = {}
    local pinIdx, restIdx = fillSlots(result, #autoRanked, active, rest)
    appendLeftovers(result, active, pinIdx, rest, restIdx)
    return result
end

-- ---------------------------------------------------------------------------
-- Effective priority
-- ---------------------------------------------------------------------------
-- Full pipeline: candidate set → Ranker.SortCandidates (spec-aware ctx for
-- STAT_FOOD / CMBT_POT / FLASK / WPN_ENCH) → pin merge. Returns an array of itemIDs
-- ordered by effective rank (best first).

function S.GetEffectivePriority(catKey, specKey, scoreCache)
    local cat = KCM.Categories and KCM.Categories.Get and KCM.Categories.Get(catKey)
    if not cat then return {} end

    local bucket = S.GetBucket(catKey, specKey)
    if not bucket then return {} end

    local candidates = S.BuildCandidateSet(catKey, specKey)
    if #candidates == 0 then return {} end

    local ctx
    if cat.specAware and KCM.SpecHelper then
        local key = specKey
        if not key then
            local _, _, cur = KCM.SpecHelper.GetCurrent()
            key = cur
        end
        if key then
            ctx = { specPriority = KCM.SpecHelper.GetStatPriority(key) }
        end
    end

    local sorted = candidates
    if KCM.Ranker and KCM.Ranker.SortCandidates then
        sorted = KCM.Ranker.SortCandidates(catKey, candidates, ctx, scoreCache) or candidates
    end

    return mergePins(sorted, bucket.pins)
end

-- ---------------------------------------------------------------------------
-- Pick best owned
-- ---------------------------------------------------------------------------
-- Walks the effective priority list and returns the first itemID the player
-- has in bags, or nil if none are owned. Bag lookup goes through BagScanner
-- if available, otherwise falls back to C_Item.GetItemCount so the function
-- remains usable in unit tests with a stubbed environment.

-- True when the player's level definitively rules this item out.
--
-- IsUsableByPlayer reports `false, "pending"` for an item whose tooltip hasn't
-- hydrated, and the discovery/recompute passes run during exactly that race —
-- so only a level verdict may drop a candidate. "Don't know yet" keeps it.
local function levelBlocked(id)
    local TC = KCM.TooltipCache
    if not (TC and TC.IsUsableByPlayer) then return false end
    local ok, reason = TC.IsUsableByPlayer(id)
    return (not ok) and reason ~= "pending"
end

-- Owned AND usable, for an ITEM id: the bags hold it and the tooltip does not
-- level-gate it. Both clauses are guards and neither may be dropped -- an
-- absent BagScanner means "own nothing" rather than "own everything", and the
-- level gate is what keeps a rank the character cannot drink out of the pick.
-- Named once here because the same pair is asked at every availability site
-- below; BagScanner is resolved per call, exactly as each of those did, so a
-- scanner swapped in mid-test is the one that answers.
local function itemOwned(id)
    local hasItem = KCM.BagScanner and KCM.BagScanner.HasItem
    return (hasItem and hasItem(id) and not levelBlocked(id)) and true or false
end

-- The weapon affinity the tooltip cache carries for an enhancement, or "any"
-- when it names none. "any" is the PERMISSIVE answer and is deliberate: a
-- tooltip that has not hydrated yet reads exactly like one that declares no
-- affinity, and offering a rank the cache has not read is the better failure
-- than dropping it from the list with no word. `weaponWordAffinity` is the
-- vanilla wording's ("Increase sharp weapon damage"), which carries no "your
-- ... weapon" for `weaponAffinity` to read (WoW Forever's stones and oils).
local function affinityOf(id)
    local tt = KCM.TooltipCache and KCM.TooltipCache.Get(id)
    return (tt and (tt.weaponAffinity or tt.weaponWordAffinity)) or "any"
end

-- Spell availability: the spellbook first, then a seed-declared class gate.
--
-- Some seeded abilities are not in the PLAYER's spellbook at all — Primal Rage
-- lives in the hunter pet's — so IsPlayerSpell reports false even for the class
-- that has it. The gate names the class that can cast it; the entry is then
-- available for that class and nobody else. Data, not code: a future
-- pet-granted ability needs only a seed edit.
--
-- UnitClass's SECOND return is the locale-independent class file ("HUNTER");
-- the first is the localized display name and must never be matched.
local function spellAvailable(id)
    local spellID = KCM.ID and KCM.ID.SpellID(id)
    if not spellID then return false end
    if IsPlayerSpell and IsPlayerSpell(spellID) then return true end
    local gate = KCM.SEED and KCM.SEED.CLASS_GATE and KCM.SEED.CLASS_GATE[id]
    if not gate then return false end
    local _, classFile = UnitClass("player")
    return classFile == gate
end

--- Can this spell be picked AT ALL by the player as they are now?
---
--- PUBLISHED, because the settings panel asks the same question and was answering it differently.
--- `settings/Category.lua`'s `isOwned` decides the ready / not-ready icon on a priority row, and it
--- read `IsPlayerSpell` alone -- so a CLASS_GATE'd seed was drawn NOT OWNED to the very player the
--- gate exists for. Primal Rage is the case: seeded gated to HUNTER, and it lives in the pet's
--- book, so `IsPlayerSpell` is false for a hunter who can cast it. The panel contradicted the
--- addon's own behavior on the one entry the gate was written for.
---
--- One predicate, published rather than copied. A second copy in the settings file would be free to
--- drift from this one exactly as it already had.
function S.SpellAvailable(id)
    return spellAvailable(id)
end

function S.PickBestForCategory(catKey, specKey, scoreCache)
    local priority = S.GetEffectivePriority(catKey, specKey, scoreCache)
    if #priority == 0 then return nil end

    local hasItem = KCM.BagScanner and KCM.BagScanner.HasItem
    for _, id in ipairs(priority) do
        if KCM.ID and KCM.ID.IsSpell(id) then
            if spellAvailable(id) then return id end
        elseif hasItem and hasItem(id) and not levelBlocked(id) then
            return id
        end
    end
    return nil
end

-- Best owned enhancement for one weapon slot (16 main / 17 off). Filters the
-- effective priority list to enhancements whose weaponAffinity matches the
-- equipped weapon ("any" always matches); returns nil when the slot holds no
-- enhanceable weapon or the player owns no eligible enhancement.
function S.PickBestForSlot(catKey, slot, scoreCache)
    local affinity = KCM.WeaponSlots and KCM.WeaponSlots.SlotAffinity(slot)
    if not affinity then return nil end
    for _, id in ipairs(S.GetEffectivePriority(catKey, nil, scoreCache)) do
        if not (KCM.ID and KCM.ID.IsSpell(id)) then
            local aff = affinityOf(id)
            if (aff == "any" or aff == affinity) and itemOwned(id) then
                return id
            end
        end
    end
    return nil
end

-- ---------------------------------------------------------------------------
-- List every available candidate (macro-bar flyout)
-- ---------------------------------------------------------------------------
-- Same walk as PickBestForCategory, but it collects EVERY owned item / known
-- spell instead of stopping at the first, keeping the effective priority order
-- (top-ranked first). Pure and combat-safe like the rest of this file; the
-- flyout that renders it is the part that has to respect the lockdown.
--
-- Three category shapes, three rules:
--   * single-pick   — the effective priority list, filtered to what's owned.
--   * per-hand      — filtered to enhancements that fit an EQUIPPED weapon
--                     (union of main hand + off hand, deduped, rank order
--                     preserved), so nothing unusable on your current weapons
--                     is ever offered.
--   * composite     — concatenation of each ENABLED sub-category's own list, in
--                     the composite's configured order (in-combat sections
--                     first, then out-of-combat), deduped. An AIO flyout is
--                     therefore the whole health / mana toolkit.

local function isAvailable(id)
    if KCM.ID and KCM.ID.IsSpell(id) then
        return spellAvailable(id)
    end
    return itemOwned(id)
end

--- Owned and usable (an item) or castable (a spell): the one availability rule, published for
--- modules/Poison.lua, whose per-hand and per-buff picks walk the same priority list.
function S.IsAvailable(id)
    return isAvailable(id)
end

-- Enhancements that fit either equipped weapon, in rank order without repeats.
-- The affinities the two weapon slots ask for right now, as a set. A slot that
-- holds nothing enhanceable contributes nothing, so an empty set means "no
-- enhanceable weapon equipped" and the caller answers with an empty list rather
-- than with everything.
local function equippedAffinities()
    local affinities = {}
    for _, slot in ipairs({ 16, 17 }) do
        local aff = KCM.WeaponSlots and KCM.WeaponSlots.SlotAffinity(slot)
        if aff then affinities[aff] = true end
    end
    return affinities
end

local function availableForHands(catKey, scoreCache)
    local out, seen = {}, {}
    local affinities = equippedAffinities()
    if not next(affinities) then return out end
    for _, id in ipairs(S.GetEffectivePriority(catKey, nil, scoreCache)) do
        if not (KCM.ID and KCM.ID.IsSpell(id)) and not seen[id] then
            local aff = affinityOf(id)
            if (aff == "any" or affinities[aff]) and isAvailable(id) then
                seen[id] = true
                out[#out + 1] = id
            end
        end
    end
    return out
end

-- Sub-category refs of a composite in body order, honoring the user's
-- enabled / reorder state. The rule is MacroManager.CompositeConfig's (looked
-- up at call time: MacroManager loads after this file); no saved bucket means
-- no refs, the same answer the macro body gets.
local function compositeRefs(cat)
    local enabled, orderIn, orderOut = KCM.MacroManager.CompositeConfig(cat)
    if not enabled then return {} end
    local refs = {}
    for _, list in ipairs({ orderIn, orderOut }) do
        for _, ref in ipairs(list) do
            if enabled[ref] ~= false then refs[#refs + 1] = ref end
        end
    end
    return refs
end

function S.ListAvailable(catKey, specKey, scoreCache)
    local cat = KCM.Categories and KCM.Categories.Get and KCM.Categories.Get(catKey)
    if not cat then return {} end

    if cat.composite and cat.components then
        local out, seen = {}, {}
        for _, ref in ipairs(compositeRefs(cat)) do
            for _, id in ipairs(S.ListAvailable(ref, specKey, scoreCache)) do
                if not seen[id] then
                    seen[id] = true
                    out[#out + 1] = id
                end
            end
        end
        return out
    end

    if cat.poison and KCM.Poison and KCM.Poison.ListAvailable then
        return KCM.Poison.ListAvailable(scoreCache)
    end

    if cat.perHand then
        return availableForHands(catKey, scoreCache)
    end

    local out = {}
    for _, id in ipairs(S.GetEffectivePriority(catKey, specKey, scoreCache)) do
        if isAvailable(id) then out[#out + 1] = id end
    end
    return out
end

-- ---------------------------------------------------------------------------
-- Why an owned item is not the pick (the debug log and the diagnostics report)
-- ---------------------------------------------------------------------------

-- An enhancement that fits neither weapon in hand, or no weapon to put it on.
local function handReason(cat, id)
    local hands = cat.perHand or (cat.poison and KCM.Poison and KCM.Poison.Model() == "hands")
    if not hands then return nil end
    local affinities = equippedAffinities()
    if not next(affinities) then return "no weapon equipped" end
    local aff = cat.perHand and affinityOf(id) or "any"
    if aff == "any" or affinities[aff] then return nil end
    return ("fits %s weapons only"):format(aff)
end

--- What rules an entry out for the player as they are now, in a few words, or nil when nothing
--- does. Reads only, creates no bucket, and an item whose tooltip has not loaded answers nil, as
--- the pick treats it. Ownership and the block list are the caller's to ask.
function S.SkipReason(catKey, id)
    local cat = KCM.Categories and KCM.Categories.Get and KCM.Categories.Get(catKey)
    if not cat then return nil end
    if KCM.ID and KCM.ID.IsSpell(id) then
        local off = cat.poison and KCM.Poison and KCM.Poison.IsSwitchedOff(id)
        return off and "switched off" or nil
    end
    local TC = KCM.TooltipCache
    local level = TC and TC.LevelReason and TC.LevelReason(id)
    return level or handReason(cat, id)
end

local function ownedReasons(out, catKey, ids, reasonFor)
    local hasItem = KCM.BagScanner and KCM.BagScanner.HasItem
    for _, id in ipairs(ids) do
        if hasItem and not KCM.ID.IsSpell(id) and hasItem(id) then
            local reason = reasonFor(catKey, id)
            if reason then out[#out + 1] = { id = id, reason = reason } end
        end
    end
end

--- The items in the bags the category cannot pick, each `{ id, reason }`: the candidates something
--- rules out, then the ones the player blocked. A composite has no candidates of its own and
--- answers none. For the debug log, so it ranks nothing.
function S.PassedOver(catKey)
    local out = {}
    local cat = KCM.Categories and KCM.Categories.Get and KCM.Categories.Get(catKey)
    local bucket = cat and not cat.composite and S.GetBucket(catKey)
    if not bucket then return out end
    ownedReasons(out, catKey, S.BuildCandidateSet(catKey), S.SkipReason)
    local blocked = {}
    for id in pairs(bucket.blocked) do blocked[#blocked + 1] = id end
    table.sort(blocked)
    ownedReasons(out, catKey, blocked, function() return "blocked" end)
    return out
end

-- ---------------------------------------------------------------------------
-- DB-mutating operations
-- ---------------------------------------------------------------------------
-- All mutations go through GetBucket so spec-aware categories land in the
-- correct bySpec[specKey] sub-table. After any mutation we return true on
-- success so callers (Options UI, slash commands) can chain a recompute.
-- Callers are responsible for invoking KCM.Pipeline.RequestRecompute — these
-- functions stay pure with respect to events to keep them unit-testable.

local function findPinIndex(pins, itemID)
    for i, p in ipairs(pins) do
        if p.itemID == itemID then return i end
    end
    return nil
end

-- Normalize pins to 1..N contiguous positions after a move. Input/output
-- order is the display order; positions are rewritten to 1,2,3,... so that
-- subsequent swaps are unambiguous.
local function renumberPins(pins)
    table.sort(pins, function(a, b) return (a.position or 0) < (b.position or 0) end)
    for i, p in ipairs(pins) do p.position = i end
end

-- Add a user-supplied itemID (or spell sentinel via KCM.ID.AsSpell) to the
-- candidate set. Also clears a blocklist entry if present so the add is
-- always visible. Returns true if either the unblock or the add changed
-- state — callers gate recompute on this, so unblocking a previously-blocked
-- item must return true even when `added[itemID]` was already set.
function S.AddItem(catKey, itemID, specKey)
    local bucket = S.GetBucket(catKey, specKey)
    if not bucket or not itemID then return false end
    local changed = false
    if bucket.blocked[itemID] then
        bucket.blocked[itemID] = nil
        changed = true
    end
    if not bucket.added[itemID] then
        bucket.added[itemID] = true
        changed = true
    end
    if changed and KCM.State and KCM.State.debug then
        KCM.Debug("Prio", "add %s id=%s%s", catKey, itemID,
            specKey and (" spec=" .. tostring(specKey)) or "")
    end
    return changed
end

-- Mark an item as blocked so it's excluded from the candidate set. Also drops
-- any matching pin (a blocked item can't be pinned). Returns true if the
-- block flag was newly set.
function S.Block(catKey, itemID, specKey)
    local bucket = S.GetBucket(catKey, specKey)
    if not bucket or not itemID then return false end
    local pinIdx = findPinIndex(bucket.pins, itemID)
    if pinIdx then
        table.remove(bucket.pins, pinIdx)
        renumberPins(bucket.pins)
    end
    if bucket.blocked[itemID] then return false end
    bucket.blocked[itemID] = true
    if KCM.State and KCM.State.debug then
        KCM.Debug("Prio", "block %s id=%s%s", catKey, itemID,
            specKey and (" spec=" .. tostring(specKey)) or "")
    end
    return true
end

-- ---------------------------------------------------------------------------
-- Registry resets (architecture-§5)
-- ---------------------------------------------------------------------------
-- A registry RESET is a writer operation: it applies a player's choice, so it
-- runs through this module like every other membership change. The three doors
-- that reach it -- `/cm priority <cat> reset`, the Macros page's per-category
-- reset and the General page's Reset all priorities -- call these two and never
-- touch a bucket themselves.
--
-- Only the player's own edits go: `added`, `blocked` and `pins`. `discovered` is
-- what the bags said, not what the player chose, so every reset keeps it.

local RESET_FIELDS = { "added", "blocked", "pins" }

--- Reset one category's bucket (the viewed / current spec's, for a spec-aware
--- category). Refuses an unknown category, a composite (it has no bucket) and a
--- spec-aware category with no resolvable spec.
--- @return boolean reset
function S.ResetBucket(catKey, specKey)
    local cat = KCM.Categories and KCM.Categories.Get and KCM.Categories.Get(catKey)
    if not cat or cat.composite then return false end
    local bucket = S.GetBucket(catKey, specKey)
    if not bucket then return false end
    for _, f in ipairs(RESET_FIELDS) do bucket[f] = {} end
    if KCM.State and KCM.State.debug then
        KCM.Debug("Prio", "reset %s%s", catKey,
            specKey and (" spec=" .. tostring(specKey)) or "")
    end
    return true
end

-- Driven off what is STORED, not off a list of category keys: a spec-aware
-- category keeps its buckets under `bySpec`, and a key list goes stale the first
-- time a category is added. A field that is not a table is left as it is rather
-- than created, so this never grows a bucket the profile did not have.
local function clearStoredBucket(bucket)
    if type(bucket) ~= "table" then return end
    for _, f in ipairs(RESET_FIELDS) do
        if type(bucket[f]) == "table" then bucket[f] = {} end
    end
end

--- Reset every category's bucket, every spec bucket included.
--- @return boolean reset  false only when there is no profile to reset
function S.ResetAllBuckets()
    local cats = KCM.db and KCM.db.profile and KCM.db.profile.categories
    if not cats then return false end
    for _, root in pairs(cats) do
        clearStoredBucket(root)
        if type(root) == "table" and type(root.bySpec) == "table" then
            for _, specBucket in pairs(root.bySpec) do clearStoredBucket(specBucket) end
        end
    end
    if KCM.State and KCM.State.debug then KCM.Debug("Prio", "reset every category") end
    return true
end

-- Record that an item was seen in bags (auto-discovery). Spells can't be
-- bag-discovered; guard anyway. Blocked items are never promoted to
-- discovered (user intent overrides). The stored value is a unix timestamp
-- used by SweepStaleDiscovered's 30-day TTL; legacy `true` values from v1.0.0
-- are overwritten on next sighting. Returns true only when the entry is
-- newly created — timestamp bumps return false so callers don't trigger a
-- spurious UI refresh on every bag scan.
function S.MarkDiscovered(catKey, itemID, specKey, nowUnix)
    local bucket = S.GetBucket(catKey, specKey)
    if not bucket or not itemID then return false end
    if KCM.ID and KCM.ID.IsSpell(itemID) then return false end
    if bucket.blocked[itemID] then return false end
    nowUnix = nowUnix or time()
    local current = bucket.discovered[itemID]
    if current == nil then
        bucket.discovered[itemID] = nowUnix
        return true
    end
    -- Legacy `true` or an older timestamp → bump to now. Idempotent for
    -- already-current entries so we don't dirty SavedVariables every scan.
    if current == true or (type(current) == "number" and current < nowUnix) then
        bucket.discovered[itemID] = nowUnix
    end
    return false
end

-- TTL garbage collection for `discovered` entries. Called by PEW and the stand-up
-- after auto-discovery, before the recompute (Pipeline.DiscoverAndSweep, core/ConsumableMaster.lua). Items still
-- in bags have their timestamp bumped to now; otherwise entries older than
-- DISCOVERED_TTL_SEC are deleted. `added` and `blocked` are user-intentional
-- and never touched here.
local DISCOVERED_TTL_SEC = 30 * 86400

-- A discovered entry the classifier would no longer admit. Only a DEFINITE
-- negative counts: Classifier.IsConsumable returns nil while the client is
-- still resolving the item, and the sweep runs inside exactly that load race,
-- so `not IsConsumable(id)` would collect good entries.
--
-- This exists so profiles carrying an entry misfiled before the classID gate
-- self-heal on the next PLAYER_ENTERING_WORLD. The TTL alone never reclaimed
-- them: the item is in bags, so the branch below keeps bumping its timestamp
-- forever.
--
-- Also an entry the category itself now definitely rejects (Classifier.MatchDefinite, false only
-- once the item has loaded): a rule change, such as Forever's Well Fed food moving from FOOD to
-- STAT_FOOD (CM-F12), would otherwise leave the item listed in its old category for as long as it
-- sits in the bags. The owner's Bristle Whisker Catfish stayed on Food after the fix (CM-F13).
local function noLongerEligible(id, catKey)
    local C = KCM.Classifier
    if not C then return false end
    if C.IsConsumable and C.IsConsumable(id) == false then return true end
    return catKey ~= nil and C.MatchDefinite ~= nil and C.MatchDefinite(catKey, id) == false
end

local function sweepBucket(bucket, bagCounts, nowUnix, cutoff, catKey)
    if not (bucket and bucket.discovered) then return 0 end
    local swept = 0
    for id, value in pairs(bucket.discovered) do
        if noLongerEligible(id, catKey) then
            bucket.discovered[id] = nil
            swept = swept + 1
        elseif bagCounts[id] and bagCounts[id] > 0 then
            bucket.discovered[id] = nowUnix
        else
            local staleTs = (value == true) and 0 or (type(value) == "number" and value or 0)
            if staleTs < cutoff then
                bucket.discovered[id] = nil
                swept = swept + 1
            end
        end
    end
    return swept
end

-- One category ROOT, which is either a plain bucket or a per-spec fan-out. The
-- two shapes are swept the same way and the caller does not need to know which
-- it has; keeping the fan-out here is also what stops a spec-aware category
-- from being counted as several touched categories below.
local function sweepCategory(root, bagCounts, nowUnix, cutoff, catKey)
    if not root.bySpec then
        return sweepBucket(root, bagCounts, nowUnix, cutoff, catKey)
    end
    local swept = 0
    for _, specBucket in pairs(root.bySpec) do
        swept = swept + sweepBucket(specBucket, bagCounts, nowUnix, cutoff, catKey)
    end
    return swept
end

-- The sweep's one line, and only when it actually removed something. Through the
-- console's at-enable queue: login's sweep runs while logging is always off, so
-- its line waits there and lands when logging is turned on (written at once when
-- it is on). A sweep that removed nothing formats nothing and holds nothing.
local function reportSweep(totalSwept, touchedCats)
    if totalSwept > 0 and KCM.DebugAtEnable then
        KCM.DebugAtEnable("GC", "swept %s entries across %s categories", totalSwept, touchedCats)
    end
end

function S.SweepStaleDiscovered(nowUnix)
    if not (KCM.db and KCM.db.profile and KCM.db.profile.categories) then
        return 0, 0
    end
    nowUnix = nowUnix or time()
    local cutoff = nowUnix - DISCOVERED_TTL_SEC
    local bagCounts = (KCM.BagScanner and KCM.BagScanner.Scan and KCM.BagScanner.Scan()) or {}
    local totalSwept, touchedCats = 0, 0
    -- Only this client's categories (clients-§4): a bucket a profile carries for
    -- a category absent here (a Retail profile's VANTUS read on WoW Forever) is
    -- left exactly as it was, for the client that reads it.
    local byKey = (KCM.Categories and KCM.Categories.BY_KEY) or {}
    for key, root in pairs(KCM.db.profile.categories) do
        local catSwept = byKey[key] and sweepCategory(root, bagCounts, nowUnix, cutoff, key) or 0
        if catSwept > 0 then
            totalSwept = totalSwept + catSwept
            touchedCats = touchedCats + 1
        end
    end
    reportSweep(totalSwept, touchedCats)
    return totalSwept, touchedCats
end

-- Internal helper. Moves `itemID` within the effective priority list and emits
-- pins at the new positions. Two ways to say where: `delta` (-1 for up, +1 for
-- down) for the arrows, or `absolute` for a drag, which knows its target index
-- outright. If the item isn't in the priority list, no-op.
local function moveBy(catKey, itemID, delta, absolute, specKey)
    local bucket = S.GetBucket(catKey, specKey)
    if not bucket or not itemID then return false end

    local priority = S.GetEffectivePriority(catKey, specKey)
    local curIdx
    for i, id in ipairs(priority) do
        if id == itemID then curIdx = i; break end
    end
    if not curIdx then return false end

    local newIdx = absolute or (curIdx + (delta or 0))
    if newIdx < 1 or newIdx > #priority then return false end
    if newIdx == curIdx then return false end

    -- REMOVE AND RE-INSERT, NOT SWAP, and the difference only shows up beyond one
    -- step. Swapping two slots is the same as moving when they are adjacent, and
    -- is NOT the same when they are not: dragging row 1 to row 5 by swapping
    -- leaves the three rows it passed in an order nobody asked for, where moving
    -- it slides each of them up by one and touches nothing else. The arrows only
    -- ever moved one step, so the two were indistinguishable until a drag could
    -- ask for more.
    --
    -- Rebuilding the whole pins array is O(N), which is free at N <= ~30 per
    -- category and only on an explicit user reorder. It also guarantees the same
    -- result regardless of how ranker scores break ties.
    table.insert(priority, newIdx, table.remove(priority, curIdx))
    local newPins = {}
    for i, id in ipairs(priority) do
        table.insert(newPins, { itemID = id, position = i })
    end
    bucket.pins = newPins
    if KCM.State and KCM.State.debug then
        KCM.Debug("Prio", "move %s id=%s %s -> %s", catKey, itemID, curIdx, newIdx)
    end
    return true
end

--- Move one pinned item to an absolute position in the priority list.
---
--- THE ONE DEFINITION OF "WHERE DOES THIS LAND". MoveUp and MoveDown are thin
--- wrappers over it, so a drag and an arrow cannot disagree about what a move is.
---
--- @param catKey string
--- @param itemID number|string
--- @param newIdx number    1-based position in the effective priority list
--- @param specKey string|nil
--- @return boolean changed
function S.MoveTo(catKey, itemID, newIdx, specKey)
    return moveBy(catKey, itemID, nil, newIdx, specKey)
end

--- A COPY of `arr` with the entry at `from` moved to `to`, or nil for a move it
--- cannot make (either index out of range, not a number, or the same).
---
--- A SPLICE TO INDEX, and the one definition of it. Saying a four-place move as
--- a run of adjacent swaps leaves the rows it passed in an order nobody asked
--- for and rebuilds the macro once per step on the way. Pure: the list handed
--- in is never touched.
function S.SpliceOrder(arr, from, to)
    if type(arr) ~= "table" or type(from) ~= "number" or type(to) ~= "number" then return nil end
    local size = #arr
    if from < 1 or from > size or to < 1 or to > size or from == to then return nil end
    local out = {}
    for i, v in ipairs(arr) do out[i] = v end
    table.insert(out, to, table.remove(out, from))
    return out
end

--- Move one sub-category reference to an absolute position inside a COMPOSITE's
--- section order (`orderInCombat` / `orderOutOfCombat`).
---
--- The composite sections are two SEPARATE stored arrays and a sub-category is
--- locked to its section, so this never moves a ref between them: `orderField`
--- names the one array the move happens in, and a drag in the panel is confined
--- to that section by having its own controller (options-ui-§18).
---
--- A SPLICE TO INDEX, and the one definition of it. Saying a four-place move as
--- a run of adjacent swaps leaves the rows it passed in an order nobody asked
--- for and rebuilds the macro once per step on the way.
---
--- @param catKey string      a composite category key
--- @param orderField string  "orderInCombat" or "orderOutOfCombat"
--- @param from number        1-based current position
--- @param to number          1-based target position
--- @return boolean changed
--- NOT a registry write. A section is a whole-value schema row,
--- `categories.<KEY>.<orderField>` (architecture-§5), so the spliced copy is
--- written through KCM.Schema:Set, whose validator and onChange (a recompute)
--- run like any row's. Answers false where no helper is loaded.
function S.MoveCompositeRef(catKey, orderField, from, to)
    local _, root = categoryRoot(catKey)
    local moved = root and S.SpliceOrder(root[orderField], from, to)
    if not moved then return false end
    local setter = KCM.Schema
    if not (setter and setter.Set
            and setter:Set(("categories.%s.%s"):format(catKey, orderField), moved)) then
        return false
    end
    if KCM.State and KCM.State.debug then
        KCM.Debug("Prio", "move %s.%s %s -> %s", catKey, orderField, from, to)
    end
    return true
end

function S.MoveUp(catKey, itemID, specKey)
    return moveBy(catKey, itemID, -1, nil, specKey)
end

function S.MoveDown(catKey, itemID, specKey)
    return moveBy(catKey, itemID, 1, nil, specKey)
end
