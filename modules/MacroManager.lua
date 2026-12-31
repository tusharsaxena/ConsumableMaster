-- MacroManager.lua — the only module that calls Blizzard's protected macro
-- APIs (CreateMacro / EditMacro). Everything else stays pure so Selector /
-- Ranker / Classifier can run in combat without taint risk.
--
-- Combat deferral: calls during InCombatLockdown() stash the target body in
-- `pendingUpdates[macroName]`; PLAYER_REGEN_ENABLED triggers FlushPending
-- which replays the queue. We never call macro APIs in combat.
--
-- Macro scope: the third arg to CreateMacro is `perCharacter`. We pass false
-- to get account-wide macros, matching docs/scope.md (one set of 16
-- macros, fourteen singles plus two composites per client, shared across
-- the account).

local _, NS = ...
local KCM = NS
KCM.MacroManager = KCM.MacroManager or {}
local M = KCM.MacroManager

local MAX_ACCOUNT_MACROS   = 120
local MACRO_BODY_LIMIT     = 255   -- Blizzard hard cap
local MAX_FLUSH_ATTEMPTS   = 3
-- Empty-state macros store M.EmptyIcon() — their bodies have no
-- `#showtooltip`, so this static icon is what renders on the action bar.
-- Active macros store DYNAMIC_ICON (the `?` fileID, 134400). WoW treats that
-- specific fileID as a sentinel meaning "let `#showtooltip` drive the icon";
-- any other stored icon overrides `#showtooltip` on the action bar. This
-- matters on ElvUI/Bartender/etc. but is also the stock Blizzard behavior.
local DEFAULT_ICON         = KCM.EMPTY_ICON   -- per client (core/Compat.lua): cooking pot / note
local DYNAMIC_ICON         = 134400

local function isFileId(v)
    return type(v) == "number" and v > 0 and v < math.huge and v == math.floor(v)
end

-- The empty-state icon: the profile's `emptyMacroIcon` (the Macros page's icon chooser,
-- IC-CM), else the client's DEFAULT_ICON. Anything that is not a plain FileDataID (a path a
-- hand-edited SavedVariables left, a zero) reads as the default. The only reader of that key:
-- an active macro never stores it, because 134400 is what hands the icon to #showtooltip.
function M.EmptyIcon()
    local profile = KCM.db and KCM.db.profile
    local v = profile and profile.emptyMacroIcon
    if isFileId(v) then return v end
    return DEFAULT_ICON
end
M.IsFileId = isFileId

local function iconFor(itemID)
    return itemID and DYNAMIC_ICON or M.EmptyIcon()
end

-- One-shot gate per category so a chronic oversize doesn't spam chat on
-- every recompute. Cleared only on /reload — that's a feature: the user
-- reported it once, further noise is waste.
local alreadyWarnedOversized = {}

-- ---------------------------------------------------------------------------
-- Body builders
-- ---------------------------------------------------------------------------
-- Active body for an item pick:  `#showtooltip` + `/use item:<id>`. The
-- "item:<id>" form lets /use fire even if the item name is localized
-- differently on the client.
-- Active body for a spell pick:  `#showtooltip` + `/cast <Spell Name>`. WoW
-- does not accept spellID in /cast; it requires the localized name (English
-- here). C_Spell.GetSpellName is the modern API, with a GetSpellInfo
-- fallback for clients that still expose the legacy global.
--
-- Empty-state body: prints the category's emptyText. Using /run instead of
-- /use means clicking the macro still does *something* (a chat message)
-- when the player has no qualifying item, rather than silently failing.

local function spellNameFor(spellID)
    return KCM.Compat and KCM.Compat.GetSpellName and KCM.Compat.GetSpellName(spellID) or nil
end

-- The targeting conditional for a category, or nil.
--
-- Only Battle Rez acts on someone other than the player. The category row holds
-- the static default; db.profile.categories[key].mouseover holds the user's
-- choice, defaulting on. `/use` accepts @unit conditionals exactly as `/cast`
-- does, so one clause covers both body forms.
--
-- The clause is deliberately `help` without `dead`: Soulstone is cast on a
-- LIVING ally, and `help` already matches dead friendly units, so one clause
-- serves the rez spells and Soulstone alike. Adding `dead` breaks Soulstone.
local function targetClauseFor(catKey)
    local cat = KCM.Categories and KCM.Categories.Get and KCM.Categories.Get(catKey)
    if not (cat and cat.targeted) then return nil end
    local bucket = KCM.db and KCM.db.profile and KCM.db.profile.categories
        and KCM.db.profile.categories[catKey]
    if bucket and bucket.mouseover == false then return nil end
    return cat.targeted
end

