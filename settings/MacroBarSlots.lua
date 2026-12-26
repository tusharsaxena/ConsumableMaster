-- settings/MacroBarSlots.lua — the Macro Bar page's Buttons tab list.
--
-- What this file owns: the one draggable list the Buttons tab draws over the
-- `macroBar.order` and `macroBar.shown` rows, its two moves and their one write,
-- its rows and the pooled list's lifetime.
--
-- WHY IT IS ITS OWN FILE. It was a block inside settings/MacroBar.lua until
-- 2026-10-31. That file stood at 1231 lines with its Accepted shelf life nearly
-- spent (automated-tests-§4), and this is the one thing it drew by hand: the rest
-- of the page is schema rows. Every line moved WHOLE -- no comparison, constant
-- or comment changed in the cut.
--
-- THE SEAM. The rows themselves stay in settings/MacroBar.lua, so nothing here
-- has to exist for the schema to be whole. This file publishes
-- KCM.Settings.MacroBarSlots, and the page calls its Render and Cancel at RENDER
-- time, so the page has no load-order dependency on this file.

local addonName, NS = ...
local KCM = NS
local L = KCM.L
local H = KCM.Settings.Helpers
-- Silent-mode (library-stack-§4). Only the Buttons tab's row slots reach it, and a
-- load without AceGUI registers no page to draw them on.
local AceGUI = LibStub and LibStub("AceGUI-3.0", true)

