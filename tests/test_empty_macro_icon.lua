-- tests/test_empty_macro_icon.lua — the icon an empty-state macro stores, and the
-- Macros page's "Empty macro icon" setting that chooses it (IC-CM, LibKa0s v1.124.0's
-- O.IconChooser with fileIdOnly).
--
-- The first section is the characterization written before the setting existed: what
-- each write path stores in the client's macro and in macroState, read off the mock's
-- macro table. An empty-state body has no #showtooltip, so its stored icon is what the
-- action bar draws; an active body stores 134400, the client's "let #showtooltip drive
-- the icon" sentinel, and the setting must never reach it.

local h = _G.KCM_TEST
local test = h.test

local DYNAMIC_ICON = 134400
local CHOSEN       = 136243   -- inv_misc_gear_01, any plain FileDataID

local function ownFood(mock, id)
    mock.setItem(id, { name = "Test Food", subType = "Food & Drink", tt = { healValue = 500 } })
    mock.setBag(id, 1)
    return id
end

local function compositeWith(KCM, picks)
    KCM.Selector.PickBestForCategory = function(refKey) return picks[refKey] end
    return KCM.Categories.Get("HP_AIO")
end

-- ---------------------------------------------------------------------------
-- Characterization: the shipped icon on every write path
-- ---------------------------------------------------------------------------

test("empty macro icon: an empty single macro stores the client's empty icon", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    t.eq(KCM.MacroManager.SetMacro("KCM_FOOD", nil, "FOOD"), "created", "first write creates")
    t.eq(mock.macros["KCM_FOOD"].icon, KCM.EMPTY_ICON, "the client's macro draws the empty icon")
    t.eq(KCM.db.profile.macroState["KCM_FOOD"].lastIcon, KCM.EMPTY_ICON, "and macroState records it")
end)

test("empty macro icon: an active single macro stores the #showtooltip sentinel", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 941001)
    KCM.MacroManager.SetMacro("KCM_FOOD", 941001, "FOOD")
    t.eq(mock.macros["KCM_FOOD"].icon, DYNAMIC_ICON, "134400 lets #showtooltip draw the item")
end)

test("empty macro icon: an empty weapon-enchant and composite macro store the empty icon", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    local wpn = KCM.Categories.Get("WPN_ENCH")
    KCM.MacroManager.SetWeaponEnchantMacro(wpn, nil, nil)
    t.eq(mock.macros[wpn.macroName].icon, KCM.EMPTY_ICON, "no hand has a pick: the empty icon")
    local aio = compositeWith(KCM, {})
    KCM.MacroManager.SetCompositeMacro(aio)
    t.eq(mock.macros[aio.macroName].icon, KCM.EMPTY_ICON, "no step has a pick: the empty icon")
    aio = compositeWith(KCM, { HS = 5512 })
    KCM.MacroManager.SetCompositeMacro(aio)
    t.eq(mock.macros[aio.macroName].icon, DYNAMIC_ICON, "an active composite keeps the sentinel")
end)

test("empty macro icon: an unwritten macro's bar slot falls back to the empty icon", function(t)
    local KCM = h.loader.loadPure()
    t.eq(KCM.MacroDisplay.Texture("KCM_FOOD"), KCM.EMPTY_ICON, "nothing stored, no macro: the empty icon")
end)

-- ---------------------------------------------------------------------------
-- The setting: profile `emptyMacroIcon`, read only by the empty-state icon
-- ---------------------------------------------------------------------------

test("empty macro icon: the profile ships the client's empty icon and a macros-page row", function(t)
    local KCM = h.loader.loadFullAddon()
    t.eq(KCM.dbDefaults.profile.emptyMacroIcon, KCM.EMPTY_ICON, "the shipped default is the client's icon")
    t.eq(KCM.db.profile.emptyMacroIcon, KCM.EMPTY_ICON, "so a profile that never chose reads it")
    local def = KCM.Settings.Helpers.FindSchema("emptyMacroIcon")
    t.truthy(def, "emptyMacroIcon is a schema row")
    t.eq(def and def.type, "number", "a FileDataID")
    t.eq(def and def.panel, "macros", "on the Macros page")
    t.eq(def and def.default, KCM.EMPTY_ICON, "its default is read from KCM.dbDefaults")
end)

