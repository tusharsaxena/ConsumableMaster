-- settings/StatPriority.lua — Stat Priority page.
--
-- Banner: the spec picker, pinned above the scroll in the page's chrome band
--   (options-ui-§14) -- class+spec icon markup, sorted by stripped class name so
--   the texture markup doesn't pollute the order. It was a "Selection" SECTION
--   inside the scroll until the redesign; options-ui-§14 wants the thing a page is editing
--   named at the top of it, where it stays visible while you scroll the controls
--   it governs. It is still the SINGLE source of truth for KCM.Options._viewedSpec
--   -- the spec-aware category tabs (Stat Food, Combat Potion, Flask, Weapon
--   Enchant) read it on each render, and options-ui-§14's rule that the banner REPLACES a
--   picker rather than mirroring one is why they show the viewed spec as a
--   sentence and offer no second picker of their own.
--
-- Strip: ONE tab, `Priority`, under the banner. A single-section page still draws
--   a strip (options-ui-§13) -- a player who has learned one Ka0s page has learned
--   all of them, and a page that skips the chrome for being small teaches the
--   opposite. It is drawn BEFORE the no-spec empty state, never instead of it:
--   the strip is chrome and must not depend on the data.
--
-- Priority:
--    Primary stat  -- one dropdown spanning BOTH columns (it was a half-cell
--      paired with an invisible one, which is `wide` written out by hand).
--    Secondary stats -- ONE draggable list over the four, replacing the four
--      `Secondary stat #N` dropdowns. ORDER-ONLY semantics: dragging changes the
--      order and nothing else, because writeStatPriority already compacts blanks
--      and duplicates on every write. Whether a stat counts at all is the per-row
--      tick/cross GLYPH you click -- the affordance the old `(none)` dropdown
--      value carried -- and an excluded stat drops to a dimmed, undraggable tail
--      below the boundary, because its position among the others is not stored
--      and a gesture that cannot be saved is worse than no gesture.
--
-- THE ROW IS MULTIMETERS-SHAPED, and that is the point of it. Every draggable
-- list in the collection is meant to read the same (options-ui-§8, options-ui-§18): the
-- library draws a bounded box behind the whole row and a player learns one row
-- once. This page drew its rows as AceGUI widgets in a Flow group and named the
-- handle's 30px SLOT as the box's parent, so the library boxed the gutter and the
-- row itself had no background -- next to MultiMeters' column list it did not
-- look like the same control. The row is a raw frame now, like that one's blocks:
--
--    [handle gutter] [tick/cross] .......................... [Stat name]
--
-- with the stat's name RIGHT-aligned, the stride wider than the box so rows do
-- not touch, and the two glyph textures MultiMeters already wears, so a player
-- who runs both reads one vocabulary rather than two.
--
-- Reset: inline full-width "Reset this spec's stat priority" button at the bottom that
--   drops the user override for the viewed spec; Ranker falls back to the
--   seed default (Defaults_StatPriority.lua) or the class-primary fallback
--   if no seed exists.

local addonName, NS = ...
local KCM = NS
local L      = KCM.L
local H      = KCM.Settings.Helpers
-- Silent-mode (library-stack-§4): AceGUI is an OptionalDep and the hard form
-- raises during load on an install that lacks it. Nothing on this page is
-- reachable without the panel, which settings/OptionsSetup.lua already refuses
-- to build when AceGUI is nil.
local AceGUI = LibStub("AceGUI-3.0", true)

KCM.Options = KCM.Options or {}
local O = KCM.Options
O._viewedSpec = O._viewedSpec or nil
-- True while _viewedSpec is auto-tracking the player's current spec. The
-- banner's Follow my current spec checkbox owns it (#13): unticked, the viewed
-- spec is pinned through a respec, including the current spec; a pick of
-- another spec unticks it. Session view state like _viewedSpec, never saved,
-- so a /reload starts the page following again.
if O._viewedSpecAuto == nil then O._viewedSpecAuto = true end

-- The page's one tab. A literal, because the strip is hand-drawn: this page's
-- content is not schema rows, so there is no `group` for the library to partition
-- on and nothing to derive a tab list from.
local TAB_PRIORITY = "Priority"

local PRIMARY_OPTIONS   = { STR = L["Strength"], AGI = L["Agility"], INT = L["Intellect"] }
local PRIMARY_SORTING   = { "STR", "AGI", "INT" }
local SECONDARY_OPTIONS = {
    CRIT        = L["Critical Strike"],
    HASTE       = L["Haste"],
    MASTERY     = L["Mastery"],
    VERSATILITY = L["Versatility"],
}
-- The canonical order, and the order the EXCLUDED tail is offered in. The
-- included stats carry their own order in the profile; the excluded ones have
-- none to carry, so they take this one and it is stable across repaints.
local SECONDARY_SORTING = { "CRIT", "HASTE", "MASTERY", "VERSATILITY" }

