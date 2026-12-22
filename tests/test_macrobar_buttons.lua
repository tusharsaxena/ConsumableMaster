-- tests/test_macrobar_buttons.lua -- the Macro Bar page's Buttons tab: one draggable
-- list over the bar's slots, MultiMeters' Columns shape.
--
-- Shown slots first, in their stored order, each with a drag handle; hidden slots
-- after a rule, dimmed and not draggable. A drag within the shown group is a SPLICE
-- (remove, then insert) and writes `macroBar.order` once. The tick is a move too:
-- unticking sends a slot to the TOP of the hidden group, ticking a hidden one sends
-- it to the END of the shown group, and it writes `macroBar.shown` then
-- `macroBar.order`. Both rows are unchanged in shape: the list is only ever the
-- stored order, partitioned.
--
-- Its own suite rather than more cases in tests/test_macrobar.lua, which is already
-- over the 1500-line cap (docs/ARCHITECTURE.md's census, issue #32).

local h = _G.KCM_TEST
local test = h.test

local function shipped(KCM) return KCM.dbDefaults.profile.macroBar.order end

--- Every pooled list the page builds (FU-CM-LISTS, the owner's C6: the Buttons tab moved from
--- ReorderList onto the library's ReorderPool), with the spec every data row's `bind` answered (by
--- data index, the latest bind's) and how often it was parked. The library is rebuilt per case, so
--- the wrap dies with it.
local function captureLists()
    local W = LibStub("LibKa0s-Widgets-1.0")
    local real = W.ReorderPool
    local lists = {}
    W.ReorderPool = function(parent, opts)
        local rec = { opts = opts, specs = {}, parked = 0 }
        lists[#lists + 1] = rec
        local bind = opts.bind
        opts.bind = function(row, index, rl)
            local spec = bind(row, index, rl)
            rec.specs[row.dataIndex or index] = spec
            return spec
        end
        local list = real(parent, opts)
        rec.list = list
        local park = list.Park
        list.Park = function(self, ...)
            rec.parked = rec.parked + 1
            if rec.onPark then rec.onPark() end
            return park(self, ...)
        end
        return list
    end
    return lists
end

--- Build the Macro Bar page, mark it on screen, and draw the Buttons tab.
local function openButtons(KCM)
    local UI = KCM.Settings.Helpers.instance
    KCM.Settings.builders.macrobar({})
    local ctx = UI.__panelFor("macrobar")
    ctx.panel.IsShown = function() return true end
    ctx.activeTab = "Buttons"
    KCM.Settings.Helpers.RefreshAllPanels()
    return ctx
end

local function rowKeys(ctx)
    local keys = {}
    for i, row in ipairs(ctx.kcmSlotRows or {}) do keys[i] = row.kcmSlot end
    return keys
end

local function rowFor(ctx, key)
    for _, row in ipairs(ctx.kcmSlotRows or {}) do
        if row.kcmSlot == key then return row end
    end
end

--- The shipped order with `hidden` pulled out and appended in the given order.
local function shownThen(KCM, hidden)
    local skip, out = {}, {}
    for _, k in ipairs(hidden) do skip[k] = true end
    for _, k in ipairs(shipped(KCM)) do
        if not skip[k] then out[#out + 1] = k end
    end
    for _, k in ipairs(hidden) do out[#out + 1] = k end
    return out
end

--- The body of every [Set] line in the console, in order.
local function setLines(KCM)
    local out = {}
    for _, line in ipairs(KCM.DebugLog.instance.buffer) do
        local body = line:match("%[Set%] (.*)$")
        if body then out[#out + 1] = body end
    end
    return out
end

local function armLog(KCM)
    KCM.State.debug = true
    KCM.DebugLog.instance:Clear()
end

-- ---------------------------------------------------------------------------
-- The list
-- ---------------------------------------------------------------------------

-- red under: a list drawn in raw stored order (hidden slots interleaved), hidden
-- rows given a handle or an undimmed box, or a boundary that is not the shown count.
test("Buttons: shown slots first in order, then hidden ones dimmed and handle-less, boundary = shown count",
    function(t)
        local KCM = h.loader.loadFullAddon()
        local lists = captureLists()
        KCM.db.profile.macroBar.shown = { DRINK = false, HS = false }
        local ctx = openButtons(KCM)

        t.eqList(rowKeys(ctx), shownThen(KCM, { "DRINK", "HS" }),
            "fourteen shown slots in the bar's order, then the two hidden in theirs")
        local rec = lists[#lists]
        t.truthy(rec, "the tab drew a reorder list")
        t.eq(rec.list.boundary, 14, "the boundary is the shown count, so a drag cannot cross it")
        t.eq(rec.opts.handleSize, nil, "the handle gutter is the library's (options-ui-§18)")
        t.eq(#rec.specs, 16, "every slot is a row of the list, hidden ones included")
        for i, spec in ipairs(rec.specs) do
            local shown = i <= 14
            t.eq(spec.draggable, shown, "row " .. i .. (shown and " has" or " has no") .. " handle")
            t.eq(spec.dimmed, not shown, "row " .. i .. (shown and " is not" or " is") .. " dimmed")
        end
        t.eq(rowFor(ctx, "DRINK").kcmShown, false, "a hidden row's tick reads hidden")
        t.eq(rowFor(ctx, "FOOD").kcmShown, true, "a shown row's reads shown")
    end)

-- red under: a move written as a pairwise swap (MacroBarModel.Swap), or one that
-- loses the hidden slots' place, or a drop on the same row that still writes.
test("Buttons: a drag splices the shown group and writes the order once; a drop in place writes nothing",
    function(t)
        local KCM = h.loader.loadFullAddon()
        local lists = captureLists()
        KCM.db.profile.macroBar.shown = { DRINK = false }
        openButtons(KCM)

        armLog(KCM)
        t.truthy(lists[#lists].opts.onMove(1, 4), "the move is applied")
        KCM.State.debug = false

        -- FOOD, the first shown slot, dragged to fourth: a splice, so everything it
        -- passed shifts up one -- a swap would have moved only HS.
        local want = shownThen(KCM, { "DRINK" })
        table.insert(want, 4, table.remove(want, 1))
        t.eqList(KCM.db.profile.macroBar.order, want, "the shown group spliced, the hidden slot after it")
        local lines = setLines(KCM)
        t.eq(#lines, 1, "one [Set] line for the act")
        t.truthy(lines[1] and lines[1]:find("^macroBar%.order = "), "and it is the order: " .. tostring(lines[1]))

        armLog(KCM)
        local before = table.concat(KCM.db.profile.macroBar.order, ",")
        t.falsy(lists[#lists].opts.onMove(2, 2), "a drop where the drag began is no move")
        t.falsy(lists[#lists].opts.onMove(1, 16), "nor is a target past the shown group")
        KCM.State.debug = false
        t.eq(table.concat(KCM.db.profile.macroBar.order, ","), before, "the order is untouched")
        t.eqList(setLines(KCM), {}, "and nothing was logged")
    end)

-- red under: unticking a slot anywhere but the top of the hidden group, ticking one
-- back anywhere but the end of the shown group, or the two rows written in the
-- other order.
test("Buttons: untick goes to the top of the hidden group, tick to the end of the shown group",
    function(t)
        local KCM = h.loader.loadFullAddon()
        KCM.db.profile.macroBar.shown = { HS = false }
        local ctx = openButtons(KCM)

        armLog(KCM)
        rowFor(ctx, "DRINK").kcmGlyph:_run("OnClick")
        KCM.State.debug = false
        local c = KCM.db.profile.macroBar
        t.eq(c.shown.DRINK, false, "unticking hides the slot with a real false")
        t.eqList(c.order, shownThen(KCM, { "DRINK", "HS" }), "and puts it at the top of the hidden group")
        local lines = setLines(KCM)
        t.eq(#lines, 2, "two rows written, two [Set] lines")
        t.truthy(lines[1] and lines[1]:find("^macroBar%.shown = "), "the visibility first: " .. tostring(lines[1]))
        t.truthy(lines[2] and lines[2]:find("^macroBar%.order = "), "then the place it moved to: " .. tostring(lines[2]))
        t.eqList(rowKeys(ctx), c.order, "the list redrew in the new order")

        rowFor(ctx, "HS").kcmGlyph:_run("OnClick")
        t.eq(c.shown.HS, true, "ticking a hidden slot shows it with a real true")
        local want = shownThen(KCM, { "DRINK", "HS" })
        table.remove(want)                     -- HS out of the hidden group...
        table.insert(want, #want, "HS")        -- ...and in at the end of the shown one, before DRINK
        t.eqList(c.order, want, "at the end of the shown group, ahead of the still-hidden slot")
    end)

-- The checkboxes this list replaced let a player untick all sixteen; the bar then
-- collapses to an empty backdrop (docs/smoke-tests.md BAR-18). Kept.
test("Buttons: every slot can be hidden, as the checkboxes allowed", function(t)
    local KCM = h.loader.loadFullAddon()
    local ctx = openButtons(KCM)
    local said = #h.loader.mock.output
    for _, key in ipairs(shipped(KCM)) do rowFor(ctx, key).kcmGlyph:_run("OnClick") end

    local hidden = 0
    for _, flag in pairs(KCM.db.profile.macroBar.shown) do
        if flag == false then hidden = hidden + 1 end
    end
    t.eq(hidden, #shipped(KCM), "every slot is hidden")
    t.eqList(KCM.MacroBarModel.Visible(), {}, "and the bar carries none")
    t.eq(#h.loader.mock.output, said, "with nothing refused on the way")
end)

-- The pooled list is built ONCE and kept on the page's ctx (FU-CM-LISTS): every render parks it
-- off the AceGUI holder BEFORE H.ResetScroll hands that holder back to AceGUI's pool, then places it
-- on the new render's holder and binds the same rows again.
--
-- red under: a render that clears the scroll first, one that builds a second list, or one that
-- leaves the list on a holder it no longer owns when the tab changes.
test("Buttons: one list for the page, parked before the scroll is cleared and placed again", function(t)
    local KCM = h.loader.loadFullAddon()
    local lists = captureLists()
    local ctx = openButtons(KCM)
    local H = KCM.Settings.Helpers

    local seq = {}
    local first = lists[#lists]
    local built = first.list:Stats().built
    first.onPark = function() seq[#seq + 1] = "park" end
    local realReset = H.ResetScroll
    H.ResetScroll = function(...) seq[#seq + 1] = "reset"; return realReset(...) end
    H.RefreshAllPanels()
    H.ResetScroll = realReset

    t.eq(seq[1], "park", "a repaint parks the list before the scroll is cleared")
    t.eq(#lists, 1, "and builds no second list")
    t.eq(ctx.kcmReorder, first.list, "the page keeps the one list")
    t.eq(first.list:Stats().built, built, "and the repaint made no row")

    local parked = first.parked
    ctx.activeTab = "General"
    H.RefreshAllPanels()
    t.truthy(first.parked > parked, "leaving the tab parks it too")
end)

-- MB.SwapSlots' rule and MultiMeters' commit(): a refused write repaints nothing,
-- so the page is never drawn from a state that was not stored.
--
-- red under: writing in combat, or repainting after the refusal.
test("Buttons: in combat a drag and a tick are refused, write nothing and repaint nothing", function(t)
    local KCM = h.loader.loadFullAddon()
    local lists = captureLists()
    local ctx = openButtons(KCM)
    local H = KCM.Settings.Helpers

    local updates, refreshes = 0, 0
    KCM.MacroBar.Update = function() updates = updates + 1 end
    local realRefresh = H.RefreshAllPanels
    H.RefreshAllPanels = function(...) refreshes = refreshes + 1; return realRefresh(...) end
    local written, restoreSeam = h.loader.spySeamWrites(KCM)
    local realCombat = _G.InCombatLockdown
    _G.InCombatLockdown = function() return true end
    local said = #h.loader.mock.output

    local moved = lists[#lists].opts.onMove(1, 2)
    rowFor(ctx, "FOOD").kcmGlyph:_run("OnClick")

    _G.InCombatLockdown = realCombat
    H.RefreshAllPanels = realRefresh
    restoreSeam()
    t.falsy(moved, "the drag reports it did not apply")
    t.eq(#written, 0, "nothing was written")
    t.eq(refreshes, 0, "nothing was repainted")
    t.eq(updates, 0, "the bar was not re-applied")
    t.eqList(KCM.db.profile.macroBar.order, shipped(KCM), "the order is as it was")
    t.eq(KCM.db.profile.macroBar.shown.FOOD, nil, "and so is the slot's visibility")
    t.eq(#h.loader.mock.output - said, 2, "each refusal said why, once")
    t.truthy((h.loader.mock.output[#h.loader.mock.output] or ""):find("combat", 1, true),
        "and the reason names combat")
end)

-- The bar is what the player is arranging, so each act must reach it -- once, not
-- once per row the act wrote -- and the panel must be rebuilt once.
--
-- red under: each row firing its own bar re-apply, or a move that does not reach
-- the bar at all.
test("Buttons: each act re-applies the bar once, and the bar carries the new order and set", function(t)
    local KCM = h.loader.loadFullAddon()
    local lists = captureLists()
    local ctx = openButtons(KCM)
    local H = KCM.Settings.Helpers
    local updates, refreshes = 0, 0
    local realUpdate, realRefresh = KCM.MacroBar.Update, H.RefreshAllPanels
    KCM.MacroBar.Update = function(...) updates = updates + 1; return realUpdate(...) end
    H.RefreshAllPanels = function(...) refreshes = refreshes + 1; return realRefresh(...) end

    lists[#lists].opts.onMove(2, 1)
    t.eq(updates, 1, "a drag re-applies the bar once")
    t.eq(refreshes, 1, "and rebuilds the page once")
    local want = shipped(KCM)
    want = { want[2], want[1], select(3, unpack(want)) }
    t.eqList(KCM.MacroBarModel.Visible(), want, "the bar shows the dragged order")

    rowFor(ctx, "FOOD").kcmGlyph:_run("OnClick")
    t.eq(updates, 2, "a tick writes two rows and still re-applies the bar once")
    t.eq(refreshes, 2, "and rebuilds the page once")
    table.remove(want, 2)
    t.eqList(KCM.MacroBarModel.Visible(), want, "and the bar no longer carries the hidden slot")
    H.RefreshAllPanels = realRefresh
end)

-- ---------------------------------------------------------------------------
-- #35: every writer of the two rows goes through the schema helper
-- ---------------------------------------------------------------------------

-- Moved here, reshaped, from tests/test_macrobar.lua, where it pinned the
-- checkboxes this list replaced.
--
-- red under: SwapSlots, the list's drag or its tick writing their field directly.
test("macrobar: the slot swap, the list's drag and its tick write through the schema helper", function(t)
    local KCM = h.loader.loadFullAddon()
    local lists = captureLists()
    local paths, restore = h.loader.spySeamWrites(KCM)

    KCM.MacroBar.SwapSlots("FOOD", "DRINK")
    local ctx = openButtons(KCM)
    lists[#lists].opts.onMove(1, 2)
    rowFor(ctx, "HS").kcmGlyph:_run("OnClick")
    restore()

    t.eqList(paths, { "macroBar.order", "macroBar.order", "macroBar.shown", "macroBar.order" },
        "a swap and a drag are one whole-order write each, a tick the map and then the order")
    t.eq(KCM.db.profile.macroBar.shown.HS, false, "and the tick's write landed as a real boolean")
end)

-- ---------------------------------------------------------------------------
-- The list's shape, pinned before renderSlotList was split under CCN 15
-- (GI-CM-02, WowAddonStandards#6). Each case is green before and after.
-- ---------------------------------------------------------------------------

--- Draw the Buttons tab and answer the kinds of the list's rows, top to bottom: "S" for a slot,
--- "H" for the rule (a fixed row of the list since FU-CM-LISTS: no handle, no box, a section split).
local function slotSequence(KCM)
    local ctx = openButtons(KCM)
    local list = ctx.kcmReorder
    local seq, i = {}, 1
    while list and list:RowFor(i) do
        seq[#seq + 1] = (list:RowFor(i).kind == "rule") and "H" or "S"
        i = i + 1
    end
    return table.concat(seq), ctx
end

test("Buttons: the rule sits between the groups, and only when both have a slot", function(t)
    local KCM = h.loader.loadFullAddon()
    KCM.db.profile.macroBar.shown = { DRINK = false, HS = false }
    t.eq(slotSequence(KCM), ("S"):rep(14) .. "H" .. ("S"):rep(2), "14 shown, the rule, 2 hidden")

    KCM = h.loader.loadFullAddon()
    t.eq(slotSequence(KCM), ("S"):rep(16), "every slot shown: no rule")

    KCM = h.loader.loadFullAddon()
    local none = {}
    for _, k in ipairs(shipped(KCM)) do none[k] = false end
    KCM.db.profile.macroBar.shown = none
    t.eq(slotSequence(KCM), ("S"):rep(16), "every slot hidden: no rule")
end)

-- The rows look as they did on ReorderList (the owner's C6: "nothing visible changes"): a slot every
-- 32 px (a 28 px box and a 4 px gap), the 12 px rule straight under the last shown slot's gap, the
-- hidden slots straight under the rule, and the list with its trailing gap as tall as the old
-- column of 32 px slots and the rule. The rule draws no handle and no box, and a drag stays above it.
--
-- red under: a rule row that takes the list's gap (the hidden group 4 px lower), a boxed or handled
-- rule, a holder that drops the trailing gap, or a drag that can land among the hidden slots.
test("Buttons: the pooled rows keep the old pitch, and the rule is inert", function(t)
    local KCM = h.loader.loadFullAddon()
    KCM.db.profile.macroBar.shown = { DRINK = false, HS = false }
    local ctx = openButtons(KCM)
    local list = ctx.kcmReorder
    t.eq(list:Height(), 14 * 32 + 12 + 32 + 28, "14 shown, the rule, then 2 hidden")
    t.eq(list:Height() + 4, 16 * 32 + 12, "plus the trailing gap the holder takes: the old column's height")
    local rule = list:RowFor(15)
    t.eq(rule.kind, "rule", "the rule is the 15th row")
    t.eq(rule.handle, nil, "it has no handle")
    t.eq(rule.box, nil, "and no box")
    t.truthy(rule.kcmRule, "it holds the page's Heading, as the old rule was")
    t.eq(list.__clamp(1, 17), 14, "a drag from the shown group stops at its last slot")
    t.eq(list:DataIndex(16), 15, "the first hidden slot is the 15th data row")
end)

test("Buttons: the list's options -- stride, boundary, handle icon and tooltip, move, a quiet sink", function(t)
    local KCM = h.loader.loadFullAddon()
    local lists = captureLists()
    KCM.State.debug = false
    KCM.db.profile.macroBar.shown = { DRINK = false }
    local ctx = openButtons(KCM)
    local opts = lists[#lists].opts
    t.eq(opts.stride, 32, "the stride is the row height plus its 4px gap")
    t.eq(opts.handleIcon, KCM.Icon("segment"), "the handle is the shared segment glyph")
    t.eq(opts.handleTooltip, KCM.L["Drag to reorder"], "and says what it does")
    t.eq(type(opts.onMove), "function", "a drop is handed to the page")
    t.eq(lists[#lists].list.boundary, 15, "the boundary is the shown count")
    t.eq(type(opts.debug), "function", "the sink is a call-time forwarder, the list being built once")
    KCM.DebugLog.instance:Clear()
    opts.debug("probe %d", 7)
    t.eq(#KCM.DebugLog.instance.buffer, 0, "and with logging off it writes nothing")
    t.eq(ctx.kcmReorder, lists[#lists].list, "the list is kept on the page's ctx")
end)

test("Buttons: with logging on the list's sink writes [Bar] lines", function(t)
    local KCM = h.loader.loadFullAddon()
    local lists = captureLists()
    armLog(KCM)
    openButtons(KCM)
    local sink = lists[#lists].opts.debug
    t.eq(type(sink), "function", "a sink is handed over")
    KCM.DebugLog.instance:Clear()
    sink("probe %d", 7)
    local found = false
    for _, line in ipairs(KCM.DebugLog.instance.buffer) do
        if line:find("[Bar] probe 7", 1, true) then found = true end
    end
    t.truthy(found, "the sink formats into the console under [Bar]")
    KCM.State.debug = false
end)

test("Buttons: with no icon helper the handle carries no icon", function(t)
    local KCM = h.loader.loadFullAddon()
    local lists = captureLists()
    local realIcon = KCM.Icon
    KCM.Icon = nil
    local ok, err = pcall(openButtons, KCM)
    KCM.Icon = realIcon
    t.truthy(ok, tostring(err))
    t.eq(lists[#lists].opts.handleIcon, nil, "the library's default handle")
end)

test("Buttons: without the library's pooled list the rows still draw, with no list", function(t)
    local KCM = h.loader.loadFullAddon()
    local W = LibStub("LibKa0s-Widgets-1.0")
    local real = W.ReorderPool
    W.ReorderPool = nil
    local ok, ctx = pcall(openButtons, KCM)
    W.ReorderPool = real
    t.truthy(ok, tostring(ctx))
    t.eqList(rowKeys(ctx), shipped(KCM), "every slot drawn, in the bar's order")
    t.eq(ctx.kcmReorder, nil, "no list to park")
end)

test("Buttons: with no bar config the list draws nothing", function(t)
    local KCM = h.loader.loadFullAddon()
    local model = KCM.MacroBarModel
    local realConfig = model.Config
    model.Config = function() return nil end
    local ok, ctx = pcall(openButtons, KCM)
    model.Config = realConfig
    t.truthy(ok, tostring(ctx))
    t.eq(ctx.kcmSlotRows, nil, "no rows were started")
    t.eq(ctx.kcmReorder, nil, "and no list was built")
end)