test("empty macro icon: a chosen icon reaches every empty-state write and no active one", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    KCM.db.profile.emptyMacroIcon = CHOSEN
    KCM.MacroManager.SetMacro("KCM_FOOD", nil, "FOOD")
    t.eq(mock.macros["KCM_FOOD"].icon, CHOSEN, "an empty single macro draws the chosen icon")
    local aio = compositeWith(KCM, {})
    KCM.MacroManager.SetCompositeMacro(aio)
    t.eq(mock.macros[aio.macroName].icon, CHOSEN, "an empty composite too")
    local wpn = KCM.Categories.Get("WPN_ENCH")
    KCM.MacroManager.SetWeaponEnchantMacro(wpn, nil, nil)
    t.eq(mock.macros[wpn.macroName].icon, CHOSEN, "and an empty weapon-enchant macro")

    ownFood(mock, 941002)
    KCM.MacroManager.SetMacro("KCM_FOOD", 941002, "FOOD")
    t.eq(mock.macros["KCM_FOOD"].icon, DYNAMIC_ICON, "an active macro keeps 134400 for #showtooltip")
    aio = compositeWith(KCM, { HS = 5512 })
    KCM.MacroManager.SetCompositeMacro(aio)
    t.eq(mock.macros[aio.macroName].icon, DYNAMIC_ICON, "and so does an active composite")
end)

test("empty macro icon: changing the setting rewrites an empty macro already written", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    KCM.MacroManager.SetMacro("KCM_FOOD", nil, "FOOD")
    KCM.db.profile.emptyMacroIcon = CHOSEN
    t.eq(KCM.MacroManager.SetMacro("KCM_FOOD", nil, "FOOD"), "edited", "an icon-only change is a rewrite")
    t.eq(mock.macros["KCM_FOOD"].icon, CHOSEN, "and the macro now draws the chosen icon")
end)

test("empty macro icon: a stored value that is not a FileDataID reads as the default", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    for _, bad in ipairs({ "Interface\\Icons\\inv_misc_gear_01", 0, -5, 1.5 }) do
        KCM.db.profile.emptyMacroIcon = bad
        t.eq(KCM.MacroManager.EmptyIcon(), KCM.EMPTY_ICON, tostring(bad) .. " falls back to the client's icon")
    end
    KCM.db.profile.emptyMacroIcon = nil
    KCM.MacroManager.SetMacro("KCM_FOOD", nil, "FOOD")
    t.eq(mock.macros["KCM_FOOD"].icon, KCM.EMPTY_ICON, "a missing key writes the client's icon")
end)