-- WoW Forever's stats (issue #48): ONE ranked list over every stat its
-- consumables grant, and no primary dropdown. Which shape this page draws is the
-- per-client stat model's answer (core/SpecHelper.lua SpecHelper.STATS, picked
-- once by KCM.PerClient, clients-§5) -- the page never asks which client it is on.
local RANKED_OPTIONS = {
    STR        = L["Strength"],
    AGI        = L["Agility"],
    INT        = L["Intellect"],
    STA        = L["Stamina"],
    SPI        = L["Spirit"],
    AP         = L["Attack Power"],
    SP         = L["Spell Damage"],
    FIRE_SP    = L["Fire Spell Damage"],
    FROST_SP   = L["Frost Spell Damage"],
    SHADOW_SP  = L["Shadow Spell Damage"],
    HEAL       = L["Healing"],
    HIT        = L["Hit Chance"],
    CRIT       = L["Critical Strike"],
    ARMOR      = L["Armor"],
    HEALTH     = L["Maximum Health"],
    MANA       = L["Maximum Mana"],
    MANA_REGEN = L["Mana per 5 sec"],
}

local MODEL  = (KCM.SpecHelper and KCM.SpecHelper.STATS) or {}
local RANKED = MODEL.ranked == true
-- The list this page draws: Retail's four secondaries, or Forever's whole set.
local LIST_FIELD   = RANKED and "ranked" or "secondary"
local LIST_OPTIONS = RANKED and RANKED_OPTIONS or SECONDARY_OPTIONS
local LIST_SORTING = RANKED and MODEL.stats or SECONDARY_SORTING

-- One secondary row's height, named because the drag needs it twice: as the
-- stride its arithmetic runs on, and as the height of the copy it carries under
-- the cursor. Uniform across the list, which options-ui-§18 requires -- the drop
-- is arithmetic on the stride, not a hit test.
-- ROW_H is the BOX's height; ROW_STRIDE is top-of-row to top-of-row, and the
-- difference between them is the gap between two rows. The library does its drop
-- arithmetic on the stride, so the two must be declared together or a drop lands
-- a row short. Same pair, same reason, as MultiMeters' BLOCK_HEIGHT / BLOCK_STRIDE.
local ROW_H       = 28
local ROW_STRIDE  = ROW_H + 4
local HANDLE_ICON = "segment"

-- The gap between the handle's gutter and the first thing after it. The gutter
-- itself is the library's (see handleGutter below); this is the breathing room,
-- and without it the glyph sat flush against the handle.
local GLYPH_GAP  = 12
local GLYPH_SIZE = 18

-- The same two textures MultiMeters' column blocks wear, and the same two the
-- Macros page's priority rows use for "in bags" / "not in bags". One glyph
-- vocabulary across the collection.
local INCLUDED_TEX = "Interface\\RaidFrame\\ReadyCheck-Ready"
local EXCLUDED_TEX = "Interface\\RaidFrame\\ReadyCheck-NotReady"

-- How far the stat's name is held off the row's right edge.
local LABEL_INSET = 12

-- The handle's GUTTER IS THE LIBRARY'S (options-ui-§18): lib.ROW_BOX.HANDLE_W is the fixed width
-- every draggable list in the collection reads at, and it moved 24 -> 30 for this pass. Read, never
-- restated -- and `handleSize` is deliberately not passed to ReorderPool, so the widget's own
-- default is the one thing that decides how wide the handle is. Same shape as
-- settings/Category.lua's.
local HANDLE_W_FALLBACK = 30

local function reorderWidgets()
    local W = LibStub and LibStub("LibKa0s-Widgets-1.0", true)
    return (W and W.ReorderPool) and W or nil
end

local function handleGutter()
    local W = reorderWidgets()
    local box = W and W.ROW_BOX
    return (box and box.HANDLE_W) or HANDLE_W_FALLBACK
end

local function currentSpecKey()
    if KCM.SpecHelper and KCM.SpecHelper.GetCurrent then
        local _, _, key = KCM.SpecHelper.GetCurrent()
        return key
    end
    return nil
end

local function resolveViewedSpec()
    -- When the user has pinned a spec manually, honor the pin even after respec.
    -- Otherwise, follow the player's current spec so the page tracks live state.
    if O._viewedSpec and not O._viewedSpecAuto then return O._viewedSpec end
    local cur = currentSpecKey()
    if cur then
        O._viewedSpec = cur
        O._viewedSpecAuto = true
    end
    return O._viewedSpec
end
O.ResolveViewedSpec = resolveViewedSpec

local specLabelCache = {}

-- WoW Forever: a talent tree, named from the seed (CM-51). No spec icon: the
-- trees have no spec rows to take one from. Nil for a spec key.
local function treeSpecLabel(specKey)
    local treeClass, treeIndex = KCM.SpecHelper.ParseTreeKey(specKey)
    local treeName = treeClass and KCM.SpecHelper.TreeName(treeClass, treeIndex)
    if not treeName then return nil end
    local className = (GetClassInfo and GetClassInfo(treeClass)) or tostring(treeClass)
    return ("%s — %s"):format(className, treeName)
end

local function classLabel(classID)
    if GetClassInfo then
        local n = GetClassInfo(classID)
        if n then return n end
    end
    return tostring(classID)
end

local function specNameAndIcon(classID, specID)
    local C = KCM.Compat
    if not (C.GetNumSpecializationsForClassID and C.GetSpecializationInfoForClassID) then return nil, nil end
    for i = 1, (C.GetNumSpecializationsForClassID(classID) or 0) do
        local sid, name, _, icon = C.GetSpecializationInfoForClassID(classID, i)
        if sid == specID then return name, icon end
    end
    return nil, nil
end

