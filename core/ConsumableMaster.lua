-- ConsumableMaster.lua — AceAddon entry point, DB bootstrap, slash registration.

local addonName, NS = ...
local KCM = NS

local addon = LibStub("AceAddon-3.0"):NewAddon(NS, addonName, "AceEvent-3.0", "AceConsole-3.0")
NS.addon = addon

-- The perf probe (the LibKa0s-Perf instance built in core/PerfSetup.lua), taken
-- as a LOAD-TIME upvalue rather than looked up through KCM on every call
-- (performance-§2). PerfSetup sits immediately after core/Namespace.lua in the
-- TOC, ahead of this file, precisely so this binding is the real instance.
-- It is nil-tolerant because the pure test layer and a build with the vendored
-- library omitted both load without PerfSetup publishing anything, and an
-- absent diagnostics harness must not break the addon's own function.
local Perf = KCM.Perf

-- Priority-list entries are opaque numeric IDs. Positive = itemID; negative
-- is a spell-sentinel whose absolute value is the spellID. Using a disjoint
-- numeric range lets every candidate-set / pins / blocked table stay keyed
-- by plain numbers — no schema change — while MacroManager, Ranker, and the
-- UI fork on the sign to render "/use item:<id>" vs "/cast <spell>".
--
-- Seed files compose spell entries with KCM.ID.AsSpell(spellID) for
-- readability, e.g. `KCM.ID.AsSpell(1231411)` for Recuperate.
KCM.ID = KCM.ID or {}
function KCM.ID.AsSpell(spellID) return -spellID end
function KCM.ID.IsSpell(id) return type(id) == "number" and id < 0 end
function KCM.ID.IsItem(id)  return type(id) == "number" and id > 0 end
function KCM.ID.SpellID(id) return (type(id) == "number" and id < 0) and -id or nil end

-- KCM.dbDefaults — the AceDB defaults tree — used to be declared here. It is
-- defaults/Profile.lua now (savedvariables-§2: one declaration site, and it is
-- the file whose name says what it holds). Nothing in this file needs it at
-- load: OnInitialize below reads it at PLAYER_LOGIN time, long after the whole
-- TOC has loaded.