test("empty macro icon: /cm set takes a FileDataID and refuses anything else", function(t)
    local KCM = h.loader.loadFullAddon()
    local reasons = {}
    KCM.Pipeline.RequestRecompute = function(reason) reasons[#reasons + 1] = reason end
    t.truthy(KCM.Schema:Set("emptyMacroIcon", CHOSEN), "a FileDataID is written")
    t.eq(KCM.db.profile.emptyMacroIcon, CHOSEN, "and stored")
    t.truthy(#reasons > 0, "and the macros are recomputed, so the empties are rewritten")
    for _, bad in ipairs({ 1.5, 0, -3, "gear" }) do
        t.falsy(KCM.Schema:Set("emptyMacroIcon", bad), tostring(bad) .. " is refused")
    end
    t.eq(KCM.db.profile.emptyMacroIcon, CHOSEN, "and the stored pick is untouched")
end)

test("empty macro icon: a chosen icon is the bar's fallback for an unwritten macro", function(t)
    local KCM = h.loader.loadPure()
    KCM.db.profile.emptyMacroIcon = CHOSEN
    t.eq(KCM.MacroDisplay.Texture("KCM_FOOD"), CHOSEN, "the slot draws what the macro will store")
end)

-- ---------------------------------------------------------------------------
-- The Macros page row: LibKa0s-Options-1.0's O.IconChooser, FileDataID only
-- ---------------------------------------------------------------------------

-- Render the Macros page on `catKey`'s tab with every AceGUI widget recorded, and answer the
-- chooser's handle (the library hangs it on its row as `__iconChooser`) from the last render,
-- then every handle that render built, and the page ctx. Create is patched on the mock's own
-- AceGUI table, as tests/test_settingsui_category.lua's add-by-ID line does, because the page
-- files captured that table at load. AddChild records each widget's container.
local function renderChooser(KCM, catKey)
    local mock = h.loader.mock
    local made = {}
    local AceGUI = LibStub("AceGUI-3.0")
    AceGUI.Create = function(_, kind)
        local w = mock.makeStub()
        w.label, w.editbox = false, false
        w._kind = kind
        local callbacks = {}
        w.SetCallback = function(self, event, fn) callbacks[event] = fn; return self end
        w._callbacks = callbacks
        w.SetText = function(self, v) self._text = v; return self end
        w.GetText = function(self) return self._text end
        w.SetImage = function(self, v) self._image = v; return self end
        w.AddChild = function(self, child) rawset(child, "_parent", self); return self end
        made[#made + 1] = w
        return w
    end
    local UI = KCM.Settings.Helpers.instance
    KCM.Settings.builders["macros"]({})
    local ctx = UI.__panelFor("macros")
    KCM.Options.SetMacroTab(catKey)
    ctx.panel.IsShown = function() return true end
    local from, bands, header = #made, 0, UI.PageHeader
    local band = {}
    UI.PageHeader = function(c, spec)
        bands = bands + 1
        local frame, group = header(c, spec)
        band.spec, band.group = spec, group
        return frame, group
    end
    KCM.Settings.Helpers.RefreshAllPanels()
    UI.PageHeader = header
    local handles = {}
    for i = from + 1, #made do
        if made[i].__iconChooser then handles[#handles + 1] = made[i].__iconChooser end
    end
    return handles[#handles], handles, ctx, bands, band
end

-- Settings rework 2026-12-09, D-4: one setting for every macro, drawn once in the page band
-- (options-ui-§14) instead of inside every tab's Macro section, where it read as per-category.
--
-- red under: renderCategoryHeader (or the composite or Poison tab) drawing the chooser again.
test("empty macro icon: the chooser is drawn once, in the page band, whichever tab is open", function(t)
    for _, key in ipairs({ "FOOD", "HP_AIO", "POISON" }) do
        -- A fresh load per tab: building the page twice registers two panels, and both render.
        local chooser, all, _, bands, band = renderChooser(h.loader.loadFullAddon(), key)
        t.truthy(bands > 0, key .. ": the page draws its band")
        t.eq(#all, bands, key .. ": one chooser per band drawn, and none inside the tab")
        t.truthy(chooser and band.group, key .. ": the band holds it")
        t.truthy(chooser and chooser.row._parent == band.group,
            key .. ": drawn into the band's group, not the tab's scroll")
        t.truthy(chooser.spec.tooltip:find("Shared by every macro on every tab.", 1, true),
            "and its tooltip says it is shared")
    end
end)

-- OptionsHeader minor 2 (LibKa0s v1.130.0, G-36): the band's AceGUI container is the library's,
-- parented, shown, sized, re-flowed and released by O.PageHeader{ layout }, so the host builds none.
-- red under: the host's own SimpleGroup bridge coming back (a group of its own on the ctx, or a
-- PageHeader call with no layout, whose builder would get no group to draw into).
test("empty macro icon: the band's group is O.PageHeader's own Flow group", function(t)
    local KCM = h.loader.loadFullAddon()
    local chooser, _, ctx, _, band = renderChooser(KCM, "FOOD")
    t.eq(band.spec and band.spec.layout, "Flow", "the band asks the library for a Flow group")
    t.eq(band.group and band.group._kind, "SimpleGroup", "and is handed one")
    t.truthy(chooser and chooser.row._parent == band.group, "the chooser draws into it")
    t.eq(rawget(ctx, "__emptyIconGroup"), nil, "the host holds no group of its own")
    t.eq(ctx.__emptyIconChooser, chooser, "and the page repaints the chooser this render drew")
end)

-- red under: the band drawn after the strip (the strip's reservation would not know its height),
-- or the strip losing its generated order.
test("empty macro icon: the Macros page draws the band, then the strip in macroOrder", function(t)
    local KCM = h.loader.loadFullAddon()
    local UI = KCM.Settings.Helpers.instance
    local calls, strip = {}, nil
    local header, tabStrip = UI.PageHeader, UI.TabStrip
    UI.PageHeader = function(ctx, spec) calls[#calls + 1] = "band"; return header(ctx, spec) end
    UI.TabStrip = function(ctx, spec)
        calls[#calls + 1] = "strip"
        strip = spec
        return tabStrip(ctx, spec)
    end
    renderChooser(KCM, "DRINK")
    UI.PageHeader, UI.TabStrip = header, tabStrip
    t.eqList(calls, { "band", "strip" }, "the band first, then the strip")
    local keys, want = {}, {}
    for i, tab in ipairs(strip and strip.tabs or {}) do keys[i] = tab.key end
    for i, key in ipairs(KCM.Settings.macroOrder) do want[i] = key:upper() end
    t.eqList(keys, want, "one tab per category, in macroOrder")
end)

test("empty macro icon: the band's chooser is FileDataID only, on the default", function(t)
    local KCM = h.loader.loadFullAddon()
    for _, key in ipairs({ "FOOD", "HP_AIO" }) do
        local chooser = renderChooser(KCM, key)
        t.truthy(chooser, key .. ": the band draws the icon chooser")
        t.eq(chooser and chooser.spec.fileIdOnly, true, "FileDataID only: no glyphs, no markers, no color")
        t.falsy(chooser and chooser.swatch, "so no color swatch")
        t.eq(chooser and chooser.texture, KCM.EMPTY_ICON, "the preview draws the client's empty icon")
        t.eq(chooser and chooser.spec.default, KCM.EMPTY_ICON, "which is the row's default")
        t.falsy(chooser and chooser.reason, "and the browser is available")
    end
end)

test("empty macro icon: the browser's pick is written through the schema and Reset puts the default back",
    function(t)
        local KCM = h.loader.loadFullAddon()
        local reasons = {}
        KCM.Pipeline.RequestRecompute = function(reason) reasons[#reasons + 1] = reason end
        local IB = LibStub("LibKa0s-IconBrowser-1.0")
        local req
        IB.Lease = function()
            return { Open = function(_, r) req = r; return true end, StandDown = function() end }
        end
        local chooser = renderChooser(KCM, "FOOD")
        t.truthy(chooser.Open(), "Choose icon... opens the browser")
        t.eq(req and req.icon, KCM.EMPTY_ICON, "on the icon in use now")
        req.onChoose("Interface\\Icons\\inv_misc_gear_01")
        t.eq(KCM.db.profile.emptyMacroIcon, KCM.EMPTY_ICON, "a path is never stored on a FileDataID row")
        req.onChoose(CHOSEN)
        t.eq(KCM.db.profile.emptyMacroIcon, CHOSEN, "a FileDataID pick is stored")
        t.truthy(#reasons > 0, "and the macros are recomputed")
        t.eq(chooser.texture, CHOSEN, "the preview repaints on it")
        t.truthy(chooser.Clear(), "Reset icon acts on a chosen icon")
        t.eq(KCM.db.profile.emptyMacroIcon, KCM.EMPTY_ICON, "and puts the client's icon back")
        t.eq(chooser.texture, KCM.EMPTY_ICON, "which the preview draws")
    end)

-- standalone-windows, *Title text* (WT-CM, 2026-12-18): the browser this row opens takes its title
-- bar from spec.title, and with none the library falls back to the settings parentTitle, the brand.
-- red under: no title, so the empty-macro icon browser read "Ka0s Consumable Master".
test("empty macro icon: the icon browser's title bar reads the bare name, Consumable Master", function(t)
    local KCM = h.loader.loadFullAddon()
    local chooser = renderChooser(KCM, "FOOD")
    t.truthy(chooser, "the band's chooser")
    t.eq(chooser.spec.title, "Consumable Master")
    t.eq(chooser.spec.title, KCM.BRAND_SHORT, "the one plain-name constant")
end)
