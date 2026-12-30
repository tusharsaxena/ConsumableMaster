-- test_settings_layout.lua — item 020 (settings layout), the words and headings the
-- General, Macros and Stat Priority pages draw after the layout pass (CM-LY).
--
-- The Macro Bar half lives beside the strip it rearranged (tests/test_settingsui.lua,
-- tests/test_schema.lua), and tests/test_schema.lua's layout-pass guard pins that
-- no stored path, default, range or enum value moved. This file pins the rest:
-- what each page SAYS, because a relabel is the whole of the change and a revert
-- is otherwise invisible to every other suite.

local h = _G.KCM_TEST
local test = h.test
local loader = h.loader

-- Render one page (on `tab` when it is the Macros page) with spies on the shared
-- helpers the page builders call, and hand back what they drew: every AceGUI
-- widget's text and label, every button spec, every tab strip and banner spec.
local function renderPage(KCM, page, tab)
    local H = KCM.Settings.Helpers
    local UI = H.instance
    local AceGUI = LibStub("AceGUI-3.0")
    local got = { buttons = {}, strips = {}, banners = {}, sections = {} }
    local realButton, realSection = H.Button, H.Section
    local realStrip, realBanner = UI.TabStrip, UI.PageBanner
    H.Button = function(ctx, spec) got.buttons[#got.buttons + 1] = spec; return realButton(ctx, spec) end
    H.Section = function(ctx, text, ...)
        got.sections[#got.sections + 1] = text
        return realSection(ctx, text, ...)
    end
    UI.TabStrip = function(ctx, spec) got.strips[#got.strips + 1] = spec; return realStrip(ctx, spec) end
    UI.PageBanner = function(ctx, spec) got.banners[#got.banners + 1] = spec; return realBanner(ctx, spec) end
    local before = #AceGUI.__created
    local ok, err = pcall(function()
        if not UI.__panelFor(page) then KCM.Settings.builders[page]({}) end
        local ctx = UI.__panelFor(page)
        if tab then KCM.Options.SetMacroTab(tab) end
        ctx.panel.IsShown = function() return true end
        H.RefreshAllPanels()
        ctx.panel.IsShown = function() return false end
    end)
    H.Button, H.Section, UI.TabStrip, UI.PageBanner = realButton, realSection, realStrip, realBanner
    if not ok then error(err, 0) end
    got.texts, got.labels = {}, {}
    for i = before + 1, #AceGUI.__created do
        local w = AceGUI.__created[i]
        if w.__text then got.texts[#got.texts + 1] = w.__text end
        if w.__label then got.labels[#got.labels + 1] = w.__label end
    end
    return got
end

local function has(list, want)
    for _, v in ipairs(list) do if v == want then return true end end
    return false
end

local function buttonNamed(got, text)
    for _, b in ipairs(got.buttons) do if b.text == text then return b end end
    return nil
end

-- ── General page, Master controls (CON-L15) ────────────────────────────────

-- red under: dropping lockIsPreview or the notes, or a host rewrite of a composed
-- tooltip in their place.
test("Layout: Master controls takes the preview Lock frame tooltip and the two Macro Bar notes", function(t)
    local KCM = loader.loadFullAddon()
    local F = KCM.Settings.Helpers.FindSchema
    local lock = F("macroBar.locked").tooltip
    t.truthy(lock:find("this is the addon's test mode", 1, true), "Lock frame says unlocking is the preview")
    t.falsy(lock:find("combat", 1, true), "and adds no combat clause: the lock is honored in combat")
    -- In '<Page> > <Tab>' form since the settings rework of 2026-12-09 (D-7, options-ui-§21).
    t.truthy(F("scale").tooltip:find(" Multiplies Bar scale (Macro Bar > Layout).", 1, true),
        "Master scale names the row it multiplies")
    t.truthy(F("alpha").tooltip:find(" Multiplies Bar opacity and Faded opacity (Macro Bar > General).", 1, true),
        "Master opacity names both rows it multiplies")
    t.eq(F("alpha").label, "Master opacity", "the composer's label, untouched")
end)

-- red under: the confirm-gated Maintenance button losing its ellipsis.
test("Layout: Reset all priorities… ends in an ellipsis because it raises a popup", function(t)
    local KCM = loader.loadFullAddon()
    KCM.Settings.builders.general({})
    KCM.Settings.Helpers.instance.__panelFor("general").activeTab = "Maintenance"
    local got = renderPage(KCM, "general")
    local b = buttonNamed(got, "Reset all priorities…")
    t.truthy(b, "the button is drawn under its new name")
    t.truthy(b and b.tooltip:find("the General page > Master controls", 1, true),
        "its tooltip names the whole-profile reset by its location string")
end)

-- ── Macros page (CON-L01, L16-L18, L21, L22, L25, L31, L32, L-new3) ────────

test("Layout: a single Macros tab reads Macro, Add an item or spell, Priority list", function(t)
    local KCM = loader.loadFullAddon()
    local got = renderPage(KCM, "macros", "FOOD")
    t.eqList(got.sections, { "Macro", "Add an item or spell", "Priority list" }, "the headings, in order")
    t.truthy(buttonNamed(got, "Reset category…"), "Reset category raises a popup, so it ends in an ellipsis")
    local tips = {}
    for _, entry in ipairs(got.strips[1] and got.strips[1].tabs or {}) do tips[entry.key] = entry.tooltip end
    t.eq(tips.FOOD, "Add-by-ID and the priority list for the KCM_FOOD macro.", "a single tab's tooltip")
    t.eq(tips.HP_AIO, "Which categories the KCM_HP_AIO macro uses, in and out of combat, and their order.",
        "a composite tab's tooltip")
end)

test("Layout: a spec-aware tab says where its spec is changed", function(t)
    local KCM = loader.loadFullAddon()
    KCM.Options._viewedSpec, KCM.Options._viewedSpecAuto = "8_262", false
    local got = renderPage(KCM, "macros", "FLASK")
    local line
    for _, s in ipairs(got.texts) do
        if s:find("^Spec%-aware%.") then line = s end
    end
    t.truthy(line and line:find("^Spec%-aware%. Showing the list for .+%. Change the spec in the Stat Priority page's banner%.$"),
        "the spec line: " .. tostring(line))
end)

test("Layout: the Macros empty states say where to fix them", function(t)
    local KCM = loader.loadFullAddon()
    KCM.Options._viewedSpec, KCM.Options._viewedSpecAuto = nil, true
    local realGetCurrent = KCM.SpecHelper.GetCurrent
    KCM.SpecHelper.GetCurrent = function() return nil, nil, nil end
    local ok, got = pcall(renderPage, KCM, "macros", "FLASK")
    KCM.SpecHelper.GetCurrent = realGetCurrent
    if not ok then error(got, 0) end
    t.truthy(has(got.texts, "|cffff8800No active spec.|r Pick one in the Stat Priority page's banner to see this list."),
        "no spec: points at the banner")

    -- No candidates at all: the list the page draws is the Selector's answer.
    local realPriority = KCM.Selector.GetEffectivePriority
    KCM.Selector.GetEffectivePriority = function() return {} end
    ok, got = pcall(renderPage, KCM, "macros", "FOOD")
    KCM.Selector.GetEffectivePriority = realPriority
    if not ok then error(got, 0) end
    local empty = "|cffff8800(empty)|r — no candidates yet. Add an item or spell above, or pick up a matching item to trigger auto-discovery."
    t.truthy(has(got.texts, empty), "the empty list names an item or a spell")
end)

test("Layout: a composite tab reads Macro, In combat, Out of combat, with In macro ticks", function(t)
    local KCM = loader.loadFullAddon()
    local got = renderPage(KCM, "macros", "HP_AIO")
    t.eqList(got.sections, { "Macro", "In combat", "Out of combat" }, "the headings, sentence case")
    local n = 0
    for _, l in ipairs(got.labels) do if l == "In macro" then n = n + 1 end end
    t.eq(n, 3, "one In macro checkbox per sub-category (HS, HP_POT, FOOD)")
    t.falsy(has(got.labels, "Enabled"), "no row checkbox reads Enabled any more")
    local b = buttonNamed(got, "Reset category…")
    t.eq(b and b.tooltip, "Put back the shipped In macro ticks and the order of both sections.",
        "the composite reset names the ticks by their label")
end)

-- ── Stat Priority page (CON-L03, L24, L25) ─────────────────────────────────

test("Layout: the Stat Priority banner lists the spec-aware tabs in strip order", function(t)
    local KCM = loader.loadFullAddon()
    KCM.Options._viewedSpec, KCM.Options._viewedSpecAuto = "8_262", false
    local got = renderPage(KCM, "statpriority")
    local tip = got.banners[1] and got.banners[1].tooltip or ""
    -- Each client's own spec-aware tabs: WoW Forever adds Elixir and Scroll (settings rework
    -- 2026-12-09, A-5). Red under the Retail list written out on both clients.
    local want = KCM.Categories.BY_KEY.ELIXIR
        and "the spec-aware Macros tabs: Flask, Elixir, Combat Potion, Stat Food, Scroll and Weapon Enchant."
        or "the spec-aware Macros tabs: Flask, Combat Potion, Stat Food and Weapon Enchant."
    t.truthy(tip:find(want, 1, true), want .. " in: " .. tip)
    t.truthy(buttonNamed(got, "Reset this spec's stat priority"), "the reset says its scope, with no ellipsis")
    t.eq(KCM.Options.FormatSpec(nil), "(no spec)", "the picker's empty placeholder")
end)

-- ── Macro Bar page: the dependent tail on composed rows (G-29, OptionsCompose minor 22) ──────

-- Every row a composed block emits under a host switch ends with options-ui-§21's tail, through
-- the composer's `needs` (never `tooltips`), and the host-written skin companions passed as its
-- `extra` say the same in their own words. red under: dropping `needs` from a block, or a tail
-- written twice (`needs` plus a hand-typed copy).
local DEPENDENT_TAILS = {
    [" Needs Enable flyout."] = {
        "macroBar.flyoutAutoClose", "macroBar.flyoutMax", "macroBar.flyoutInvert", "macroBar.flyoutPoint",
        "macroBar.flyoutGap", "macroBar.flyoutScale", "macroBar.flyoutSpacing", "macroBar.flyoutPadding",
        "macroBar.flyoutBackdrop", "macroBar.flyoutIndicatorScale", "macroBar.flyoutArrowScale",
        "macroBar.flyoutShadeColor", "macroBar.useClassColorFlyoutShade", "macroBar.flyoutShadeColorFromSkin",
    },
    [" Needs Show border."] = { "macroBar.buttonBorderOffset" },
    [" Needs Show background."] = {
        "macroBar.buttonBackdropColor", "macroBar.useClassColorButtonBackdrop",
        "macroBar.buttonBackdropColorFromSkin",
        "macroBar.barBackdropColor", "macroBar.useClassColorBarBackdrop", "macroBar.barBackdropColorFromSkin",
        "macroBar.flyoutBackdropColor", "macroBar.useClassColorFlyoutBackdrop",
        "macroBar.flyoutBackdropColorFromSkin",
    },
    [" Needs Show button labels."] = {
        "macroBar.labelText", "macroBar.labelPoint", "macroBar.labelPlacement", "macroBar.labelOffsetX",
        "macroBar.labelOffsetY",
        "macroBar.labelFont", "macroBar.labelFontFromSkin", "macroBar.labelScale", "macroBar.labelColor",
        "macroBar.useClassColorLabel", "macroBar.labelFlags", "macroBar.labelShadow",
        "macroBar.labelColorFromSkin", "macroBar.labelShadowFromSkin",
    },
}

test("Layout: the composed Flyout and Text rows end with their Needs tail, once", function(t)
    local KCM = loader.loadFullAddon()
    local F = KCM.Settings.Helpers.FindSchema
    for tail, paths in pairs(DEPENDENT_TAILS) do
        for _, path in ipairs(paths) do
            local row = F(path)
            local tip = row and row.tooltip or ""
            t.eq(tip:sub(-#tail), tail, path .. " ends with" .. tail)
            local _, n = tip:gsub(tail:gsub("%p", "%%%0"), "")
            t.eq(n, 1, path .. " carries the tail once")
        end
    end
end)


-- ── Macro Bar page: the words of the 2026-12-30 settings review (D-4 to D-9) ─────────────────

-- The tabs the review has reworded, one per commit of its build.
local REWORDED = { "General", "Layout", "Bar appearance", "Button appearance", "Text", "Flyout" }

-- The library's sentence for `row`'s default, with the percent sign its labels' "(%)" units carry
-- (the library reads a percent only from `isPercent`).
local function wantDefault(row)
    local want = LibStub("LibKa0s-Options-1.0").__defaultSentence(row)
    if want and type(row.default) == "number" and row.label:find("(%", 1, true) then
        want = want:gsub("%.$", "%%.")
    end
    return want
end

-- red under: a host row with no default sentence, one whose sentence no longer matches the shipped
-- default, or a tail written in front of it (options-ui-§32's order). A composed row is skipped: the
-- library adds its sentence on the hover.
test("Layout: each reworded row says its default, then what it needs, then what multiplies it", function(t)
    local KCM = loader.loadFullAddon()
    for _, group in ipairs(REWORDED) do
        for _, row in ipairs(KCM.Settings.MACROBAR_GROUP_ROWS[group]) do
            local want = wantDefault(row)
            if want and not row.defaultAfter then
                local at = row.tooltip:find(want, 1, true)
                t.truthy(at, ("%s says '%s': %s"):format(row.path, want, row.tooltip))
                local needs = row.tooltip:find("Needs ", 1, true)
                local times = row.tooltip:find("Multiplied by ", 1, true)
                t.truthy(not needs or (at or 0) < needs, row.path .. ": Needs comes after the default")
                t.truthy(not times or math.max(at or 0, needs or 0) < times, row.path .. ": Multiplied by comes last")
            end
        end
    end
end)

-- Every row that does nothing while a switch is off, by that switch.
local GRAYED = {
    ["macroBar.flyout"]          = {
        "flyoutAutoClose", "flyoutMax", "flyoutInvert", "flyoutPoint", "flyoutGap", "flyoutScale",
        "flyoutSpacing", "flyoutPadding", "flyoutBackdrop", "flyoutBackdropColor",
        "useClassColorFlyoutBackdrop", "flyoutBackdropColorFromSkin", "flyoutIndicatorScale",
        "flyoutArrowScale", "flyoutShadeColor", "useClassColorFlyoutShade", "flyoutShadeColorFromSkin",
    },
    ["macroBar.flyoutBackdrop"]  = {
        "flyoutBackdropColor", "useClassColorFlyoutBackdrop", "flyoutBackdropColorFromSkin",
    },
    ["macroBar.buttonLabel"]     = {
        "labelText", "labelPoint", "labelPlacement", "labelOffsetX", "labelOffsetY", "labelFont",
        "labelFontFromSkin", "labelScale", "labelColor", "useClassColorLabel", "labelFlags", "labelShadow",
        "labelColorFromSkin", "labelShadowFromSkin",
    },
    ["macroBar.buttonBackdrop"]  = {
        "buttonBackdropColor", "useClassColorButtonBackdrop", "buttonBackdropColorFromSkin",
    },
    ["macroBar.buttonBorder"]    = { "buttonBorderOffset" },
    ["macroBar.barBackdrop"]     = { "barBackdropColor", "useClassColorBarBackdrop", "barBackdropColorFromSkin" },
    ["macroBar.fadeUnlessHover"] = { "fadeAlpha" },
    ["macroBar.showCount"]       = { "countSize", "countPoint", "countOffsetX", "countOffsetY" },
}

-- red under: a dead row left live, or one that stays gray with its switch on (options-ui-§22).
test("Layout: a row that does nothing is gray, and live again with its switch", function(t)
    local KCM = loader.loadFullAddon()
    local bar, F = KCM.db.profile.macroBar, KCM.Settings.Helpers.FindSchema
    -- The player's own looks, so no skin companion grays anything here.
    for key in pairs(bar) do if key:find("FromSkin$") then bar[key] = false end end
    local function isGray(row)
        local cond = row.disabledIf
        if type(cond) == "function" then return cond(row) and true or false end
        return cond ~= nil and KCM.Settings.Helpers.Get(cond) and true or false
    end
    for switch, keys in pairs(GRAYED) do
        local key = switch:match("([^.]+)$")
        for _, on in ipairs({ false, true }) do
            bar[key] = on
            for _, k in ipairs(keys) do
                t.eq(isGray(F("macroBar." .. k)), not on, k .. " with " .. key .. " = " .. tostring(on))
            end
        end
    end
end)

test("Layout: the page Defaults tooltips open with the shared words", function(t)
    local KCM = loader.loadFullAddon()
    local UI = KCM.Settings.Helpers.instance
    for key, name in pairs({ general = "General", macros = "Macros", macrobar = "Macro Bar" }) do
        KCM.Settings.builders[key]({})
        local tip = UI.__panelFor(key).panel.defaultsTooltip
        local want = ("Restore every %s setting on this profile to its default: "):format(name)
        t.eq(tip:sub(1, #want), want, key)
    end
end)

-- ── Macros and Stat Priority pages: the words of the same review (D-10, D-11) ─────────────────

-- red under: a Macros row with no default sentence, or one that names another client's default.
test("Layout: the Macros rows say their default, for this client", function(t)
    for client, want in pairs({
        retail  = { ["categories.BATTLE_REZ.mouseover"] = "Default: on.", emptyMacroIcon = "Default: a cooking pot." },
        forever = { ["categories.POISON.mainHand"] = "Default: Instant.", ["categories.POISON.offHand"] = "Default: Deadly.",
                    emptyMacroIcon = "Default: a note." },
    }) do
        loader.withClient(client, function()
            local KCM = loader.loadFullAddon()
            for path, sentence in pairs(want) do
                local row = KCM.Settings.Helpers.FindSchema(path)
                t.eq((row and row.tooltip or ""):sub(-#sentence), sentence, client .. " " .. path)
            end
        end)
    end
end)

-- red under: "pin overrides", "seed something", or a Lua file's name on a button a player reads.
test("Layout: the Macros and Stat Priority buttons speak the player's words", function(t)
    local KCM = loader.loadFullAddon()
    KCM.Options._viewedSpec, KCM.Options._viewedSpecAuto = "8_262", false
    local food = buttonNamed(renderPage(KCM, "macros", "FOOD"), "Reset category…")
    t.eq(food and food.tooltip,
        "Clear this category's added, blocked and pinned items. Discovered items are kept.", "Food")
    local flask = buttonNamed(renderPage(KCM, "macros", "FLASK"), "Reset category…")
    t.eq(flask and flask.tooltip,
        "Clear this category's added, blocked and pinned items (viewed spec only). Discovered items are kept.", "Flask")
    local stats = buttonNamed(renderPage(KCM, "statpriority"), "Reset this spec's stat priority")
    t.eq(stats and stats.tooltip,
        "Put this spec's stats back in the shipped order. Other specs are not changed.", "Stat Priority")
end)
