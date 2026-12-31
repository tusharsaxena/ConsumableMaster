-- SlashCommands.lua — /cm (and /consumablemaster) dispatcher.
--
-- Two ordered tables drive the slash UX:
--   * COMMANDS — top-level subcommands. Each row is {name, description, fn}.
--     Invoked bare, the dispatcher runs `config` (`help` prints the index);
--     it looks up by name, and prints help on an unknown name. Help text is generated
--     from the same table, so adding a command = adding a single row.
--   * the `/cm dump <target>` namespace lives in core/SlashDump.lua (CM-54).
--
-- /cm list / get / set are schema-driven via KCM.Settings.Helpers (see
-- settings/Panel.lua). /cm priority|stat|aio are dedicated verb namespaces:
-- `priority` for the item lists (the registry, which no row describes), and
-- `stat` / `aio` as the readable editors for settings that are whole-value rows
-- -- each of their writes goes through KCM.Schema:Set like `/cm set` does.
--
-- KickCD's slash handler (core/KickCD.lua) is the design reference.

local _, NS = ...
local KCM = NS
KCM.SlashCommands = {}
-- The sub-command vocabulary -- SC.SplitVerb, SC.FindCommand, SC.CommandRows --
-- is LibKa0s-Slash-1.0's, published by settings/Slash.lua on both arms of its
-- one Slash seam (ConsumableMaster#44). That file loads AFTER this one, so it
-- is read through SC at CALL time, inside the verb bodies; a file-scope capture
-- here would bind nil.
local SC = KCM.SlashCommands

local L = KCM.L

-- Every chat line we emit goes through the shared secret-safe seam (KCM.Say,
-- core/Constants.lua) so the [CM] tag is unconditional and a combat "secret"
-- can never raise mid-line — including help-table rows that don't manually
-- prepend the tag. A REPORT's rows (the list sub-verbs) go to the debug console
-- through KCM.DebugLog.Report instead; only its pointer line comes here.
local say = KCM.Say


-- THE global-reset confirmation, and the only one (ConsumableMaster-R-08): the
-- Master controls tab's [Reset all settings] (settings/General.lua's onResetAll)
-- and `/cm resetall` (settings/Slash.lua) both raise it by name. The panel used to
-- carry a duplicate popup of its own, whose handler added the combat guard and the
-- repaint this one lacked; both now live inside KCM.ResetAllToDefaults, so one
-- dialog and one act serve both doors. preferredIndex = 3 dodges the taint
-- cascade that affects popup slots 1/2 when other addons have used them earlier
-- in the session (a well-known Ace3 footgun around any StaticPopup that mutates
-- SavedVariables).
--
-- It hangs off the global StaticPopupDialogs at file scope and is reached by
-- name through StaticPopup_Show, so which VERB raises it is the only thing
-- that ever moved: `/cm reset` used to, `/cm resetall` does now (LIBKA0S-12, issue #27).
local RESET_REPLY = {
    combat = "in combat — reset not run.",
    db     = "Reset failed (DB not ready).",
}

StaticPopupDialogs["KCM_CONFIRM_RESET"] = {
    -- THE COLLECTION'S ONE WORDING (options-ui-§12), verbatim -- one act, one
    -- wording, whichever door the player came through.
    text = L["Reset this profile to the addon's defaults? Everything you have configured or added in it is discarded — your other profiles are not affected."],
    button1 = YES,
    button2 = NO,
    -- The reply switches on the act's second return: the combat line is the
    -- General page's inCombatNotice wording, so a refused reset reads the same
    -- as every other Maintenance verb refused under lockdown.
    OnAccept = function()
        local ok, why = false, "db"
        if KCM.ResetAllToDefaults then ok, why = KCM.ResetAllToDefaults("confirm_reset") end
        say(ok and "Reset complete — defaults restored." or RESET_REPLY[why] or RESET_REPLY.db)
    end,
    timeout      = 0,
    whileDead    = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- ---------------------------------------------------------------------------
-- Common parser / dispatcher helpers
-- ---------------------------------------------------------------------------

local function trim(s)
    return (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function tokenize(s)
    local out = {}
    for w in (s or ""):gmatch("%S+") do out[#out + 1] = w end
    return out
end

-- Every panel mutation funnels through here: request a pipeline recompute so
-- the macro bodies catch up, then redraw the open panel. Mirrors the
-- afterMutation helpers in settings/General.lua / StatPriority.lua /
-- Category.lua so a CLI mutation looks identical to a panel-driven one
-- downstream.
local function afterMutation(reason)
    if KCM.Pipeline and KCM.Pipeline.RequestRecompute then
        KCM.Pipeline.RequestRecompute(reason or "slash_mutation")
    end
    if KCM.Options and KCM.Options.Refresh then
        KCM.Options.Refresh()
    end
end

-- ---------------------------------------------------------------------------
-- Spec-key resolution (for /cm stat)
-- ---------------------------------------------------------------------------
--
-- Accepts:
--   * "<classID>_<specID>" — canonical key matching db.profile.statPriority;
--                            "<classID>_t<tree>" on WoW Forever (CM-51).
--   * "CLASS:SPEC"         — friendly form, e.g. SHAMAN:ENHANCEMENT.
--                            Class token matches UnitClass()'s file token
--                            (uppercase, no whitespace). Spec token matches
--                            the spec name with whitespace stripped and
--                            uppercased (BEASTMASTERY for "Beast Mastery").
--   * nil / empty          — falls back to the player's current spec.

local CLASS_FILES = {
    [1] = "WARRIOR", [2] = "PALADIN", [3] = "HUNTER", [4] = "ROGUE",
    [5] = "PRIEST",  [6] = "DEATHKNIGHT", [7] = "SHAMAN", [8] = "MAGE",
    [9] = "WARLOCK", [10] = "MONK", [11] = "DRUID", [12] = "DEMONHUNTER",
    [13] = "EVOKER",
}

local function normSpecToken(s)
    if not s then return nil end
    return (s:gsub("%s+", "")):upper()
end

local function classIDFromFile(token)
    if not token then return nil end
    local up = token:upper()
    for id, file in pairs(CLASS_FILES) do
        if file == up then return id end
    end
    return nil
end

local function specIDFromToken(classID, specToken)
    if not (classID and specToken and KCM.Compat.GetNumSpecializationsForClassID
            and KCM.Compat.GetSpecializationInfoForClassID) then
        return nil
    end
    local want = normSpecToken(specToken)
    for i = 1, (KCM.Compat.GetNumSpecializationsForClassID(classID) or 0) do
        local sid, name = KCM.Compat.GetSpecializationInfoForClassID(classID, i)
        if sid and normSpecToken(name) == want then return sid end
    end
    return nil
end

-- WoW Forever: CLASS:TREE (DRUID:FERALCOMBAT, DRUID:GENERAL), CM-51. Nil on Retail.
local function treeKeyFromToken(classID, specToken)
    local SH = KCM.SpecHelper
    if not (classID and specToken and SH and SH.STATS.treeKeyed) then return nil end
    local want = normSpecToken(specToken)
    for index = 0, 3 do
        local name = SH.TreeName(classID, index)
        if name and normSpecToken(name) == want then return SH.TreeKey(classID, index) end
    end
    return nil
end

local function currentSpecKeyOrNil()
    if KCM.SpecHelper and KCM.SpecHelper.GetCurrent then
        local _, _, key = KCM.SpecHelper.GetCurrent()
        return key
    end
    return nil
end

-- canonical "<classID>_<specID>" form ("<classID>_t<tree>" on WoW Forever)
local function isCanonicalSpecKey(token)
    local SH = KCM.SpecHelper
    if SH and SH.IsSpecKey then return SH.IsSpecKey(token) and true or false end
    return token:match("^%d+_%d+$") ~= nil
end

-- friendly "CLASS:SPEC" form
local function resolveFriendlySpec(token)
    local cls, spc = token:match("^([^:]+):([^:]+)$")
    if not (cls and spc) then return nil end
    local classID = classIDFromFile(cls)
    local treeKey = treeKeyFromToken(classID, spc)
    if treeKey then return treeKey end
    local specID  = specIDFromToken(classID, spc)
    if classID and specID and KCM.SpecHelper and KCM.SpecHelper.MakeKey then
        return KCM.SpecHelper.MakeKey(classID, specID)
    end
    return nil
end

local function resolveSpecKey(token)
    if not token or token == "" then return currentSpecKeyOrNil() end
    if isCanonicalSpecKey(token) then return token end
    return resolveFriendlySpec(token)
end

-- WoW Forever tree label "Druid — Feral Combat (11_t1)", or nil for a spec key.
local function describeTreeSpec(specKey)
    local SH = KCM.SpecHelper
    -- Two returns: an `a and f()` chain would keep only the first.
    local treeClass, treeIndex
    if SH and SH.ParseTreeKey then treeClass, treeIndex = SH.ParseTreeKey(specKey) end
    local treeName = treeClass and SH.TreeName(treeClass, treeIndex)
    if not treeName then return nil end
    local className = (GetClassInfo and GetClassInfo(treeClass)) or tostring(treeClass)
    return ("%s — %s (%s)"):format(className, treeName, specKey)
end

local function specNameForClass(classID, specID)
    local C = KCM.Compat
    if not (classID and specID and C.GetNumSpecializationsForClassID and C.GetSpecializationInfoForClassID) then
        return nil
    end
    for i = 1, (C.GetNumSpecializationsForClassID(classID) or 0) do
        local sid, name = C.GetSpecializationInfoForClassID(classID, i)
        if sid == specID then return name end
    end
    return nil
end

-- Pretty spec label for output: "Shaman — Enhancement (7_263)".
local function describeSpec(specKey)
    if not specKey then return "(no spec)" end
    local treeLabel = describeTreeSpec(specKey)
    if treeLabel then return treeLabel end
    local classID, specID = specKey:match("^(%d+)_(%d+)$")
    classID, specID = tonumber(classID), tonumber(specID)
    local className = (classID and GetClassInfo and GetClassInfo(classID)) or tostring(classID)
    local specName = specNameForClass(classID, specID)
    return ("%s — %s (%s)"):format(className, specName or tostring(specID), specKey)
end

-- ---------------------------------------------------------------------------
-- ID parsing for /cm priority
-- ---------------------------------------------------------------------------
-- Accepts only decimal digits, with a value above zero:
--   * "12345"        — itemID
--   * "s:5512"       — spell sentinel (composed via KCM.ID.AsSpell)
-- Returns the stored opaque ID (positive itemID or negative spell sentinel)
-- or nil for anything else -- 0, 1.5, 0x10, 1e3, a bare -20484, nan, inf --
-- so the caller prints its usage line (CM-R-06). A bare tonumber(token) used
-- to file those into added/blocked. Same digit grammar as the panel's
-- resolveAddByID (settings/CategoryAddByID.lua), which also takes links and names.

local function parsePriorityID(token)
    if not token then return nil end
    local sid = token:match("^[sS]:(%d+)$")
    local n = tonumber(sid or token:match("^%d+$"))
    if not n or n <= 0 then return nil end
    if sid then
        return KCM.ID and KCM.ID.AsSpell and KCM.ID.AsSpell(n) or -n
    end
    return n
end

local function nameForStoredID(id)
    if not id then return "?" end
    if KCM.ID and KCM.ID.IsSpell(id) then
        local sid = KCM.ID.SpellID(id)
        if C_Spell and C_Spell.GetSpellName then
            return C_Spell.GetSpellName(sid) or "?"
        end
        return "?"
    end
    if KCM.TooltipCache and KCM.TooltipCache.Get then
        local tt = KCM.TooltipCache.Get(id)
        if tt and tt.itemName then return tt.itemName end
    end
    if C_Item and C_Item.GetItemNameByID then
        return C_Item.GetItemNameByID(id) or "?"
    end
    return "?"
end

local function displayID(id)
    if not id then return "?" end
    if KCM.ID and KCM.ID.IsSpell(id) then
        return ("s:%d"):format(KCM.ID.SpellID(id) or 0)
    end
    return tostring(id)
end



-- The whole-value rows (architecture-§5) are tables, rendered as text: an order
-- as its keys in order, a map as sorted key=value pairs, unless the row renders
-- itself (stat priority does, one spec per clause).
local function formatOrder(_, v)
    local parts = {}
    for i, x in ipairs(v) do parts[i] = tostring(x) end
    return #parts > 0 and table.concat(parts, ", ") or "{}"
end

local function formatMap(def, v)
    if type(def.render) == "function" then return def.render(v) end
    local parts = {}
    for k, x in pairs(v) do parts[#parts + 1] = tostring(k) .. "=" .. tostring(x) end
    table.sort(parts)
    return #parts > 0 and table.concat(parts, ", ") or "{}"
end

local TABLE_FORMATTERS = { order = formatOrder, map = formatMap }

-- Shared, type-aware, unit-annotated value formatter (slash-commands-§5). The
-- single source of truth for both `/cm list` rows and the `get`/`set` echo, so
-- the two paths can never diverge.
function KCM.FormatSchemaValue(def, v)
    if v == nil then return "nil" end
    if def.type == "color" and type(v) == "table" then
        -- The third hand-unpack of the stored { r, g, b, a } shape, and the one
        -- that agreed with settings/Slash.lua by luck rather than by sharing
        -- (CONSUMABLEMASTER-R-05). KCM.ColorDecode is the shape reader now; the
        -- four numbers stay HERE because they are this renderer's answer to an
        -- absent channel, and they are the same four LibKa0s-Slash-1.0 renders
        -- for one (`COLOR_KEYS` in libs/LibKa0s/Slash.lua). Byte-identical output — the
        -- rendering cases in tests/test_schema.lua are the pin.
        return ("{%.2f, %.2f, %.2f, %.2f}")
            :format(KCM.ColorDecode(v, 0, 0, 0, 1))
    end
    if def.type == "number" and def.fmt then
        return def.fmt:format(v)
    end
    local tableFormat = TABLE_FORMATTERS[def.type]
    if tableFormat and type(v) == "table" then return tableFormat(def, v) end
    return tostring(v)
end
-- KCM.FormatSchemaValue above stays a published export — tests/test_schema.lua
-- pins it by name, and it is the addon's own renderer for anywhere outside the
-- CLI. What went with the CLI are its private companions: the key=value
-- formatter, the dropdown allowed-list reader and its message builder. All
-- three are LibKa0s-Slash-1.0's now, and the library reads the addon's ordered
-- {value=, text=} enum shape natively rather than needing a translation here.

-- The schema CLI is LibKa0s-Slash-1.0's. Forward-declared and bound at the
-- bottom of this file, where the instance is built: COMMANDS is declared above
-- that point and its handlers close over these names.
--
-- What the library gained that made this possible is recorded as LIBKA0S-02 (issue #25) —
-- it now reads the ordered {value=, text=} enum shape this addon declares, and
-- takes a color codec so a positional { r, g, b, a } round-trips. Before that,
-- adopting it would have rendered all seven color rows as {0.00, 0.00, 0.00,
-- 1.00} and offered "1, 2" as the allowed values for a dropdown — both
-- silently, and both green.
--
-- One thing arrives free: colors may now be given as 0-255 as well as 0-1, and
-- a mixed-scale triple rescales jointly rather than per channel.


-- A refusal this file decides: the chat line, and one `[Cmd] refused <verb>: <guard>` line, the shape
-- the library's dispatcher gives its own (debug-logging-§8), because the chat line is not in the log.
-- The verb comes as a format and its parts, joined and lower-cased only while logging is on.
local function refuse(text, guard, verb, ...)
    if KCM.State and KCM.State.debug and KCM.Debug then
        KCM.Debug("Cmd", "refused %s: %s", verb:format(...):lower(), guard)
    end
    return say(text)
end

-- ---------------------------------------------------------------------------
-- /cm priority <catKey> <subverb> ...
-- ---------------------------------------------------------------------------
--
-- CLI parity for the per-category Priority list editor. Every mutation goes
-- through KCM.Selector so the panel and slash paths share one write surface;
-- afterMutation kicks Pipeline.RequestRecompute and refreshes any open panel.

-- The guards several verbs share, as the log names them.
local NOT_AN_ID, NO_SPEC = "not an item or spell id", "could not resolve the spec"
local SPEC_UNRESOLVED = "could not resolve spec."

local function resolveCatKey(token)
    if not token or token == "" then return nil end
    if not (KCM.Categories and KCM.Categories.Get) then return nil end
    return KCM.Categories.Get(token:upper()) and token:upper() or nil
end

local function categorySpec(cat)
    -- Spec-aware single categories operate on the player's current spec.
    -- (CLI does not currently expose a "viewed spec" override the way the
    -- panel does — keeping the surface narrow; specify per-spec ops via the
    -- panel until a use-case argues for it on the CLI.)
    if not (cat and cat.specAware) then return nil end
    if KCM.SpecHelper and KCM.SpecHelper.GetCurrent then
        local _, _, key = KCM.SpecHelper.GetCurrent()
        return key
    end
    return nil
end

-- Does the player have this stored ID right now? Spells answer from the
-- spellbook, items from the bag scan; both arms fall back to false when the
-- client API or the scanner is missing, so a degraded load renders "not owned"
-- rather than erroring mid-list.
local function ownsID(id)
    if KCM.ID and KCM.ID.IsSpell(id) then
        return (IsPlayerSpell and KCM.ID.SpellID and IsPlayerSpell(KCM.ID.SpellID(id))) or false
    end
    return KCM.BagScanner and KCM.BagScanner.HasItem and KCM.BagScanner.HasItem(id) or false
end

-- One rendered row of the priority list. The not-owned tag pads with two
-- trailing spaces so the ID column lines up under the owned one.
local function priorityRow(i, id, pick)
    local haveTag = ownsID(id) and "|cff44ff44[owned]|r" or "|cff888888[---]  |r"
    local pickTag = (id == pick) and "  |cffffd100<-- pick|r" or ""
    return ("  %2d. %s %-12s %s%s"):format(i, haveTag, displayID(id), nameForStoredID(id), pickTag)
end

-- A REPORT (the owner's ruling of 2026-11-08): the list goes to the debug
-- console through KCM.DebugLog.Report and chat gets one pointer line. The two
-- refusals go through `refuse`, so they reach chat and write no report. A composite
-- renders through the `pick` dump target, inside this same report.
local function priorityList(cat, _rest)
    KCM.DebugLog.Report("Priority", ("priority %s list"):format(cat.key:lower()), function(out)
        -- A composite, and the poison category (it picks per hand or per missing
        -- buff, not the list's first owned entry), report through the pick dump.
        if cat.composite or cat.poison then
            return KCM.SlashDump.TARGETS.pick.run(cat.key:lower(), out)
        end
        if not (KCM.Selector and KCM.Selector.GetEffectivePriority) then
            return refuse("Selector not loaded.", "selector not loaded", "priority %s list", cat.key)
        end
        local specKey = categorySpec(cat)
        if cat.specAware and not specKey then
            return refuse("spec-aware category but no active spec — try again after picking a spec.",
                "no active spec", "priority %s list", cat.key)
        end
        local priority = KCM.Selector.GetEffectivePriority(cat.key, specKey)
        local pick     = KCM.Selector.PickBestForCategory(cat.key, specKey)
        out(("%s: %d entries"):format(cat.key, #priority))
        for i, id in ipairs(priority) do
            out(priorityRow(i, id, pick))
        end
    end)
end

-- Retail's poison category is two ordered spell lists (modules/Poison.lua's `spells`
-- model), not an item list: an add, block or pin would land in a bucket nothing reads.
local function isPoisonSpells(cat)
    return cat.poison and KCM.Poison and KCM.Poison.Model and KCM.Poison.Model() == "spells"
end

-- `verb` is what the chat hint shows; `logged` the sub-verb the log names, when they differ.
local function rejectComposite(cat, verb, logged)
    if cat.composite then
        refuse(("%s is a composite category — use `/cm aio %s %s` instead.")
            :format(cat.key, cat.key:lower(), verb), "a composite category", "priority %s %s", cat.key, logged or verb)
        return true
    end
    if isPoisonSpells(cat) then
        refuse(("%s orders spells, not items — use the Poison tab, or `/cm set categories.POISON.lethal`"
            .. " / `nonLethal` / `enabled`."):format(cat.key), "orders spells, not items",
            "priority %s %s", cat.key, logged or verb)
        return true
    end
    return false
end

local function priorityAdd(cat, rest)
    if rejectComposite(cat, "...", "add") then return end
    local args = tokenize(rest)
    local id = parsePriorityID(args[1])
    if not id then
        return refuse("Usage: /cm priority <cat> add <itemID|s:spellID>", NOT_AN_ID,
            "priority %s add", cat.key)
    end
    local specKey = categorySpec(cat)
    if cat.specAware and not specKey then
        return refuse("spec-aware category but no active spec.", "no active spec", "priority %s add", cat.key)
    end
    if KCM.Selector and KCM.Selector.AddItem
       and KCM.Selector.AddItem(cat.key, id, specKey) then
        say(("added %s to %s"):format(displayID(id), cat.key))
        afterMutation("slash_priority_add")
    else
        refuse(("could not add %s to %s (already present, or not allowed for this cat)")
            :format(displayID(id), cat.key), "already present, or not allowed", "priority %s add %s", cat.key, id)
    end
end

local function priorityRemove(cat, rest)
    if rejectComposite(cat, "...", "remove") then return end
    local args = tokenize(rest)
    local id = parsePriorityID(args[1])
    if not id then
        return refuse("Usage: /cm priority <cat> remove <itemID|s:spellID>", NOT_AN_ID,
            "priority %s remove", cat.key)
    end
    local specKey = categorySpec(cat)
    if KCM.Selector and KCM.Selector.Block
       and KCM.Selector.Block(cat.key, id, specKey) then
        say(("removed/blocked %s from %s"):format(displayID(id), cat.key))
        afterMutation("slash_priority_remove")
    else
        refuse(("could not remove %s from %s"):format(displayID(id), cat.key),
            "already blocked, or no active spec", "priority %s remove %s", cat.key, id)
    end
end

local function priorityMove(cat, rest, dir)
    if rejectComposite(cat, dir) then return end
    local args = tokenize(rest)
    local id = parsePriorityID(args[1])
    if not id then
        return refuse(("Usage: /cm priority <cat> %s <itemID|s:spellID>"):format(dir), NOT_AN_ID,
            "priority %s %s", cat.key, dir)
    end
    local specKey = categorySpec(cat)
    local fn = (dir == "up") and (KCM.Selector and KCM.Selector.MoveUp)
                              or (KCM.Selector and KCM.Selector.MoveDown)
    if fn and fn(cat.key, id, specKey) then
        say(("%s %s in %s"):format(displayID(id), (dir == "up" and "moved up" or "moved down"), cat.key))
        afterMutation("slash_priority_" .. dir)
    else
        refuse(("could not move %s %s in %s (already at edge or not pinned)")
            :format(displayID(id), dir, cat.key), "at the edge, or not in the list", "priority %s %s %s",
            cat.key, dir, id)
    end
end

local function priorityReset(cat)
    if rejectComposite(cat, "reset") then return end
    local specKey = categorySpec(cat)
    -- Through the registry writer (architecture-§5): a reset is a membership
    -- change like any other, and Selector is the one module that makes them.
    if not (KCM.Selector and KCM.Selector.ResetBucket
            and KCM.Selector.ResetBucket(cat.key, specKey)) then
        return refuse("could not reach category bucket.", "no bucket", "priority %s reset", cat.key)
    end
    say(("reset %s%s — added/blocked/pins cleared (discovered items preserved).")
        :format(cat.key, cat.specAware and (" (spec " .. tostring(specKey) .. ")") or ""))
    afterMutation("slash_priority_reset")
end

local PRIORITY_COMMANDS = {
    {"list",   "Print effective priority + ownership/pick — `/cm priority <cat> list`",
        function(cat, rest) priorityList(cat, rest) end},
    {"add",    "Add an item or spell — `/cm priority <cat> add <itemID|s:spellID>`",
        function(cat, rest) priorityAdd(cat, rest) end},
    {"remove", "Block from candidate set — `/cm priority <cat> remove <itemID|s:spellID>`",
        function(cat, rest) priorityRemove(cat, rest) end},
    {"up",     "Pin higher in priority — `/cm priority <cat> up <itemID|s:spellID>`",
        function(cat, rest) priorityMove(cat, rest, "up") end},
    {"down",   "Pin lower in priority — `/cm priority <cat> down <itemID|s:spellID>`",
        function(cat, rest) priorityMove(cat, rest, "down") end},
    {"reset",  "Clear added/blocked/pins for this cat — `/cm priority <cat> reset`",
        function(cat) priorityReset(cat) end},
}

local function priorityHelp()
    say("priority subcommands")
    for _, row in ipairs(SC.CommandRows("/cm priority <cat>", PRIORITY_COMMANDS, "  ")) do say(row) end
    if KCM.Categories and KCM.Categories.LIST then
        local keys = {}
        for _, c in ipairs(KCM.Categories.LIST) do keys[#keys + 1] = c.key:lower() end
        say("  known cats: " .. table.concat(keys, ", "))
    end
end

local function runPriority(rest)
    local catTok, rem = SC.SplitVerb(rest)
    if catTok == "" then return priorityHelp() end
    local catKey = resolveCatKey(catTok)
    if not catKey then
        refuse("unknown category '" .. catTok .. "'.", "unknown category", "priority %s", catTok)
        return priorityHelp()
    end
    local cat = KCM.Categories.Get(catKey)
    local sub, tail = SC.SplitVerb(rem)
    if sub == "" then
        -- bare `/cm priority <cat>` defaults to list
        return priorityList(cat, "")
    end
    local entry = SC.FindCommand(PRIORITY_COMMANDS, sub)
    if entry then return entry[3](cat, tail) end
    refuse("unknown priority subcommand '" .. sub .. "'", "unknown subcommand", "priority %s %s", catKey, sub)
    priorityHelp()
end

-- ---------------------------------------------------------------------------
-- /cm stat <subverb> ...
-- ---------------------------------------------------------------------------

local PRIMARY_STATS = { STR = true, AGI = true, INT = true }
local SECONDARY_STATS = {
    CRIT = true, HASTE = true, MASTERY = true, VERSATILITY = true,
}

-- `statPriority` is a whole-value schema row (architecture-§5): each verb builds
-- the whole map with one spec's override replaced -- or dropped, for nil -- and
-- writes it through the helper, which validates and logs it once.
local function writeStatPriority(specKey, entry)
    local setter = KCM.Schema
    if not (setter and setter.Set) then return false end
    return setter:Set("statPriority", KCM.SpecHelper.WithStatPriority(specKey, entry)) and true or false
end

local function statList(rest)
    local args = tokenize(rest)
    local specKey = resolveSpecKey(args[1])
    if not specKey then
        return refuse("could not resolve spec — pass <classID>_<specID> or CLASS:SPEC", NO_SPEC, "stat list")
    end
    if not (KCM.SpecHelper and KCM.SpecHelper.GetStatPriority) then
        return refuse("SpecHelper not loaded.", "spec helper not loaded", "stat list")
    end
    local p = KCM.SpecHelper.GetStatPriority(specKey)
    say(("spec: %s"):format(describeSpec(specKey)))
    -- WoW Forever's priority is one ranked list (SpecHelper.STATS); Retail's is a
    -- primary and its secondaries, printed exactly as before.
    if p.ranked then
        return say(("  ranked:    %s"):format(table.concat(p.ranked, ", ")))
    end
    say(("  primary:   %s"):format(tostring(p.primary)))
    say(("  secondary: %s"):format(table.concat(p.secondary or {}, ", ")))
end

local function statPrimary(rest)
    local args = tokenize(rest)
    local stat = (args[1] or ""):upper()
    local specKey = resolveSpecKey(args[2])
    if not PRIMARY_STATS[stat] then
        return refuse("Usage: /cm stat primary <STR|AGI|INT> [specKey]", "not a primary stat", "stat primary")
    end
    if not specKey then return refuse(SPEC_UNRESOLVED, NO_SPEC, "stat primary") end
    local cur = KCM.SpecHelper.GetStatPriority(specKey)
    if not writeStatPriority(specKey, { primary = stat, secondary = cur.secondary or {} }) then
        return say("could not write the stat priority.")
    end
    say(("statpriority.%s.primary = %s"):format(specKey, stat))
    afterMutation("slash_stat_primary")
end

-- A CSV of stat tags, upper-cased and deduplicated in typed order, against an
-- allowed set. Answers the list and the tokens that are not allowed.
local function parseStatCSV(csv, allowed)
    local list, seen, bad = {}, {}, {}
    for token in csv:gmatch("[^,]+") do
        local up = trim(token):upper()
        if up == "" then -- luacheck: ignore 542
            -- An empty CSV slot is skipped, and the branch is written out rather than folded into
            -- the elseif chain so the three outcomes read in the order a user types them: blank,
            -- unknown, new. luacheck's 542 is answered on the line above rather than in
            -- .luacheckrc, because this is the only empty branch in the repository and a
            -- file-wide suppression would hide the next one (lint.md, `M4c-03`).
        elseif not allowed[up] then
            bad[#bad + 1] = up
        elseif not seen[up] then
            -- Dedupe: a duplicate would weight the same stat twice in
            -- Ranker.Score. First occurrence wins; later duplicates are
            -- silently dropped.
            seen[up] = true
            list[#list + 1] = up
        end
    end
    return list, bad
end

local function statSecondary(rest)
    local args = tokenize(rest)
    if not args[1] then
        return refuse("Usage: /cm stat secondary <CSV> [specKey]  (e.g. CRIT,HASTE,MASTERY,VERSATILITY)",
            "no list given", "stat secondary")
    end
    local specKey = resolveSpecKey(args[2])
    if not specKey then return refuse(SPEC_UNRESOLVED, NO_SPEC, "stat secondary") end
    local list, bad = parseStatCSV(args[1], SECONDARY_STATS)
    if #bad > 0 then
        return refuse(("Unknown secondary stat(s): %s.  Allowed: CRIT, HASTE, MASTERY, VERSATILITY")
            :format(table.concat(bad, ", ")), "unknown stat", "stat secondary")
    end
    local cur = KCM.SpecHelper.GetStatPriority(specKey)
    if not writeStatPriority(specKey, { primary = cur.primary or "STR", secondary = list }) then
        return say("could not write the stat priority.")
    end
    say(("statpriority.%s.secondary = %s"):format(specKey, table.concat(list, ", ")))
    afterMutation("slash_stat_secondary")
end

-- WoW Forever's one ranked list (SpecHelper.STATS): `/cm stat order <CSV>`. A
-- stat left out of the CSV is excluded, as unticking it on the page does.
local function rankedStatSet()
    local set = {}
    for _, stat in ipairs(KCM.SpecHelper.STATS.stats or {}) do set[stat] = true end
    return set
end

local function statOrder(rest)
    local args = tokenize(rest)
    local allowedList = table.concat(KCM.SpecHelper.STATS.stats or {}, ", ")
    if not args[1] then
        return refuse("Usage: /cm stat order <CSV> [specKey]  (e.g. AGI,AP,HIT,CRIT,STA)", "no list given", "stat order")
    end
    local specKey = resolveSpecKey(args[2])
    if not specKey then return refuse(SPEC_UNRESOLVED, NO_SPEC, "stat order") end
    local list, bad = parseStatCSV(args[1], rankedStatSet())
    if #bad > 0 then
        return refuse(("Unknown stat(s): %s.  Allowed: %s"):format(table.concat(bad, ", "), allowedList),
            "unknown stat", "stat order")
    end
    if not writeStatPriority(specKey, { ranked = list }) then
        return say("could not write the stat priority.")
    end
    say(("statpriority.%s.ranked = %s"):format(specKey, table.concat(list, ", ")))
    afterMutation("slash_stat_order")
end

local function statReset(rest)
    local args = tokenize(rest)
    local specKey = resolveSpecKey(args[1])
    if not specKey then return refuse(SPEC_UNRESOLVED, NO_SPEC, "stat reset") end
    if not (KCM.db and KCM.db.profile) then return refuse("DB not ready.", "db not ready", "stat reset") end
    local stored = KCM.db.profile.statPriority
    if not (stored and stored[specKey] ~= nil) then
        return refuse(("no override for %s; nothing to reset."):format(specKey), "no override", "stat reset")
    end
    if not writeStatPriority(specKey, nil) then
        return say("could not write the stat priority.")
    end
    say(("dropped stat-priority override for %s — falling back to seed/class default.")
        :format(specKey))
    afterMutation("slash_stat_reset")
end

-- Each row's `clients` (clients-§4): `primary` and `secondary` edit Retail's
-- shape and `order` Forever's, so each exists on its own client only, gated
-- HERE, at registration, through Compat.ForClient -- the other client's help and
-- dispatch never see it. A row with no declaration serves both.
local STAT_COMMAND_ROWS = {
    {"list",      "Print stat priority — `/cm stat list [specKey]`",
        function(rest) statList(rest) end},
    {"primary",   "Set primary stat — `/cm stat primary <STR|AGI|INT> [specKey]`",
        function(rest) statPrimary(rest) end, clients = { "retail" }},
    {"secondary", "Set secondary list — `/cm stat secondary <CSV> [specKey]`",
        function(rest) statSecondary(rest) end, clients = { "retail" }},
    {"order",     "Set the ranked stat list — `/cm stat order <CSV> [specKey]`",
        function(rest) statOrder(rest) end, clients = { "forever" }},
    {"reset",     "Drop user override — `/cm stat reset [specKey]`",
        function(rest) statReset(rest) end},
}

local STAT_COMMANDS = {}
for _, row in ipairs(STAT_COMMAND_ROWS) do
    if KCM.Compat.ForClient(row.clients) then STAT_COMMANDS[#STAT_COMMANDS + 1] = row end
end

local function statHelp()
    say("stat subcommands")
    for _, row in ipairs(SC.CommandRows("/cm stat", STAT_COMMANDS, "  ")) do say(row) end
    if KCM.SpecHelper and KCM.SpecHelper.STATS and KCM.SpecHelper.STATS.treeKeyed then
        say("  specKey: <classID>_t<tree> (e.g. 11_t2; t0 is the class-wide order) or CLASS:TREE (e.g. DRUID:FERALCOMBAT, DRUID:GENERAL). Defaults to your current tree.")
    else
        say("  specKey: <classID>_<specID> (e.g. 7_263) or CLASS:SPEC (e.g. SHAMAN:ENHANCEMENT). Defaults to current spec.")
    end
end

local function runStat(rest)
    local sub, tail = SC.SplitVerb(rest)
    if sub == "" then return statHelp() end
    local entry = SC.FindCommand(STAT_COMMANDS, sub)
    if entry then return entry[3](tail) end
    refuse("unknown stat subcommand '" .. sub .. "'", "unknown subcommand", "stat %s", sub)
    statHelp()
end

-- ---------------------------------------------------------------------------
-- /cm aio <key> <subverb> ...
-- ---------------------------------------------------------------------------
--
-- CLI parity for the composite-category tabs (HP_AIO, MP_AIO). State lives
-- in db.profile.categories[<key>].{ enabled, orderInCombat, orderOutOfCombat }.
-- Sub-categories are locked to their section, so the up/down handlers infer
-- the section from where the ref appears and reject refs not present in the
-- composite at all.

local AIO_SECTIONS = { "orderInCombat", "orderOutOfCombat" }
local AIO_SECTION_LABEL = {
    orderInCombat    = "In Combat",
    orderOutOfCombat = "Out of Combat",
}

local function compositeCfg(cat)
    return KCM.db and KCM.db.profile and KCM.db.profile.categories
        and KCM.db.profile.categories[cat.key]
end

local function findInSection(arr, ref)
    for i, v in ipairs(arr or {}) do
        if v == ref then return i end
    end
    return nil
end

-- Locate a ref across both sections of a composite. Returns
-- (sectionField, index) — first hit wins; aio components are locked to one
-- section so there's no ambiguity.
local function locateAIORef(cfg, ref)
    for _, field in ipairs(AIO_SECTIONS) do
        local idx = findInSection(cfg[field], ref)
        if idx then return field, idx end
    end
    return nil, nil
end

-- A composite's `enabled` map and its two section orders are whole-value schema
-- rows, `categories.<KEY>.<field>` (architecture-§5): every /cm aio write builds
-- the whole value and hands it to the helper, never the stored one edited in
-- place.
local AIO_FIELDS = { "enabled", "orderInCombat", "orderOutOfCombat" }

local function aioPath(cat, field)
    return ("categories.%s.%s"):format(cat.key, field)
end

local function writeAIO(cat, field, value)
    local setter = KCM.Schema
    return (setter and setter.Set and setter:Set(aioPath(cat, field), value)) and true or false
end

-- A REPORT, like `/cm priority <cat> list`: the configuration goes to the
-- debug console and chat gets one pointer line; the missing-bucket refusal
-- stays in chat and writes no report.
local function aioList(cat)
    local cfg = compositeCfg(cat)
    if not cfg then return refuse("no DB bucket for " .. cat.key, "no bucket", "aio %s list", cat.key) end
    KCM.DebugLog.Report("AIO", ("aio %s list"):format(cat.key:lower()), function(out)
        out(("%s"):format(cat.key))
        for _, field in ipairs(AIO_SECTIONS) do
            out(("  %s"):format(AIO_SECTION_LABEL[field]))
            local arr = cfg[field] or {}
            if #arr == 0 then
                out("    (none)")
            else
                for i, ref in ipairs(arr) do
                    local enabled = not (cfg.enabled and cfg.enabled[ref] == false)
                    local tag = enabled and "|cff44ff44[on]|r " or "|cff888888[off]|r"
                    local refCat = KCM.Categories and KCM.Categories.Get and KCM.Categories.Get(ref)
                    local label  = refCat and refCat.displayName or ref
                    out(("    %d. %s %-10s — %s"):format(i, tag, ref, label))
                end
            end
        end
    end)
end

-- The words `toggle` accepts as an explicit value. Values are strictly
-- booleans, so a nil lookup means "no explicit value given" — never "given but
-- false" — and the flip path can key off that without a second test.
local AIO_BOOL_WORDS = {
    on = true,  ["true"]  = true,  ["1"] = true,  yes = true,
    off = false, ["false"] = false, ["0"] = false, no  = false,
}

-- Shared preamble for the ref-taking aio sub-verbs (toggle, up, down): the ref
-- token, the composite's DB bucket, and where the ref sits inside it. Says the
-- matching rejection and returns nil if any of the three is missing, so a
-- caller's whole guard is `if not cfg then return end`.
local function requireAIORef(cat, args, usage, verb)
    local ref = args[1] and args[1]:upper() or nil
    if not ref then
        refuse(usage, "no sub-category given", "aio %s %s", cat.key, verb)
        return nil
    end
    local cfg = compositeCfg(cat)
    if not cfg then
        refuse("no DB bucket for " .. cat.key, "no bucket", "aio %s %s", cat.key, verb)
        return nil
    end
    local field, idx = locateAIORef(cfg, ref)
    if not field then
        refuse(("ref '%s' is not part of %s"):format(ref, cat.key), "not part of this macro",
            "aio %s %s %s", cat.key, verb, ref)
        return nil
    end
    return cfg, ref, field, idx
end

local function aioToggle(cat, rest)
    local args = tokenize(rest)
    local cfg, ref = requireAIORef(cat, args, "Usage: /cm aio <key> toggle <ref> [on|off]", "toggle")
    if not cfg then return end
    local newVal = AIO_BOOL_WORDS[(args[2] or ""):lower()]
    if newVal == nil then
        -- No explicit word: flip the current value. An unset ref counts as ON,
        -- matching the composite body builder's `enabled[ref] ~= false` default,
        -- so the first toggle of an untouched ref turns it off.
        local cur = cfg.enabled and cfg.enabled[ref]
        if cur == nil then cur = true end
        newVal = not cur
    end
    -- Always a real boolean — the body builder tests `~= false`, so a string or
    -- a nil here would silently re-enable the ref. The row's validator refuses
    -- anything else, too.
    local flags = {}
    for k, v in pairs(cfg.enabled or {}) do flags[k] = v end
    flags[ref] = newVal
    if not writeAIO(cat, "enabled", flags) then
        return say(("could not write %s.enabled"):format(cat.key))
    end
    say(("%s.enabled.%s = %s"):format(cat.key, ref, tostring(newVal)))
    afterMutation("slash_aio_toggle")
end

local function aioMove(cat, rest, dir)
    local args = tokenize(rest)
    local cfg, ref, field, idx = requireAIORef(cat, args,
        ("Usage: /cm aio <key> %s <ref>"):format(dir), dir)
    if not cfg then return end
    local arr = {}
    for i, v in ipairs(cfg[field]) do arr[i] = v end
    local target = (dir == "up") and (idx - 1) or (idx + 1)
    if target < 1 or target > #arr then
        return refuse(("'%s' already at %s edge of %s"):format(
            ref, (dir == "up" and "top" or "bottom"), AIO_SECTION_LABEL[field]), "already at the edge",
            "aio %s %s %s", cat.key, dir, ref)
    end
    arr[idx], arr[target] = arr[target], arr[idx]
    if not writeAIO(cat, field, arr) then
        return say(("could not write %s.%s"):format(cat.key, field))
    end
    say(("%s.%s: %s moved %s (now position %d)")
        :format(cat.key, field, ref, dir, target))
    afterMutation("slash_aio_move_" .. dir)
end

local function aioReset(cat)
    local defaults = KCM.dbDefaults and KCM.dbDefaults.profile
        and KCM.dbDefaults.profile.categories
        and KCM.dbDefaults.profile.categories[cat.key]
    if not defaults then
        return refuse("no defaults registered for " .. cat.key, "no defaults", "aio %s reset", cat.key)
    end
    local cfg = compositeCfg(cat)
    if not cfg then return refuse("no DB bucket for " .. cat.key, "no bucket", "aio %s reset", cat.key) end
    -- The three rows as ONE batch through the helper: each validator stores a
    -- copy of its default, and the rows' shared apply recomputes once. A bulk
    -- reset, logged as the Macros page's Reset category logs it: one
    -- `[Set] reset category <KEY>: N rows` line (debug-logging-§10).
    local entries = {}
    for i, f in ipairs(AIO_FIELDS) do
        entries[i] = { path = aioPath(cat, f), value = defaults[f] or {} }
    end
    local setter = KCM.Schema
    local opts = { bulk = { act = "reset", scope = "category " .. cat.key } }
    if not (setter and setter.SetMany and setter:SetMany(entries, opts)) then
        return say("could not reset " .. cat.key)
    end
    say(("reset %s — enabled flags + section order restored."):format(cat.key))
    afterMutation("slash_aio_reset")
end

local AIO_COMMANDS = {
    {"list",   "Print configuration — `/cm aio <key> list`",
        function(cat, _rest) aioList(cat) end},
    {"toggle", "Flip enabled — `/cm aio <key> toggle <ref> [on|off]`",
        function(cat, rest) aioToggle(cat, rest) end},
    {"up",     "Move higher in section — `/cm aio <key> up <ref>`",
        function(cat, rest) aioMove(cat, rest, "up") end},
    {"down",   "Move lower in section — `/cm aio <key> down <ref>`",
        function(cat, rest) aioMove(cat, rest, "down") end},
    {"reset",  "Restore enabled + order to defaults — `/cm aio <key> reset`",
        function(cat) aioReset(cat) end},
}

local function aioHelp()
    say("aio subcommands")
    for _, row in ipairs(SC.CommandRows("/cm aio <key>", AIO_COMMANDS, "  ")) do say(row) end
    if KCM.Categories and KCM.Categories.LIST then
        local keys = {}
        for _, c in ipairs(KCM.Categories.LIST) do
            if c.composite then keys[#keys + 1] = c.key:lower() end
        end
        say("  known composites: " .. table.concat(keys, ", "))
    end
end

local function runAIO(rest)
    local keyTok, rem = SC.SplitVerb(rest)
    if keyTok == "" then return aioHelp() end
    local catKey = resolveCatKey(keyTok)
    local cat = catKey and KCM.Categories.Get(catKey)
    if not (cat and cat.composite) then
        refuse("unknown composite category '" .. keyTok .. "'.", "unknown composite category", "aio %s", keyTok)
        return aioHelp()
    end
    local sub, tail = SC.SplitVerb(rem)
    if sub == "" then return aioList(cat) end
    local entry = SC.FindCommand(AIO_COMMANDS, sub)
    if entry then return entry[3](cat, tail) end
    refuse("unknown aio subcommand '" .. sub .. "'", "unknown subcommand", "aio %s %s", catKey, sub)
    aioHelp()
end

-- ---------------------------------------------------------------------------
-- /cm bar [on|off|lock|unlock|reset]
-- ---------------------------------------------------------------------------
--
-- CLI parity for the Macro Bar page's Bar section. Every mutation goes through
-- KCM.MacroBar so the panel and slash paths share one apply seam (which owns
-- the combat deferral); the finer-grained layout/appearance settings are
-- reachable as schema paths via `/cm set macroBar.<field>`.

-- THE LIBRARY-ABSENT LINE (options-ui-§1 route (b), slash-commands-§1; CM-18).
--
-- On a build with libs/LibKa0s/ missing, `macroBar.locked` and the Master
-- controls `enabled` row are composed rows, and the composers' degradation stub
-- answers {} -- so the seam refuses the write, and there is no Lifecycle latch
-- to obey a stored switch this session anyway. (`macroBar.enabled` is
-- hand-declared in settings/MacroBar.lua, so `/cm bar on|off` still lands and
-- says so.) A verb that wrote a composed row used to print its success line
-- regardless ("macro bar locked" over a refused lock). It now says the one
-- library-absent line for the verb it was, and never acknowledges a write that
-- did not land.
--
-- Library-absent is read off the flag settings/OptionsSetup.lua publishes:
-- KCM.Settings.optionsUI is nil exactly when LibKa0s-Options did not load. It is
-- read at CALL time -- settings/ loads after core/.
local LIBRARY_ABSENT = L["%s is unavailable: the LibKa0s library did not load."]

function KCM.SlashCommands.SayLibraryAbsent(verb)
    return say(LIBRARY_ABSENT:format("/cm " .. verb))
end

-- A refused macro-bar write. The library-absent build gets its line; any other
-- refusal was already reported by the seam (Helpers.SetAndRefresh prints the
-- reason), so a second line here would be the double reply CM-R-12 removed.
local function refusedWrite(verb)
    if KCM.Settings and KCM.Settings.optionsUI == nil then
        return KCM.SlashCommands.SayLibraryAbsent(verb)
    end
end

-- THE ONE BODY BEHIND FOUR SPELLINGS. `/cm lock`, `/cm unlock`, `/cm bar lock`
-- and `/cm bar unlock` all land here, so the two surfaces cannot drift in what
-- they write or in what they say they wrote. The write itself goes through
-- KCM.MacroBar.SetLocked -> Schema:Set, which is what keeps the Macro Bar
-- page's checkbox and the combat deferral correct whichever one was typed.
--
-- The confirmation names the SHORT form, because that is the one the bar's own
-- tooltips now tell the player to type (modules/MacroBar.lua).
--
-- The launcher menu's *Locked* entry (core/LauncherSetup.lua's toggleLock) is
-- a fifth spelling and calls this too, through KCM.SlashCommands.Verbs.RunLock.
--
-- `verb` is the spelling the player typed, for the library-absent line only;
-- the launcher and the top-level verbs pass nothing and get the short form.
local function runLock(locked, verb)
    -- The same refusal runBar makes, because `/cm lock` reaches this without
    -- passing through runBar's guard and would otherwise index a nil MacroBar.
    if not (KCM.MacroBar and KCM.MacroBarModel and KCM.MacroBarModel.Config()) then
        return refuse("macro bar unavailable.", "macro bar unavailable", locked and "bar lock" or "bar unlock")
    end
    if not KCM.MacroBar.SetLocked(locked) then
        return refusedWrite(verb or (locked and "lock" or "unlock"))
    end
    if locked then return say("macro bar locked") end
    -- A switched-off bar still takes the write -- it is draggable the moment it
    -- is turned on -- but "drag it" would promise a bar the player cannot see.
    -- The STORED flag, not IsEnabled(), for the reason bare `/cm bar` gives below.
    if KCM.MacroBarModel.Config().enabled == false then
        return say("macro bar unlocked (the bar is off \226\128\148 /cm bar on to show it)")
    end
    say("macro bar unlocked \226\128\148 drag it, then /cm lock")
end

-- The success line only when the write LANDED: SetEnabled answers the seam's
-- verdict (modules/MacroBar.lua writeFlag).
local function setBarShown(on, verb)
    if not KCM.MacroBar.SetEnabled(on) then return refusedWrite(verb) end
    say("macro bar " .. (on and "|cff00ff00ON|r" or "|cffff5555OFF|r"))
end

local BAR_COMMANDS = {
    {"on",     "Show the macro bar",
        function() setBarShown(true, "bar on")   end},
    {"off",    "Hide the macro bar",
        function() setBarShown(false, "bar off") end},
    {"lock",   "Lock the bar in place",
        function() runLock(true, "bar lock")    end},
    {"unlock", "Unlock the bar so it can be dragged",
        function() runLock(false, "bar unlock") end},
    {"reset",  "Move the bar back to the center of the screen",
        function() KCM.MacroBar.ResetPosition();   say("macro bar position reset") end},
}

local function barHelp()
    local cfg = KCM.MacroBarModel and KCM.MacroBarModel.Config() or {}
    say(("macro bar: %s, %s"):format(
        cfg.enabled and "|cff00ff00ON|r" or "|cffff5555OFF|r",
        cfg.locked  and "locked" or "unlocked"))
    for _, row in ipairs(SC.CommandRows("/cm bar", BAR_COMMANDS, "  ")) do say(row) end
    say("  layout / appearance: |cffffff00/cm set macroBar.<field>|r (see /cm list)")
end

local function runBar(rest)
    if not (KCM.MacroBar and KCM.MacroBarModel and KCM.MacroBarModel.Config()) then
        return refuse("macro bar unavailable.", "macro bar unavailable", "bar")
    end
    local sub = SC.SplitVerb(rest)
    -- Bare `/cm bar` toggles, matching how `/cm debug` reads as a switch.
    -- It flips the STORED flag, not IsEnabled(): IsEnabled answers false under
    -- any stand-down hold, a perf capture's suspended arm included
    -- (core/MacroBarModel.lua BM.IsEnabled), so reading it here would make every
    -- bare `/cm bar` during a capture write true. The toggle is the player's
    -- own switch, and the hold is not theirs to flip.
    if sub == "" then
        return setBarShown(not (KCM.MacroBarModel.Config() or {}).enabled, "bar")
    end
    if sub == "help" then return barHelp() end
    local entry = SC.FindCommand(BAR_COMMANDS, sub)
    if entry then return entry[3]() end
    refuse("unknown bar subcommand '" .. sub .. "'", "unknown subcommand", "bar %s", sub)
    barHelp()
end

-- ---------------------------------------------------------------------------
-- Published verb entry points
-- ---------------------------------------------------------------------------
--
-- settings/Slash.lua assembles these into the ordered COMMANDS table and hands
-- that to LibKa0s-Slash-1.0 (CM-47). They are published rather than dispatched
-- here so this file stays "what the verbs do" and never grows a second opinion
-- about how /cm is parsed.

KCM.SlashCommands.Verbs = {
    RunBar      = runBar,
    RunLock     = runLock,
    RunPriority = runPriority,
    RunStat     = runStat,
    RunAIO      = runAIO,
    Dump        = KCM.SlashDump.Dispatch,
}
