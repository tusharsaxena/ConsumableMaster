-- SlashDump.lua — the `/cm dump <target>` diagnostics namespace.
--
-- Peeled out of core/SlashCommands.lua for CM-54: that file was 1408 LOC, and
-- this block is the largest self-contained thing in it. It uses none of the
-- slash parsing helpers — only KCM.Say and the addon's own state — so it lifts
-- whole, and it loads BEFORE SlashCommands.lua because that is the dependency
-- direction: the priority verb reads the `pick` target, never the reverse.
--
-- Adding a dump target is still one DUMP_TARGETS entry plus one DUMP_ORDER
-- name; both help surfaces render from those two tables.
--
-- EVERY DUMP IS A REPORT (the owner's ruling of 2026-11-08). A dump is a
-- multi-line read-out the player asks for to inspect or share, so its body goes
-- to the debug console through KCM.DebugLog.Report (core/DebugLogSetup.lua),
-- whether or not trace logging is on, and chat gets one pointer line. Each
-- target's `run(arg, out)` therefore writes its body through `out`, never `say`.
-- Its usage and refusal lines stay on `say`: they go to chat, and a run that
-- writes nothing through `out` writes no report. The bare `/cm dump` listing is
-- help, so it stays in chat.

local _, NS = ...
local KCM = NS

-- Same secret-safe seam as every other chat line (core/CoreSetup.lua).
local say = KCM.Say

-- ---------------------------------------------------------------------------
-- The table serializer, for the dumps that render a whole table.
-- ---------------------------------------------------------------------------
--
-- These dumps used to hand the table to Blizzard's DevTools_Dump, which prints
-- to the CHAT FRAME, so the table's lines go through the report's `out`
-- instead. The walker itself is the library's (KCM.DebugLog.Serialize, which is
-- D:Serialize, LibKa0s#79; this file's own walker was the reference it was
-- ported from): sorted keys (numbers, then strings), nested tables indented two
-- spaces per level, secret values as `<secret>`, bounded at 400 lines and depth
-- 6. Without the library it is one line (core/DebugLogSetup.lua's stub).
--
-- Writes `value` through `out`, starting at `indent`, and answers the number of
-- lines written: the shape every caller here and the suite were written to.
local function serialize(out, value, indent)
    local lines = KCM.DebugLog.Serialize(value, { indent = indent or "  " })
    for i = 1, #lines do out(lines[i]) end
    return #lines
end

-- ---------------------------------------------------------------------------
-- Dump targets: single source of truth. Each entry has a one-line summary
-- (shown in help) and a handler. Add new dump targets here and they appear
-- in both `/cm help` and `/cm dump` help output automatically.
--
-- A handler is `run(arg, out)`. `out` is the report writer; it defaults to
-- `say`, so a direct call outside a report still prints somewhere readable.
-- ---------------------------------------------------------------------------

local DUMP_TARGETS = {}

DUMP_TARGETS.categories = {
    summary = "category metadata table",
    run = function(_, out)
        out = out or say
        if not (KCM.Categories and KCM.Categories.LIST) then
            say("KCM.Categories.LIST not loaded.")
            return
        end
        serialize(out, KCM.Categories.LIST)
    end,
}

DUMP_TARGETS.statpriority = {
    summary = "stat priority for current spec",
    run = function(_, out)
        out = out or say
        if not (KCM.SpecHelper and KCM.SpecHelper.GetCurrent) then
            say("KCM.SpecHelper not loaded.")
            return
        end
        local classID, specID, specKey, specName = KCM.SpecHelper.GetCurrent()
        if not specKey then
            say("No active spec (low-level character?).")
            return
        end
        local priority = KCM.SpecHelper.GetStatPriority(specKey)
        out(("spec: %s  (classID=%s  specID=%s  key=%s)")
            :format(specName or "?", tostring(classID), tostring(specID), specKey))
        serialize(out, priority)
    end,
}

DUMP_TARGETS.bags = {
    summary = "bag contents as itemID -> count",
    run = function(_, out)
        out = out or say
        if not (KCM.BagScanner and KCM.BagScanner.Scan) then
            say("KCM.BagScanner not loaded.")
            return
        end
        serialize(out, KCM.BagScanner.Scan())
    end,
}

-- --- `item` report, one printer per block ----------------------------------
--
-- The five blocks are independent, but their ORDER is the contract users read
-- the report by: header, instant/classified, pending-or-usable, the raw entry
-- dump, then the raw tooltip lines. `run` below keeps that order in one place.

-- The cached parse's name wins; C_Item is the fallback for an item whose
-- tooltip has not hydrated yet.
local function sayItemHeader(out, id, entry)
    local name = (entry and entry.itemName)
        or (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id))
        or "?"
    out(("item %d  (%s)"):format(id, tostring(name)))