local function buildActiveBody(id, clause)
    local prefix = clause and (clause .. " ") or ""
    if KCM.ID and KCM.ID.IsSpell(id) then
        local spellID = KCM.ID.SpellID(id)
        local name = spellNameFor(spellID)
        if name then
            -- Bare #showtooltip derives icon/tooltip from the first MATCHING
            -- conditional clause. [@mouseover,help][@target,help] is non-
            -- exhaustive: with no friendly mouseover and no friendly target
            -- (the resting state), nothing matches, and since active bodies
            -- store DYNAMIC_ICON (the "?" sentinel handing icon control to
            -- #showtooltip), the button renders "?" on a Blizzard action
            -- bar. Naming the spell/item explicitly sidesteps that; only do
            -- it when a clause is present so the untargeted path (which
            -- always resolves via [combat]/[nocombat] or unconditionally)
            -- keeps its existing bare-#showtooltip bodies unchanged.
            if clause then return ("#showtooltip %s\n/cast %s%s"):format(name, prefix, name) end
            return ("#showtooltip\n/cast %s%s"):format(prefix, name)
        end
        -- Spell name not yet resolvable (very rare — would imply the spell
        -- book hasn't hydrated). Emit a user-visible stub so the macro
        -- exists and the failure is observable rather than silent.
        return ("#showtooltip\n/run print('%s spell %d name unavailable')"):format(KCM.PREFIX, spellID or 0)
    end
    if clause then
        return ("#showtooltip item:%d\n/use %sitem:%d"):format(id, prefix, id)
    end
    return ("#showtooltip\n/use %sitem:%d"):format(prefix, id)
end

local function buildEmptyBody(cat)
    local text = (cat and cat.emptyText) or ("/run print('%s no item available')"):format(KCM.PREFIX)
    -- No `#showtooltip` here. With `#showtooltip` present and the stored icon
    -- set to `?` (our DYNAMIC_ICON for active macros), WoW tries to resolve
    -- the icon from the first /use or /cast — but the empty body is a plain
    -- /run line, so the action bar would fall back to the `?` icon instead
    -- of our empty-state icon. Dropping `#showtooltip` pairs with
    -- iconFor(nil) → M.EmptyIcon() so the empty-state icon renders for empties.
    return text
end

function M.BuildBody(catKey, itemID)
    if itemID then return buildActiveBody(itemID, targetClauseFor(catKey)) end
    local cat = KCM.Categories and KCM.Categories.Get and KCM.Categories.Get(catKey)
    return buildEmptyBody(cat)
end

-- ---------------------------------------------------------------------------
-- Composite body builders
-- ---------------------------------------------------------------------------
-- Composite macros (KCM_HP_AIO, KCM_MP_AIO) compose multiple single-category
-- picks into one macro body driven by [combat]/[nocombat] conditionals:
--
--   #showtooltip
--   /castsequence [combat] reset=combat item:5512, item:171267
--   /use [nocombat] item:113509              (or /cast [nocombat] Recuperate)
--
-- The /castsequence reset=combat line cycles through enabled in-combat sub-
-- categories on each click and rewinds to step 1 when the player leaves
-- combat. Out-of-combat lines are emitted one per enabled sub-category with
-- a current pick — `#showtooltip` resolves to the first usable line, so
-- multiple lines act as a fallback chain.
--
-- Sub-categories with no current pick (item not in bags, spell not learned)
-- are dropped from the body entirely; if no enabled sub-category yields a
-- pick, the body falls through to the empty-state stub.

-- Format one Selector pick (item id or spell sentinel) as a /castsequence
-- token. Items become `item:N`; spells use their localized name. Returns
-- nil for unresolvable picks (caller drops the step).
local function tokenForPick(id)
    if not id then return nil end
    if KCM.ID and KCM.ID.IsSpell(id) then
        local sid = KCM.ID.SpellID(id)
        return spellNameFor(sid)
    end
    return ("item:%d"):format(id)
end

-- Format a single-step `/use` or `/cast` line with the given conditional
-- (e.g. "[nocombat]"). Returns nil if the pick is unresolvable.
local function actionLineForPick(id, conditional)
    if not id then return nil end
    if KCM.ID and KCM.ID.IsSpell(id) then
        local sid = KCM.ID.SpellID(id)
        local name = spellNameFor(sid)
        if not name then return nil end
        return ("/cast %s %s"):format(conditional, name)
    end
    return ("/use %s item:%d"):format(conditional, id)
end

-- Build the active body for a composite category. Returns nil when no
-- enabled sub-category produces a usable pick (caller falls back to
-- buildEmptyBody). `pickFor` is a function `(refKey) -> pickID|nil` injected
-- by the caller so this stays unit-testable; production callers pass
-- `Selector.PickBestForCategory`.
-- The saved config a composite body is assembled from: the per-ref enable set
-- and the two orderings, each falling back to the Categories metadata. Returns
-- nil when the category or its saved bucket isn't usable. Published as
-- M.CompositeConfig so the flyout (Selector) walks the same rule.
local function compositeConfig(cat)
    local cfg = KCM.db and KCM.db.profile and KCM.db.profile.categories
        and KCM.db.profile.categories[cat.key]
    if not cfg then return nil end
    return cfg.enabled or {},
        cfg.orderInCombat    or cat.components.inCombat    or {},
        cfg.orderOutOfCombat or cat.components.outOfCombat or {}
end

M.CompositeConfig = compositeConfig

-- In-combat: collect every enabled sub-cat's pick into one /castsequence line,
-- or nil when none of them resolves. `enabled[ref] ~= false` defaults to true
-- when the field is unset (e.g. for refs added later via Categories metadata
-- that aren't yet in the saved bucket).
local function inCombatLine(orderIn, enabled, pickFor)
    local seqTokens = {}
    for _, ref in ipairs(orderIn) do
        if enabled[ref] ~= false then
            local pick = pickFor(ref)
            local tok = tokenForPick(pick)
            if tok then table.insert(seqTokens, tok) end
        end
    end
    local n = #seqTokens
    if n == 0 then return nil end
    return ("/castsequence [combat] reset=combat %s"):format(table.concat(seqTokens, ", "))
end

-- Out-of-combat: one /use|/cast line per enabled sub-cat with a pick. Multiple
-- lines act as a fallback chain through the WoW macro engine — `#showtooltip`
-- resolves to the first line whose target is currently usable, and the others
-- no-op against the GCD.
--
-- Appends into the caller's `lines` (out-param, like appendEmptyStateNotice)
-- rather than returning a fresh table: master built one `lines` table for the
-- whole body and a second one here would be a per-build allocation plus an
-- O(n) copy that the refactor was not supposed to add. Returns whether it
-- emitted anything.
local function appendOutOfCombatLines(lines, orderOut, enabled, pickFor)
    local added = false
    for _, ref in ipairs(orderOut) do
        if enabled[ref] ~= false then
            local pick = pickFor(ref)
            local line = actionLineForPick(pick, "[nocombat]")
            if line then
                table.insert(lines, line)
                added = true
            end
        end
    end
    return added
end

-- Per-section empty-state fallback. When one combat-state side produced usable
-- lines but the other didn't, clicking the macro from the empty side would
-- otherwise be silent. Mirror the single-cat empty-state behavior (a chat
-- print) but gated on combat state via Lua, since /run doesn't accept
-- `[combat]` / `[nocombat]` macro conditionals — those are evaluated by the
-- secure-macro parser, which only attaches them to /use, /cast, /castsequence,
-- /click, /target, etc.
local function appendEmptyStateNotice(lines, cat, hasInCombat, hasOutOfCombat)
    if hasInCombat and not hasOutOfCombat then
        table.insert(lines,
            ('/run if not InCombatLockdown() then print("%s no %s option out of combat") end')
                :format(KCM.PREFIX, cat.displayName))
    elseif hasOutOfCombat and not hasInCombat then
        -- Insert before any /use [nocombat] lines so the print path runs
        -- when in combat (the /use line still owns the [nocombat] state).
        table.insert(lines, 1,
            ('/run if InCombatLockdown() then print("%s no %s option in combat") end')
                :format(KCM.PREFIX, cat.displayName))
    end
end

local function buildCompositeBody(cat, pickFor)
    if not (cat and cat.composite and cat.components) then return nil end
    if not pickFor then return nil end

    local enabled, orderIn, orderOut = compositeConfig(cat)
    if not enabled then return nil end

    local lines = {}

    local seqLine = inCombatLine(orderIn, enabled, pickFor)
    if seqLine then table.insert(lines, seqLine) end

    local hasInCombat    = seqLine ~= nil
    local hasOutOfCombat = appendOutOfCombatLines(lines, orderOut, enabled, pickFor)
    if not (hasInCombat or hasOutOfCombat) then return nil end

    appendEmptyStateNotice(lines, cat, hasInCombat, hasOutOfCombat)

    table.insert(lines, 1, "#showtooltip")
    return table.concat(lines, "\n")
end

M.BuildCompositeBody = buildCompositeBody  -- exposed for /cm dump pick

local function selectorPick(refKey)
    local S = KCM.Selector
    return S and S.PickBestForCategory and S.PickBestForCategory(refKey) or nil
end

-- Whether a pick survives into the body on the given side: the in-combat side
-- keeps what tokenForPick can spell, the out-of-combat side what
-- actionLineForPick can.
local function resolverFor(inCombat)
    if inCombat then return tokenForPick end
    return function(id) return actionLineForPick(id, "[nocombat]") end
end

-- The step a composite's `#showtooltip` shows right now, for the bar's tooltip
-- (a composite stores no lastItemID, so core/MacroDisplay.lua has nothing else
-- to point at). In combat that is the head of the /castsequence, out of it the
-- first [nocombat] line. It walks the same config and drops the same
-- unresolvable picks as the builders above, so it cannot name a step the body
-- left out. nil when the current side is empty, which is also when
-- `#showtooltip` has nothing to show.
--
-- Mid-fight each click advances the /castsequence past step 1. This still
-- answers step 1: the client's sequence position is not readable from Lua.
function M.CompositeDisplayPick(cat, inCombat, pickFor)
    if not (cat and cat.composite and cat.components) then return nil end
    local enabled, orderIn, orderOut = compositeConfig(cat)
    if not enabled then return nil end
    pickFor = pickFor or selectorPick
    local resolves = resolverFor(inCombat)
    local order = inCombat and orderIn or orderOut
    for _, ref in ipairs(order) do
        if enabled[ref] ~= false then
            local pick = pickFor(ref)
            if resolves(pick) then return pick end
        end
    end
    return nil
end

-- ---------------------------------------------------------------------------
-- Combat-deferral queue
-- ---------------------------------------------------------------------------
-- pendingUpdates[macroName] = { body, itemID, catKey, attempts }
-- Last write wins — if the body changes again before PLAYER_REGEN_ENABLED, we
-- only apply the final version, which matches the documented goal of
-- coalescing bag flurries into a single macro write.

local pendingUpdates = {}

-- stale[macroName] = true: the next write of this macro goes through even when
-- its body and icon match the fingerprint. Set by MarkAllStale, cleared by the
-- write that lands. Kept apart from macroState on purpose: the fingerprint's
-- lastItemID is what the macro bar draws, and wiping it (as InvalidateState
-- does) would blank the bar for as long as a combat-deferred write waits.
local stale = {}

-- ---------------------------------------------------------------------------
-- Macro write (the only place touching protected APIs)
-- ---------------------------------------------------------------------------
-- Returns one of:
--   "unchanged" — body matched lastBody; no API call made.
--   "deferred"  — in combat; body queued for flush.
--   "created"   — macro didn't exist, we called CreateMacro.
--   "edited"    — macro existed, we called EditMacro.
--   "error"     — a guard failed (no db, no slots, etc.); macroState untouched.

local function doEdit(macroName, icon, body, catKey)
    if not (GetMacroIndexByName and EditMacro and CreateMacro) then
        return "error", "macro API unavailable"
    end
    local idx = GetMacroIndexByName(macroName)
    if idx == 0 then
        -- CreateMacro signature: (name, icon, body, perCharacter). Icon
        -- accepts fileID or texture path. Active → DYNAMIC_ICON (lets
        -- `#showtooltip` resolve the item/spell icon). Empty → M.EmptyIcon()
        -- (the stored empty-state icon renders because empty bodies omit
        -- `#showtooltip` entirely).
        local numAcct = GetNumMacros()
        if numAcct >= MAX_ACCOUNT_MACROS then
            return "error", "account macro quota full (120)"
        end
        CreateMacro(macroName, icon, body, false)
        idx = GetMacroIndexByName(macroName)
        if idx == 0 then return "error", "CreateMacro did not produce an index" end
        return "created"
    end
    -- EditMacro returns the macro index on success; 0 / nil indicates the
    -- edit was rejected (e.g. body failed validation). We use this signal to
    -- drive M-12's bounded retry. Re-asserting the stored icon on every edit
    -- migrates macros from prior addon versions (which always stored
    -- DEFAULT_ICON, causing action bars to show the cooking pot instead of
    -- the picked item's icon).
    local editedIdx = EditMacro(idx, nil, icon, body)
    if editedIdx == 0 or editedIdx == nil then
        return "error", "EditMacro returned no index"
    end
    return "edited"
end

-- The session debug gate for this file's three write-path diagnostics, in one
-- place instead of once per log site. It stays a PREDICATE rather than a
-- logging wrapper on purpose: Lua evaluates call arguments before the callee
-- runs, so a wrapper would make KCM.Debug's arguments (the tostring calls
-- below) allocate even with debug off — the debug-logging-§4 zero-alloc rule these
-- paths are written to. Same shape as core/ConsumableMaster.lua's isDebugOn,
-- and it reads KCM.State directly exactly as the inline sites did.
local function isDebugOn()
    if KCM.State and KCM.State.debug then return true end
    return false
end

-- The oversize line, change-gated per category on the body (debug-logging-§9):
-- this check runs before the unchanged early-out, so an oversized pick would
-- otherwise write its whole body to the log on every recompute pass for as long
-- as it stays picked. Logs again when the oversized body changes, and after the
-- body has fit once (traceBodyFits forgets the key).
local function traceOversize(body, catKey, opts)
    if not (isDebugOn() and KCM.DebugChanged) then return end
    KCM.DebugChanged("oversize:" .. tostring(catKey), "Macro",
        opts.oversizeDebugFmt or "%s body exceeds %s bytes: %s",
        tostring(catKey), MACRO_BODY_LIMIT, body)
end

local function traceBodyFits(catKey)
    if not (isDebugOn() and KCM.DebugForget) then return end
    KCM.DebugForget("oversize:" .. tostring(catKey))
end

-- Enforce Blizzard's 255-byte cap. Silent truncation corrupted the macro (e.g.
-- half a /cast line), so swap to the category's empty-state body and surface the
-- problem once per catKey per session. Full oversized body goes to Debug for
-- troubleshooting. Returns the body to write plus whether the swap happened —
-- a swapped body drags the stored icon inputs with it.
local function applyBodyLimit(body, catKey, opts)
    if string.len(body) <= MACRO_BODY_LIMIT then
        traceBodyFits(catKey)
        return body, false
    end
    local cat = opts.cat
        or (KCM.Categories and KCM.Categories.Get and KCM.Categories.Get(catKey))
    traceOversize(body, catKey, opts)
    if catKey and not alreadyWarnedOversized[catKey] then
        alreadyWarnedOversized[catKey] = true
        KCM.Say(opts.oversizeSay
            or "%s macro body exceeds 255 bytes — macro is inert until the picked entry's body fits. Please report this.",
            catKey)
    end
    return buildEmptyBody(cat), true
end

-- A refused write stores no fingerprint, so every pass retries it (a full
-- account macro quota refuses the same CreateMacro on every bag update). Said
-- once per distinct (macro, error) for the logging window (debug-logging-§8).
local function traceWriteFailure(macroName, err)
    if not (isDebugOn() and KCM.DebugOnce) then return end
    local msg = tostring(err)
    KCM.DebugOnce("write:" .. tostring(macroName) .. ":" .. msg, "Macro", "%s failed — %s", macroName, msg)
end

-- The body the client holds for this macro right now, or nil when it does not
-- exist. Both calls are unprotected reads, safe in combat.
local function liveBody(macroName)
    local idx = GetMacroIndexByName and GetMacroIndexByName(macroName)
    if not idx or idx == 0 or not GetMacroInfo then return nil end
    local _, _, body = GetMacroInfo(idx)
    return body
end

-- True when the client already carries this body+icon AND no queued write
-- disagrees with it. A pending write matching the live body is redundant, so it
-- is dropped by the caller rather than replayed.
--
-- The fingerprint caches this profile's own last write, but KCM_* macros are
-- account-wide: another character's profile may have written its body since,
-- or the player deleted the macro (CM-R-01). So the live body is re-read; the
-- live icon is not, because GetMacroInfo returns a texture, not the stored key.
local function alreadyApplied(macroName, state, pending, body, icon)
    if not (state and state.lastBody == body and state.lastIcon == icon) then return false end
    if liveBody(macroName) ~= body then return false end
    return pending == nil or pending.body == body
end

-- Queue a write for PLAYER_REGEN_ENABLED. `attempts` is preserved across
-- re-queues during a single combat window so a bad EditMacro doesn't reset its
-- retry counter on every new pipeline run before the flush fires.
--
-- `body` is the post-oversize body and `iconItemID` the post-oversize icon item
-- (nil when the body fell back to empty-state), because FlushPending REPLAYS
-- this body through commitMacro rather than rebuilding it: a per-hand
-- weapon-enchant body is two /use item + /use <slot> pairs, which no
-- single-item rebuild from `itemID` can reproduce (ConsumableMaster-R-01).
local function queueForCombat(macroName, body, iconItemID, catKey, opts, pending)
    pendingUpdates[macroName] = {
        body     = body,
        itemID   = iconItemID,
        catKey   = catKey,
        -- Composite only. FlushPending dispatches on its presence, so a
        -- single-category entry must leave it nil (F-001).
        cat      = opts.cat,
        attempts = pending and pending.attempts or 0,
    }
    -- No line per macro here (debug-logging-§9): every pass in a fight re-queues
    -- the macros it could not write, so a per-macro line repeated one line per
    -- held macro per pass -- sixteen at once after a forced rewrite. The queue is
    -- reported once per change by M.TraceHeld, after the pass.
    return "deferred"
end

-- The two `/use item` + `/use <slot>` pairs of a per-hand body, as `16:<item> 17:<item>`; nil for
-- any other body. Read off the body, so a write replayed after combat names its picks too.
local function handPicksText(body)
    local parts = {}
    for item, slot in body:gmatch("/use item:(%d+)\n/use (%d+)") do
        parts[#parts + 1] = slot .. ":" .. item
    end
    return #parts > 0 and table.concat(parts, " ") or nil
end

local function pickText(ref, id)
    if KCM.ID and KCM.ID.IsSpell(id) then return ref .. ":spell:" .. tostring(KCM.ID.SpellID(id)) end
    return ref .. ":" .. tostring(id)
end

-- A composite's picks in body order, `HS:5512 FOOD:900003`: the enabled sub-categories with a pick
-- the body can spell. "none" is the empty-state body.
local function compositePicksText(cat, pickFor)
    local enabled, orderIn, orderOut = compositeConfig(cat)
    local parts = {}
    for _, order in ipairs({ orderIn, orderOut }) do
        for _, ref in ipairs(order) do
            local pick = enabled[ref] ~= false and pickFor(ref) or nil
            if tokenForPick(pick) then parts[#parts + 1] = pickText(ref, pick) end
        end
    end
    return #parts > 0 and table.concat(parts, " ") or "none"
end

-- Every write that lands, named (owner, 2026-09-29): which macro, created or edited, what it uses
-- and the stored icon (134400 lets `#showtooltip` draw; 7704166 is the empty-state cooking pot). A
-- single-item macro says `item=` (nil = the empty-state body); a combined or two-hand macro has no
-- one item and says `picks=`.
local function traceWrite(macroName, result, iconItemID, icon, body, opts, active)
    if not isDebugOn() then return end
    local picks
    if opts.pickFor then
        picks = active and compositePicksText(opts.cat, opts.pickFor) or "none"
    else
        picks = handPicksText(body)
    end
    if picks then
        KCM.Debug("Macro", "%s %s picks=%s icon=%s", macroName, result, picks, icon)
    else
        KCM.Debug("Macro", "%s %s item=%s icon=%s", macroName, result, iconItemID, icon)
    end
end

-- Shared macro-write tail: oversize fallback, unchanged/pending coalescing,
-- combat deferral, doEdit, and macroState store. `iconItemID` drives the icon
-- (nil for empty-state). Callers pass an already-built body.
--
-- EVERY macro write in the addon goes through here, composite included (F-006).
-- SetCompositeMacro used to re-implement all five steps inline and the two
-- copies had already drifted in three places, one of which was the mechanism
-- behind F-001. `opts` is the whole of what a composite genuinely needs
-- differently:
--
--   cat          the category object. Used for the empty-state body, and stored
--                on a deferred entry — FlushPending dispatches on
--                `entry.cat.composite`, so this field is what routes a queued
--                composite write back through SetCompositeMacro instead of
--                replaying its queued body here. A single-category write
--                leaves it nil, which is exactly the distinction FlushPending
--                reads.
--   active       whether `body` is the built body rather than the empty-state
--                one. Only composites care; it feeds resolveIcon.
--   resolveIcon  icon override, called with the post-oversize `active`. A
--                composite's icon is a sentinel decided by whether the body is
--                active, not by an item, so it cannot come from iconFor.
--   oversizeDebugFmt / oversizeSay
--                the two oversize wordings, which differ only in the noun.

local function commitMacro(macroName, body, iconItemID, catKey, opts)
    opts = opts or {}
    local effectiveItemID = iconItemID
    local active = opts.active
    if active == nil then active = true end

    local swapped
    body, swapped = applyBodyLimit(body, catKey, opts)
    if swapped then
        effectiveItemID = nil  -- body is now empty-state; stored icon must follow
        active = false         -- ...and so must a sentinel icon
    end
    local icon = opts.resolveIcon and opts.resolveIcon(active) or iconFor(effectiveItemID)

    KCM.db.profile.macroState = KCM.db.profile.macroState or {}
    local state   = KCM.db.profile.macroState[macroName]
    local pending = pendingUpdates[macroName]

    if not stale[macroName] and alreadyApplied(macroName, state, pending, body, icon) then
        pendingUpdates[macroName] = nil
        return "unchanged"
    end

    if InCombatLockdown and InCombatLockdown() then
        return queueForCombat(macroName, body, effectiveItemID, catKey, opts, pending)
    end

    local result, err = doEdit(macroName, icon, body, catKey)
    if result == "error" then
        traceWriteFailure(macroName, err)
        return "error", err
    end

    KCM.db.profile.macroState[macroName] = {
        lastItemID = iconItemID,
        lastBody   = body,
        lastIcon   = icon,
        lastCat    = catKey,
    }
    pendingUpdates[macroName] = nil
    stale[macroName] = nil
    traceWrite(macroName, result, iconItemID, icon, body, opts, active)
    return result
end

local function buildWeaponEnchantBody(mhPick, ohPick)
    if not mhPick and not ohPick then return nil end
    local lines = { "#showtooltip" }
    if mhPick then lines[#lines + 1] = ("/use item:%d"):format(mhPick); lines[#lines + 1] = "/use 16" end
    if ohPick then lines[#lines + 1] = ("/use item:%d"):format(ohPick); lines[#lines + 1] = "/use 17" end
    return table.concat(lines, "\n")
end
M._buildWeaponEnchantBody = buildWeaponEnchantBody  -- test seam

function M.SetMacro(macroName, itemID, catKey)
    if not macroName or macroName == "" then return "error", "empty macroName" end
    if not KCM.db or not KCM.db.profile then return "error", "db not ready" end

    -- Resolve catKey if the caller didn't pass one: used by BuildBody for
    -- the empty-state fallback. If we can't find the category we still
    -- produce a generic empty body so the macro at least exists.
    if not catKey and KCM.Categories and KCM.Categories.LIST then
        for _, c in ipairs(KCM.Categories.LIST) do
            if c.macroName == macroName then catKey = c.key; break end
        end
    end

    local body = M.BuildBody(catKey, itemID)
    return commitMacro(macroName, body, itemID, catKey)
end

-- Per-hand weapon-enchant macro: applies the best applicable enhancement to
-- each equipped weapon (16 main / 17 off). Falls back to the empty-state stub
-- when neither hand has a pick.
function M.SetWeaponEnchantMacro(cat, mhPick, ohPick)
    if not cat then return "error", "no category" end
    if not KCM.db or not KCM.db.profile then return "error", "db not ready" end
    local body = buildWeaponEnchantBody(mhPick, ohPick)
    local iconItemID = mhPick or ohPick
    if not body then body = buildEmptyBody(cat); iconItemID = nil end
    return commitMacro(cat.macroName, body, iconItemID, cat.key)
end

-- Retail's poison macro (issue #47, modules/Poison.lua): the one poison spell to cast next, as
-- any spell pick is written; with none, `idle` says every wanted poison is already up, and the
-- body is the category's idleText rather than its empty-state line (a rogue with nothing left to
-- apply is not a character with no poison). Both no-pick bodies take the empty-state icon.
function M.SetPoisonMacro(cat, pick, idle)
    if not cat then return "error", "no category" end
    if pick then return M.SetMacro(cat.macroName, pick, cat.key) end
    if not KCM.db or not KCM.db.profile then return "error", "db not ready" end
    local body = (idle and cat.idleText) or buildEmptyBody(cat)
    return commitMacro(cat.macroName, body, nil, cat.key)
end

-- ---------------------------------------------------------------------------
-- SetCompositeMacro — write the body for a composite category (KCM_HP_AIO,
-- KCM_MP_AIO). Mirrors SetMacro's guard ladder (size limit, fingerprint cache,
-- combat deferral, doEdit) but reads picks from the underlying single
-- categories via Selector. Returns the same result codes as SetMacro.
-- ---------------------------------------------------------------------------

function M.SetCompositeMacro(cat, scoreCache)
    if not (cat and cat.macroName and cat.composite) then
        return "error", "not a composite category"
    end
    if not KCM.db or not KCM.db.profile then return "error", "db not ready" end
    if not (KCM.Selector and KCM.Selector.PickBestForCategory) then
        return "error", "Selector unavailable"
    end

    local macroName = cat.macroName
    local catKey    = cat.key

    local pickFor = function(refKey)
        return KCM.Selector.PickBestForCategory(refKey, nil, scoreCache)
    end

    local activeBody = buildCompositeBody(cat, pickFor)
    local body = activeBody or buildEmptyBody(cat)

    -- Everything past here is commitMacro's (F-006). `iconItemID` is nil, which
    -- is what makes the stored `lastItemID` and the deferred entry's `itemID`
    -- come out nil the way the hand-rolled copy set them explicitly.
    return commitMacro(macroName, body, nil, catKey, {
        cat    = cat,
        active = activeBody ~= nil,
        pickFor = pickFor,   -- for the debug line alone (traceWrite)
        -- Active body has #showtooltip → DYNAMIC_ICON sentinel so the action bar
        -- adopts the icon of whichever step the current combat conditional
        -- selects. Empty body has no #showtooltip → M.EmptyIcon() renders the
        -- empty-state icon directly.
        resolveIcon = function(isActive)
            return isActive and DYNAMIC_ICON or M.EmptyIcon()
        end,
        oversizeDebugFmt = "%s composite body exceeds %s bytes: %s",
        oversizeSay      = "%s macro body exceeds 255 bytes — macro is inert until the composite body fits. Please report this.",
    })
end

-- ---------------------------------------------------------------------------
-- FlushPending — called from PLAYER_REGEN_ENABLED handler.
-- ---------------------------------------------------------------------------
-- Replays every queued body. A composite is re-run through SetCompositeMacro
-- (its picks are re-read, the icon is a sentinel); every other entry replays
-- the exact body it queued through commitMacro, the one write tail, not a
-- rebuild through SetMacro. SetMacro only knows the single-item shape, so a
-- rebuild turned a deferred per-hand weapon-enchant body into one /use item
-- line and dropped /use 16 and /use 17 (ConsumableMaster-R-01).
-- Each entry carries `attempts`; after
-- MAX_FLUSH_ATTEMPTS failed writes we give up on that macro and emit a
-- one-time chat error so the user can diagnose. Bounding retries prevents a
-- persistently-failing macro from re-queueing forever on every combat cycle.
-- The give-up is recorded in `gaveUp[macroName] = attempts` for the
-- diagnostics report; InvalidateState clears it with the oversize gate.
local gaveUp = {}

-- A queued write that failed on replay, said once per distinct error
-- (debug-logging-§8): the retry comes back every combat, and the message is
-- what explains the eventual give-up. `err` is the pcall's message, or the
-- write tail's "error" answer when the write itself refused.
local function traceFlushFailure(name, attempts, err)
    if not (isDebugOn() and KCM.DebugOnce) then return end
    local msg = tostring(err)
    KCM.DebugOnce("flush:" .. tostring(name) .. ":" .. msg,
        "Macro", "flush of %s failed (attempt %s of %s): %s", name, attempts, MAX_FLUSH_ATTEMPTS, msg)
end

local function countEntries(t)
    local n = 0
    for _ in pairs(t or {}) do n = n + 1 end
    return n
end

--- Answers the writes applied and the writes still held after the flush (a
--- failure kept for its next attempt, or combat re-entered mid-flush).
function M.FlushPending()
    if InCombatLockdown and InCombatLockdown() then
        -- Shouldn't happen — PLAYER_REGEN_ENABLED fires out of combat — but
        -- guard anyway so a caller invoking us at the wrong time doesn't
        -- taint.
        return 0, countEntries(pendingUpdates)
    end
    local applied = 0
    local still = {}
    for name, entry in pairs(pendingUpdates) do
        local ok, result
        if entry.cat and entry.cat.composite then
            ok, result = pcall(M.SetCompositeMacro, entry.cat, nil)
        else
            ok, result = pcall(commitMacro, name, entry.body, entry.itemID, entry.catKey)
        end
        if not ok or result == "error" then
            entry.attempts = (entry.attempts or 0) + 1
            traceFlushFailure(name, entry.attempts, result)
            if entry.attempts >= MAX_FLUSH_ATTEMPTS then
                KCM.Say("gave up on %s after %s failed writes — check /cm debug output.", name, entry.attempts)
                gaveUp[name] = entry.attempts
                if KCM.State and KCM.State.debug then
                    KCM.Debug("Macro", "dropped %s after %s attempts (last err=%s)",
                        name, entry.attempts, tostring(result))
                end
            else
                still[name] = entry
            end
        elseif result == "deferred" then
            -- Combat re-entered mid-flush; preserve entry as-is.
            still[name] = entry
        else
            applied = applied + 1
        end
    end
    pendingUpdates = still
    -- The hold is over: the next one logs its held line whatever it names.
    if KCM.DebugForget then KCM.DebugForget("macro.held") end
    return applied, countEntries(still)
end

--- The combat queue in one line, logged only when it moved (debug-logging-§8's
--- deferred work, debug-logging-§9's quiet steady state). Called after each pipeline pass
--- behind the caller's debug gate; the name list is built only then. An empty
--- queue logs nothing and forgets the last line, so the next hold is shown.
function M.TraceHeld()
    if not (isDebugOn() and KCM.DebugChanged) then return end
    local names = {}
    for name in pairs(pendingUpdates) do names[#names + 1] = name end
    if #names == 0 then
        KCM.DebugForget("macro.held")
        return
    end
    table.sort(names)
    KCM.DebugChanged("macro.held", "Macro", "held %d write(s) for combat: %s", #names, table.concat(names, ", "))
end

-- ---------------------------------------------------------------------------
-- InvalidateState — clear cached body/icon fingerprints so the next pipeline
-- run writes every macro from scratch. Used by `/cm rewritemacros` when a
-- user needs to force-refresh icons without deleting the macros themselves
-- (stored icon corrupted, action-bar framework cached the old texture, etc.).
-- Also drops the combat-deferral queue since those entries reference stale
-- state expectations.
--
-- Clearing learned data is a data mutation (debug-logging-§8, and debug-logging-§10 since
-- v2.44.0), so it leaves one [Macro] line saying how much it forgot. The
-- counting sits behind the debug gate, so debug-off costs nothing.
-- ---------------------------------------------------------------------------

function M.InvalidateState()
    if isDebugOn() then
        local state = KCM.db and KCM.db.profile and KCM.db.profile.macroState
        KCM.Debug("Macro", "forced rewrite: cleared %s macro fingerprint(s) and %s queued write(s)",
            countEntries(state), countEntries(pendingUpdates))
    end
    if KCM.db and KCM.db.profile then
        KCM.db.profile.macroState = {}
    end
    pendingUpdates = {}
    alreadyWarnedOversized = {}
    gaveUp = {}
    stale = {}
end

-- MarkAllStale — make the next pipeline pass write every macro once more,
-- identical body or not. A write is what makes the client re-resolve a
-- `#showtooltip` icon: after a /reload or relog mid-key the action bar drew
-- every KCM macro blank, the fingerprint matched, so no later pass wrote, and
-- the icons stayed blank until the next /reload (`/cm rewritemacros` fixed it,
-- `/cm resync` did not). Unlike InvalidateState it keeps the fingerprints, the
-- queue and the once-per-session warnings: nothing is forgotten, one write is
-- owed. Called from KCM:OnRestrictionChanged (core/ConsumableMaster.lua).
function M.MarkAllStale()
    local state = KCM.db and KCM.db.profile and KCM.db.profile.macroState
    for name in pairs(state or {}) do stale[name] = true end
    if isDebugOn() then
        KCM.Debug("Macro", "marked %s macro(s) stale for one forced rewrite", countEntries(state))
    end
end

-- ---------------------------------------------------------------------------
-- Read-only accessors for the diagnostics report (debug-logging-§14, DX-CM)
-- ---------------------------------------------------------------------------
-- The queue, the oversize gate and the give-up record are file-local. These
-- hand out fresh copies, sorted so the report reads the same way every time,
-- and never the tables themselves, so a report cannot mutate the write path.
-- A queued body is reported by its size, not its text.

local function sortedKeys(t)
    local keys = {}
    for k in pairs(t) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    return keys
end

function M.PendingSnapshot()
    local rows = {}
    for _, name in ipairs(sortedKeys(pendingUpdates)) do
        local entry = pendingUpdates[name]
        rows[#rows + 1] = {
            name      = name,
            catKey    = entry.catKey,
            itemID    = entry.itemID,
            attempts  = entry.attempts or 0,
            composite = entry.cat ~= nil,
            bytes     = entry.body and string.len(entry.body) or 0,
        }
    end
    return rows
end

function M.WriteTracking()
    local given = {}
    for _, name in ipairs(sortedKeys(gaveUp)) do
        given[#given + 1] = { name = name, attempts = gaveUp[name] }
    end
    return { oversized = sortedKeys(alreadyWarnedOversized), gaveUp = given }
end
