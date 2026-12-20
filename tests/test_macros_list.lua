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
test("Macros list: a changed list is still rebuilt by the pipeline's refresh", function(t)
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
    page.mark()
    KCM.Options.RequestRefresh()
    KCM.Selector.GetEffectivePriority = realGet
    t.eq(#page.rows(), n - 1, "the shorter list was drawn row by row")
end)

-- red under: an in-place path taken by a refresh that is not the pipeline's (a profile change, a
-- skin switch or a mutation must rebuild: what they change is not only the rows' data).
test("Macros list: a refresh that is not the pipeline's stays structural", function(t)
    local page = openMacros("FOOD")
    local n = #priorityOf(page.KCM, "FOOD")
    page.mark()
    page.KCM.Settings.Helpers.RefreshAllPanels()
    t.eq(#page.rows(), n, "RefreshAllPanels rebuilt every row")
end)