end

-- What the client says the item IS, and which of our categories claim it.
local function sayInstantInfo(out, id)
    if not (C_Item and C_Item.GetItemInfoInstant) then return end
    local _, iType, iSubType, _, _, iClass, iSub = C_Item.GetItemInfoInstant(id)
    out(("  instant: type=%q  subType=%q  classID=%s  subClassID=%s")
        :format(tostring(iType), tostring(iSubType),
                tostring(iClass), tostring(iSub)))
    local hits = KCM.Classifier and KCM.Classifier.MatchAny
        and KCM.Classifier.MatchAny(id) or {}
    if #hits > 0 then
        out(("  classified: %s"):format(table.concat(hits, ", ")))
    else
        out("  classified: |cffff4444(none)|r")
    end
end

-- A pending entry suppresses the usability question entirely: asking
-- IsUsableByPlayer before the tooltip has hydrated reports a wrong answer.
local function sayUsability(out, id, entry)
    if entry and entry.pending then
        out("  pending: tooltip data not yet loaded — try again in a moment.")
    elseif entry then
        local ok, reason = KCM.TooltipCache.IsUsableByPlayer(id)
        local playerLvl = UnitLevel("player") or 0
        if ok then
            out(("  usable: yes  (minLevel=%d, you=%d)"):format(entry.minLevel or 0, playerLvl))
        else
            out(("  usable: no   (%s)"):format(tostring(reason)))
        end
    end
end

-- The cached parse itself, as the serializer renders it.
local function sayCachedEntry(out, entry)
    if not entry then return end
    out("  cached entry")
    serialize(out, entry, "    ")
end

