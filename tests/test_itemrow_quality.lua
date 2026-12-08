-- tests/test_itemrow_quality.lua — the item row's crafting-quality glyph, memoized per item ID
-- (issue #12; the design is Ka0sAddonsCommonTasks docs/2026-12-08-COLLECTION_SWEEP/inputs/
-- issue-CM-SMALL.md, section 3).
--
-- WHAT IT PROVES. modules/KCMItemRow.lua asks C_TradeSkillUI for an item's quality atlas once per
-- item ID per session, not once per render: a later render is a table read. A definite "no
-- quality" is memoized too, as false. Two misses are NOT memoized, because neither is an answer:
-- a link that has not loaded yet, and a client with no C_TradeSkillUI at all. /cm resync and the
-- Maintenance tab's Force resync drop the memo, so an explicit resync is still a full re-read.

local h = _G.KCM_TEST
local test = h.test

local ROOT = _G.KCM_TEST_ROOT or "."
local buildWidget = dofile(ROOT .. "/tests/skin_widget_support.lua")

local ATLAS = "Professions-Icon-Quality-Tier2-Small"

--- A C_TradeSkillUI whose two getters are counted. `crafted` maps an item link to its atlas.
local function countingTSI(crafted)
    local calls = { crafted = 0, reagent = 0 }
    local tsi = {
        GetItemCraftedQualityInfo = function(link)
            calls.crafted = calls.crafted + 1
            local atlas = crafted[link]
            return atlas and { iconSmall = atlas } or nil
        end,
        GetItemReagentQualityInfo = function()
            calls.reagent = calls.reagent + 1
            return nil
        end,
    }
    return tsi, calls
end

--- Build one item row with KCM.Compat.GetItemInfo answering from `links` (itemID -> link), and run
--- body(widget, KCM, links). C_TradeSkillUI and GetItemInfo are put back afterwards.
local function withRow(tsi, links, body)
    local KCM = h.loader.wearKa0s(h.loader.loadPure())
    KCM.HydrateItem = function() end
    local savedTSI, savedInfo = rawget(_G, "C_TradeSkillUI"), KCM.Compat.GetItemInfo
    rawset(_G, "C_TradeSkillUI", tsi)
    KCM.Compat.GetItemInfo = function(id) return "Item " .. id, links[id] end
    local w, _, cleanup = buildWidget(KCM, "modules/KCMItemRow.lua", "KCMItemRow")
    local ok, err = pcall(function()
        w:OnAcquire()
        body(w, KCM, links)
    end)
    cleanup()
    rawset(_G, "C_TradeSkillUI", savedTSI)
    KCM.Compat.GetItemInfo = savedInfo
    if not ok then error(err, 0) end
end

local function render(w, itemID) w:SetCustomData({ itemID = itemID, owned = true }) end

-- red under: a getter call (and a fresh getters table) on every render.
test("Quality glyph: the C_TradeSkillUI getters run once per item, however many renders", function(t)
    local tsi, calls = countingTSI({ ["link:1"] = ATLAS })
    withRow(tsi, { [910001] = "link:1" }, function(w)
        for _ = 1, 3 do render(w, 910001) end
        t.eq(calls.crafted, 1, "the crafted getter ran once across three renders")
        t.eq(calls.reagent, 0, "the reagent getter never ran: crafted answered")
        t.eq(w.qualityTex:GetAtlas(), ATLAS, "and the glyph still draws")
        t.truthy(w.qualityTex:IsShown(), "shown")
    end)
end)

-- red under: a definite "no quality" asked again on every render.
test("Quality glyph: an item with no crafting quality is memoized as none and still draws no glyph",
    function(t)
        local tsi, calls = countingTSI({})
        withRow(tsi, { [910002] = "link:2" }, function(w)
            for _ = 1, 3 do render(w, 910002) end
            t.eq(calls.crafted, 1, "crafted asked once")
            t.eq(calls.reagent, 1, "reagent asked once")
            t.falsy(w.qualityTex:IsShown(), "no glyph")
        end)
    end)