local function formatSpec(specKey)
    if not specKey then return L["(no spec)"] end
    local cached = specLabelCache[specKey]
    if cached then return cached end

    local treeLabel = treeSpecLabel(specKey)
    if treeLabel then
        specLabelCache[specKey] = treeLabel
        return treeLabel
    end

    local classID, specID = specKey:match("^(%d+)_(%d+)$")
    classID, specID = tonumber(classID), tonumber(specID)
    if not (classID and specID) then return specKey end

    local className = classLabel(classID)
    local specName, specIcon = specNameAndIcon(classID, specID)

    local label = ("%s — %s"):format(className, specName or tostring(specID))
    -- Inline markup takes no edge, so the icon rule (skinning-§11) is the crop alone: the
    -- library's ICON_CROP on a 100 grid, 8..92 a side (KCM.IconText, Widgets' IconText).
    if specIcon then label = KCM.IconText(specIcon, 16) .. " " .. label end
    specLabelCache[specKey] = label
    return label
end
O.FormatSpec = formatSpec

local function specSelectorValues()
    local values, sorting = {}, {}
    if not (KCM.SpecHelper and KCM.SpecHelper.AllSpecs) then
        return values, sorting
    end
    for _, row in ipairs(KCM.SpecHelper.AllSpecs()) do
        values[row.specKey] = formatSpec(row.specKey)
        table.insert(sorting, row.specKey)
    end
    -- Sort by the label with texture markup stripped so "|T...|t Shaman ..."
    -- sorts under "S" (Shaman), not under "|".
    local function strip(s) return (s:gsub("|T.-|t%s*", "")) end
    table.sort(sorting, function(a, b)
        return strip(values[a] or "") < strip(values[b] or "")
    end)
    return values, sorting
end

-- Forever's read and write: the ranked list alone, cleaned by the same rule the
-- resolver applies (SpecHelper.CleanRanked), so a row no write could produce
-- never appears.
local function readRanked(specKey)
    local p = KCM.SpecHelper.GetStatPriority(specKey)
    return { ranked = KCM.SpecHelper.CleanRanked(p.ranked) }
end

local function writeRanked(specKey, mutate)
    local cur = readRanked(specKey)
    mutate(cur)
    if not KCM.Schema then return false end
    return KCM.Schema:Set("statPriority", KCM.SpecHelper.WithStatPriority(specKey, {
        ranked = KCM.SpecHelper.CleanRanked(cur.ranked),
    })) and true or false
end

local function readStatPriority(specKey)
    if RANKED and specKey and KCM.SpecHelper then return readRanked(specKey) end
    if not (KCM.SpecHelper and KCM.SpecHelper.GetStatPriority) or not specKey then
        return { primary = "STR", secondary = { "", "", "", "" } }
    end
    local p = KCM.SpecHelper.GetStatPriority(specKey)
    local secondary = {}
    for i = 1, 4 do secondary[i] = (p.secondary and p.secondary[i]) or "" end
    return { primary = p.primary or "STR", secondary = secondary }
end

local function writeStatPriority(specKey, mutate)
    if not specKey or not (KCM.db and KCM.db.profile) then return false end
    if RANKED then return writeRanked(specKey, mutate) end
    local cur = readStatPriority(specKey)
    mutate(cur)
    -- Drop empties and duplicates while preserving first-seen order. A
    -- duplicate would otherwise weight the same stat twice in Ranker.Score.
    -- THIS is why the list's semantics are order-only: the compaction happens on
    -- every write regardless of what the UI offered, so a drag has nothing left
    -- to express beyond the order.
    local compacted, seen = {}, {}
    for _, s in ipairs(cur.secondary) do
        if s and s ~= "" and not seen[s] then
            seen[s] = true
            table.insert(compacted, s)
        end
    end
    -- Written WHOLE through the schema helper (architecture-§5): the map with this
    -- spec's entry replaced. See the `statPriority` row below.
    if not KCM.Schema then return false end
    return KCM.Schema:Set("statPriority", KCM.SpecHelper.WithStatPriority(specKey, {
        primary   = cur.primary,
        secondary = compacted,
    })) and true or false
end

