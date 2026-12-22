-- test_macros_list.lua — the Macros page's priority list under the 2026-12-19 perf run
-- (PL-R-ConsumableMaster, Ka0sAddonsCommonTasks docs/2026-12-19-PERF_LOADS_WINDOWS/01_AUDIT.md
-- section 5, fix-list items 3, 4, 6 and 7; performance-§13).
--
--   * item 3: the pipeline's refresh re-syncs an unchanged list IN PLACE (no widget acquired);
--     a changed list, a different tab or any other refresh is still a rebuild;
--   * item 4: the paint after a mutation is one rebuild, and the pipeline's follow-up paint ~1 s
--     later is the in-place one;
--   * item 6: a row's Remove reads the row it is on at click time, through one shared handler;
--   * item 7: a long list draws its first screenful in the open frame and the rest in steps
--     (LibKa0s-Stepper-1.0), and a new render cancels a build still in flight.
--
-- Since FU-CM-LISTS (the owner's C6 of Ka0sAddonsCommonTasks docs/2026-12-22-IR_FOLLOWUPS) each tab's
-- list is the library's ReorderPool, built once and bound again: a render, structural or in place,
-- makes no row widget once the tab has built its rows, and a build cut short goes on from where it
-- stopped. The cases below pin that on the same paths the perf run's did.
--
-- Every case renders through the real page code on the kit's mock AceGUI, as tests/perf.lua does.

local h = _G.KCM_TEST
local test = h.test
local loader = h.loader

local yes = function() return true end

-- Load the addon, build the Macros page on screen and open it on `tab`. Answers KCM, the page's
-- ctx, and `rows()`, the KCMItemRow widgets made since the last call to `mark()`.
local function openMacros(tab)
    local KCM = loader.loadFullAddon()
    local AceGUI = LibStub("AceGUI-3.0")
    local made = {}
    local realCreate = AceGUI.Create
    AceGUI.Create = function(self, wtype, ...)
        local w = realCreate(self, wtype, ...)
        made[#made + 1] = { type = wtype, w = w }
        -- The mock's permissive widget swallows callbacks; keep a button's, so a case can click it.
        if wtype == "KCMIconButton" then
            w.SetCallback = function(me, name, fn) me.cb = me.cb or {}; me.cb[name] = fn; return me end
            -- And AceGUI's per-widget scratch table, which the real WidgetBase keeps.
            w.SetUserData = function(me, k, v) me.ud = me.ud or {}; me.ud[k] = v end
            w.GetUserData = function(me, k) return me.ud and me.ud[k] end
        end
        -- The mock's widget keeps no item fields, so the row's last data is recorded on it.
        if wtype == "KCMItemRow" then
            local real = w.SetCustomData
            w.SetCustomData = function(me, data)
                me.last = { itemID = data.itemID, owned = data.owned, isPick = data.isPick }
                me.dressed = (me.dressed or 0) + 1
                if real then return real(me, data) end
            end
        end
        return w
    end
    local UI = KCM.Settings.Helpers.instance
    if not UI.__panelFor("macros") then KCM.Settings.builders.macros({}) end
    local ctx = UI.__panelFor("macros")
    ctx.panel.IsShown = yes
    if tab then KCM.Options.SetMacroTab(tab) end
    KCM.Settings.Helpers.RefreshAllPanels()
    local page = { KCM = KCM, ctx = ctx, made = made }
    function page.mark() for i = #made, 1, -1 do made[i] = nil end end
    function page.count(wtype)
        local n = 0
        for _, m in ipairs(made) do if not wtype or m.type == wtype then n = n + 1 end end
        return n
    end
    function page.rows()
        local out = {}
        for _, m in ipairs(made) do if m.type == "KCMItemRow" then out[#out + 1] = m.w end end
        return out
    end
    return page
end

-- The tab's pooled list (settings/CategoryPools.lua's registry, by name).
local function prioList(page, tab)
    return page.ctx.kcmPools and page.ctx.kcmPools["prio:" .. tab]
end

-- The FOOD list as the page orders it, for the current spec (FOOD is not spec-aware).
local function priorityOf(KCM, catKey)
    return KCM.Selector.GetEffectivePriority(catKey, nil) or {}
end

-- ── item 3: the pipeline's refresh repaints in place ──────────────────────────────────────

-- red under: a pipeline refresh that runs the structural renderer whatever changed (every row
-- released and acquired again: the repaint storm of the audit's rank 3).
test("Macros list: the pipeline's refresh re-syncs an unchanged list in place", function(t)
    local page = openMacros("FOOD")
    local KCM = page.KCM
    local ids = priorityOf(KCM, "FOOD")
    t.truthy(#ids >= 2, "FOOD has rows to draw")
    local rows = page.rows()
    t.eq(#rows, #ids, "one item row a candidate on the first draw")

    -- An item row's item comes into the bags: the pass that follows publishes PANEL_REFRESH.
    local at
    for i, id in ipairs(ids) do
        if not KCM.ID.IsSpell(id) and not KCM.BagScanner.HasItem(id) then at = i; break end
    end
    t.truthy(at, "FOOD lists an item not in the bags")
    local first = ids[at]
    local realHas = KCM.BagScanner.HasItem
    KCM.BagScanner.HasItem = function(id) return id == first or realHas(id) end
    page.mark()
    KCM.Options.RequestRefresh()
    KCM.BagScanner.HasItem = realHas

    t.eq(page.count(), 0, "the in-place repaint acquired no widget")
    t.eq(rows[at].last.owned, true, "and the drawn row now says the item is in the bags")
    t.eq(rows[at].dressed, 2, "re-dressed once, after the first draw")
end)

-- red under: an in-place path that does not compare the list (a new candidate never drawn).
test("Macros list: a changed list is still redrawn by the pipeline's refresh", function(t)
    local page = openMacros("FOOD")
    local KCM = page.KCM
    local n = #priorityOf(KCM, "FOOD")
    local realGet = KCM.Selector.GetEffectivePriority
    KCM.Selector.GetEffectivePriority = function(catKey, specKey)
        local list = realGet(catKey, specKey)
        if catKey ~= "FOOD" then return list end
        local copy = {}
        for i = 2, #list do copy[#copy + 1] = list[i] end
        return copy
    end
    local before = page.ctx.__prio
    page.mark()
    KCM.Options.RequestRefresh()
    KCM.Selector.GetEffectivePriority = realGet
    t.truthy(page.ctx.__prio ~= before, "the page took the structural path")
    t.eq(prioList(page, "FOOD"):Stats().laid, n - 1, "the shorter list was bound row by row")
    t.eq(#page.rows(), 0, "on the rows the list already had")
end)

-- red under: an in-place path taken by a refresh that is not the pipeline's (a profile change, a
-- skin switch or a mutation must rebuild: what they change is not only the rows' data).
test("Macros list: a refresh that is not the pipeline's stays structural", function(t)
    local page = openMacros("FOOD")
    local n = #priorityOf(page.KCM, "FOOD")
    local list = prioList(page, "FOOD")
    local before, binds = page.ctx.__prio, list:Stats().binds
    page.mark()
    page.KCM.Settings.Helpers.RefreshAllPanels()
    t.truthy(page.ctx.__prio ~= before, "RefreshAllPanels took the structural path")
    t.eq(list:Stats().binds - binds, n, "and bound every row again")
    t.eq(#page.rows(), 0, "making no row: the list keeps its own (FU-CM-LISTS)")
end)

-- ── item 4: one rebuild after a mutation ──────────────────────────────────────────────────

-- Row `index`'s Remove among the widgets made since the last mark, as the player clicks it (the
-- button's OnClick callback). Answers the click, to run after the case marks.
local function removeButton(page, index)
    local n = 0
    for _, m in ipairs(page.made) do
        if m.type == "KCMIconButton" then
            n = n + 1
            if n == index then return function() return m.w.cb.OnClick(m.w, "OnClick") end end
        end
    end
    error("no Remove button " .. tostring(index))
end

-- red under: afterMutation asking for the recompute before it paints, so a pass that lands at
-- once (the harness's inline timers; in the client, a recompute already due this frame) rebuilt
-- the tab, and the mutation's own paint rebuilt it again.
test("Macros list: a Remove rebuilds the tab once, and the pipeline's paint after it is in place", function(t)
    local page = openMacros("FOOD")
    local KCM = page.KCM
    local n = #priorityOf(KCM, "FOOD")
    t.truthy(n >= 2, "FOOD has rows to remove from")
    local recomputes = 0
    local realReq = KCM.Pipeline.RequestRecompute
    KCM.Pipeline.RequestRecompute = function(...)
        recomputes = recomputes + 1
        return realReq(...)
    end
    local click = removeButton(page, 1)
    local H = KCM.Settings.Helpers
    local structural, realReset = 0, H.ResetScroll
    H.ResetScroll = function(...) structural = structural + 1; return realReset(...) end
    page.mark()
    click()
    H.ResetScroll = realReset
    KCM.Pipeline.RequestRecompute = realReq
    t.eq(recomputes, 1, "the Remove asked for one pass")
    t.eq(#priorityOf(KCM, "FOOD"), n - 1, "and the row left the list")
    t.eq(structural, 1, "the tab was rebuilt once")
    t.eq(prioList(page, "FOOD"):Stats().laid, n - 1, "showing the shorter list")
end)

-- ── item 6: one Remove handler, bound to its row at click time ─────────────────────────────

-- red under: a fresh pair of closures per row per render (selectorAction and makeIconBtn's pcall
-- wrapper), the ~1 MB of garbage a big tab's repaint left (audit rank 2, fix-list item 6).
test("Macros list: every row's Remove shares one handler and removes its own row", function(t)
    local page = openMacros("FOOD")
    local KCM = page.KCM
    local ids = priorityOf(KCM, "FOOD")
    t.truthy(#ids >= 2, "FOOD has two rows")
    local buttons = {}
    for _, m in ipairs(page.made) do
        if m.type == "KCMIconButton" then buttons[#buttons + 1] = m.w end
    end
    t.eq(#buttons, #ids, "one Remove a row")
    t.truthy(buttons[1].cb.OnClick == buttons[2].cb.OnClick, "the two rows' Remove is one function")

    local second = ids[2]
    buttons[2].cb.OnClick(buttons[2], "OnClick")
    local after = priorityOf(KCM, "FOOD")
    t.eq(#after, #ids - 1, "one row left the list")
    for _, id in ipairs(after) do t.ne(id, second, "and it was the second row's item") end
end)

-- ── item 7: the first screenful now, the rest in steps ───────────────────────────────────

-- Timers that wait for the case to run them, one "frame" at a time, as the client's do (the
-- harness's own C_Timer runs a callback before the call returns). Answers `frame()`, which runs
-- what was queued before it and answers how many ran, and `restore()`.
local function queueTimers()
    local queue, real = {}, _G.C_Timer.NewTimer
    _G.C_Timer.NewTimer = function(_, fn)
        local handle = { Cancel = function(self) self.dead = true end }
        queue[#queue + 1] = { handle = handle, fn = fn }
        return handle
    end
    local q = {}
    function q.frame()
        local now = queue
        queue = {}
        local ran = 0
        for _, e in ipairs(now) do
            if not e.handle.dead then ran = ran + 1; e.fn() end
        end
        return ran
    end
    function q.restore() _G.C_Timer.NewTimer = real end
    return q
end

-- FOOD's list made `n` rows long out of its own ids (the rows only need to be candidates).
local function longFood(KCM, n)
    local realGet = KCM.Selector.GetEffectivePriority
    local base = realGet("FOOD", nil)
    KCM.Selector.GetEffectivePriority = function(catKey, specKey)
        if catKey ~= "FOOD" then return realGet(catKey, specKey) end
        local out = {}
        for i = 1, n do out[i] = base[((i - 1) % #base) + 1] end
        return out
    end
    return function() KCM.Selector.GetEffectivePriority = realGet end
end

-- red under: every row built in the frame the tab opens in (48 rows, ~317 widgets on Forever's
-- Elixir tab: the audit's rank 1).
test("Macros list: a long list draws its first screenful at once and the rest a step a frame", function(t)
    local page = openMacros("HP_POT")
    local KCM = page.KCM
    local undo = longFood(KCM, 20)
    local q = queueTimers()
    page.mark()
    KCM.Options.SetMacroTab("FOOD")
    KCM.Settings.Helpers.RefreshAllPanels()
    t.eq(#page.rows(), 8, "the frame the tab opens in draws eight rows")

    local perFrame = {}
    for _ = 1, 20 do
        local before = #page.rows()
        if q.frame() == 0 then break end
        perFrame[#perFrame + 1] = #page.rows() - before
    end
    q.restore()
    undo()
    t.eq(#page.rows(), 20, "the steps drew the other twelve")
    t.eqList(perFrame, { 3, 3, 3, 3 }, "three rows a step, one step a frame")
    t.eq(prioList(page, "FOOD"):Stats().laid, 20, "and the build is whole")
end)

-- red under: a step that outlives the render that started it, adding rows to released containers.
-- HP_POT is short on both clients (under the first screenful), so it draws whole at once.
test("Macros list: a tab switch cancels a build still in flight", function(t)
    local page = openMacros("HP_POT")
    local KCM = page.KCM
    local undo = longFood(KCM, 20)
    local q = queueTimers()
    KCM.Options.SetMacroTab("FOOD")
    KCM.Settings.Helpers.RefreshAllPanels()
    q.frame()                                   -- one step: 11 of 20 drawn
    page.mark()
    KCM.Options.SetMacroTab("HP_POT")
    KCM.Settings.Helpers.RefreshAllPanels()
    local shortRows = #page.rows()
    while q.frame() > 0 do end
    q.restore()
    undo()
    t.eq(#page.rows(), shortRows, "no FOOD row was drawn after the switch")
    t.eq(prioList(page, "FOOD"):Stats().laid, 11, "FOOD's list keeps the rows it built, for its next visit")
end)

-- red under: a refresh during a build that rebuilds the rows already built, or one that stops the
-- build (the rows past the step never drawn).
test("Macros list: the pipeline's refresh during a build re-dresses the rows built, and the build goes on", function(t)
    local page = openMacros("HP_POT")
    local KCM = page.KCM
    local undo = longFood(KCM, 20)
    local q = queueTimers()
    KCM.Options.SetMacroTab("FOOD")
    KCM.Settings.Helpers.RefreshAllPanels()
    page.mark()
    KCM.Options.RequestRefresh()
    for _ = 1, 50 do if q.frame() == 0 then break end end
    q.restore()
    undo()
    t.eq(#page.rows(), 12, "only the twelve rows the build had left were made")
    t.eq(prioList(page, "FOOD"):Stats().laid, 20, "and the list is whole")
end)

-- ── the in-game timer: [TIMING] lines and the diagnostics section ──────────────────────────

-- red under: no D:OpenTimer around the Macros page's renders (performance-§13's in-game timer),
-- so the owner had no [TIMING] line to read and diagnostics no timing section.
test("Macros list: each structural render is timed, first open and tab switches apart", function(t)
    local page = openMacros("FOOD")
    local KCM = page.KCM
    KCM.Options.SetMacroTab("HP_POT")
    KCM.Settings.Helpers.RefreshAllPanels()
    local D = KCM.DebugLog.instance
    local seen = {}
    for _, row in ipairs(D:Timings()) do seen[row.label] = row.count end
    t.truthy(seen["macros:FOOD"], "the first open of FOOD was timed")
    t.truthy(seen["macros:HP_POT"], "and the switch to HP_POT")
    local names = {}
    for _, entry in ipairs(KCM.Diagnostics.Sections()) do names[entry[1]] = true end
    t.truthy(names.timing, "diagnostics lists the timed labels")
end)

-- ── review fixes (PL-R-ConsumableMaster review) ─────────────────────────────────────────────

-- red under: a stand-down cancel that clears the build but keeps the half-drawn record, so the
-- next pipeline refresh re-dressed rows that were never built ("attempt to index local 'row'").
test("Macros list: a build the stand-down cut short is drawn whole by the next pipeline refresh", function(t)
    local page = openMacros("HP_POT")
    local KCM = page.KCM
    local undo = longFood(KCM, 20)
    local q = queueTimers()
    KCM.Options.SetMacroTab("FOOD")
    KCM.Settings.Helpers.RefreshAllPanels()
    q.frame()                                   -- one step: 11 of 20 drawn
    KCM.Options.CancelListBuild()
    q.restore()
    page.mark()
    KCM.Options.RequestRefresh()                -- the library's pcall would swallow a raise
    undo()
    t.eq(#page.rows(), 9, "it made the nine rows the stand-down left")
    t.eq(prioList(page, "FOOD"):Stats().laid, 20, "and the list is whole")
end)

-- red under: an in-place repaint that re-dresses the item cell and leaves the reorder row's drag
-- ghost reading what the cell said at draw time ("[Loading]" for an item not yet cached).
test("Macros list: a name that resolves after the draw reaches the row's drag ghost", function(t)
    local page = openMacros("HP_POT")
    local KCM = page.KCM
    local names = {}
    local AceGUI = LibStub("AceGUI-3.0")
    local realCreate = AceGUI.Create
    AceGUI.Create = function(self, wtype, ...)
        local w = realCreate(self, wtype, ...)
        -- A label that reads a name the case controls ("[Loading]" until it resolves), as the real
        -- KCMItemRow's does; the mock's widget has none of its own.
        if wtype == "KCMItemRow" then
            w.label = { GetText = function() return w.last and (names[w.last.itemID] or "[Loading]") end }
        end
        return w
    end
    KCM.Options.SetMacroTab("FOOD")
    KCM.Settings.Helpers.RefreshAllPanels()
    local ids = priorityOf(KCM, "FOOD")
    local list = prioList(page, "FOOD")
    t.truthy(list and list.rows and list.rows[1], "the tab has a reorder list")
    t.eq(list.rows[1].ghostText, "[Loading]", "drawn before the item's name arrived")

    names[ids[1]] = "Resolved Bread"
    KCM.Options.RequestRefresh()
    AceGUI.Create = realCreate
    t.eq(list.rows[1].ghostText, "Resolved Bread", "the carried copy names the resolved item")
end)

-- red under: an in-place repaint that never re-resolves the Macro section's drag icon (its icon is
-- the pick's, and its created / not-created state is read only when its data is set).
test("Macros list: the pipeline's in-place refresh re-resolves the macro drag icon", function(t)
    local page = openMacros("HP_POT")
    local KCM = page.KCM
    local AceGUI = LibStub("AceGUI-3.0")
    local realCreate = AceGUI.Create
    local icon
    AceGUI.Create = function(self, wtype, ...)
        local w = realCreate(self, wtype, ...)
        if wtype == "KCMMacroDragIcon" then
            icon = w
            local real = w.SetCustomData
            w.SetCustomData = function(me, data)
                me.resolved = (me.resolved or 0) + 1
                if real then return real(me, data) end
            end
        end
        return w
    end
    KCM.Options.SetMacroTab("FOOD")
    KCM.Settings.Helpers.RefreshAllPanels()
    AceGUI.Create = realCreate
    t.truthy(icon, "the tab drew its drag icon")
    local before = icon.resolved or 0
    page.mark()
    KCM.Options.RequestRefresh()
    t.eq(page.count(), 0, "the refresh was the in-place one")
    t.eq(icon.resolved, before + 1, "and it re-resolved the drag icon")
end)

-- ── without the library's pooled list ─────────────────────────────────────────────────────

-- The degraded arm (a load whose Widgets lacks ReorderPool minor 2): the same rows draw as plain
-- Flow rows, one item row and one Remove a priority, one item row and one check box a composite
-- sub-category, with no list and no drag, and the pipeline's refresh rebuilds rather than taking
-- the in-place path a pooled list answers.
--
-- red under: a render that reaches the pool unguarded (index-of-nil takes the tab), or a degraded
-- arm that draws no rows.
test("Macros list: without the library's pooled list the rows draw plain, with no handle", function(t)
    local page = openMacros("HP_POT")
    local KCM = page.KCM
    local W = LibStub("LibKa0s-Widgets-1.0")
    local realPool = W.ReorderPool
    W.ReorderPool = nil
    local ok, err = pcall(function()
        page.mark()
        KCM.Options.SetMacroTab("FOOD")
        KCM.Settings.Helpers.RefreshAllPanels()
        t.eq(#page.rows(), #priorityOf(KCM, "FOOD"), "every FOOD priority drew a plain row")
        t.eq((page.ctx.kcmPools or {})["prio:FOOD"], nil, "and no list was built for it")
        t.eq(page.ctx.__prio.list, nil, "the drawn record holds no list")
        page.mark()
        KCM.Options.SetMacroTab("HP_AIO")
        KCM.Settings.Helpers.RefreshAllPanels()
        t.truthy(#page.rows() > 0, "the composite's sub-categories drew plain rows")
        t.eq(page.count("CheckBox") >= #page.rows(), true, "each with its In macro box")
        t.eq((page.ctx.kcmPools or {})["aio:orderInCombat"], nil, "and no list was built for them")
    end)
    W.ReorderPool = realPool
    if not ok then error(err, 0) end
end)