-- The unparsed tooltip, straight from the client — the ground truth when the
-- parse above looks wrong. C_TooltipInfo is Retail-only.
local function sayRawTooltipLines(out, id)
    if not (C_TooltipInfo and C_TooltipInfo.GetItemByID) then return end
    local data = C_TooltipInfo.GetItemByID(id)
    if not (data and data.lines and #data.lines > 0) then return end
    out(("  raw tooltip lines (%d)"):format(#data.lines))
    for i, line in ipairs(data.lines) do
        local left = line.leftText or ""
        local right = line.rightText or ""
        if right ~= "" then
            out(("    [%2d] L=%q  R=%q"):format(i, left, right))
        else
            out(("    [%2d] %q"):format(i, left))
        end
    end
end

DUMP_TARGETS.item = {
    summary = "parsed tooltip + raw lines for <itemID> (e.g. /cm dump item 241304)",
    usage   = "item <itemID>",
    run = function(arg, out)
        out = out or say
        local id = tonumber(arg or "")
        if not id then
            say("usage: /cm dump item <itemID>")
            return
        end
        if not (KCM.TooltipCache and KCM.TooltipCache.Get) then
            say("KCM.TooltipCache not loaded.")
            return
        end
        local entry = KCM.TooltipCache.Get(id)
        sayItemHeader(out, id, entry)
        sayInstantInfo(out, id)
        sayUsability(out, id, entry)
        sayCachedEntry(out, entry)
        sayRawTooltipLines(out, id)
    end,
}

-- --- `pick` report ---------------------------------------------------------
--
-- Two different reports share one preamble: composites render their ordered
-- ref lists plus the macro body they assemble into, single categories render
-- the scored effective priority. `run` at the bottom is the fork between them.

-- Name resolvers, shared by both halves. Each falls back to "?" rather than
-- erroring: a dump run mid-load must still print a readable row.
local function spellNameFor(sid)
    return (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(sid)) or "?"
end

local function itemNameFor(id)
    local tt = KCM.TooltipCache and KCM.TooltipCache.Get(id)
    return (tt and tt.itemName)
        or (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id))
        or "?"
end

local function sayPickUsage()
    say("usage: /cm dump pick <catKey>  (e.g. flask, hp_pot, stat_food)")
    if KCM.Categories and KCM.Categories.LIST then
        local keys = {}
        for _, cat in ipairs(KCM.Categories.LIST) do
            table.insert(keys, cat.key:lower())
        end
        say("  known: " .. table.concat(keys, ", "))
    end
end

-- Resolve the typed token to a category, or say why it did not resolve and
-- return nil. The rejection echoes the token AS TYPED, not the upper-cased key.
local function resolvePickCat(arg)
    local catKey = arg:upper()
    local cat = KCM.Categories and KCM.Categories.Get and KCM.Categories.Get(catKey)
    if not cat then
        say("unknown category: |cffffff00" .. arg .. "|r")
        return nil
    end
    if not (KCM.Selector and KCM.Selector.GetEffectivePriority) then
        say("KCM.Selector not loaded.")
        return nil
    end
    return cat, catKey
end

-- --- composite half --------------------------------------------------------

-- Sections in render order. Module-level: the list is a constant, and this
-- runs once per dump, not per section.
local PICK_SECTIONS = {
    { label = "In Combat",     orderField = "orderInCombat"    },
    { label = "Out of Combat", orderField = "orderOutOfCombat" },
}

-- What a component category currently resolves to, as one line-tail.
local function describePick(refKey)
    local pick = KCM.Selector.PickBestForCategory(refKey)
    if not pick then return "(no pick)" end
    if KCM.ID and KCM.ID.IsSpell(pick) then
        local sid = KCM.ID.SpellID(pick)
        return ("spell:%d %s"):format(sid or 0, spellNameFor(sid))
    end
    return ("%d %s"):format(pick, itemNameFor(pick))
end

local function sayCompositeSections(out, cfg)
    for _, section in ipairs(PICK_SECTIONS) do
        out(("  %s"):format(section.label))
        local arr = cfg[section.orderField] or {}
        if #arr == 0 then
            out("    (none)")
        else
            for i, ref in ipairs(arr) do
                -- Unset counts as enabled — same default the body builder uses.
                local enabled = not (cfg.enabled and cfg.enabled[ref] == false)
                local tag = enabled and "|cff44ff44[on]|r " or "|cff888888[off]|r"
                out(("    %d. %s %s -> %s"):format(i, tag, ref, describePick(ref)))
            end
        end
    end
end

-- The macro this composite would write right now. The pickFor closure is
-- injected so the dump reflects LIVE picks, not whatever was cached.
local function sayCompositeBody(out, cat)
    if not (KCM.MacroManager and KCM.MacroManager.BuildCompositeBody) then return end
    local body = KCM.MacroManager.BuildCompositeBody(cat,
        function(refKey) return KCM.Selector.PickBestForCategory(refKey) end)
    if body then
        out("  macro body")
        for line in body:gmatch("[^\n]+") do
            out("    " .. line)
        end
    else
        out("no usable picks — macro would show empty-state stub.")
    end
end

-- The missing-bucket refusal is said BEFORE the header, so it reaches chat on
-- its own and writes no report, as every other refusal inside a report does.
local function dumpCompositePick(out, cat, catKey)
    local cfg = KCM.db and KCM.db.profile and KCM.db.profile.categories
        and KCM.db.profile.categories[cat.key]
    if not cfg then
        say("no DB bucket for composite category.")
        return
    end
    out(("%s (composite)"):format(catKey))
    sayCompositeSections(out, cfg)
    sayCompositeBody(out, cat)
end

-- --- single-category half --------------------------------------------------

-- Heads the report and returns the ranking context the spec implies (nil for a
-- spec-blind category, or a spec-aware one with no active spec). The returned
-- ctx is threaded into Ranker.BuildContext — rebuilding it there would drop the
-- spec priority and print a wrong score column.
local function sayPickSpecContext(out, cat, catKey)
    if not (cat.specAware and KCM.SpecHelper) then
        out(("%s"):format(catKey))
        return nil
    end
    local _, _, specKey, specName = KCM.SpecHelper.GetCurrent()
    if not specKey then
        out(("%s (no active spec)"):format(catKey))
        return nil
    end
    local ctx = { specPriority = KCM.SpecHelper.GetStatPriority(specKey) }
    out(("%s for spec %s (%s)"):format(catKey, specName or "?", specKey))
    if ctx.specPriority.ranked then
        -- WoW Forever's one ranked list (core/SpecHelper.lua SpecHelper.STATS).
        out(("  ranked=%s"):format(table.concat(ctx.specPriority.ranked, ">")))
        return ctx
    end
    out(("  primary=%s  secondary=%s"):format(
        tostring(ctx.specPriority.primary),
        table.concat(ctx.specPriority.secondary or {}, ">")))
    return ctx
end

-- One priority entry, as (displayID, name, owned).
local function describeSpellEntry(id)
    local sid = KCM.ID.SpellID(id)
    return ("spell:%d"):format(sid or 0), spellNameFor(sid),
        sid and IsPlayerSpell and IsPlayerSpell(sid) or false
end

local function describeItemEntry(id)
    return tostring(id), itemNameFor(id),
        KCM.BagScanner and KCM.BagScanner.HasItem and KCM.BagScanner.HasItem(id) or false
end

local function describeEntry(id)
    if KCM.ID and KCM.ID.IsSpell(id) then
        return describeSpellEntry(id)
    end
    return describeItemEntry(id)
end

local function sayPriorityRows(out, catKey, priority, pick, ctx)
    out(("  effective priority (%d entries)"):format(#priority))
    for i, id in ipairs(priority) do
        local did, name, have = describeEntry(id)
        local score = (KCM.Ranker and KCM.Ranker.Score and KCM.Ranker.Score(catKey, id, ctx)) or 0
        local haveTag = have and "|cff44ff44[owned]|r" or "|cff888888[---]|r"
        local pickTag = (id == pick) and "  |cffffd100<-- pick|r" or ""
        out(("  %2d. %s %8.1f  %s  %s%s"):format(i, haveTag, score, did, name, pickTag))
    end
end

-- The poison category picks per hand or per missing buff, not the list's first
-- owned entry (modules/Poison.lua): its rows mark no single pick, and it says its
-- own picks after them.
local function listPick(cat, catKey)
    if cat.poison then return nil end
    return KCM.Selector.PickBestForCategory(catKey)
end

local function sayPoisonPicks(out, cat)
    if not (cat.poison and KCM.Poison and KCM.Poison.DumpLines) then return false end
    for _, line in ipairs(KCM.Poison.DumpLines()) do out(line) end
    return true
end

DUMP_TARGETS.pick = {
    summary = "effective priority (with scores) + best-owned pick for a category",
    usage   = "pick <catKey>",
    run = function(arg, out)
        out = out or say
        arg = (arg or ""):match("^(%S*)") or ""
        if arg == "" then
            sayPickUsage()
            return
        end
        local cat, catKey = resolvePickCat(arg)
        if not cat then return end
        if cat.composite then
            dumpCompositePick(out, cat, catKey)
            return
        end

        local ctx = sayPickSpecContext(out, cat, catKey)
        local priority = KCM.Selector.GetEffectivePriority(catKey)
        local pick = listPick(cat, catKey)
        if KCM.Ranker and KCM.Ranker.BuildContext then
            ctx = KCM.Ranker.BuildContext(catKey, priority, ctx)
        end

        sayPriorityRows(out, catKey, priority, pick, ctx)
        if sayPoisonPicks(out, cat) then return end
        -- Only the single-category report ends this way; the composite half
        -- says its own empty-state line from the macro body block.
        if not pick then
            out("no owned item — macro would show empty-state stub.")
        end
    end,
}

-- The client events KCM:OnEnable registers, each with its state: `rejected`
-- when the client refused the name (KCM.RejectedEvents,
-- events-frames-taint-§1), `off` while a hold has the addon stood down, else
-- `registered`. Renders from KCM.EVENTS, so a new pair appears here unasked.
--
-- The rows are built once, here, and printed by two readers: this dump target
-- and the diagnostics report's events section (core/Diagnostics.lua), so the
-- two cannot disagree about what a state is called. A read: it writes nothing.
local STATE_OFF = "off (addon disabled)"

-- Calls KCM[name]() when the addon defines it; nil otherwise.
local function callOptional(name)
    local fn = KCM[name]
    return fn and fn()
end

-- A Retail rogue's UNIT_AURA rides its own unit-filter frame, not KCM.EVENTS:
-- its row, appended to `rows` only while the filter is wanted.
local function addAuraFilterRow(rows, down)
    if not callOptional("AuraFilterWanted") then return end
    local live = callOptional("AuraFilterLive")
    local state = down and STATE_OFF or (live and "registered" or "not registered")
    rows[#rows + 1] = { event = "UNIT_AURA@player", state = state, handler = "OnUnitAura (unit filter)" }
end

local function eventStates()
    local rejectedList = KCM.RejectedEvents or {}
    local rejected = {}
    for _, name in ipairs(rejectedList) do rejected[name] = true end
    local down = callOptional("IsStoodDown")
    local live = down and STATE_OFF or "registered"
    local rows = {}
    for _, pair in ipairs(callOptional("ClientEvents") or KCM.EVENTS or {}) do
        local state = rejected[pair[1]] and "rejected" or live
        rows[#rows + 1] = { event = pair[1], state = state, handler = pair[2] }
    end
    addAuraFilterRow(rows, down)
    return rows, #rejectedList
end

DUMP_TARGETS.events = {
    summary = "client events and whether each registered",
    run = function(_, out)
        out = out or say
        local rows, nRejected = eventStates()
        out(("%d client events, %d rejected"):format(#rows, nRejected))
        for _, row in ipairs(rows) do
            out(("  %s  %s  -> %s"):format(row.event, row.state, row.handler))
        end
    end,
}

-- Ordered keys so help output is stable. Add new dump names here in the
-- order you want them shown.
local DUMP_ORDER = { "categories", "statpriority", "bags", "item", "pick", "events" }

local function printDumpLines(prefix)
    for _, name in ipairs(DUMP_ORDER) do
        local target = DUMP_TARGETS[name]
        if target then
            local label = target.usage or name
            say(("  |cffffff00%s%s|r%s |cffffffff%s|r")
                :format(prefix, label, string.rep(" ", math.max(1, 18 - #label)), target.summary))
        end
    end
end

local function dumpHelp()
    say("dump targets")
    printDumpLines("/cm dump ")
end

-- One target, as a report: its body to the console, one pointer line to chat
-- (core/DebugLogSetup.lua's DL.Report owns both, and the library-absent chat
-- fallback). The title names what was typed, minus the slash.
local function runReport(name, arg)
    KCM.DebugLog.Report("Dump", "dump " .. name, function(out)
        DUMP_TARGETS[name].run(arg, out)
    end)
end

local function dumpDispatch(rest)
    rest = rest or ""
    local head, tail = rest:match("^(%S*)%s*(.-)$")
    head = (head or ""):lower()
    if head == "" then
        dumpHelp()
        return
    end
    -- Shortcut: `/cm dump <itemID>` routes to the `item` target.
    if tonumber(head) then
        runReport("item", head)
        return
    end
    if DUMP_TARGETS[head] then
        runReport(head, tail)
        return
    end
    say("Unknown dump target: |cffffff00" .. head .. "|r")
    dumpHelp()
end

-- Published for core/SlashCommands.lua (whose `priority` verb renders composite
-- categories through the `pick` target), for settings/Slash.lua, which wires
-- Dispatch in as the `dump` verb, and for core/Diagnostics.lua (EventStates).
-- Serialize is the adapter above onto the library's serializer, published for the suite.
KCM.SlashDump = {
    Dispatch    = dumpDispatch,
    Help        = dumpHelp,
    TARGETS     = DUMP_TARGETS,
    EventStates = eventStates,
    Serialize   = serialize,
}