-- ---------------------------------------------------------------------------
-- The Buttons tab: one draggable list (MultiMeters' Columns shape)
-- ---------------------------------------------------------------------------
--
-- Shown slots first, in the bar's order, each with the library's drag handle;
-- then a rule; then the hidden slots, dimmed and not draggable. The list is the
-- stored `macroBar.order` PARTITIONED -- shown, then hidden, each keeping its
-- stored order -- so neither row changes shape: the list is a view over the two
-- rows, not a third store.
--
-- TWO ACTS, AND BOTH ARE MOVES.
--   * A drag within the shown group is a SPLICE -- remove, then insert -- and
--     writes `macroBar.order` once: the new shown order, then the hidden slots in
--     the order they already had. NOT MacroBarModel.Swap, which is the BAR's own
--     gesture: dropping one button onto another swaps the two, where dragging a
--     row past three others shifts all three.
--   * The tick. Unticking sends a slot to the TOP of the hidden group, the
--     shortest travel there is; ticking a hidden one sends it to the END of the
--     shown group, which is where a button you just put back belongs. It writes
--     `macroBar.shown` and then `macroBar.order` as ONE batch: two `[Set]` lines,
--     because a toggle is not a bulk copy or reset (debug-logging-§10), one bar
--     re-apply (the two rows share their apply) and one page rebuild.
--
-- `boundary` is the shown count, so a drag cannot cross the rule: crossing it
-- would be a visibility change made by a gesture that means "move".
--
-- EVERY SLOT MAY BE HIDDEN. The checkboxes this list replaced allowed it, and the
-- bar collapses to its backdrop rather than erroring (docs/smoke-tests.md BAR-18).
-- MultiMeters refuses to hide a window's last column, because a meter window with
-- no columns shows nothing it can be told apart by; a bar with no buttons is an
-- odd choice but a legible one, and turning the bar off is one tab away.
--
-- REFUSED IN COMBAT, like MacroBar.SwapSlots: both writes re-apply the bar, which
-- anchors protected frames. A refused act writes nothing and repaints nothing, so
-- the page is never redrawn from a state that was not stored.
--
-- ONE POOLED LIST, BUILT ONCE (FU-CM-LISTS, the owner's C6 of Ka0sAddonsCommonTasks
-- docs/2026-12-22-IR_FOLLOWUPS: "pool the same rows"). The library's ReorderPool owns the
-- row frames, handles and boxes; the rule between the groups is a FIXED row of the same list
-- (WidgetsReorderPool minor 2's kinds), holding the page's own 12 px Heading as it did when it
-- sat in the page's flow, and a drag stays inside the section the rule closes. The list lives on
-- the page's ctx: each render parks it before H.ResetScroll and places it on that render's
-- holder, so a repaint binds the same rows and makes no frame. Every script reads its slot off
-- the row at fire time (`row.kcmSlot`), never off an upvalue. Without the library the rows draw
-- as plain frames from this file's own free list, with no handle (options-ui-§18).

-- ROW_H is the box, ROW_STRIDE top-of-row to top-of-row: the library's drop is
-- arithmetic on the stride, so the two are declared together (options-ui-§18).
-- The same numbers and the same two glyphs as the Stat Priority list.
local SLOT_ROW_H        = 28
local SLOT_ROW_STRIDE   = SLOT_ROW_H + 4
local SLOT_HANDLE_ICON  = "segment"
local SLOT_GLYPH_GAP    = 12
local SLOT_GLYPH_SIZE   = 18
local SLOT_LABEL_INSET  = 12
-- The rule's height: the AceGUI Heading's, as drawn in the page's flow before the pool.
local SLOT_RULE_H       = 12
local SHOWN_TEX         = "Interface\\RaidFrame\\ReadyCheck-Ready"
local HIDDEN_TEX        = "Interface\\RaidFrame\\ReadyCheck-NotReady"
-- The handle's gutter is the LIBRARY'S (lib.ROW_BOX.HANDLE_W), read and never
-- restated, and `handleSize` is not passed; this is only the rung for a library
-- too old to publish it.
local HANDLE_W_FALLBACK = 30

-- The pooled list with kinds (WidgetsReorderPool minor 2, LibKa0s v1.139.0), or nil.
local function reorderWidgets()
    local W = LibStub and LibStub("LibKa0s-Widgets-1.0", true)
    return (W and W.ReorderPool and W.REORDER_POOL) and W or nil
end

local function handleGutter()
    local W = reorderWidgets()
    local box = W and W.ROW_BOX
    return (box and box.HANDLE_W) or HANDLE_W_FALLBACK
end

local function indexOf(list, key)
    for i, k in ipairs(list) do
        if k == key then return i end
    end
    return nil
end

--- The stored order, split into the slots the bar shows and the ones it hides,
--- each in stored order. Pure. An unset flag means shown.
local function partitionSlots(order, shown)
    local on, off = {}, {}
    for _, key in ipairs(order or {}) do
        if shown and shown[key] == false then off[#off + 1] = key else on[#on + 1] = key end
    end
    return on, off
end

local function joinSlots(on, off)
    local out = {}
    for _, key in ipairs(on) do out[#out + 1] = key end
    for _, key in ipairs(off) do out[#out + 1] = key end
    return out
end

--- The order after dragging shown row `from` to `to`, or nil when that is no move.
--- Pure, and a splice.
local function movedOrder(order, shown, from, to)
    local on, off = partitionSlots(order, shown)
    if from == to or not (on[from] and on[to]) then return nil end
    table.insert(on, to, table.remove(on, from))
    return joinSlots(on, off)
end

--- The shown map and the order after ticking or unticking `key`, or nil for a slot
--- the order does not hold. Pure; both answers are fresh tables.
local function toggledSlot(order, shown, key)
    local on, off = partitionSlots(order, shown)
    local nextShown = {}
    for k, flag in pairs(shown or {}) do nextShown[k] = flag end
    local i = indexOf(on, key)
    if i then
        table.remove(on, i)
        table.insert(off, 1, key)
        nextShown[key] = false
    else
        local j = indexOf(off, key)
        if not j then return nil end
        table.remove(off, j)
        on[#on + 1] = key
        nextShown[key] = true
    end
    return nextShown, joinSlots(on, off)
end

-- Published for the suite, which pins the two moves' arithmetic on its own.
KCM.Settings.MacroBarSlots = {
    Partition = partitionSlots, Moved = movedOrder, Toggled = toggledSlot,
}

--- The order the bar is drawn in (repaired on read) and its shown map, read NOW --
--- never captured by a render, since a profile switch swaps the table out.
local function slotState()
    local model = KCM.MacroBarModel
    local cfg = model and model.Config()
    if not cfg then return nil end
    return model.Order(), cfg.shown
end

--- THE one write for both acts: refused in combat, otherwise one batch through
--- the schema helper, rebuilt structurally because rows moved. Answers the
--- helper's verdict, and a refusal repaints nothing.
local function commitSlots(entries)
    if InCombatLockdown and InCombatLockdown() then
        H.TraceCombatRefused("macroBar.order/shown")
        KCM.Say(L["in combat — macro bar buttons cannot be moved or hidden until combat ends."])
        return false
    end
    if not (KCM.Schema and KCM.Schema.SetMany) then return false end
    return KCM.Schema:SetMany(entries, { structural = true }) and true or false
end

--- The list's onMove: one splice, one write.
local function moveSlot(from, to)
    local order, shown = slotState()
    if not order then return false end
    local nextOrder = movedOrder(order, shown, from, to)
    if not nextOrder then return false end
    return commitSlots({ { path = "macroBar.order", value = nextOrder } })
end

--- A tick: the visibility first, then the place the slot moved to.
local function toggleSlot(key)
    local order, shown = slotState()
    if not order then return false end
    local nextShown, nextOrder = toggledSlot(order, shown, key)
    if not nextShown then return false end
    return commitSlots({
        { path = "macroBar.shown", value = nextShown },
        { path = "macroBar.order", value = nextOrder },
    })
end

local function slotLabel(key)
    local cat = KCM.Categories and KCM.Categories.Get and KCM.Categories.Get(key)
    return cat and cat.displayName or key
end

-- ---------------------------------------------------------------------------
-- The row frames, and their pool
-- ---------------------------------------------------------------------------

local slotPool, slotAttic = {}, nil

local function attic()
    if not slotAttic then
        slotAttic = CreateFrame("Frame", nil, UIParent)
        slotAttic:Hide()
    end
    return slotAttic
end

--- Give every row from the previous render back to the free list.
local function releaseSlotRows(ctx)
    local live = ctx and ctx.kcmSlotRows
    if not live then return end
    -- The pooled list's rows are the pool's: nothing to give back here.
    if live.kcmPooled then ctx.kcmSlotRows = nil; return end
    for i = #live, 1, -1 do
        local slotRow = live[i]
        live[i] = nil
        slotRow.kcmSlot = nil
        slotRow:Hide()
        slotRow:ClearAllPoints()
        slotRow:SetParent(attic())
        slotPool[#slotPool + 1] = slotRow
    end
end

--- WHAT THE CLICK WILL DO, read off the row at hover time so a recycled row never
--- offers the last render's promise.
local function showGlyphTip(glyph, slotRow)
    if not GameTooltip then return end
    GameTooltip:SetOwner(glyph, "ANCHOR_RIGHT")
    local r, g, b = KCM.SkinPanelColor("gtip.value")
    GameTooltip:AddLine(slotRow.kcmShown and L["Click to take this button off the bar"]
        or L["Click to put this button back on the bar"], r, g, b)
    GameTooltip:AddLine(L["A hidden button waits below the line, and one you put back joins the end of the bar."],
        r, g, b, true)
    GameTooltip:Show()
end

-- The row frames are named `slotRow` throughout, never `row`, because `row` is this
-- file's schema-row declarer above and a local of that name would shadow it.
--
-- The glyph and the label on a row frame: the pool's `create`, and the degraded arm's builder.
local function dressSlotRow(slotRow)

    -- The tick. A BUTTON with two textures, the glyph MultiMeters' columns and this
    -- addon's Stat Priority list wear, rather than a checkbox with a label beside it.
    local glyph = CreateFrame("Button", nil, slotRow)
    glyph:SetSize(SLOT_GLYPH_SIZE, SLOT_GLYPH_SIZE)
    glyph:SetPoint("LEFT", slotRow, "LEFT", handleGutter() + SLOT_GLYPH_GAP, 0)
    glyph:EnableMouse(true)
    glyph:SetScript("OnClick", function()
        if slotRow.kcmSlot then toggleSlot(slotRow.kcmSlot) end
    end)
    glyph:SetScript("OnEnter", function(self) showGlyphTip(self, slotRow) end)
    glyph:SetScript("OnLeave", function(self)
        if KCM.MacroDisplay then KCM.MacroDisplay.HideTooltip(self) end
    end)
    slotRow.kcmGlyph = glyph

    slotRow.kcmLabel = slotRow:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    slotRow.kcmLabel:SetPoint("RIGHT", slotRow, "RIGHT", -SLOT_LABEL_INSET, 0)
    slotRow.kcmLabel:SetJustifyH("RIGHT")
    return slotRow
end

local function buildSlotRow(parent)
    local slotRow = CreateFrame("Frame", nil, parent)
    slotRow:SetHeight(SLOT_ROW_H)
    return dressSlotRow(slotRow)
end

--- One row frame, from the free list or newly built, filling `parent` horizontally.
local function acquireSlotRow(parent)
    local slotRow = table.remove(slotPool) or buildSlotRow(parent)
    slotRow:SetParent(parent)
    slotRow:ClearAllPoints()
    slotRow:SetPoint("TOPLEFT",  parent, "TOPLEFT",  0, 0)
    slotRow:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
    return slotRow
end

--- Re-point one row at the slot it serves THIS render.
local function applySlotRow(slotRow, key, shown)
    slotRow.kcmSlot  = key
    slotRow.kcmShown = shown and true or false
    slotRow.kcmGlyphTexture = shown and SHOWN_TEX or HIDDEN_TEX
    KCM.SkinPanelGlyph(slotRow.kcmGlyph, slotRow.kcmGlyphTexture,
        shown and "confirm" or "close", shown and "sem.good" or "sem.bad")
    slotRow.kcmLabel:SetText(slotLabel(key))
    -- Grayed rather than hidden: a name you cannot read is a row you cannot aim at,
    -- and aiming at it is how you put the button back. The skin's accent and disabled
    -- text, through KCM.SkinPanelText (S.Text, which records the label for the skin's
    -- replay; the stock look while the Scope ignores the settings panel).
    KCM.SkinPanelText(slotRow.kcmLabel, shown and "accent" or "disabled")
    slotRow:SetHeight(SLOT_ROW_H)
    slotRow:Show()
end

-- ---------------------------------------------------------------------------
-- The list's lifetime (settings/StatPriority.lua's pattern)
-- ---------------------------------------------------------------------------

--- Park the pooled list and give the degraded arm's rows back. CALLED AT THE TOP OF
--- EVERY RENDER, on every tab, BEFORE H.ResetScroll: the list's frame sits on an
--- AceGUI holder, and ResetScroll hands that holder to AceGUI's process-wide pool,
--- where the next thing to ask for a SimpleGroup would get one with the list on it.
--- Parked, the list keeps every row it built (and Park ends a drag in flight).
local function cancelReorder(ctx)
    releaseSlotRows(ctx)
    local list = ctx and ctx.kcmReorder
    if list then list:Park() end
end

-- ---------------------------------------------------------------------------
-- Drawing the list
-- ---------------------------------------------------------------------------

--- One slot's row without the library (the degraded arm). The SLOT is an AceGUI
--- SimpleGroup a stride tall and the row frame inside it is ROW_H tall, anchored to
--- its top; the difference is the gap.
local function renderPlainSlot(ctx, scroll, key, shown)
    local slot = KCM.SkinAcquire(AceGUI, "SimpleGroup")
    slot:SetLayout(nil)
    slot:SetFullWidth(true)
    slot:SetHeight(SLOT_ROW_STRIDE)
    scroll:AddChild(slot)

    local slotRow = acquireSlotRow(slot.frame or slot.content)
    applySlotRow(slotRow, key, shown)
    ctx.kcmSlotRows[#ctx.kcmSlotRows + 1] = slotRow
end

--- The rule under the last shown slot, when there is a divide to mark (the degraded arm's).
local function addBoundaryRule(scroll)
    local rule = KCM.SkinAcquire(AceGUI, "Heading")
    rule:SetText("")
    rule:SetFullWidth(true)
    rule:SetHeight(SLOT_RULE_H)
    scroll:AddChild(rule)
end

--- The slot data row `di` shows this render, and whether it is shown on the bar.
local function slotAt(d, di)
    if di <= #d.on then return d.on[di], true end
    return d.off[di - #d.on], false
end

--- Bind pooled slot row `index` and answer its spec: the carried copy's text, glyph and colors,
--- and whether it drags. A hidden slot is a row all the same -- it still counts for indices and
--- still takes the line -- but with no handle and in the library's muted box.
local function bindSlotRow(ctx, slotRow)
    local d = ctx.kcmSlotData
    if not (d and slotRow.dataIndex) then return nil end
    local key, shown = slotAt(d, slotRow.dataIndex)
    if not key then return nil end
    applySlotRow(slotRow, key, shown)
    local ghostIcon, ghostIconColor = KCM.SkinPanelGhost(slotRow.kcmGlyphTexture,
        shown and "confirm" or "close", shown and "sem.good" or "sem.bad")
    return {
        ghostText      = slotLabel(key),
        ghostIcon      = ghostIcon,
        ghostIconColor = ghostIconColor,
        ghostTextColor = { KCM.SkinPanelColor(shown and "text.accent" or "text.disabled") },
        draggable      = shown,
        dimmed         = not shown,
    }
end

--- The rule row's widget: the page's own AceGUI Heading, held by the row (parented by frame
--- only, so no ResetScroll reaches it) and given back when the list releases its rows.
local RULE_KIND = {
    fixed  = true,
    height = SLOT_RULE_H,
    -- No gap of its own: the rule sat straight under the last shown slot's 4 px and straight
    -- over the first hidden slot, as the Heading did between the 32 px slot groups.
    gap    = 0,
    create = function(slotRow)
        local rule = KCM.SkinAcquire(AceGUI, "Heading")
        rule:SetText("")
        rule:SetHeight(SLOT_RULE_H)
        local f = rule.frame
        f:SetParent(slotRow)
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", slotRow, "TOPLEFT", 0, 0)
        f:SetPoint("BOTTOMRIGHT", slotRow, "BOTTOMRIGHT", 0, 0)
        f:Show()
        slotRow.kcmRule = rule
    end,
    bind    = function() return nil end,
    release = function(slotRow)
        if slotRow.kcmRule then AceGUI:Release(slotRow.kcmRule) end
        slotRow.kcmRule = nil
    end,
    restyle = function(slotRow)
        if slotRow.kcmRule and KCM.SkinPaintAce then KCM.SkinPaintAce(slotRow.kcmRule) end
    end,
}

--- The list's `[Bar]` sink: a CALL-TIME forwarder, because the list is built once and the
--- debug flag can change after (the library logs nothing while it is off).
local function slotListDebug(fmt, ...)
    if KCM.State and KCM.State.debug and KCM.Debug then KCM.Debug("Bar", fmt, ...) end
end

--- The page's one pooled list, built on the first render and kept on the ctx: every later render
--- places its frame on this render's holder and binds the rows again, making no frame. Count,
--- boundary and kinds are read off `ctx.kcmSlotData` on every Refresh.
local function slotList(ctx, W, parent)
    local list = ctx.kcmReorder
    if list then
        list:Attach(parent)
        list:Refresh()
        return list
    end
    list = W.ReorderPool(parent, {
        -- The STRIDE, not the row height: a slot's box and its 4 px gap, as the old 32 px slots.
        stride        = SLOT_ROW_STRIDE,
        rowHeight     = SLOT_ROW_H,
        count         = function() return ctx.kcmSlotData and ctx.kcmSlotData.count or 0 end,
        -- The shown count: the rule already closes the shown section, and the boundary keeps a
        -- drag out of the hidden slots when there is no rule to (every slot hidden).
        boundary      = function() return ctx.kcmSlotData and #ctx.kcmSlotData.on or 0 end,
        kinds         = { slot = {}, rule = RULE_KIND },
        kindOf        = function(i)
            return (ctx.kcmSlotData and ctx.kcmSlotData.ruleAt == i) and "rule" or "slot"
        end,
        -- The skin owner (skinning-§1): this addon's folder, so the list's boxes, drop line, ghost
        -- and handle tints come from the skin it wears, re-read on every Refresh.
        owner         = addonName,

        handleIcon    = KCM.Icon and KCM.Icon(SLOT_HANDLE_ICON) or nil,
        handleTooltip = L["Drag to reorder"],
        create        = function(slotRow) dressSlotRow(slotRow) end,
        bind          = function(slotRow) return bindSlotRow(ctx, slotRow) end,
        -- Data indexes (the rule left out), so a shown slot's index is its place in the shown group.
        onMove        = moveSlot,
        debug         = slotListDebug,
    })
    ctx.kcmReorder = list
    return list
end

-- Without the library: the same rows as plain frames, shown ones, the rule, then hidden ones.
local function renderPlainSlots(ctx, scroll, on, off)
    for _, key in ipairs(on) do renderPlainSlot(ctx, scroll, key, true) end
    if #on > 0 and #off > 0 then addBoundaryRule(scroll) end
    for _, key in ipairs(off) do renderPlainSlot(ctx, scroll, key, false) end
end

-- The pool's rows, not this page's: releaseSlotRows leaves them to the pool (`kcmPooled`).
local function collectPooledRows(ctx, list)
    for i = 1, ctx.kcmSlotData.count do
        local slotRow = list:RowFor(i)
        if slotRow and slotRow.dataIndex then ctx.kcmSlotRows[#ctx.kcmSlotRows + 1] = slotRow end
    end
    ctx.kcmSlotRows.kcmPooled = true
end

local function renderSlotList(ctx, scroll)
    local order, shown = slotState()
    if not order then return end
    local on, off = partitionSlots(order, shown)

    -- Parked on the ctx so the NEXT render can hand them back, and so a case can
    -- reach a row.
    ctx.kcmSlotRows = {}

    local W = reorderWidgets()
    if not W then return renderPlainSlots(ctx, scroll, on, off) end

    local ruleAt = (#on > 0 and #off > 0) and (#on + 1) or nil
    ctx.kcmSlotData = { on = on, off = off, ruleAt = ruleAt, count = #on + #off + (ruleAt and 1 or 0) }
    local holder = KCM.SkinAcquire(AceGUI, "SimpleGroup")
    holder:SetLayout(nil)
    holder:SetFullWidth(true)
    scroll:AddChild(holder)
    local list = slotList(ctx, W, holder.content or holder.frame)
    -- Height() stops at the last row's box; the trailing gap keeps the button below where the
    -- last 32 px slot put it.
    holder:SetHeight(list:Height() + (SLOT_ROW_STRIDE - SLOT_ROW_H))
    ctx.kcmSlotHolder = holder
    collectPooledRows(ctx, list)
end

-- The page's two reaches, at render time: draw the list on the Buttons tab, and
-- park the list and give the degraded rows back at the top of every tab.
KCM.Settings.MacroBarSlots.Render = renderSlotList
KCM.Settings.MacroBarSlots.Cancel = cancelReorder