--- The stored list, split into what is RANKED and what is not.
---
--- The included half is the stored order verbatim, minus blanks, duplicates and
--- anything that is not one of the four real stats -- the same three rules
--- writeStatPriority's compaction applies, restated here because the reader has
--- to agree with the writer or a row would appear that no write could produce.
--- The excluded half is everything else, in the canonical order: their position
--- among each other is not stored, so it is a display order rather than data.
---
--- Published for the suite, which can read a split back but cannot read a row
--- order off a mocked AceGUI container.
local function splitSecondaries(stored)
    local included, seen = {}, {}
    for _, stat in ipairs(stored or {}) do
        if LIST_OPTIONS[stat] and not seen[stat] then
            seen[stat] = true
            included[#included + 1] = stat
        end
    end
    local excluded = {}
    for _, stat in ipairs(LIST_SORTING) do
        if not seen[stat] then excluded[#excluded + 1] = stat end
    end
    return included, excluded
end
O.SplitSecondaries = splitSecondaries

-- ---------------------------------------------------------------------
-- The `statPriority` schema row (architecture-§5)
-- ---------------------------------------------------------------------
--
-- A stat priority is a PREFERENCE, so it is a setting with a row rather than
-- state written around the helper: ONE whole-value map, keyed by spec. Every
-- writer -- this page's list and dropdown, its Defaults, the General page's Reset
-- all priorities and `/cm stat` -- builds the whole map
-- (SpecHelper.WithStatPriority) and hands it to KCM.Schema:Set, which validates,
-- stores and logs it once. `/cm get`, `/cm list` and `/cm reset statPriority`
-- reach it like any row. `/cm set` does not: a map of specs is not a one-line
-- value, and `/cm stat` is its editor.
--
-- The normalizer keeps exactly what SpecHelper.GetStatPriority would read: a
-- `<classID>_<specID>` key, a real primary, and the secondaries through the same
-- rules splitSecondaries applies to the list.
local PROFILE_DEFAULTS = (KCM.dbDefaults and KCM.dbDefaults.profile) or {}

-- Forever's normalizer keeps a `ranked` list, cleaned. An entry without one -- the
-- Retail shape the pre-#48 page stored on Forever, primary and MASTERY/HASTE and
-- all -- is dropped, the same way the resolver reads it as no override
-- (SpecHelper.IsOverride). It only runs on a WRITE, so an old profile is never
-- rewritten until the player edits a priority.
local function normalizeRanked(value)
    local out = {}
    for specKey, entry in pairs(value) do
        if KCM.SpecHelper.IsSpecKey(specKey) and KCM.SpecHelper.IsOverride(entry) then
            out[specKey] = { ranked = KCM.SpecHelper.CleanRanked(entry.ranked) }
        end
    end
    return out
end

local function normalizeStatPriority(value)
    if RANKED then return normalizeRanked(value) end
    local out = {}
    for specKey, entry in pairs(value) do
        if type(specKey) == "string" and specKey:match("^%d+_%d+$")
                and type(entry) == "table" and PRIMARY_OPTIONS[entry.primary] then
            out[specKey] = {
                primary   = entry.primary,
                secondary = (splitSecondaries(entry.secondary)),
            }
        end
    end
    return out
end

-- One spec per clause, `7_263: AGI > CRIT, HASTE`, so `/cm get` reads the way the
-- page does.
local function renderStatPriority(value)
    local keys = {}
    for k in pairs(value) do keys[#keys + 1] = k end
    table.sort(keys)
    if #keys == 0 then return "{}" end
    local parts = {}
    for i, k in ipairs(keys) do
        local e = value[k]
        if e.ranked then
            parts[i] = ("%s: %s"):format(k, table.concat(e.ranked, " > "))
        else
            parts[i] = ("%s: %s > %s"):format(k, tostring(e.primary), table.concat(e.secondary or {}, ", "))
        end
    end
    return table.concat(parts, "; ")
end

H.AddRow({
    path      = "statPriority",
    type      = "map",
    panel     = "statpriority",
    section   = "statpriority",
    group     = TAB_PRIORITY,
    label     = L["Stat priority"],
    tooltip   = RANKED
        and L["Every spec's ranked stats, where you have changed them from the shipped ranking. Edited on this page or with /cm stat."]
        or L["Every spec's primary stat and ranked secondary stats, where you have changed them from the shipped ranking. Edited on this page or with /cm stat."],
    default   = PROFILE_DEFAULTS.statPriority,
    normalize = normalizeStatPriority,
    render    = renderStatPriority,
    cliHint   = "/cm stat",
    -- New stats re-rank every spec-aware category, so the picks are recomputed.
    apply     = function()
        if KCM.Pipeline and KCM.Pipeline.RequestRecompute then
            KCM.Pipeline.RequestRecompute("options_stat_priority")
        end
    end,
})

--- Store one new secondary ORDER. Everything the list can do -- a drag and an
--- Include toggle alike -- ends here, as ONE write.
local function writeSecondaryOrder(specKey, order)
    return writeStatPriority(specKey, function(p) p[LIST_FIELD] = order end)
end

local function afterMutation(reason)
    if KCM.Pipeline and KCM.Pipeline.RequestRecompute then
        KCM.Pipeline.RequestRecompute(reason or "options_mutation")
    end
    H.RefreshAllPanels()
end

-- Drop the user override for the currently-viewed spec (resolved at call
-- time). Shared by the inline "Reset this spec's stat priority" button and the top-right
-- Defaults button (options-ui-§5) so both reset the same spec the user is
-- looking at.
local function doResetStatPriority()
    local specKey = resolveViewedSpec()
    local stored = KCM.db and KCM.db.profile and KCM.db.profile.statPriority
    if not (stored and specKey and stored[specKey] and KCM.Schema) then return end
    -- The whole map with this spec's entry dropped, through the schema helper.
    if KCM.Schema:Set("statPriority", KCM.SpecHelper.WithStatPriority(specKey, nil)) then
        afterMutation("options_stat_reset")
    end
end

-- ---------------------------------------------------------------------
-- Widget builders
-- ---------------------------------------------------------------------

local function makeDropdown(parent, opts)
    local dd = KCM.SkinAcquire(AceGUI, "Dropdown")
    dd:SetLabel(opts.label or "")
    dd:SetList(opts.values or {}, opts.sorting)
    if opts.relativeWidth then dd:SetRelativeWidth(opts.relativeWidth)
    elseif opts.width    then dd:SetWidth(opts.width)
    else                       dd:SetFullWidth(true) end
    dd:SetValue(opts.value)
    if opts.onChange then
        dd:SetCallback("OnValueChanged", function(_, _, v) opts.onChange(v) end)
    end
    if opts.tooltip then
        H.AttachTooltip(dd, opts.label, opts.tooltip)
    end
    parent:AddChild(dd)
    return dd
end

local function newRow(scroll, height)
    local row = KCM.SkinAcquire(AceGUI, "SimpleGroup")
    row:SetLayout("Flow")
    row:SetFullWidth(true)
    if height then row:SetHeight(height) end
    scroll:AddChild(row)
    return row
end

-- ---------------------------------------------------------------------
-- The stat row's frame, and why this file pools it
-- ---------------------------------------------------------------------
--
-- A row is a raw frame, not AceGUI widgets in a Flow group, because what it draws
-- is a glyph the library boxes and a name held against the row's right edge --
-- neither of which Flow can express, and both of which MultiMeters' column blocks
-- already draw exactly this way.
--
-- With the library the rows are its pooled reorder list's (LibKa0s#161, ReorderPool,
-- renderSecondaries below), built once and bound again on every render; this file's
-- glyph and label go on them through `create` (dressRow). Without it, this file
-- draws the same rows itself, with no handle, and pools them as follows.
--
-- THE ROWS ARE POOLED HERE, and the reason is a bug MultiMeters paid for first
-- (settings/ColumnBlocks.lua): H.ResetScroll hands every AceGUI container on the
-- page back to AceGUI's PROCESS-WIDE pool, keyed only by widget type. A raw frame
-- parented to one of those containers is not an AceGUI widget, so AceGUI neither
-- hides it nor knows it exists -- it rides the released container into whatever
-- asks for a SimpleGroup next, which on an options page is a spacer, a heading or
-- a grid row. So a row is taken from a free list here and RELEASED on the next
-- render: hidden, unanchored and reparented off the AceGUI frame in one step.
--
-- Every script reads the stat off the FRAME at fire time (`row.kcmStat`) rather
-- than off an upvalue captured when it was wired -- a closure over the stat made
-- a recycled row toggle whatever it used to be.

local rowPool, rowAttic = {}, nil

local function attic()
    if not rowAttic then
        rowAttic = CreateFrame("Frame", nil, UIParent)
        rowAttic:Hide()
    end
    return rowAttic
end

--- Give every row from the previous render back to the free list.
local function releaseRows(ctx)
    local live = ctx and ctx.kcmStatRows
    if not live then return 0 end
    if live.kcmPooled then ctx.kcmStatRows = nil; return 0 end
    local n = #live
    for i = n, 1, -1 do
        local row = live[i]
        live[i] = nil
        row.kcmStat   = nil
        row.kcmToggle = nil
        row:Hide()
        row:ClearAllPoints()
        row:SetParent(attic())
        rowPool[#rowPool + 1] = row
    end
    return n
end

local dressRow

--- One row frame, from the free list or newly built, filling `parent` horizontally.
local function acquireRow(parent)
    local row = table.remove(rowPool)
    if row then
        row:SetParent(parent)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT",  parent, "TOPLEFT",  0, 0)
        row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
        return row
    end

    row = CreateFrame("Frame", nil, parent)
    row:SetPoint("TOPLEFT",  parent, "TOPLEFT",  0, 0)
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
    row:SetHeight(ROW_H)
    return dressRow(row)
end

--- The glyph and the label on a row frame, once: the degraded arm's own frames (acquireRow) and
--- the pooled list's rows (its `create`) wear the same two.
function dressRow(row)
    -- The include toggle. A BUTTON with two textures rather than a checkbox with
    -- the word "Include" beside it: the tick already says it, and the word was
    -- spending a third of the row repeating the glyph.
    local glyph = CreateFrame("Button", nil, row)
    glyph:SetSize(GLYPH_SIZE, GLYPH_SIZE)
    glyph:SetPoint("LEFT", row, "LEFT", handleGutter() + GLYPH_GAP, 0)
    glyph:EnableMouse(true)
    glyph:SetScript("OnClick", function()
        if row.kcmToggle then row.kcmToggle(row.kcmStat) end
    end)
    -- WHAT THE CLICK WILL DO, not what the glyph currently means -- the question a
    -- player has over a control is what happens if they press it. Read off the row
    -- at HOVER time, so a recycled row never offers the last render's promise.
    glyph:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local r, g, b = KCM.SkinPanelColor("gtip.value")
        GameTooltip:AddLine(row.kcmIncluded and L["Click to stop ranking this stat"]
            or L["Click to rank this stat"], r, g, b)
        GameTooltip:AddLine(L["An excluded stat is not weighed at all; its place in the order is only stored while it is included."],
            r, g, b, true)
        GameTooltip:Show()
    end)
    glyph:SetScript("OnLeave", function(self)
        if KCM.MacroDisplay then KCM.MacroDisplay.HideTooltip(self) end
    end)
    row.kcmGlyph = glyph

    row.kcmLabel = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.kcmLabel:SetPoint("RIGHT", row, "RIGHT", -LABEL_INSET, 0)
    row.kcmLabel:SetJustifyH("RIGHT")

    return row
end

--- Re-point one row at the stat it is serving THIS render.
local function applyRow(row, stat, included, onToggle)
    row.kcmStat     = stat
    row.kcmIncluded = included and true or false
    row.kcmToggle   = onToggle
    row.kcmGlyphTexture = included and INCLUDED_TEX or EXCLUDED_TEX
    KCM.SkinPanelGlyph(row.kcmGlyph, row.kcmGlyphTexture,
        included and "confirm" or "close", included and "sem.good" or "sem.bad")

    row.kcmLabel:SetText(LIST_OPTIONS[stat] or stat)
    -- Grayed rather than hidden: a name you cannot read is a row you cannot aim
    -- at, and aiming at it is how you rank the stat again. The skin's accent and
    -- disabled text, through KCM.SkinPanelText (S.Text, which records the label for the
    -- skin's replay; the stock look while the Scope ignores the settings panel).
    KCM.SkinPanelText(row.kcmLabel, included and "accent" or "disabled")

    row:SetHeight(ROW_H)
    row:Show()
end

-- Park the previous render's list and give the degraded arm's rows back.
--
-- CALLED AT THE TOP OF THE RENDER, BEFORE THE FIRST WIDGET IS CREATED, and that
-- order is the whole of it: ResetScroll hands every container on this page back to
-- AceGUI's process-wide pool, and a raw frame still parented to one rides it into
-- whatever asks for a SimpleGroup next.
--
-- ONE list, built once (LibKa0s#161's ReorderPool): its frame, rows, handles and
-- boxes are the library's own, so it is parked rather than canceled and rebuilt.
-- The degraded arm's ROW FRAMES go back to this file's free list on the same seam.
local function cancelReorder(ctx)
    releaseRows(ctx)
    local list = ctx and ctx.kcmReorder
    if not list then return end
    -- The pooled list's frame leaves the AceGUI holder ResetScroll is about to pool: hidden (its
    -- OnHide ends a drag in flight), unanchored and parked in the attic, rows and all, for the
    -- next render to place again. Nothing is released; the pool keeps every row it built.
    local f = list.frame
    if f then
        f:Hide()
        f:ClearAllPoints()
        f:SetParent(attic())
    end
end

-- ---------------------------------------------------------------------
-- The secondary-stat list
-- ---------------------------------------------------------------------

--- Flip one stat in or out of the ranking. Taken at file scope rather than
--- closed over per row, because the row frames are POOLED: a handler that
--- captured its stat would keep toggling the stat the row used to serve. The
--- stat comes in as an argument, read off the frame at click time.
local function toggleSecondary(specKey, stat)
    local cur   = readStatPriority(specKey)
    local order = splitSecondaries(cur[LIST_FIELD])
    local wasIncluded = false
    local next_ = {}
    for _, s in ipairs(order) do
        if s == stat then wasIncluded = true else next_[#next_ + 1] = s end
    end
    -- Included joins the END of the order rather than a remembered slot: an
    -- excluded stat's position is not stored, so there is no slot to go back to
    -- and pretending otherwise would invent data.
    if not wasIncluded then next_[#next_ + 1] = stat end
    if writeSecondaryOrder(specKey, next_) then
        afterMutation("options_stat_include")
    end
end

--- One stat's row without the library (the degraded arm): the include glyph and the stat's name,
--- no handle. The SLOT is an AceGUI SimpleGroup a stride tall; the row frame inside it is ROW_H
--- tall and anchored to its top, and the difference is the gap between two rows.
local function renderPlainRow(ctx, scroll, specKey, stat, included)
    local slot = KCM.SkinAcquire(AceGUI, "SimpleGroup")
    slot:SetLayout(nil)
    slot:SetFullWidth(true)
    slot:SetHeight(ROW_STRIDE)
    scroll:AddChild(slot)

    local row = acquireRow(slot.frame or slot.content)
    applyRow(row, stat, included, function(which)
        toggleSecondary(specKey, which)
    end)
    ctx.kcmStatRows[#ctx.kcmStatRows + 1] = row
end

--- Bind pooled row `index` to the stat it serves this render, and answer its spec: the carried
--- copy's text, glyph and colors, and whether it drags. `included` is the glyph's state and
--- `draggable` whether the drag applies; they agree today. An excluded stat is present but inert,
--- so its box takes the library's muted variant, never a second one drawn here. The box and the
--- handle are the whole row's (the pool's own), never the handle's 30px gutter alone.
local function bindStatRow(ctx, row, index)
    local d = ctx.kcmStatData
    local stat = d and d.stats[index]
    if not stat then return nil end
    local included = index <= d.included
    applyRow(row, stat, included, d.toggle)
    local ghostIcon, ghostIconColor = KCM.SkinPanelGhost(row.kcmGlyphTexture,
        included and "confirm" or "close", included and "sem.good" or "sem.bad")
    return {
        ghostText      = LIST_OPTIONS[stat] or stat,
        ghostIcon      = ghostIcon,
        ghostIconColor = ghostIconColor,
        ghostTextColor = { KCM.SkinPanelColor(included and "text.accent" or "text.disabled") },
        draggable      = included,
        dimmed         = not included,
    }
end

--- The drag's move: a SPLICE TO INDEX, one write and one re-render. Saying a four-place move as a
--- run of adjacent swaps would leave the rows it passed in an order nobody asked for and recompute
--- the ranking once per step. Read off the ctx at fire time, never a render's upvalue.
local function moveStat(ctx, from, to)
    local d = ctx.kcmStatData
    if not d then return end
    local included = {}
    for i = 1, d.included do included[i] = d.stats[i] end
    local moved = table.remove(included, from)
    if not moved then return end
    table.insert(included, to, moved)
    if writeSecondaryOrder(d.specKey, included) then
        afterMutation("options_stat_reorder")
    end
end

--- The page's one pooled reorder list (LibKa0s#161), built on the first render and kept on the
--- ctx: every later render places its frame on this render's holder and binds the rows again,
--- making no frame. Count and boundary are functions, read on every Refresh.
local function statList(ctx, W, parent)
    local list = ctx.kcmReorder
    if list then
        local f = list.frame
        f:SetParent(parent)
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
        f:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
        f:Show()
        list:Refresh()
        return list
    end
    list = W.ReorderPool(parent, {
        -- The STRIDE, not the row height: the library's drop arithmetic is top-of-row to
        -- top-of-row, so a stride equal to the box would put every drop one gap short.
        stride    = ROW_STRIDE,
        rowHeight = ROW_H,
        count     = function() return ctx.kcmStatData and #ctx.kcmStatData.stats or 0 end,
        -- The included stats first and draggable, the excluded after and not: the boundary is
        -- the widget's rule rather than a hope, since an excluded stat's order is not stored.
        boundary  = function() return ctx.kcmStatData and ctx.kcmStatData.included or 0 end,
        -- The skin owner (skinning-§1): this addon's folder, so the list's boxes, drop line, ghost
        -- and handle tints come from the skin it wears, re-read on every Refresh.
        owner     = addonName,

        handleIcon    = KCM.Icon and KCM.Icon(HANDLE_ICON) or nil,
        handleTooltip = L["Drag to reorder"],
        create    = function(row) dressRow(row) end,
        bind      = function(row, index) return bindStatRow(ctx, row, index) end,
        onMove    = function(from, to) moveStat(ctx, from, to) end,
        debug     = function(fmt, ...)
            if KCM.State and KCM.State.debug and KCM.Debug then KCM.Debug("Prio", fmt, ...) end
        end,
    })
    ctx.kcmReorder = list
    return list
end

-- The secondary list proper: ONE pooled list over the stats, the included ones first. Without
-- the library the same rows draw as plain frames, with no handle and no drag.
local function renderSecondaries(ctx, scroll, specKey, cur)
    local included, excluded = splitSecondaries(cur[LIST_FIELD])
    local stats = {}
    for _, stat in ipairs(included) do stats[#stats + 1] = stat end
    for _, stat in ipairs(excluded) do stats[#stats + 1] = stat end

    -- Parked on the ctx so the NEXT render can hand them back, and so a case can
    -- reach a row on a page whose ctx the toolkit otherwise keeps private.
    ctx.kcmStatRows = {}

    local W = reorderWidgets()
    if not W then
        for i, stat in ipairs(stats) do renderPlainRow(ctx, scroll, specKey, stat, i <= #included) end
        return
    end

    ctx.kcmStatData = {
        specKey = specKey, stats = stats, included = #included,
        toggle = function(which) toggleSecondary(specKey, which) end,
    }
    local holder = KCM.SkinAcquire(AceGUI, "SimpleGroup")
    holder:SetLayout(nil)
    holder:SetFullWidth(true)
    scroll:AddChild(holder)
    local list = statList(ctx, W, holder.content or holder.frame)
    -- One stride per stat, as the stacked slots were: Height() stops at the last row's box, so
    -- without the trailing gap the Reset button below sits 4 px (stride - row) closer.
    holder:SetHeight(list:Height() + (ROW_STRIDE - ROW_H))
    ctx.kcmStatHolder = holder
    -- The pool's rows, not this page's: releaseRows leaves them to the pool (`kcmPooled`).
    for i = 1, #stats do ctx.kcmStatRows[i] = list:RowFor(i) end
    ctx.kcmStatRows.kcmPooled = true
end

-- ---------------------------------------------------------------------
-- Render
-- ---------------------------------------------------------------------

--- Everything below the strip, for a spec that resolved.
-- WoW Forever's list: one ranked list over every stat, no primary dropdown.
local function renderRankedList(ctx, scroll, specKey, cur)
    H.Section(ctx, L["Stats"])
    H.Label(ctx, L["Drag to rank. Position 1 weighs the most, and one place up outweighs any amount; an excluded stat is not weighed at all."], "medium")
    H.AddSpacer(scroll, H.ROW_VSPACER)
    renderSecondaries(ctx, scroll, specKey, cur)
end

-- Retail's: the primary stat dropdown, then the ranked secondaries.
local function renderPrimaryAndSecondaries(ctx, scroll, specKey, cur)
    -- WIDE: the primary stat spans both columns. It used to be a half-cell paired
    -- with an invisible one, which is what `wide` says in a schema and what
    -- SetFullWidth says here.
    local row1 = newRow(scroll)
    makeDropdown(row1, {
        label    = L["Primary stat"],
        tooltip  = L["Dominant stat for this spec. Primary-stat consumables always beat secondary-stat ones regardless of magnitude."],
        values   = PRIMARY_OPTIONS,
        sorting  = PRIMARY_SORTING,
        value    = cur.primary,
        onChange = function(v)
            if writeStatPriority(specKey, function(p) p.primary = v end) then
                afterMutation("options_stat_primary")
            end
        end,
    })

    H.Section(ctx, L["Secondary stats"])
    H.Label(ctx, L["Drag to rank. Position 1 weighs the most; an excluded stat is not weighed at all."], "medium")
    -- Room between the sentence and the first row. It was 4, which read as the
    -- text sitting on top of the list.
    H.AddSpacer(scroll, H.ROW_VSPACER)
    renderSecondaries(ctx, scroll, specKey, cur)
end

local function renderPriority(ctx, scroll, specKey)
    local cur = readStatPriority(specKey)
    if RANKED then
        renderRankedList(ctx, scroll, specKey, cur)
    else
        renderPrimaryAndSecondaries(ctx, scroll, specKey, cur)
    end

    H.AddSpacer(scroll, 12)
    H.Button(ctx, {
        text    = L["Reset this spec's stat priority"],
        tooltip = L["Drop user override for this spec. The Ranker falls back to the seed default (Defaults_StatPriority.lua) or the class-primary fallback if no seed exists."],
        onClick = doResetStatPriority,
    })
end

--- The Macros tabs this page's spec governs, in strip order, as one phrase ("Flask, Combat Potion,
--- Stat Food and Weapon Enchant" on Retail). READ OFF THE CATEGORIES, not written out: WoW Forever
--- adds Elixir and Scroll, and a hand-written list named Retail's four on both clients (settings
--- rework 2026-12-09, A-5). KCM.Settings.macroOrder is already gated to this client.
local function specAwareTabNames()
    local names = {}
    for _, key in ipairs((KCM.Settings and KCM.Settings.macroOrder) or {}) do
        local cat = KCM.Categories and KCM.Categories.Get and KCM.Categories.Get(key:upper())
        if cat and cat.specAware then names[#names + 1] = cat.displayName end
    end
    if #names < 2 then return names[1] or "" end
    return table.concat(names, ", ", 1, #names - 1) .. L[" and "] .. names[#names]
end

local function render(ctx)
    -- BEFORE ResetScroll and before the first widget is created -- see cancelReorder.
    cancelReorder(ctx)
    H.ResetScroll(ctx)

    local specKey = resolveViewedSpec()

    -- The page banner (options-ui-§14), NOT a row in the scroll: the picker for
    -- what this page is editing belongs above the page, pinned, where it stays
    -- readable while you scroll the priorities it governs. Drawn BEFORE the strip,
    -- because it records its own share of the chrome band and the strip's
    -- reservation adds to it; the other way round the strip would not know.
    local values, sorting = specSelectorValues()
    H.PageBanner(ctx, {
        label   = L["Viewing spec"],
        tooltip = (L["Select which spec's stat priority you want to edit. This also determines which spec's priority list is shown on the spec-aware Macros tabs: %s."])
            :format(specAwareTabNames()),
        list    = values,
        order   = sorting,
        value   = O._viewedSpec,
        onSelect = function(v)
            O._viewedSpec = v
            -- The checkbox owns the mode. A pick of ANOTHER spec turns follow off (the
            -- next respec would otherwise undo it); a pick of the CURRENT spec leaves
            -- the mode as the checkbox has it.
            if v ~= currentSpecKey() then O._viewedSpecAuto = false end
            H.RefreshAllPanels()
        end,
        acts = { {
            label   = L["Follow my current spec"],
            tooltip = L["On: this page and the Macros page's spec-aware tabs switch to your spec when you change it. Off: they stay on the spec picked here."],
            get     = function() return O._viewedSpecAuto == true end,
            set     = function(on)
                O._viewedSpecAuto = on and true or false
                local cur = on and currentSpecKey()
                if cur then O._viewedSpec = cur end
                H.RefreshAllPanels()
            end,
        } },
    })

    -- ONE TAB, AND IT IS STILL A STRIP (options-ui-§13). The page has a single
    -- section, and the rule is not a size threshold: a player who has learned one
    -- Ka0s page has learned all of them, and this page dropping the chrome for
    -- being small is what taught the opposite. Drawn UNCONDITIONALLY and before
    -- the no-spec empty state -- that early return used to sit above everything
    -- and take the strip with it.
    H.TabStrip(ctx, {
        tabs  = { {
            key     = TAB_PRIORITY,
            label   = L["Priority"],
            tooltip = RANKED and L["The ranked stats for the spec named above."]
                or L["The primary stat and the ranked secondary stats for the spec named above."],
        } },
        value = TAB_PRIORITY,
        -- One tab, so a click is already on the selection and there is nothing to
        -- switch to. Declared all the same: the strip is a real strip, not a label.
        onSelect = function() end,
    })

    local scroll = H.EnsureScroll(ctx)

    if not specKey then
        -- CONTENT INSIDE THE PAGE, under the strip, rather than a branch that
        -- skips it.
        -- The lead-in in the warning orange (the owner token `cm.warn`), outside the key.
        H.Label(ctx, (KCM.SkinPanelEscape("cm.warn") or "") .. L["No spec selected."] .. "|r "
            .. L["Pick one in the banner above to edit its stat priority."], "medium")
    else
        renderPriority(ctx, scroll, specKey)
    end

    if scroll.DoLayout then scroll:DoLayout() end
end

local function Build(mainCategory)
    if not (Settings and Settings.RegisterCanvasLayoutSubcategory) then
        return nil
    end
    local ctx = H.CreatePanel("KCMStatPriorityPanel", L["Stat Priority"], {
        panelKey = "statpriority",
        -- Top-right Defaults button (options-ui-§5) → drops the viewed spec's
        -- override, same as this page's inline reset.
        defaultsAction  = doResetStatPriority,
        -- What it resets, on the button (options-ui-§13).
        defaultsTooltip = L["Restore the stat priority of the spec in the banner to the shipped ranking. Other specs are not changed."],
    })
    H.SetRenderer(ctx, render)
    return Settings.RegisterCanvasLayoutSubcategory(mainCategory, ctx.panel, L["Stat Priority"])
end

if KCM.Settings and KCM.Settings.RegisterTab then
    KCM.Settings.RegisterTab("statpriority", Build)
end
