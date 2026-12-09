-- SeedProbeStore.lua -- the seed probe's store and the record it keeps per item.
--
-- The seed probe (`/cm probe seed ...`, core/SeedProbe.lua) captures everything
-- needed to build the seed lists (defaults/Defaults_*.lua) from a live client, on
-- Retail and on WoW Forever, into `db.global.probe` -- the account-wide half of
-- AceDB's tree, never a profile, so a profile copy, reset or switch never reaches
-- it (slash-commands-§2: the probe verb "stores under db.global.probe, never in a
-- SavedVariables global of its own"). Through 2026-12-08 it kept its own global,
-- ConsumableMasterProbeDB, under a register row the v2.127.0 rule reopened; the
-- owner ruled the move (CM-8), and SP.MigrateLegacy below carries an existing
-- store across once. The TOC keeps declaring the old global for one release so
-- that migration can read it (docs/ARCHITECTURE.md, Documented deviations).
-- Nothing here touches the macros or the picks. The record shape is written up in
-- docs/seed-probe.md.
--
-- This file is the half with no events and no timers: the store, the capture of
-- one item into its record, and the merge of one source into it. Everything that
-- decides WHEN to capture is core/SeedProbe.lua's.
--
-- Every client value goes through `clean` before it is kept: a secret value
-- (Midnight, events-frames-taint-§8) cannot be compared, concatenated or saved, so
-- it is dropped rather than stored.

local _, NS = ...
local KCM = NS
KCM.SeedProbe = KCM.SeedProbe or {}
local SP = KCM.SeedProbe

SP.SCHEMA_VERSION = 1

local function isSecret(v)
    return KCM.Compat and KCM.Compat.IsSecret and KCM.Compat.IsSecret(v) or false
end

-- A client value the store may keep: nil for a secret.
local function clean(v)
    if v == nil or isSecret(v) then return nil end
    return v
end
SP.Clean = clean

local function now()
    return time and time() or 0
end
SP.Now = now

-- The SavedVariables global the store lived in before CM-8. Read once, by the
-- migration below, and never written except to clear it.
SP.LEGACY_GLOBAL = "ConsumableMasterProbeDB"

local function fresh()
    return { schemaVersion = SP.SCHEMA_VERSION, items = {} }
end

-- Before AceDB exists (a load that never reached OnInitialize) the probe still
-- answers, into a store that lasts the session and is never saved.
local sessionStore

-- The store, built on first use under db.global.probe. Defensive on every field,
-- because the file is hand-editable and a broken one must not take the probe down
-- with it.
function SP.Store()
    local g = KCM.db and KCM.db.global
    local db
    if type(g) == "table" then
        db = g.probe
        if type(db) ~= "table" then
            db = fresh()
            g.probe = db
        end
    else
        if type(sessionStore) ~= "table" then sessionStore = fresh() end
        db = sessionStore
    end
    if type(db.items) ~= "table" then db.items = {} end
    db.schemaVersion = db.schemaVersion or SP.SCHEMA_VERSION
    return db
end

--- The one-time move out of the old global (CM-8, the owner's ruling of
--- 2026-12-08). Runs on every load and is idempotent by construction: it clears
--- the old global as it goes, so the next load finds nothing to move. With no
--- store under db.global.probe yet (or an empty one) the old store is adopted
--- whole; with both, the old store's items fill only the ids db.global.probe does
--- not hold, and the later auction-scan stamp is kept, since Blizzard's throttle
--- does not care which table remembered it. Answers the number of items moved,
--- or nil when there was nothing to move.
-- The keep-the-newer rule both migration paths share: `dst` takes `stamp` only when
-- it is later than the stamp `dst` already holds.
local function keepNewerScan(dst, stamp)
    if stamp and (tonumber(dst.lastAuctionScan) or 0) < stamp then dst.lastAuctionScan = stamp end
end

-- No store under db.global.probe yet, or an empty one: the old store is adopted
-- whole, keeping db.global.probe's own scan stamp when that one is the later.
local function adoptLegacy(g, legacy, items)
    local cur = g.probe
    legacy.items = items
    if type(cur) == "table" and type(cur.lastAuctionScan) == "number" then
        keepNewerScan(legacy, cur.lastAuctionScan)
    end
    g.probe = legacy
    local moved = 0
    for _ in pairs(items) do moved = moved + 1 end
    return moved
end

-- Both stores hold items: the old one fills only the ids db.global.probe lacks.
local function mergeLegacy(cur, legacy, items)
    local moved = 0
    for id, rec in pairs(items) do
        if cur.items[id] == nil then
            cur.items[id] = rec
            moved = moved + 1
        end
    end
    keepNewerScan(cur, tonumber(legacy.lastAuctionScan))
    return moved
end

function SP.MigrateLegacy()
    local legacy = _G[SP.LEGACY_GLOBAL]
    if legacy == nil then return nil end
    local g = KCM.db and KCM.db.global
    if type(g) ~= "table" then return nil end
    _G[SP.LEGACY_GLOBAL] = nil
    if type(legacy) ~= "table" then return nil end
    local items = type(legacy.items) == "table" and legacy.items or {}
    local cur = g.probe
    local moved
    if type(cur) ~= "table" or type(cur.items) ~= "table" or next(cur.items) == nil then
        moved = adoptLegacy(g, legacy, items)
    else
        moved = mergeLegacy(cur, legacy, items)
    end
    if KCM.State and KCM.State.debug and KCM.Debug then
        KCM.Debug("DB", "migrated seed probe store %s -> db.global.probe: %s items",
            SP.LEGACY_GLOBAL, moved)
    end
    return moved
end

-- Called from KCM:OnInitialize (core/ConsumableMaster.lua), the first moment the
-- client has read the SavedVariables file and AceDB has built db.global.
function SP.InitStore()
    SP.MigrateLegacy()
    return SP.Store()
end

function SP.Count()
    local n = 0
    for _ in pairs(SP.Store().items) do n = n + 1 end
    return n
end

-- ---------------------------------------------------------------------------
-- Capture: one item into its record
-- ---------------------------------------------------------------------------

-- A plain copy of the parsed tooltip entry, never a reference into
-- core/TooltipCache.lua's session cache. Bounded, and drops what a SavedVariables
-- file cannot hold.
local function copyPlain(value, depth)
    if type(value) ~= "table" then
        local tv = type(value)
        if tv == "function" or tv == "userdata" or tv == "thread" then return nil end
        return clean(value)
    end
    if depth > 4 then return nil end
    local out = {}
    for k, v in pairs(value) do
        local ck = clean(k)
        if ck ~= nil then out[ck] = copyPlain(v, depth + 1) end
    end
    return out
end
SP.CopyPlain = function(value) return copyPlain(value, 1) end

local function set(rec, field, value)
    value = clean(value)
    if value ~= nil then rec[field] = value end
end

local function captureBuild(rec)
    local C = KCM.Compat
    rec.client = (C and C.ClientKey and C.ClientKey()) or KCM.SEED_CLIENT
    if GetBuildInfo then
        local version, build, _, interface = GetBuildInfo()
        set(rec, "version", version)
        set(rec, "build", build)
        set(rec, "interface", interface)
    end
end

-- GetItemInfoInstant answers from the client's own files, so these fields are
-- there even for an item the server has not sent yet.
local function captureInstant(rec, id)
    if not (C_Item and C_Item.GetItemInfoInstant) then return end
    local _, iType, iSubType, equipLoc, icon, classID, subClassID = C_Item.GetItemInfoInstant(id)
    set(rec, "type", iType)
    set(rec, "subType", iSubType)
    set(rec, "equipLoc", equipLoc)
    set(rec, "icon", icon)
    set(rec, "classID", classID)
    set(rec, "subClassID", subClassID)
end

-- GetItemInfo answers nil until the item has loaded. Answers whether it had.
local function captureInfo(rec, id, link)
    set(rec, "link", link)
    local name, ilink, quality, itemLevel, minLevel, _, _, stackCount, _, _, sellPrice =
        KCM.Compat.GetItemInfo(id)
    name = clean(name)
    if not name then return false end
    rec.name = name
    if not rec.link then set(rec, "link", ilink) end
    set(rec, "quality", quality)
    set(rec, "itemLevel", itemLevel)
    set(rec, "minLevel", minLevel)
    set(rec, "stackCount", stackCount)
    set(rec, "sellPrice", sellPrice)
    return true
end

local function captureSpell(rec, id)
    if not (C_Item and C_Item.GetItemSpell) then return end
    local spellName, spellID = C_Item.GetItemSpell(id)
    set(rec, "spellName", spellName)
    set(rec, "spellID", spellID)
    spellID = clean(spellID)
    if spellID and C_Spell and C_Spell.GetSpellDescription then
        local text = clean(C_Spell.GetSpellDescription(spellID))
        if text and text ~= "" then rec.spellDescription = text end
    end
end

-- The raw tooltip, the ground truth the parse is read against. Kept only when the
-- client answered lines, so a cold read never wipes a warm one.
local function captureTooltipLines(rec, id)
    if not (C_TooltipInfo and C_TooltipInfo.GetItemByID) then return false end
    local data = C_TooltipInfo.GetItemByID(id)
    local lines = data and data.lines
    if type(lines) ~= "table" or #lines == 0 then return false end
    local out = {}
    for i, line in ipairs(lines) do
        local left, right = clean(line.leftText), clean(line.rightText)
        out[i] = { left = left or "" }
        if right and right ~= "" then out[i].right = right end
    end
    rec.tooltip = out
    return true
end

-- What the addon itself makes of the item today: the parsed entry
-- (TooltipCache.Get, copied), the usability verdict `/cm dump item` prints, and
-- the categories the Classifier claims it for.
--
-- `loaded` says the item's data is all there (a name and tooltip lines). The
-- cache still answers pending for such an item when its tooltip parses to no
-- effect (TooltipCache's partial-tooltip guard: a Craftsman's Writ, wrapping
-- paper, an Iron Shield Spike). For the probe that is a finished read, not a
-- loading one: the record keeps `parsed = nil` and `noEffect = true`, and is
-- complete. A read that has not loaded leaves an earlier parse alone. Once the cache's
-- bounded hold finalizes such an item (`effectless`, review F-002) the record reads the same.
-- The categories the Classifier claims item `id` for, as a plain copy.
local function captureClassified(rec, id)
    local C = KCM.Classifier
    local hits = C and C.MatchAny and C.MatchAny(id) or {}
    local classified = {}
    for i, key in ipairs(hits) do classified[i] = key end
    rec.classified = classified
end

-- A finished parse: the entry copied, and the usability verdict `/cm dump item` prints.
local function captureParsedEntry(rec, TC, id, entry)
    rec.parsed = SP.CopyPlain(entry)
    rec.noEffect = nil
    local ok, reason = TC.IsUsableByPlayer(id)
    rec.usable = ok and true or false
    rec.unusableReason = (not ok) and clean(reason) or nil
end

local function captureParse(rec, id, loaded)
    local TC = KCM.TooltipCache
    local entry = TC and TC.Get and TC.Get(id)
    local effectless = entry and entry.effectless
    if entry and not entry.pending and not effectless then
        captureParsedEntry(rec, TC, id, entry)
    elseif loaded or effectless then
        rec.parsed, rec.usable, rec.unusableReason = nil, nil, nil
        rec.noEffect = true
    end
    captureClassified(rec, id)
end

local function captureSeenBy(rec)
    local seen = {}
    if KCM.SpecHelper and KCM.SpecHelper.GetCurrent then
        local classID, specID, specKey = KCM.SpecHelper.GetCurrent()
        seen.classID, seen.specID, seen.specKey = clean(classID), clean(specID), clean(specKey)
    end
    seen.level = clean(UnitLevel and UnitLevel("player"))
    rec.seenBy = seen
end

--- Capture item `id` into its record, creating it on first sight. A later capture
--- refreshes the identity, instant, use-effect, tooltip and classifier fields and
--- leaves the sources alone (SP.MergeSource adds to them).
--- Answers the record and whether it is complete: the item had loaded (a
--- GetItemInfo name) and the client answered tooltip lines. A tooltip that loaded
--- but parses to nothing is complete (captureParse). An incomplete record carries
--- `pending = true` until a later capture completes it.
function SP.Capture(id, link)
    local items = SP.Store().items
    local rec = items[id]
    if not rec then
        rec = { id = id, firstSeen = now(), sources = {} }
        items[id] = rec
    end
    rec.id = id
    captureBuild(rec)
    captureInstant(rec, id)
    local loaded = captureInfo(rec, id, link)
    captureSpell(rec, id)
    local hasLines = captureTooltipLines(rec, id)
    local complete = loaded and hasLines
    captureParse(rec, id, complete)
    captureSeenBy(rec)
    rec.lastSeen = now()
    rec.pending = (not complete) or nil
    return rec, complete
end

-- ---------------------------------------------------------------------------
-- Sources, merged across probes
-- ---------------------------------------------------------------------------

-- Each merge takes the source's current row (nil on first sight) and answers the
-- new one.
local MERGE = {}

function MERGE.mouseover(prev)
    local row = prev or { count = 0 }
    row.count = (row.count or 0) + 1
    row.last = now()
    return row
end

-- One row per vendor NPC; a later visit to the same vendor replaces its row.
function MERGE.vendor(prev, npcID, data)
    local rows = prev or {}
    data.last = now()
    rows[npcID] = data
    return rows
end

-- The latest scan's listings and lowest unit buyout, and how many scans saw it.
function MERGE.auctionhouse(prev, _, data)
    data.scans = ((prev and prev.scans) or 0) + 1
    data.lastScan = now()
    return data
end

--- Merge one source into a record: `kind` is mouseover, vendor or auctionhouse
--- (the `auction` verb's data key, kept from the store's first schema);
--- `key` is the vendor's NPC ID; `data` is the source's row.
function SP.MergeSource(rec, kind, key, data)
    local merge = MERGE[kind]
    if not merge then return end
    rec.sources = rec.sources or {}
    rec.sources[kind] = merge(rec.sources[kind], key, data)
end
