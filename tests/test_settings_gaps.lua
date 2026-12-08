-- tests/test_settings_gaps.lua — the gap under a note that sits on a host-drawn control
-- (LibKa0s#127, LibKa0s v1.129.0; the sweep's Tier C sites for this addon).
--
-- A note drawn straight above a control the page builds by hand (a drag list, a legend's list,
-- the Buttons tab's slot list) takes the row gap a schema row gets after its line, the library's
-- O.ROW_VSPACER (8), rather than a copied number. Each case records the height of the spacer
-- the page adds directly after the note, through the Options instance's AddSpacer, which the
-- page reaches through KCM.Settings.Helpers' __index.

local h = _G.KCM_TEST
local test = h.test

--- Run `draw(KCM)` and answer the height of the first spacer added after a label whose text
--- contains `needle` (plain find), or nil when no spacer follows it before the next label.
local function gapAfter(KCM, needle, draw)
    local AceGUI = LibStub("AceGUI-3.0")
    local UI = KCM.Settings.Helpers.instance
    local realSpacer = UI.AddSpacer
    local seen, gap = false, nil
    local scanned = #AceGUI.__created
    local function lastLabelMatches()
        for i = #AceGUI.__created, scanned + 1, -1 do
            local w = AceGUI.__created[i]
            if type(w.__text) == "string" then return w.__text:find(needle, 1, true) ~= nil end
        end
        return false
    end
    UI.AddSpacer = function(scroll, height)
        if gap == nil and not seen and lastLabelMatches() then
            seen, gap = true, height
        end
        return realSpacer(scroll, height)
    end
    local ok, err = pcall(draw, KCM)
    UI.AddSpacer = realSpacer
    if not ok then error(err, 0) end
    return gap
end

local function macroTab(catKey)
    return function(KCM)
        local UI = KCM.Settings.Helpers.instance
        KCM.Settings.builders.macros({})
        local ctx = UI.__panelFor("macros")
        ctx.panel.IsShown = function() return true end
        KCM.Options.SetMacroTab(catKey)
        KCM.Settings.Helpers.RefreshAllPanels()
    end
end

local function statPage(specKey)
    return function(KCM)
        local UI = KCM.Settings.Helpers.instance
        KCM.Options._viewedSpec     = specKey
        KCM.Options._viewedSpecAuto = false
        KCM.Settings.builders.statpriority({})
        local ctx = UI.__panelFor("statpriority")
        ctx.panel.IsShown = function() return true end
        KCM.Settings.Helpers.RefreshAllPanels()
    end
end

local function buttonsTab(KCM)
    local UI = KCM.Settings.Helpers.instance
    KCM.Settings.builders.macrobar({})
    local ctx = UI.__panelFor("macrobar")
    ctx.panel.IsShown = function() return true end
    ctx.activeTab = "Buttons"
    KCM.Settings.Helpers.RefreshAllPanels()
end

local function rowGap(KCM)
    return KCM.Settings.Helpers.instance.ROW_VSPACER
end

-- Green before and after: these sites drew a copied 8, which is the library's value.
-- red under: a copied number other than ROW_VSPACER coming back at any of them.
test("Settings gaps: the Buttons tab's note and the stat lists' notes sit one row gap above their lists", function(t)
    local KCM = h.loader.loadFullAddon()
    t.eq(rowGap(KCM), 8, "the library's row gap")
    t.eq(gapAfter(KCM, "Drag a button by its handle", buttonsTab), rowGap(KCM), "the Buttons tab's note")
    h.loader.withClient("retail", function()
        local K = h.loader.loadFullAddon()
        t.eq(gapAfter(K, "Drag to rank. Position 1 weighs the most;", statPage("1_71")), rowGap(K),
            "Retail: the secondary stats' note")
    end)
    h.loader.withClient("forever", function()
        local K = h.loader.loadFullAddon()
        t.eq(gapAfter(K, "Drag to rank. Position 1 weighs the most, and one place up", statPage("4_1488")),
            rowGap(K), "Forever: the ranked list's note")
    end)
end)

-- red under: the legend's copied 4 (LibKa0s#127 Tier C): a key butted against the list it keys.
test("Settings gaps: each Macros tab's glyph key sits one row gap above the list it keys", function(t)
    local KCM = h.loader.loadFullAddon()
    t.eq(gapAfter(KCM, "picked in macro", macroTab("FOOD")), rowGap(KCM), "a single category's legend")
    KCM = h.loader.loadFullAddon()
    t.eq(gapAfter(KCM, "not in bags", macroTab("HP_AIO")), rowGap(KCM), "a composite's legend")
    h.loader.withClient("forever", function()
        local K = h.loader.loadFullAddon()
        t.eq(gapAfter(K, "Each hand takes the best rank", macroTab("POISON")), rowGap(K),
            "Forever: the poison tab's hand note")
    end)
    h.loader.withClient("retail", function()
        local K = h.loader.loadFullAddon()
        t.eq(gapAfter(K, "not known", macroTab("POISON")), rowGap(K), "Retail: the poison tab's known key")
    end)
end)