-- red under: a not-yet-loaded item memoized as none, so the glyph never appears.
test("Quality glyph: a render before the item loads is not memoized; the glyph appears once the link resolves",
    function(t)
        local tsi, calls = countingTSI({ ["link:3"] = ATLAS })
        withRow(tsi, {}, function(w, _, links)
            render(w, 910003)
            t.eq(calls.crafted, 0, "no link, no lookup")
            t.falsy(w.qualityTex:IsShown(), "no glyph yet")
            links[910003] = "link:3"
            render(w, 910003)
            t.eq(calls.crafted, 1, "the loaded render asks")
            t.eq(w.qualityTex:GetAtlas(), ATLAS, "and the glyph appears")
        end)
    end)

-- red under: a missing C_TradeSkillUI memoized as "no quality".
test("Quality glyph: with C_TradeSkillUI absent nothing is memoized", function(t)
    local tsi, calls = countingTSI({ ["link:4"] = ATLAS })
    withRow(nil, { [910004] = "link:4" }, function(w)
        render(w, 910004)
        t.falsy(w.qualityTex:IsShown(), "no API, no glyph")
        rawset(_G, "C_TradeSkillUI", tsi)
        render(w, 910004)
        t.eq(calls.crafted, 1, "the API is asked once it is there")
        t.eq(w.qualityTex:GetAtlas(), ATLAS, "and the glyph appears")
    end)
end)

-- red under: no published reset, or one that leaves the memo standing.
test("Quality glyph: KCM.ResetQualityAtlasMemo drops the memo, so the getters run again", function(t)
    local tsi, calls = countingTSI({ ["link:5"] = ATLAS })
    withRow(tsi, { [910005] = "link:5" }, function(w, KCM)
        render(w, 910005)
        render(w, 910005)
        t.eq(calls.crafted, 1, "memoized")
        t.eq(type(KCM.ResetQualityAtlasMemo), "function", "the reset is published")
        KCM.ResetQualityAtlasMemo()
        render(w, 910005)
        t.eq(calls.crafted, 2, "asked again after the reset")
    end)
end)

-- red under: /cm resync re-reading the bags while a memoized glyph stands.
test("Quality glyph: /cm resync drops the memo", function(t)
    local KCM = h.loader.loadFullAddon()
    local resets = 0
    KCM.ResetQualityAtlasMemo = function() resets = resets + 1 end
    KCM:OnSlashCommand("resync")
    t.eq(resets, 1, "an explicit resync is a full re-read")
end)

-- red under: the Maintenance tab's Force resync leaving the memo standing.
test("Quality glyph: the Force resync button drops the memo", function(t)
    local KCM = h.loader.loadFullAddon()
    local resets = 0
    KCM.ResetQualityAtlasMemo = function() resets = resets + 1 end
    -- The harness's widgets drop their callbacks, so record each OnClick as it is set.
    local AceGUI = LibStub("AceGUI-3.0")
    local realCreate, clicks = AceGUI.Create, {}
    AceGUI.Create = function(self, kind)
        local w = realCreate(self, kind)
        local set = w.SetCallback
        w.SetCallback = function(widget, event, fn)
            if event == "OnClick" then clicks[widget] = fn end
            if set then return set(widget, event, fn) end
            return widget
        end
        return w
    end
    local ok, err = pcall(function()
        KCM.Settings.builders.general({})
        local ctx = KCM.Settings.Helpers.instance.__panelFor("general")
        ctx.panel.IsShown = function() return true end
        ctx.activeTab = "Maintenance"
        KCM.Settings.Helpers.RefreshAllPanels()
    end)
    AceGUI.Create = realCreate
    t.truthy(ok, tostring(err))
    local onClick
    for w, fn in pairs(clicks) do
        if rawget(w, "__text") == KCM.L["Force resync"] then onClick = fn end
    end
    t.truthy(onClick, "Force resync is drawn with a click handler")
    if onClick then onClick() end
    t.eq(resets, 1, "the button's resync is a full re-read too")
end)

-- Forever's C_TradeSkillUI carries neither getter, so every item answers "none" once.
test("Quality glyph on Forever: no getters, no glyph, one lookup per item", function(t)
    h.loader.withClient("forever", function()
        local looked = 0
        local tsi = setmetatable({}, { __index = function() looked = looked + 1 end })
        withRow(tsi, { [910006] = "link:6" }, function(w)
            for _ = 1, 3 do render(w, 910006) end
            t.falsy(w.qualityTex:IsShown(), "no glyph")
            t.eq(looked, 2, "both getters looked up once, on the first render only")
        end)
    end)
end)