function KCM:OnInitialize()
    self.db = LibStub("AceDB-3.0"):New("ConsumableMasterDB", KCM.dbDefaults, true)
    -- The seed probe's store, db.global.probe (core/SeedProbeStore.lua), built here
    -- because AceDB has just built db.global.
    if KCM.SeedProbe and KCM.SeedProbe.InitStore then KCM.SeedProbe.InitStore() end
    if KCM.Database and KCM.Database.RunMigrations then
        KCM.Database.RunMigrations()
    end

    -- The skin the active profile names (core/SkinSetup.lua), right after the store exists and
    -- its migrations ran: the owner registered at file load, before AceDB, and has worn Ka0s
    -- Default since. Before the launcher, the macro bar or any settings page is built, so the
    -- first paint is already the profile's skin (skinning-§2).
    if KCM.ApplySkinChoice then KCM.ApplySkinChoice() end

    -- The fade's config (LibKa0s#98; standalone-windows, *Fading in and out*; options-ui-§24),
    -- registered once for this addon's folder name, the owner every fade here names: the macro bar
    -- (modules/MacroBar.lua) and the library's own windows (the debug console, its copy window,
    -- the perf panel, the icon browser, the skin picker). A FUNCTION, read at every show and hide,
    -- so a Window tab write or a profile switch needs nothing else. The same registration grays the
    -- tab's two sliders while the fade is off (O.FadeRows' owner). A Widgets without the fader
    -- (a pre-v1.134.0 copy, or a degraded load) registers nothing.
    local Widgets = LibStub("LibKa0s-Widgets-1.0", true)
    if Widgets and Widgets.RegisterFade then
        Widgets.RegisterFade(addonName, function()
            return KCM.db and KCM.db.profile and KCM.db.profile.general
        end)
    end

    -- THE `disabled` HOLD, TAKEN FROM THE STORED PATH, and taken HERE because
    -- this is the first moment the path can be read: AceDB built the profile one
    -- line above. It is not a special case -- it is the same call the checkbox
    -- and `/cm disable` make (core/LifecycleSetup.lua's KCM.OnEnabledChanged),
    -- which is what stops "disabled at login" and "disabled by the player" being
    -- two code paths that can disagree.
    --
    -- BEFORE AceAddon calls KCM:OnEnable, which is what makes the guard at the
    -- foot of this file the whole of the login story: a player who logs in with
    -- the addon off never registers an event in the first place.
    if KCM.OnEnabledChanged then
        KCM.OnEnabledChanged(not (self.db.profile and self.db.profile.enabled == false))
    end

    -- PROFILE CALLBACKS (options-ui-§12). Defined below, beside `afterReset` --
    -- the resync they run -- and reached as a FIELD so the call resolves at run
    -- time rather than needing the local in lexical scope up here.
    if KCM.RegisterProfileCallbacks then KCM.RegisterProfileCallbacks(self) end

    -- The launcher, AFTER the db exists and the migrations have run
    -- (launcher-§1). core/LauncherSetup.lua hands the library a THUNK for
    -- `db.global.minimap` precisely so this is the moment the table is read:
    -- AceDB built it three lines above and a table captured at file load would
    -- be one this one replaced. Idempotent by the library's own contract, so a
    -- second call from a login handler cannot draw a second button.
    --
    -- Nil on a degraded install -- core/LauncherSetup.lua publishes no stub,
    -- exactly as core/PerfSetup.lua publishes none.
    if KCM.Launcher then KCM.Launcher:Register() end
    self:RegisterChatCommand("cm", "OnSlashCommand")
    self:RegisterChatCommand("consumablemaster", "OnSlashCommand")
    -- Panel registration is driven by the PLAYER_LOGIN / ADDON_LOADED
    -- bootstrap in settings/Panel.lua. AceAddon OnInitialize runs before
    -- PLAYER_LOGIN, so Settings.RegisterAddOnCategory may not be ready
    -- here on every client build — relying on the bootstrap is more robust.
    --
    -- No boot summary is emitted here: the debug flag is session-only and off at
    -- login, so a load-time line would be gated off and never render. The
    -- lifecycle summary rides the DebugLog.SetEnabled seam instead, as the [Init]
    -- line emitted on debug-enable (debug-logging-§5/debug-logging-§8).
end

-- ---------------------------------------------------------------------------
-- Pipeline — orchestrates Selector → MacroManager for every category.
-- ---------------------------------------------------------------------------
-- All event handlers enqueue a recompute via RequestRecompute; RequestRecompute
-- coalesces calls within the same frame by gating on `_recomputePending` and
-- scheduling a single `C_Timer.After(0, ...)` (see docs/data-flow.md,
-- "Pull-based, frame-coalesced").
--
-- Recompute itself walks KCM.Categories.LIST, asks Selector for the best-owned
-- item, and passes the result to MacroManager. MacroManager handles early-out
-- (unchanged body), combat deferral, and the actual Blizzard API calls.

KCM.Pipeline = KCM.Pipeline or {}
local P = KCM.Pipeline

-- The session debug gate, in one place instead of once per log site. It stays a
-- PREDICATE rather than a logging wrapper on purpose: KCM.Debug's arguments
-- (tostring calls, CalcSummary) must not be evaluated when debug is off, which
-- is the debug-logging-§4 zero-alloc rule these paths are written to. It also reads
-- KCM.State directly, exactly as the inline sites did — not KCM.Debug.IsOn,
-- which consults the DebugLog console first and is therefore a different gate.
local function isDebugOn()
    if KCM.State and KCM.State.debug then return true end
    return false
end

-- QUIET STEADY STATE (debug-logging-§9). A repeating path logs on a CHANGE of
-- its own summary, never on every pass; and an error a repeating path catches
-- is one line per distinct error, not one per pass (debug-logging-§8).
--
-- All of that is the CONSOLE'S (LibKa0s v1.65.0): a "log once" line goes
-- through KCM.DebugOnce and a "log when it changes" line whose text is its own
-- summary through KCM.DebugChanged (core/Debug.lua), both re-armed by the
-- console on Clear and on turning logging on. Since LibKa0s v1.129.0 the
-- console also COUNTS the calls a change-gated line held back, so the line that
-- finally logs ends `(after N unchanged passes)` (core/DebugLogSetup.lua's
-- unchangedSuffix, DebugLogGates minor 2), which retired the host's own
-- counted gate (CM-17). Its users are the [Scan] and no-write [Calc] pass
-- summaries and the oversize line. Every caller reaches it behind its own debug
-- gate, so with logging off nothing is built or compared; with no console a
-- gated line writes nothing (core/Debug.lua).

-- The reasons whose passes repeat with nothing changed: every bag update and
-- every bag item's info arriving. Their [Scan] and no-write [Calc] lines are
-- change-gated; every other reason (world entry, a spec change, a command, a
-- profile act) is an edge and always logs.
local REPEATING_REASON = { bag_update_delayed = true, item_info_received = true }

function P.RecomputeOne(catKey, scoreCache, reason)
    if not KCM.Categories or not KCM.Selector or not KCM.MacroManager then
        return
    end
    local cat = KCM.Categories.Get and KCM.Categories.Get(catKey)
    if not cat then return end
    if cat.composite then
        -- Composite categories don't pick from their own bag set; their
        -- macro body is assembled from the picks the underlying single
        -- categories already produced (Selector.PickBestForCategory is pure
        -- and idempotent, so calling it again per sub-cat inside
        -- SetCompositeMacro is fine — and the same scoreCache flows through
        -- so any item that overlaps multiple categories isn't re-parsed).
        return KCM.MacroManager.SetCompositeMacro(cat, scoreCache)
    end
    if cat.poison and KCM.Poison then
        -- The rogue poison category (issue #47): one key, a model per client,
        -- owned by modules/Poison.lua -- Forever's per-hand family picks, or
        -- Retail's next missing poison spell.
        return KCM.Poison.Recompute(cat, scoreCache)
    end
    if cat.perHand then
        -- Per-hand categories (weapon enchants) don't have one "best" pick;
        -- each equipped weapon gets its own affinity-filtered pick and the
        -- two feed a single macro body (main hand = slot 16, off hand = 17).
        local mh = KCM.Selector.PickBestForSlot(catKey, 16, scoreCache)
        local oh = KCM.Selector.PickBestForSlot(catKey, 17, scoreCache)
        return KCM.MacroManager.SetWeaponEnchantMacro(cat, mh, oh)
    end
    local pick = KCM.Selector.PickBestForCategory(catKey, nil, scoreCache)
    return KCM.MacroManager.SetMacro(cat.macroName, pick, catKey)
end

-- Master enable, ASKED OF THE LATCH rather than of the stored flag.
--
-- Through 1.6.2 this function was the stored flag's ONLY consumer in the whole
-- addon, which is what made `disabled` a draw gate: nine events stayed
-- registered, the bus stayed subscribed and the macro bar stayed on screen,
-- while this one read skipped the macro write pass (anti-pattern #85). The flag
-- now drives core/LifecycleSetup.lua's latch, and by the time a recompute could
-- reach here while disabled there is no longer a bus subscription to carry it.
--
-- It is kept, and it reads the LATCH, so that the `perf` hold gates the write
-- pass too: a capture's suspended arm must not rewrite macros either, and one
-- question with one answer is the whole point of the latch. The stored-flag read
-- stays as the fallback for a build with no LibKa0s and therefore no latch.
local function macrosEnabled()
    if KCM.IsStoodDown and KCM.IsStoodDown() then return false end
    return not (KCM.db and KCM.db.profile and KCM.db.profile.enabled == false)
end

-- A category's recompute raised. Every pass retries it, so the line is once per
-- distinct error for the logging window (debug-logging-§8), not once per pass.
local function traceRecomputeFailure(catKey, err)
    if not (isDebugOn() and KCM.DebugOnce) then return end
    local msg = tostring(err)
    KCM.DebugOnce("recompute:" .. tostring(catKey) .. ":" .. msg,
        "Macro", "%s recompute failed: %s", catKey, msg)
end

-- One write pass over every category, returning the tally the Calc line
-- reports. A "deferred" answer is HELD, not rewritten: it is counted apart, so
-- a pass in combat reads `rewrote 0/16 (skipped 13, held 3)` rather than
-- claiming three writes that have not happened. An "error" answer (a refused
-- write, such as a full macro quota) is FAILED and counted apart too, so a pass
-- that wrote nothing stays a no-write pass and stays change-gated.
local function runMacroPass(reason)
    -- Per-pass score cache. `fields[id]` memoizes GetItemInfo +
    -- TooltipCache.Get so items appearing across multiple categories
    -- (pot HOT scans, overlapping seeds) don't re-parse tooltips.
    -- `[catKey][id]` memoizes the per-category score. Passing nil (as
    -- /cm dump / panel renders do) falls back to the uncached path.
    local scoreCache = { fields = {} }
    local rewrote, skipped, total, held, failed = 0, 0, 0, 0, 0
    for _, cat in ipairs(KCM.Categories.LIST) do
        -- Isolate each category so one bad scorer can't break the other
        -- fifteen macros. One pcall per category per recompute (16 per
        -- frame at peak — `KCM.Categories.LIST` in defaults/Categories.lua
        -- carries 14 single categories plus HP_AIO and MP_AIO) is cheap.
        total = total + 1
        local ok, res = pcall(P.RecomputeOne, cat.key, scoreCache, reason)
        if not ok then
            traceRecomputeFailure(cat.key, res)
        elseif res == "unchanged" then
            skipped = skipped + 1
        elseif res == "deferred" then
            held = held + 1
        elseif res == "error" then
            failed = failed + 1
        elseif res ~= nil then
            rewrote = rewrote + 1   -- created / edited
        end
    end
    return rewrote, skipped, total, held, failed
end

-- Re-arm the per-reason gates under `prefix`, one for each repeating reason.
local function forgetRepeating(prefix)
    if not KCM.DebugForget then return end
    for reason in pairs(REPEATING_REASON) do KCM.DebugForget(prefix .. reason) end
end

-- The pass's one [Calc] line. A pass that wrote something always logs: its
-- [Macro] lines need the reason. A no-write pass on a repeating reason logs
-- only when its summary moved (debug-logging-§9's quiet steady state): a
-- dungeon's worth of loot that changes no pick is one line, not hundreds. ONE
-- GATE PER REASON: bag updates and item-info events take turns while looting,
-- and through one gate each would look like a change from the other.
local function traceCalc(reason, rewrote, skipped, total, held, failed)
    local summary = P.CalcSummary(reason, rewrote, total, skipped, held, failed)
    if rewrote > 0 or not REPEATING_REASON[reason] then
        forgetRepeating("calc:")
        KCM.Debug("Calc", "%s", summary)
        return
    end
    if KCM.DebugChanged then KCM.DebugChanged("calc:" .. reason, "Calc", "%s", summary) end
end

-- How many passed-over items one line names; the rest are counted.
local PASSED_OVER_MAX = 10

-- One category's `[Calc] FOOD passed over: 900002 (level 80 < 90)` line: what is in the bags and
-- cannot be picked, and why. Change-gated per category, so an unchanged bag says it once; a category
-- with nothing passed over says nothing and re-arms its line.
local function tracePassedOver(catKey)
    local rows = KCM.Selector.PassedOver(catKey)
    local key = "passed:" .. catKey
    if #rows == 0 then return KCM.DebugForget(key) end
    local parts = {}
    for i = 1, math.min(#rows, PASSED_OVER_MAX) do
        parts[i] = ("%s (%s)"):format(tostring(rows[i].id), rows[i].reason)
    end
    local more = #rows > PASSED_OVER_MAX and (" (+%d more)"):format(#rows - PASSED_OVER_MAX) or ""
    KCM.DebugChanged(key, "Calc", "%s passed over: %s", catKey, table.concat(parts, ", ") .. more)
end

-- After the pass, behind the caller's gate. One pcall a category, as the pass itself has: a line
-- that cannot be built must never cost the pass its refresh.
local function traceAllPassedOver()
    if not (KCM.DebugChanged and KCM.Selector.PassedOver) then return end
    for _, cat in ipairs(KCM.Categories.LIST) do
        local ok, err = pcall(tracePassedOver, cat.key)
        if not ok then traceRecomputeFailure(cat.key, err) end
    end
end

-- Tell the panel and the macro bar the pass is done.
--
-- Pipeline → panel refresh crosses a feature boundary, so it is published
-- on the bus (architecture-§4); the options layer owns the sole PANEL_REFRESH
-- receiver and debounces the rebuild so a burst of GET_ITEM_INFO_RECEIVED
-- events collapses into one rebuild. Falls back to a direct call if the bus
-- hasn't loaded (defensive; Bus.lua loads before any event fires).
local function publishRefresh()
    if KCM.bus and KCM.bus.SendMessage then
        KCM.bus:SendMessage(KCM.MSG.PANEL_REFRESH)
        -- Macro bar repaint rides its own message: it is undebounced (a live
        -- on-screen bar should track the macro it just rewrote) and it must not
        -- be coupled to whether a settings page happens to be open.
        KCM.bus:SendMessage(KCM.MSG.MACROBAR_REFRESH)
    elseif KCM.Options and KCM.Options.RequestRefresh then
        KCM.Options.RequestRefresh()
    elseif KCM.Options and KCM.Options.Refresh then
        KCM.Options.Refresh()
    end
end

-- IN COMBAT THE SCORING WALK WAITS FOR REGEN (PF-CM-01, perf capture
-- 20261210-120233: three ~7 ms passes mid-fight, each longer than a frame).
-- Under lockdown every write a pass could make is only queued (MacroManager's
-- queueForCombat), so the walk buys nothing a player can see before regen:
-- the bar's icon reads the stored pick, which only a landed write stamps, and
-- flyout content is frozen in combat by the bar itself. What IS seen stays
-- live: the pass still publishes MACROBAR_REFRESH (counts read from the bags)
-- and PANEL_REFRESH. The reasons are kept, each once, in arrival order, and
-- KCM:OnRegenEnabled asks for one pass naming them all.
local deferredSeen, deferredOrder = {}, {}

-- A request's reason, at debug. A repeating reason (every bag update in a
-- fight) is change-gated as the no-write [Calc] line it stands in for is.
local function traceDeferred(reason)
    local line = "deferred to regen: reason=" .. reason
    if REPEATING_REASON[reason] then
        if KCM.DebugChanged then KCM.DebugChanged("calcdefer:" .. reason, "Calc", "%s", line) end
        return
    end
    KCM.Debug("Calc", "%s", line)
end

local function deferPass(reason)
    reason = tostring(reason)
    if not deferredSeen[reason] then
        deferredSeen[reason] = true
        deferredOrder[#deferredOrder + 1] = reason
    end
    if isDebugOn() then traceDeferred(reason) end
end

local function dropDeferred()
    for i = #deferredOrder, 1, -1 do
        deferredSeen[deferredOrder[i]] = nil
        deferredOrder[i] = nil
    end
end
P.DropDeferred = dropDeferred

--- The pass a fight deferred, as one reason (`regen_deferred:a+b`), clearing
--- the hold; nil when nothing was asked for in combat.
function P.TakeDeferred()
    if #deferredOrder == 0 then return nil end
    local reason = "regen_deferred:" .. table.concat(deferredOrder, "+")
    dropDeferred()
    if isDebugOn() then forgetRepeating("calcdefer:") end
    return reason
end

--- What waits for regen, for `/cm diagnostics`: the reasons, or "none".
function P.DeferredSummary()
    if #deferredOrder == 0 then return "none" end
    return table.concat(deferredOrder, "+")
end

local function writePass(reason)
    if InCombatLockdown and InCombatLockdown() then
        deferPass(reason)
        return
    end
    local rewrote, skipped, total, held, failed = runMacroPass(reason)
    if isDebugOn() then
        traceCalc(reason, rewrote, skipped, total, held, failed)
        -- The combat queue as the pass left it, change-gated: one line when
        -- the held set moves, never one per macro per pass.
        if KCM.MacroManager and KCM.MacroManager.TraceHeld then KCM.MacroManager.TraceHeld() end
        traceAllPassedOver()
    end
end

function P.Recompute(reason)
    if not KCM.Categories or not KCM.Categories.LIST then return end
    -- Perf bucket. One bracket around the whole pass — at most one call per
    -- frame, since RequestRecompute coalesces — covering the 16-category walk,
    -- the composite re-picks and every macro write; in combat, only the
    -- deferral and the refresh (PF-CM-01). Gated the same way the
    -- cooldown bracket is, and for the same reason: Note() records whether or
    -- not a capture is open.
    local perfT0 = (Perf and Perf.on) and debugprofilestop() or nil
    -- Master enable gates only the macro write loop; the panel refresh below
    -- runs whenever a recompute does. While the addon is disabled no recompute
    -- arrives, though: the stand-down drops GET_ITEM_INFO_RECEIVED
    -- (UnregisterAllEvents, core/LifecycleSetup.lua) and the options bus
    -- target's PANEL_REFRESH (settings/OptionsShim.lua). An item row in a
    -- panel opened while disabled hydrates itself instead, through a one-shot
    -- LoadItem (KCM.HydrateItem, core/ItemSetup.lua, #40). Macros keep their
    -- last-written body until standUp's RequestRecompute
    -- (core/LifecycleSetup.lua) runs on the off->on transition.
    -- In combat the write pass is deferred to regen (writePass), and the
    -- refresh below still goes out.
    if macrosEnabled() then
        writePass(reason)
    elseif isDebugOn() then
        KCM.Debug("Calc", "skipped writes (disabled): reason=%s", tostring(reason))
    end
    publishRefresh()
    if perfT0 then Perf.Note("recompute", debugprofilestop() - perfT0) end
end

-- Event/UI → pipeline recompute goes over the bus. Falls back to the direct
-- coalescing entry if the bus is somehow absent.
local function requestRecompute(reason)
    if KCM.bus and KCM.bus.SendMessage then
        KCM.bus:SendMessage(KCM.MSG.RECOMPUTE, reason)
    elseif KCM.Pipeline and KCM.Pipeline.RequestRecompute then
        KCM.Pipeline.RequestRecompute(reason)
    end
end

function P.RequestRecompute(reason)
    KCM._recomputePending = true
    KCM._recomputeReason  = reason or KCM._recomputeReason or "unknown"
    if KCM._recomputeScheduled then return end
    KCM._recomputeScheduled = true
    -- C_Timer.After(0, ...) defers to the end of the current frame, which
    -- collapses a flurry of events (e.g. multiple BAG_UPDATE_DELAYED during
    -- loot) into a single pipeline run.
    -- KCM.After rather than a bare C_Timer.After, so a stand-down cancels it (core/Namespace.lua);
    -- the cancel clears the scheduled flag, or the first request after the stand-up would never arm.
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

-- ---------------------------------------------------------------------------
-- Event handlers
-- ---------------------------------------------------------------------------
-- All handlers route through Pipeline.RequestRecompute; none of them touch
-- macro APIs directly. This keeps Selector/Ranker/Classifier on the
-- unprotected path and leaves MacroManager as the sole caller of
-- CreateMacro/EditMacro.

-- Classify one bag item into any matching categories and, for each match
-- that isn't already in the shipped seed, record it in the bucket's
-- `discovered` set. Shared between the bulk bag pass (PEW,
-- BAG_UPDATE_DELAYED) and the per-item retry triggered by
-- GET_ITEM_INFO_RECEIVED — which exists because `Classifier.Match` returns
-- false for items whose tooltip isn't loaded yet. Without the retry, an
-- item present in bags from /reload silently gets skipped on first
-- discovery pass and never re-enters the candidate set until bags change.
-- Is this item already in the category's shipped seed? Seeds are small arrays,
-- so a linear scan beats building a set per pass.
local function isSeeded(catKey, itemID)
    local seed = KCM.SEED and KCM.SEED[catKey] or {}
    for _, sid in ipairs(seed) do
        if sid == itemID then return true end
    end
    return false
end

-- The spec key a discovery is filed under, resolved PER CATEGORY: only
-- spec-aware categories get one, and a non-spec-aware category must file at the
-- category root (nil).
local function discoverySpecKey(cat)
    if cat and cat.specAware and KCM.SpecHelper then
        local _, _, key = KCM.SpecHelper.GetCurrent()
        return key
    end
    return nil
end

-- Record one discovery, reporting 1 if it was new. When `outNew` is passed
-- (bulk pass) we collect discovered IDs there for the pass summary; when it's
-- nil (standalone item_info_received retry) we print the per-item line.
local function recordDiscovery(catKey, itemID, specKey, reason, nowUnix, outNew)
    if not KCM.Selector.MarkDiscovered(catKey, itemID, specKey, nowUnix) then return 0 end
    if outNew then
        outNew[#outNew + 1] = itemID
    elseif isDebugOn() then
        KCM.Debug("Scan", "discovered %s id=%s (reason=%s)",
            catKey, itemID, tostring(reason))
    end
    return 1
end

local function discoverOne(itemID, reason, nowUnix, outNew)
    if not (itemID and KCM.Classifier and KCM.Classifier.MatchAny
            and KCM.Selector and KCM.Selector.MarkDiscovered) then
        return 0
    end
    local added = 0
    local hits = KCM.Classifier.MatchAny(itemID)
    -- Zero-hit (item isn't a consumable we manage) is the common case on every
    -- bag update and is intentionally NOT logged per-item — the bulk pass in
    -- runAutoDiscovery emits one summary line instead.
    --
    -- `nowUnix` defaults once, before the loop, so every bucket touched in one
    -- pass carries the same timestamp.
    nowUnix = nowUnix or time()
    for _, catKey in ipairs(hits) do
        if not isSeeded(catKey, itemID) then
            local specKey = discoverySpecKey(KCM.Categories.Get(catKey))
            added = added + recordDiscovery(catKey, itemID, specKey, reason, nowUnix, outNew)
        end
    end
    return added
end

-- The pass's one [Scan] line. On a repeating reason it is change-gated
-- (debug-logging-§9): a bag update that leaves the same item set and finds
-- nothing new is the steady state, and it logs nothing. A pass with a new item
-- differs by construction, so a discovery is never hidden.
local function traceScan(reason, scanned, newIds)
    table.sort(scanned)
    table.sort(newIds)
    local scannedList, newList = table.concat(scanned, ","), table.concat(newIds, ",")
    local fmt = "reason=%s scanned %s items, %s new. Scanned=[%s]. New=[%s]"
    if REPEATING_REASON[reason] then
        if KCM.DebugChanged then
            KCM.DebugChanged("scan", "Scan", fmt, reason, #scanned, #newIds, scannedList, newList)
        end
        return
    end
    KCM.Debug("Scan", fmt, reason, #scanned, #newIds, scannedList, newList)
end

local function runAutoDiscovery(reason)
    if not (KCM.BagScanner and KCM.Classifier) then return 0 end
    local counts = KCM.BagScanner.Scan()
    local discovered = 0
    local nowUnix = time()
    -- Only build the scanned/new lists when debug is on (debug-logging-§4 zero-alloc
    -- gate) — this runs on every BAG_UPDATE_DELAYED. `newIds`, when non-nil, is
    -- the accumulator discoverOne fills instead of printing per-item lines.
    local debugOn = KCM.Debug and KCM.Debug.IsOn and KCM.Debug.IsOn()
    local scanned = debugOn and {} or nil
    local newIds  = debugOn and {} or nil
    for id in pairs(counts) do
        if scanned then scanned[#scanned + 1] = id end
        discovered = discovered + discoverOne(id, reason, nowUnix, newIds)
    end
    if debugOn and KCM.Debug then traceScan(reason, scanned, newIds) end
    return discovered
end

-- Expose for manual invocation from /cm resync and tests.
KCM.Pipeline.RunAutoDiscovery = runAutoDiscovery

-- Discovery, then the stale-discovered sweep: login's pass, shared with the
-- stand-up (core/LifecycleSetup.lua) because PLAYER_ENTERING_WORLD does not
-- fire again on a re-enable and bags looted while disabled must still count.
-- The sweep runs after discovery so freshly-bumped timestamps survive it, and
-- before the caller's recompute so the first pick sees the cleaned set.
local function discoverAndSweep(reason)
    runAutoDiscovery(reason)
    if KCM.Selector and KCM.Selector.SweepStaleDiscovered then
        KCM.Selector.SweepStaleDiscovered(time())
    end
end

KCM.Pipeline.DiscoverAndSweep = discoverAndSweep

-- `/cm gc` (issue #15): the same sweep on demand, then the recompute the login
-- and stand-up callers run themselves, so a pick that pointed at a swept entry
-- is re-picked and an open Macros tab repaints. Answers totalSwept, touchedCats.
-- Kept apart from discoverAndSweep so neither caller of that one recomputes twice.
local function sweepNow(reason)
    KCM.Pipeline.RunAutoDiscovery(reason)
    local swept, cats = 0, 0
    if KCM.Selector and KCM.Selector.SweepStaleDiscovered then
        swept, cats = KCM.Selector.SweepStaleDiscovered(time())
    end
    KCM.Pipeline.Recompute(reason)
    return swept, cats
end

KCM.Pipeline.SweepNow = sweepNow

-- Pure recompute-summary formatter (debug-logging-§8/debug-logging-§9, unit-tested).
-- `held`, the writes the pass queued for combat's end, and `failed`, the writes
-- the client refused, are each named only when there are any, so an ordinary
-- line reads as it always has.
function KCM.Pipeline.CalcSummary(reason, rewrote, total, skipped, held, failed)
    local heldPart = (held and held ~= 0) and (", held " .. tostring(held)) or ""
    local failedPart = (failed and failed ~= 0) and (", failed " .. tostring(failed)) or ""
    return ("reason=%s rewrote %s/%s (skipped %s%s%s)"):format(
        tostring(reason), tostring(rewrote), tostring(total), tostring(skipped), heldPart, failedPart)
end

-- A hand-written reset USED TO LIVE HERE, naming three profile keys by hand:
-- categories, statPriority and the master enable. That was the whole profile as
-- this addon knew it when the function was written, and it is the shape that
-- quietly stops being true -- anything a later version stores beside them
-- survived a reset that took everything around it.
--
-- The reset is `db:ResetProfile()` now, inside KCM.ResetAllToDefaults below
-- (options-ui-§12). AceDB empties the profile IN PLACE, so anything holding
-- KCM.db.profile keeps the live table, and merges KCM.dbDefaults.profile back
-- over it -- which restores those three and everything else, without a list
-- here to keep current.

-- The resync half. Order matters: invalidate → discover → recompute, so
-- discovery sees a cleared cache and recompute sees the refreshed discovered
-- set. Deliberately three explicit guarded calls rather than a data-driven
-- loop — InvalidateAll takes no argument while the other two take `reason`.
local function afterReset(reason)
    if KCM.TooltipCache and KCM.TooltipCache.InvalidateAll then
        KCM.TooltipCache.InvalidateAll()
    end
    if KCM.Pipeline and KCM.Pipeline.RunAutoDiscovery then
        KCM.Pipeline.RunAutoDiscovery(reason)
    end
    if KCM.Pipeline and KCM.Pipeline.Recompute then
        KCM.Pipeline.Recompute(reason)
    end
end

-- Text typed into a settings box and not saved goes with the profile it was typed for. No settings
-- row is a text box today; the library asks every host for the call, so a first one is covered.
local function dropUnsavedText()
    local H = KCM.Settings and KCM.Settings.Helpers
    if H and H.DropSaveDrafts then H.DropSaveDrafts() end
end

--- Register the profile callbacks. This addon had none.
---
--- Every macro this addon writes is computed from db.profile. Switching, copying
--- or resetting a profile replaces every stored value at once and nothing here
--- reacted: the macros on the player's bars stayed the OUTGOING profile's until
--- something else happened to trigger a recompute, and the migrations never ran on
--- an incoming profile a copy could have authored at an older schema version. It
--- went unnoticed because nothing in this addon switched profiles -- until
--- options-ui-§12 made the GLOBAL RESET a profile reset, which fires the same event
--- and needs the same reaction.
---
--- `afterReset` above is the resync, and it is the whole reaction an incoming
--- profile needs -- which is why KCM.ResetAllToDefaults no longer calls it
--- directly. One path, not two.
---
--- ONE REACTION, FOR ALL THREE EVENTS, in this order:
---
---   1. the act's one log line (below);
---   2. the migrations, for an incoming profile an older build wrote, then text typed into a
---      settings box and not saved is forgotten (LibKa0s v1.151.0's save box);
---   3. on a switch or a copy, the macro FINGERPRINTS are forgotten. The macros
---      are account-wide and `macroState` is per profile, so the incoming
---      profile's fingerprints describe the bodies IT last wrote -- not what the
---      account's macros hold now, which is the outgoing profile's. Where the two
---      happen to agree, MacroManager's "unchanged" early-out would skip the write
---      and leave the outgoing profile's body live. A reset needs nothing here: it
---      empties `macroState` with the rest of the profile;
---   4. the resync, which rewrites every macro against the incoming profile;
---   5. PROFILE_CHANGED on the bus, the message this addon's surfaces rebuild off
---      (options-ui-§12). AFTER the resync, so the macro bar re-applies itself
---      against macros that already carry the incoming profile's bodies. The
---      pipeline's MACROBAR_REFRESH is not enough on its own: it repaints icons
---      and counts, and a new profile brings a new anchor, grid, slot order,
---      shown set, lock and enable state, which only MacroBar.Update applies.
function KCM.RegisterProfileCallbacks(target)
    local db = target and target.db
    if not (db and db.RegisterCallback) then return end

    -- The one log line a profile-wide act gets (debug-logging-§10): AceDB replaced
    -- the whole profile, which is not a batch through the helper, so the HANDLER
    -- logs it, worded by the event. Its line is the whole act, so it silences any
    -- bulk bracket open around it -- the seam's ConsumeResetCount marks the open
    -- bracket as a profile reset -- one line in total, never this one plus an
    -- `outer: N rows`. A reset and a copy replace the profile's rows and carry
    -- the [Set] tag; a switch rewrites no rows and takes the `[Profile]` trace
    -- MultiMeters and KickCD carry.
    --
    -- The reset's row count is there when KCM.ResetAllToDefaults drove it: that
    -- wraps db:ResetProfile() in the seam's ResetCounted, which counts the rows
    -- off their defaults BEFORE AceDB replaces the profile. AceDBOptions' own
    -- Reset Profile button gives no earlier hook, so its line carries no count.
    local function trace(event, d, key)
        local H = KCM.Settings and KCM.Settings.Helpers
        local S = H and H.schema
        local count = S and S.ConsumeResetCount()
        if not isDebugOn() then return end
        local name = d and d.GetCurrentProfile and d:GetCurrentProfile()
        if event == "OnProfileReset" and count then
            KCM.Debug("Set", "reset profile '%s' to defaults: %s rows", tostring(name), tostring(count))
        elseif event == "OnProfileReset" then
            KCM.Debug("Set", "reset profile '%s' to defaults", tostring(name))
        elseif event == "OnProfileCopied" then
            KCM.Debug("Set", "copied profile '%s' → '%s'", tostring(key), tostring(name))
        else
            KCM.Debug("Profile", "switched to '%s'", tostring(name))
        end
    end

    -- A deletion touches a profile that is not the live one, so it re-applies nothing: one line.
    local function traceDeleted(_, _, name)
        if isDebugOn() then KCM.Debug("Set", "deleted profile '%s'", name) end
    end

    -- The incoming profile brought up to this build, before anything reads it.
    local function readyIncoming()
        if KCM.Database and KCM.Database.RunMigrations then
            KCM.Database.RunMigrations()
        end
        -- AFTER the migrations, because a box on screen goes back to what the new profile stores.
        dropUnsavedText()
    end

    local FORGETS_FINGERPRINTS = { OnProfileChanged = true, OnProfileCopied = true }

    local function reload(reason)
        return function(event, d, key)
            trace(event, d, key)
            -- FIRST, the first-run skin picker down, quietly (core/SkinSetup.lua): a showing
            -- belongs to the profile it opened on, and taking it down puts back a pending preview
            -- (the stored skin, through the library's revert), so it lands before
            -- KCM.ApplySkinChoice below and the new profile's whole choice is the last skin
            -- written. A new or reset profile still shows it, fresh, below.
            if KCM.HideSkinPicker then KCM.HideSkinPicker() end
            -- THE LATCH NEXT, because the incoming profile can carry a
            -- different `enabled` and everything below it is a feature: the
            -- resync writes macros and the bus message repaints surfaces, and
            -- neither may run for a profile that arrives switched off. A switch
            -- INTO an enabled profile stands the addon up here, so the resync
            -- below runs against live registrations rather than into the void
            -- (slash-commands-§7's "the AceDB profile callbacks survive").
            if KCM.ReevaluateEnabled then KCM.ReevaluateEnabled() end
            readyIncoming()
            -- The new profile's skin (skinning-§2: a switch, copy or reset re-applies the
            -- choice), after its migrations and before anything rebuilds against it.
            -- Skin:SetChoice repaints every recorded frame and fires OnLooksChanged whether or
            -- not the macro bar or a page was ever built, and it is idempotent, so a profile that
            -- names the skin already worn repaints nothing.
            if KCM.ApplySkinChoice then KCM.ApplySkinChoice() end
            -- The first-run skin picker (core/SkinSetup.lua): a new or reset profile starts from
            -- the defaults, `skin.pickerSeen` false, so it shows, a fresh showing over the new
            -- profile's skin; one that has seen it stays down. After the latch, so a profile
            -- with the addon switched off shows nothing.
            if KCM.MaybeShowSkinPicker then KCM.MaybeShowSkinPicker() end
            if FORGETS_FINGERPRINTS[event] and KCM.MacroManager and KCM.MacroManager.InvalidateState then
                KCM.MacroManager.InvalidateState()
            end
            afterReset(reason)
            if KCM.bus and KCM.bus.SendMessage and KCM.MSG then
                KCM.bus:SendMessage(KCM.MSG.PROFILE_CHANGED, reason)
            end
        end
    end

    db.RegisterCallback(target, "OnProfileChanged", reload("profile_changed"))
    db.RegisterCallback(target, "OnProfileCopied",  reload("profile_copied"))
    db.RegisterCallback(target, "OnProfileReset",   reload("profile_reset"))
    db.RegisterCallback(target, "OnProfileDeleted", traceDeleted)
end

--- Restore every SESSION-ONLY schema row to its default.
---
--- options-ui-§12 makes this half of the global reset a MUST, and it is the half a
--- profile reset by construction cannot do: a session-only row's storage is its own
--- `set()` (settings/General.lua's debug console row), not the db, so `db:ResetProfile()`
--- cannot reach it and the row outlives a reset that took everything around it. The
--- debug console's visibility is the addon's only such row today, and the sweep is
--- written off the `sessionOnly` FLAG rather than off that one path so a second one
--- is covered the day it is declared.
---
--- Reached through KCM.Settings at CALL time and silent when it is not there: this
--- file loads long before settings/, and on a degraded load (no LibKa0s / AceGUI)
--- there is no schema to walk and nothing session-only to restore.
---
--- WHICH ROWS is the shared veto's call, not this loop's: settings/OptionsSetup.lua
--- names it once as KCM.Settings.VetoedFromResetAll and hands the same function to
--- the library as its descriptor's `skipRestoreAll` (options-ui-§3). It refuses
--- the Profiles page and every profile-resident row, which leaves exactly the
--- session rows. This is the only reset loop the addon runs, on the degraded arm
--- as on the live one, so it is the one the rule's "shared with the degradation
--- stub's own reset loop" means.
local function restoreSessionRows()
    local S = KCM.Settings
    local seam = S and S.Helpers and S.Helpers.schema
    local vetoed = S and S.VetoedFromResetAll
    if not (seam and vetoed) then return end
    for _, row in ipairs(seam.AllRows()) do
        if not vetoed(row) then seam.ApplyDefault(row) end
    end
end

-- The rows a profile reset reaches, for the seam's changed-row count: every row
-- carrying a default except the ones no reset may touch (the minimap button's,
-- which lives in db.global). The seam already skips the sessionOnly rows.
local function countedByProfileReset(row)
    return not (row.default == nil or row.neverReset)
end

--- Reset the ACTIVE PROFILE to the shipped defaults, and the same act as
--- AceDBOptions' own Reset Profile (options-ui-§12).
---
--- The resync is NOT called from here any more. `db:ResetProfile()` fires
--- OnProfileReset, and the handler KCM:OnInitialize registers runs `afterReset` --
--- so the invalidate → discover → recompute pass happens on exactly one path,
--- which is the path a profile SWITCH takes too. Calling it here as well would run
--- the pipeline twice for one action.
---
--- THE WHOLE ACT LIVES HERE, not at either door, so the two doors cannot diverge:
--- the Master controls tab's [Reset all settings] and `/cm resetall` both raise
--- core/SlashCommands.lua's KCM_CONFIRM_RESET, whose OnAccept is the only caller,
--- and everything a door used to add on its own is in this function instead
--- (ConsumableMaster-R-08): the combat refusal, the session sweep, the profile
--- reset and the repaint. A door that wants to differ has nothing left to differ in.
---
--- REFUSED IN COMBAT, BEFORE ANY WRITE. The DB wipe itself is combat-safe
--- (MacroManager defers macro writes to regen), but the General page's Maintenance
--- verbs all refuse under lockdown, and a reset that half-lands mid-fight -- the
--- profile gone, the macros still showing the old picks until regen -- is harder
--- to read than one that did not happen. The popup's OnAccept prints the page's
--- `in combat — reset not run.` line off the 'combat' answer.
---
--- THE SESSION SWEEP RUNS FIRST. First, not last, for the reason the library's own
--- `O.RestoreAllDefaults` orders it that way (libs/LibKa0s/Options.lua):
--- ResetProfile fires OnProfileReset, whose handler repaints, and a sweep afterwards
--- would be writing into a panel that had already been drawn from the old value.
--- The closing H.RefreshAllPanels() is the repaint the panel door used to run on
--- its own; here it covers the slash door too, and any page the profile callback's
--- rebuild did not reach.
---
--- ONE LOG LINE for the whole act (debug-logging-§10): the OnProfileReset
--- handler's `[Set] reset profile '<name>' to defaults: N rows`, N counted by the
--- seam's ResetCounted before the profile is replaced. Both halves run inside
--- Helpers.MuteSetLog, so the session sweep's own write logs no row, and no line
--- is added here. `reason` is the caller's audit tag and is no longer logged.
---
--- Returns true on success, or false plus why: 'combat' under lockdown, 'db' when
--- the database is not ready yet.
local function refuseReset(why, guard)
    if isDebugOn() then KCM.Debug("Cmd", "reset profile refused: %s", guard) end
    return false, why
end

function KCM.ResetAllToDefaults(reason)
    if InCombatLockdown and InCombatLockdown() then return refuseReset("combat", "in combat") end
    if not (KCM.db and KCM.db.ResetProfile) then return refuseReset("db", "db not ready") end
    local H = KCM.Settings and KCM.Settings.Helpers
    local seam = H and H.schema
    local function act()
        restoreSessionRows()
        if seam then
            seam.ResetCounted(function() KCM.db:ResetProfile() end, countedByProfileReset)
        else
            KCM.db:ResetProfile()
        end
    end
    if H and H.MuteSetLog then H.MuteSetLog(act) else act() end
    if H and H.RefreshAllPanels then H.RefreshAllPanels() end
    return true
end

-- THE [Event] TRACE (owner, 2026-09-29): one line per client event that
-- changes what the addon writes — world entry, combat's end, a restriction
-- starting or stopping, a spec change, a weapon swap. Each names the event and
-- lockdown, then the event's own fields; the [Calc] and [Macro] lines after it
-- say what the pass did. Gated here as well as in the sink so the lockdown read
-- and the format concatenation cost nothing while logging is off
-- (debug-logging-§4). The sink stringifies every argument, so booleans go in
-- raw, and the event's fields come last because only a trailing `...` passes
-- all of its values. The bag, item-info, learned-spell and cooldown events are
-- left out: [Scan] and [Calc] already name their reason, and the cooldown pair
-- only repaints swipes.
local function traceEvent(event, fmt, ...)
    if not isDebugOn() then return end
    KCM.Debug("Event", "%s lockdown=%s" .. (fmt or ""), event,
        (InCombatLockdown and InCombatLockdown()) and true or false, ...)
end

-- PLAYER_ENTERING_WORLD fires on every loading screen; the picker is offered on the first only.
local skinPickerOffered = false

function KCM:OnPlayerEnteringWorld(event, isLogin, isReload)
    traceEvent(event or "PLAYER_ENTERING_WORLD", " login=%s reload=%s",
        isLogin and true or false, isReload and true or false)
    -- Fires on login, /reload and every loading screen. Discover + sweep, then recompute
    -- everything, and build / re-show the optional macro bar (a no-op when it's disabled, which is
    -- the default, so nothing is created for users who never enable it). A FRAME LATER, never in
    -- this one: every addon's world-entry work lands in the frame of PLAYER_ENTERING_WORLD, and
    -- performance-§13 keeps an addon's own out of it (the 2026-12-19 perf run). KCM.After, so a
    -- stand-down cancels it; the bar's own Update still defers in combat.
    KCM.After(0, function()
        discoverAndSweep("player_entering_world")
        requestRecompute("player_entering_world")
        if KCM.MacroBar and KCM.MacroBar.Update then
            KCM.MacroBar.Update()
        end
    end)
    -- The first-run skin picker (core/SkinSetup.lua), once per session, on a profile that has not
    -- closed it: two seconds in, off the login spike. The stored skin was applied in
    -- OnInitialize; a stand-down inside the two seconds cancels the timer (KCM.After), and in
    -- combat it holds for PLAYER_REGEN_ENABLED.
    if not skinPickerOffered then
        skinPickerOffered = true
        KCM.After(2, function()
            if KCM.MaybeShowSkinPicker then KCM.MaybeShowSkinPicker() end
        end)
    end
end

-- Cooldown ticks are bar-only: the swipe animates itself once SetCooldown is
-- called, so these events exist purely to catch the START of a cooldown. Cheap
-- early-out when the bar is off.
function KCM:OnCooldownUpdate()
    if KCM.MacroBar and KCM.MacroBarModel and KCM.MacroBarModel.IsEnabled() then
        KCM.MacroBar.RefreshCooldowns()
    end
end

function KCM:OnBagUpdateDelayed()
    runAutoDiscovery("bag_update_delayed")
    requestRecompute("bag_update_delayed")
end

function KCM:OnSpecChanged(event, unit)
    -- The event carries a unit and fires for group members too; only the
    -- player's own respec changes a pick. A nil unit passes.
    if unit and unit ~= "player" then return end
    traceEvent(event or "PLAYER_SPECIALIZATION_CHANGED")
    -- Discovery is filed per spec, so the new spec's buckets have not seen
    -- what is already in bags: scan for them before the recompute picks.
    runAutoDiscovery("spec_changed")
    requestRecompute("spec_changed")
    -- The Stat Priority page's retrack-to-current-spec behavior is a panel
    -- concern, so it is published as SPEC_CHANGED and handled by the options
    -- layer's own receiver rather than reached into from here (architecture-§4).
    if KCM.bus and KCM.bus.SendMessage then
        KCM.bus:SendMessage(KCM.MSG.SPEC_CHANGED)
    end
end

-- The held half of a mid-fight stand-down, finished (OnRegenEnabled's first branch, split out to keep
-- the handler under CCN 15). Its comments stand where they were.
local function finishStandDown(self, event)
    -- The held half of a mid-fight stand-down, finished: the deferred-work
    -- flush line for core/LifecycleSetup.lua's "bar teardown held" line.
    traceEvent(event or "PLAYER_REGEN_ENABLED", " stood down: held bar teardown finished")
    -- A pass deferred by the fight is dropped: standUp recomputes on its own.
    if KCM.Pipeline and KCM.Pipeline.DropDeferred then KCM.Pipeline.DropDeferred() end
    if KCM.MacroBar and KCM.MacroBar.FlushPending then KCM.MacroBar.FlushPending() end
    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
end

-- A poison that fell off mid-fight was never read (aura reads wait for the
-- combat to end, modules/Poison.lua), so the Retail poison macro catches up
-- here -- with one pass, and only when its next cast actually moved. The
-- pass a fight deferred (PF-CM-01) is the same one pass, naming both. Answers
-- that pass's reason, or nil when there is nothing to recompute.
local function regenRecomputeReason()
    local reason = KCM.Pipeline and KCM.Pipeline.TakeDeferred and KCM.Pipeline.TakeDeferred()
    if KCM.Poison and KCM.Poison.AuraChanged and KCM.Poison.AuraChanged() then
        reason = reason and (reason .. "+regen_poison") or "regen_poison"
    end
    return reason
end

-- A WoW Forever talent event that landed in combat, held for regen (KCM:OnTalentTreeChanged).
local treeEventHeld

-- What a fight held, replayed after it (KCM:OnRegenEnabled, below; assigned after it).
local replayHeldWork

-- A fight began. An AIO macro has a half for each side of it, so its button may be empty on the one
-- being entered (*Empty button opacity*). Lockdown is not up in this event's own frame
-- (events-frames-taint-§2), so the side is passed. Only an icon texture's opacity is written.
function KCM:OnRegenDisabled()
    if KCM.MacroBar and KCM.MacroBar.RefreshEmpty then KCM.MacroBar.RefreshEmpty(true) end
end

function KCM:OnRegenEnabled(event)
    -- THE PENDING STAND-DOWN, FINISHED AND RELEASED (slash-commands-§7).
    -- A disable that landed mid-fight could not touch the bar's state driver or
    -- its anchors, so core/LifecycleSetup.lua parked the job and re-registered
    -- this one event to come back on. Finish the bar — its own show ladder
    -- already answers no — and then drop the registration, which is the last one
    -- a disabled addon holds. No macro flush: a pending macro write is a feature,
    -- and the incoming body is recomputed from current state on the way back up.
    if KCM.IsStoodDown and KCM.IsStoodDown() then return finishStandDown(self, event) end
    -- The fight's held work runs a FRAME LATER, never in the regen frame, where every addon's
    -- deferred combat work lands at once (performance-§13, the 2026-12-19 perf run). Both flushes
    -- guard combat themselves, so a pull inside that frame keeps the work held for the next regen.
    KCM.After(0, function() replayHeldWork(self, event) end)
end

replayHeldWork = function(self, event)
    local flushed, still = 0, 0
    if KCM.MacroManager and KCM.MacroManager.FlushPending then
        flushed, still = KCM.MacroManager.FlushPending()
    end
    -- A talent event the fight held (WoW Forever, CM-51): re-read the tree now.
    if treeEventHeld then self:OnTalentTreeChanged(treeEventHeld) end
    local reason = regenRecomputeReason()
    if reason then requestRecompute(reason) end
    -- `held` is what the flush could not apply (a failed write kept for retry):
    -- a hold that never empties is visible here, not only in /cm diagnostics.
    traceEvent(event or "PLAYER_REGEN_ENABLED", " flushed=%s held=%s", flushed, still or 0)
    -- Any macro-bar work requested during the fight (build, relayout, restyle)
    -- was deferred because it anchors protected frames. Apply it now.
    if KCM.MacroBar and KCM.MacroBar.FlushPending then
        KCM.MacroBar.FlushPending()
        KCM.MacroBar.RefreshEmpty(false)
    end
    -- No settings replay here: a category registration refused under lockdown
    -- is parked by LibKa0s-Options-1.0 and replayed on its own frame, whatever
    -- the stand-down state (settings/Panel.lua's registerPanel).
end

-- An addon restriction started or stopped: `(restrictionType, state)`. The
-- state is Enum.AddOnRestrictionState, a NUMBER — 0 inactive, 1 active, 2
-- activating — so the lifted edge is `state == 0`, never a truthiness test (0
-- is true in Lua; the first cut read it that way and never fired). Seen in the
-- owner's key log (2026-09-29): type 0 is combat, 1 an encounter, 2 and 5 the
-- keystone, both going to 0 at the key's end. Type 0 is PLAYER_REGEN_ENABLED's.
-- Any other type lifting owes every macro one write: after a /reload or relog
-- mid-key the action bar drew the `#showtooltip` icons blank and kept them
-- blank, because every later pass found the body unchanged and wrote nothing.
-- The write itself is what re-resolves the icon (MarkAllStale,
-- modules/MacroManager.lua). Every non-combat lift counts: 16 identical writes
-- at an encounter's end is the whole cost, coalesced into one pass and
-- combat-deferred like any write.
function KCM:OnRestrictionChanged(event, restrictionType, active)
    local lifted = active == 0 or active == false
    local rewrite = lifted and restrictionType ~= 0
    traceEvent(event or "ADDON_RESTRICTION_STATE_CHANGED", " type=%s active=%s rewrite=%s",
        restrictionType, active, rewrite and "yes" or "no")
    if not rewrite then return end
    if KCM.MacroManager and KCM.MacroManager.MarkAllStale then
        KCM.MacroManager.MarkAllStale()
    end
    requestRecompute("restriction_lifted")
end

function KCM:OnItemInfoReceived(event, itemID, success)
    if not success or not itemID then return end
    if KCM.TooltipCache and KCM.TooltipCache.Invalidate then
        KCM.TooltipCache.Invalidate(itemID)
    end
    -- The seed probe re-captures an item it is waiting on (core/SeedProbe.lua),
    -- after the cache above has dropped its stale entry.
    if KCM.SeedProbe and KCM.SeedProbe.OnItemInfoReceived then
        KCM.SeedProbe.OnItemInfoReceived(itemID)
    end
    -- Split bag vs non-bag events. First opening the options panel accesses
    -- ~150 priority-list items that aren't in bags, each firing an event as
    -- its data hydrates from the server. A full Pipeline.Recompute on each
    -- (160 TC.Get calls × many events/sec) tanks FPS for 5-10 seconds; but
    -- those items can't affect macro picks (macros only select from bag
    -- items), so the recompute is pure waste. Only bag items need the full
    -- pipeline; everything else just triggers a debounced panel refresh so
    -- rows can swap "?" for the real name once data arrives.
    if KCM.BagScanner and KCM.BagScanner.HasItem and KCM.BagScanner.HasItem(itemID) then
        discoverOne(itemID, "item_info_received")
        requestRecompute("item_info_received")
    elseif KCM.bus and KCM.bus.SendMessage then
        KCM.bus:SendMessage(KCM.MSG.PANEL_REFRESH)
    end
end

-- The seed probe's window events (MERCHANT_SHOW / _CLOSED, AUCTION_HOUSE_SHOW /
-- _CLOSED) and, only while a scan waits for its list, REPLICATE_ITEM_LIST_UPDATE.
-- Each one flips a flag or advances an armed probe; nothing runs until a
-- `/cm probe seed` command asks (core/SeedProbe.lua).
function KCM:OnProbeEvent(event)
    if KCM.SeedProbe and KCM.SeedProbe.OnEvent then KCM.SeedProbe.OnEvent(event) end
end

function KCM:OnLearnedSpell()
    -- Closes the narrow window where spellNameFor() returned nil during a
    -- macro write because the spell book hadn't hydrated yet, but the spell
    -- becomes known later in the same session without a spec change or bag
    -- event. Coalesced through RequestRecompute → one frame, one pipeline.
    requestRecompute("learned_spell")
end

-- The player's own auras moved (a Retail rogue only): the poison macro is
-- rebuilt when its next cast changed. The aura reads behind AuraChanged are out
-- of combat only and cost no pass when nothing moved. The unit test stays as a
-- guard; the registration below already filters to the player.
function KCM:OnUnitAura(event, unit)
    if unit ~= "player" then return end
    if KCM.Poison and KCM.Poison.AuraChanged and KCM.Poison.AuraChanged() then
        requestRecompute("unit_aura")
    end
end

-- UNIT_AURA ON A PRIVATE UNIT-FILTER FRAME, not in KCM.EVENTS (review F-001).
-- Through AceEvent it had no unit filter, so every aura change on every unit in
-- the group entered Lua, for every class. events-frames-taint-§1's unit-filter
-- carve-out is the sanctioned shape: one plain frame, RegisterUnitEvent for
-- "player" only, and only where the poison macro reads auras at all, a Retail
-- rogue (WoW Forever's body does not depend on what is applied). KCM:OnEnable
-- raises it, standDown lowers it with UnregisterAllEvents, and `/cm dump events`
-- shows it.
local auraFrame, auraLive

function KCM.AuraFilterWanted()
    local admit = KCM.Compat and KCM.Compat.ForClient
    if not (admit and admit({ "retail" })) then return false end
    local _, classFile = UnitClass("player")
    return classFile == "ROGUE"
end

function KCM.AuraFilterUp()
    if not KCM.AuraFilterWanted() then return false end
    if not auraFrame then
        auraFrame = CreateFrame("Frame")
        auraFrame:SetScript("OnEvent", function(_, event, unit) KCM:OnUnitAura(event, unit) end)
    end
    auraLive = pcall(auraFrame.RegisterUnitEvent, auraFrame, "UNIT_AURA", "player")
    return auraLive
end

function KCM.AuraFilterDown()
    if auraFrame then auraFrame:UnregisterAllEvents() end
    auraLive = false
end

--- Whether the filter frame holds its registration now (`/cm dump events`).
function KCM.AuraFilterLive()
    return auraLive == true
end

-- A talent loadout was saved (Retail only): Dragon-Tempered Blades and the
-- talented poisons change what the poison macro may cast.
function KCM:OnTalentsChanged(event)
    traceEvent(event or "TRAIT_CONFIG_UPDATED")
    requestRecompute("talents")
end

-- WoW Forever: a point spent, a respec or a talent-group swap can move the tree
-- with the most points, and that tree IS the spec there (CM-51, core/SpecHelper.lua).
-- The kept reading is dropped and re-read; only a tree that actually moved runs the
-- spec-change path (discovery, one coalesced recompute, SPEC_CHANGED), so a point
-- spent in the leading tree costs one talent read and nothing else.
-- In combat nothing is read: the kept reading stands for the fight, because whether
-- Forever's talent APIs answer secrets in combat is not measured (#51 Risks; a level-up
-- off a kill fires CHARACTER_POINTS_CHANGED mid-fight). The event is held and
-- OnRegenEnabled replays it once (CM-REV; `treeEventHeld` is declared above it).
function KCM:OnTalentTreeChanged(event)
    local SH = KCM.SpecHelper
    if not (SH and SH.InvalidateTree) then return end
    if InCombatLockdown and InCombatLockdown() then
        treeEventHeld = event or "TRAIT_CONFIG_UPDATED"
        traceEvent(treeEventHeld, " tree read held until regen")
        return
    end
    treeEventHeld = nil
    local _, _, before = SH.GetCurrent()
    SH.InvalidateTree()
    local _, _, after = SH.GetCurrent()
    traceEvent(event or "TRAIT_CONFIG_UPDATED", " tree=%s->%s", before, after)
    if after ~= before then self:OnSpecChanged(event) end
end

function KCM:OnEquipmentChanged(event, slotID)
    -- Only main hand (16) / off hand (17) swaps affect the per-hand weapon
    -- enchant pick; every other equipment slot is a no-op here.
    if slotID == 16 or slotID == 17 then
        traceEvent(event or "PLAYER_EQUIPMENT_CHANGED", " slot=%s", slotID)
        requestRecompute("equip")
    end
end

-- THE REGISTRATION LIST, and the one place it is written down: { event, handler
-- method } pairs, in registration order. A pair carrying a third field, its
-- `clients` (clients-§4), is gated at registration through KCM.ClientEvents
-- below: on a client it does not name it is never registered, not registered
-- and then ignored. KCM:OnEnable walks it, the latch's
-- `standUp` CALLS OnEnable rather than copying it, and `standDown` drops the lot
-- with UnregisterAllEvents, so the two can never name different sets. `/cm dump
-- events` renders from it too.
KCM.EVENTS = {
    { "PLAYER_ENTERING_WORLD",         "OnPlayerEnteringWorld" },
    { "BAG_UPDATE_DELAYED",            "OnBagUpdateDelayed" },
    { "PLAYER_SPECIALIZATION_CHANGED", "OnSpecChanged" },
    { "PLAYER_REGEN_ENABLED",          "OnRegenEnabled" },
    { "PLAYER_REGEN_DISABLED",         "OnRegenDisabled" },
    { "GET_ITEM_INFO_RECEIVED",        "OnItemInfoReceived" },
    { "LEARNED_SPELL_IN_SKILL_LINE",   "OnLearnedSpell" },
    { "PLAYER_EQUIPMENT_CHANGED",      "OnEquipmentChanged" },
    { "SPELL_UPDATE_COOLDOWN",         "OnCooldownUpdate" },
    { "BAG_UPDATE_COOLDOWN",           "OnCooldownUpdate" },
    { "ADDON_RESTRICTION_STATE_CHANGED", "OnRestrictionChanged" },
    -- The seed probe's open/closed flags (core/SeedProbe.lua): `vendor` and
    -- `auction` have to know whether the window is open when they are typed.
    { "MERCHANT_SHOW",                 "OnProbeEvent" },
    { "MERCHANT_CLOSED",               "OnProbeEvent" },
    { "AUCTION_HOUSE_SHOW",            "OnProbeEvent" },
    { "AUCTION_HOUSE_CLOSED",          "OnProbeEvent" },
    -- Retail's poison macro (issue #47, modules/Poison.lua): the talents that
    -- decide which it may cast. The buffs it keeps up arrive on the unit-filter
    -- frame above (UNIT_AURA, player only, rogues only), never through this list.
    -- WoW Forever's poison macro does not depend on either, so it registers neither.
    { "TRAIT_CONFIG_UPDATED",          "OnTalentsChanged", { "retail" } },
    -- WoW Forever's spec is the talent tree with the most points (CM-51): any of
    -- these can move it. Which one a point fires is unmeasured (forever-quirks), so
    -- all three are watched; KCM:OnTalentTreeChanged does nothing unless the tree moved.
    { "TRAIT_CONFIG_UPDATED",          "OnTalentTreeChanged", { "forever" } },
    { "PLAYER_TALENT_UPDATE",          "OnTalentTreeChanged", { "forever" } },
    { "CHARACTER_POINTS_CHANGED",      "OnTalentTreeChanged", { "forever" } },
}

--- The pairs of KCM.EVENTS this client registers: every pair with no `clients`,
--- and each that names this client. Asked at registration time (OnEnable, and
--- `/cm dump events`), because this file loads ahead of core/Compat.lua.
function KCM.ClientEvents()
    local admit = KCM.Compat and KCM.Compat.ForClient
    local out = {}
    for _, pair in ipairs(KCM.EVENTS) do
        if pair[3] == nil or (admit and admit(pair[3])) then out[#out + 1] = pair end
    end
    return out
end

-- The names the client refused, each once, for the whole session. The addon's
-- ONE rejected list (events-frames-taint-§1): every KCM.SafeRegisterEvent call
-- site passes it, and the [Init] debug summary and `/cm dump events` read it.
KCM.RejectedEvents = KCM.RejectedEvents or {}

-- IT REFUSES TO RUN WHILE A HOLD IS TAKEN, and that is not a draw gate: it is
-- the door, not a handler. AceAddon calls OnEnable after OnInitialize, which is
-- where the `disabled` hold is taken from the stored path, so a player who logs
-- in with the addon off registers NOTHING — rather than registering ten events
-- and having them torn down a frame later, which is a race the perf harness can
-- land in the middle of.
--
-- ONE RETIRED NAME CAN NO LONGER DEAFEN THE REST. The client raises on an event
-- name it does not know, and a bare self:RegisterEvent raised out of this loop at
-- that name, so every event after it went unregistered. Through
-- KCM.SafeRegisterEvent a refused name is recorded in KCM.RejectedEvents and
-- skipped; the trade is written up in docs/midnight-quirks.md.
function KCM:OnEnable()
    if KCM.IsStoodDown and KCM.IsStoodDown() then return end
    for _, e in ipairs(KCM.ClientEvents()) do
        KCM.SafeRegisterEvent(self, e[1], e[2], KCM.RejectedEvents)
    end
    KCM.AuraFilterUp()
end
