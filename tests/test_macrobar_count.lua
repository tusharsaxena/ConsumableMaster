-- tests/test_macrobar_count.lua — the bar's stack count and its empty buttons as the Macro Bar page
-- sets them (settings review 2026-12-30, D-1 and D-2): the count's size, anchor point and offsets on
-- a bar button and on a flyout entry, and the opacity of a button whose macro has nothing to use.
--
-- The drawing code is asked, never the schema that declares the rows: a setting declared and not
-- honored is worse than one that is absent.

local h = _G.KCM_TEST
local test = h.test
local support = dofile((_G.KCM_TEST_ROOT or ".") .. "/tests/macrobar_support.lua")

-- A frame that records every call, with a readable font: the kit's stub answers each method with
-- itself, so it cannot say which setter ran with which arguments.
local function recFrame(name)
    local f = { calls = {}, _shown = false, _attrs = {} }
    local special = {
        GetName        = function() return name or "MockFrame" end,
        GetFrameLevel  = function() return 1 end,
        GetStringWidth = function() return 0 end,
        GetFont        = function() return "Fonts\\ARIALN.TTF", 14, "OUTLINE" end,
        IsShown        = function() return f._shown end,
        SetAttribute   = function(_, k, v) f._attrs[k] = v end,
        GetAttribute   = function(_, k) return f._attrs[k] end,
    }
    return setmetatable(f, { __index = function(_, key)
        if special[key] then return special[key] end
        return function(_, ...)
            f.calls[#f.calls + 1] = { key, ... }
            if key == "Show" then f._shown = true elseif key == "Hide" then f._shown = false end
            return f
        end
    end })
end

local function lastCall(f, name)
    for i = #f.calls, 1, -1 do
        if f.calls[i][1] == name then return f.calls[i] end
    end
    return nil
end

local function slot(catKey)
    local btn = recFrame("KCMMacroBarButton1")
    btn.catKey = catKey or "FOOD"
    for _, part in ipairs({ "border", "icon", "backdropTex", "count", "label", "cooldown" }) do
        btn[part] = recFrame(part)
    end
    return btn
end

-- The shipped bar settings, with `over` on top.
local function barCfg(KCM, over)
    local c = {}
    for k, v in pairs(KCM.dbDefaults.profile.macroBar) do c[k] = v end
    for k, v in pairs(over or {}) do c[k] = v end
    return c
end

-- A bar button with a one-entry flyout under it, holding one item the player carries. Answers the
-- entry, bound with `over`.
local function boundEntry(KCM, over)
    local mock = h.loader.mock
    local id = KCM.SEED.HP_POT[1]
    mock.setItem(id, { name = "Pot", subType = "Potions" })
    mock.setBag(id, 3)
    local button = slot("HP_POT")
    local flyout = recFrame("KCMMacroBarFlyout1")
    flyout.bg, flyout.entries = recFrame("bg"), { slot("HP_POT") }
    local ind = recFrame("Indicator")
    ind.shade, ind.arrow = recFrame("shade"), recFrame("arrow")
    button.flyout, button.indicator = flyout, ind
    KCM.MacroBarFlyout.Apply(button, barCfg(KCM, over))
    return flyout.entries[1]
end

-- ---------------------------------------------------------------------------
-- D-1: the stack count
-- ---------------------------------------------------------------------------

-- red under: a default that moves the count off today's corner, or a size of 0 that is not the
-- game's own.
h.retailTest("macrobar count: the defaults draw today's count, on a button and on a flyout entry", function(t)
    local KCM = h.loader.wearKa0s(h.loader.loadFullAddon())
    local btn = slot()
    KCM.MacroBarButton.ApplyStyle(btn, barCfg(KCM))
    local entry = boundEntry(KCM)
    for name, f in pairs({ button = btn, entry = entry }) do
        local p = lastCall(f.count, "SetPoint")
        t.eqList({ p[2], p[4], p[5], p[6] }, { "BOTTOMRIGHT", "BOTTOMRIGHT", -2, 2 }, name .. ": today's anchor")
        t.eq(p[3], f, name .. ": pinned to its own icon button")
        t.eq(lastCall(f.count, "SetJustifyH")[2], "RIGHT", name .. ": right-aligned")
        local size = KCM.Skin.HudFontSize(14, true)
        local font = lastCall(f.count, "SetFont")
        t.eq(font and font[3], size, name .. ": the game's size, as the skin scales it")
    end
end)

-- red under: a flyout entry left on the corner while the bar's own buttons follow.
h.retailTest("macrobar count: size, anchor point and offsets reach the button and the flyout entry", function(t)
    local KCM = h.loader.wearKa0s(h.loader.loadFullAddon())
    local over = { countSize = 20, countPoint = "TOP_LEFT", countOffsetX = 3, countOffsetY = -5 }
    local btn = slot()
    KCM.MacroBarButton.ApplyStyle(btn, barCfg(KCM, over))
    local entry = boundEntry(KCM, over)
    for name, f in pairs({ button = btn, entry = entry }) do
        local p = lastCall(f.count, "SetPoint")
        t.eqList({ p[2], p[4], p[5], p[6] }, { "TOPLEFT", "TOPLEFT", 3, -5 }, name .. ": the picked place")
        t.eq(lastCall(f.count, "SetJustifyH")[2], "LEFT", name .. ": aligned to that side")
        t.eq(lastCall(f.count, "SetFont")[3], 20, name .. ": the picked height, in pixels")
    end
end)

-- red under: a picked size read only while the skin names a face, or 0 leaving the last size on.
test("macrobar count: a picked size draws with the skin's font ignored, and 0 puts the game's back", function(t)
    local KCM = h.loader.wearKa0s(h.loader.loadFullAddon())
    local S = KCM.Skin
    local token = S.Token
    S.Token = function(key) if key == "hud.font" then return nil end return token(key) end
    local ok, err = pcall(function()
        local btn = slot()
        KCM.MacroBarButton.ApplyStyle(btn, barCfg(KCM, { countSize = 24 }))
        t.eq(lastCall(btn.count, "SetFont")[3], 24, "24 px in the count's own face")
        KCM.MacroBarButton.ApplyStyle(btn, barCfg(KCM, { countSize = 0 }))
        t.eq(lastCall(btn.count, "SetFont")[3], 14, "0 is the game's own size again")
    end)
    S.Token = token
    t.truthy(ok, tostring(err))
end)

-- red under: the picked size dropped when the skin names a face no addon registered.
test("macrobar count: a picked size draws when the skin's font cannot be found", function(t)
    local KCM = h.loader.wearKa0s(h.loader.loadFullAddon())
    local BB = KCM.MacroBarButton
    local fontFile = BB.FontFile
    BB.FontFile = function(name, current) if current == nil then return nil end return fontFile(name, current) end
    local btn = slot()
    local ok, err = pcall(BB.ApplyStyle, btn, barCfg(KCM, { countSize = 24 }))
    BB.FontFile = fontFile
    t.truthy(ok, tostring(err))
    local font = lastCall(btn.count, "SetFont")
    t.eq(font and font[3], 24, "24 px in the count's own face")
end)

-- red under: 1 to 7 drawn as typed, which is unreadable.
test("macrobar count: a size below 8 draws at 8, and the stored value stands", function(t)
    local KCM = h.loader.wearKa0s(h.loader.loadFullAddon())
    for _, case in ipairs({ { 1, 8 }, { 7, 8 }, { 8, 8 }, { 32, 32 } }) do
        local btn, cfg = slot(), barCfg(KCM, { countSize = case[1] })
        KCM.MacroBarButton.ApplyStyle(btn, cfg)
        t.eq(lastCall(btn.count, "SetFont")[3], case[2], case[1] .. " draws at " .. case[2])
        t.eq(cfg.countSize, case[1], "nothing is written back")
    end
end)

test("macrobar count: every anchor point resolves, and an unknown one is the shipped corner", function(t)
    local KCM = h.loader.loadPure()
    local BL = KCM.MacroBarLayout
    for _, pos in ipairs(BL.LABEL_POINTS) do
        local point, relPoint, x, y, justify = BL.CountAnchor({ countPoint = pos })
        t.eq(point, relPoint, pos .. " pins a corner to the same corner")
        t.eqList({ x, y }, { -2, 2 }, pos .. " with the shipped offsets")
        t.truthy(justify, pos .. " aligns")
    end
    t.eqList({ BL.CountAnchor({ countPoint = "SIDEWAYS" }) }, { "BOTTOMRIGHT", "BOTTOMRIGHT", -2, 2, "RIGHT" },
        "an unknown point")
    t.eqList({ BL.CountAnchor(nil) }, { "BOTTOMRIGHT", "BOTTOMRIGHT", -2, 2, "RIGHT" }, "and no settings at all")
end)

-- red under: a row with no range, which `/cm set` would store as typed.
test("macrobar count: /cm set keeps the four settings inside their bounds", function(t)
    local KCM = h.loader.wearKa0s(h.loader.loadFullAddon())
    local bar = KCM.db.profile.macroBar
    for _, case in ipairs({
        { "countSize", 99, 32 }, { "countSize", -4, 0 },
        { "countOffsetX", 50, 20 }, { "countOffsetX", -50, -20 },
        { "countOffsetY", 50, 20 }, { "countOffsetY", -50, -20 },
    }) do
        KCM:OnSlashCommand(("set macroBar.%s %d"):format(case[1], case[2]))
        t.eq(bar[case[1]], case[3], case[1] .. " " .. case[2])
    end
    KCM:OnSlashCommand("set macroBar.countPoint TOP_LEFT")
    t.eq(bar.countPoint, "TOP_LEFT", "a named point is stored")
    KCM:OnSlashCommand("set macroBar.countPoint SIDEWAYS")
    t.eq(bar.countPoint, "TOP_LEFT", "an unknown one is refused")
end)

-- ---------------------------------------------------------------------------
-- D-2: a button whose macro has nothing to use
-- ---------------------------------------------------------------------------

local function iconAlpha(btn)
    local c = lastCall(btn.icon, "SetAlpha")
    return c and c[2] or 1
end

-- red under: a fade reaching a full button, one that stays after the item is back, or one that
-- touches the secure button itself, which combat forbids.
test("macrobar empty button: the icon fades while the macro has no pick, and comes back with one", function(t)
    local KCM = h.loader.loadFullAddon()
    local mock = h.loader.mock
    mock.setItem(1234, { name = "Bread", subType = "Food & Drink" })
    mock.setBag(1234, 7)
    local state = KCM.db.profile.macroState
    KCM.db.profile.macroBar.emptyAlpha = 0.4
    state.KCM_FOOD, state.KCM_DRINK = nil, { lastItemID = 1234 }
    local empty, full = slot("FOOD"), slot("DRINK")
    KCM.MacroBarButton.RefreshIcon(empty)
    KCM.MacroBarButton.RefreshIcon(full)
    t.eq(iconAlpha(empty), 0.4, "nothing to eat: the icon draws at 40%")
    t.eq(iconAlpha(full), 1, "a button with a pick is never faded")
    t.eq(lastCall(empty, "SetAlpha"), nil, "the secure button's own opacity is not touched")
    state.KCM_FOOD = { lastItemID = 1234 }
    KCM.MacroBarButton.RefreshIcon(empty)
    t.eq(iconAlpha(empty), 1, "food in the bags again: full opacity")
end)

test("macrobar empty button: at 100%, the default, no icon's opacity is ever set", function(t)
    local KCM = h.loader.loadFullAddon()
    t.eq(KCM.db.profile.macroBar.emptyAlpha, 1, "the shipped default")
    KCM.db.profile.macroState.KCM_FOOD = nil
    local btn = slot("FOOD")
    KCM.MacroBarButton.RefreshIcon(btn)
    t.eq(lastCall(btn.icon, "SetAlpha"), nil, "today's drawing, call for call")
end)

-- red under: an AIO macro read by its own pick, which it never stores, so it would always look empty.
test("macrobar empty button: an AIO macro is empty when the current half has nothing", function(t)
    local KCM = h.loader.loadFullAddon()
    local MD = KCM.MacroDisplay
    local state = KCM.db.profile.macroState
    for name in pairs(state) do state[name] = nil end
    t.truthy(MD.IsEmpty("KCM_HP_AIO", false), "no health item at all")
    t.truthy(MD.IsEmpty("KCM_HP_AIO", true), "in combat too")
    h.loader.mock.setItem(5512, { name = "Healthstone", subType = "Potions" })
    state.KCM_HS = { lastItemID = 5512 }
    t.falsy(MD.IsEmpty("KCM_HP_AIO", true), "a Healthstone fills the in-combat half")
    t.truthy(MD.IsEmpty("KCM_HP_AIO", false), "and not the out-of-combat one")
    t.falsy(MD.IsEmpty("KCM_HS"), "the plain macro reads its own pick")
end)

-- The unlocked bar is this addon's test mode, so the setting has to reach the buttons of a BUILT bar:
-- every case above draws a slot by hand, and the one below replaces MB.RefreshEmpty.
-- red under: MB.RefreshEmpty walking no button or dropping the side it is told, a slider move that
-- repaints no button, or an unlock that puts a faded icon back. docs/test-sim/2026-12-31 TS-1.
test("macrobar empty button: the unlocked bar draws the setting, and a fight's edges move an AIO button", function(t)
    local KCM = h.loader.loadFullAddon()
    local BB, buttons = KCM.MacroBarButton, {}
    local create = BB.Create
    BB.Create = function(parent, catKey, index)
        local btn = create(parent, catKey, index)
        -- The mock's CreateTexture answers the frame itself; an icon of its own tells the two apart.
        btn.icon = recFrame("icon")
        buttons[catKey] = btn
        return btn
    end
    KCM.MacroBar.SetLocked(true)
    local seen = support.buildBar(KCM)
    BB.Create = create

    h.loader.mock.setItem(5512, { name = "Healthstone", subType = "Potions" })
    local state = KCM.db.profile.macroState
    for name in pairs(state) do state[name] = nil end
    state.KCM_HS = { lastItemID = 5512 }
    KCM.db.profile.visibility = "never"
    KCM.MacroBar.Update()
    t.eq(seen.barVisible, false, "locked under General Never: off screen")

    KCM.Schema:Set("macroBar.emptyAlpha", 0.4)
    KCM.MacroBar.SetLocked(false)
    t.eq(seen.barVisible, true, "unlocked: on screen, to be judged")
    t.eq(iconAlpha(buttons.FOOD), 0.4, "nothing to eat: faded on the unlocked bar")
    t.eq(iconAlpha(buttons.HS), 1, "a slot with a pick is not")
    t.eq(iconAlpha(buttons.HP_AIO), 0.4, "AIO Health has nothing out of combat")

    KCM:OnRegenDisabled("PLAYER_REGEN_DISABLED")
    t.eq(iconAlpha(buttons.HP_AIO), 1, "in a fight the Healthstone fills it")
    t.eq(iconAlpha(buttons.FOOD), 0.4, "and an empty slot stays faded")
    KCM.MacroBar.RefreshEmpty(false)
    t.eq(iconAlpha(buttons.HP_AIO), 0.4, "after it, faded again")
end)

-- red under: no repaint at the edge, which leaves an AIO button showing the other half's answer
-- until the next bag change.
test("macrobar empty button: entering and leaving combat asks again", function(t)
    local KCM = h.loader.loadFullAddon()
    local asked = {}
    KCM.MacroBar.RefreshEmpty = function(inCombat) asked[#asked + 1] = tostring(inCombat) end
    KCM:OnRegenDisabled("PLAYER_REGEN_DISABLED")
    t.eqList(asked, { "true" }, "entering combat: lockdown is not up yet, so the handler says so")
    KCM.After = function(_, fn) fn() end
    KCM:OnRegenEnabled("PLAYER_REGEN_ENABLED")
    t.eqList(asked, { "true", "false" }, "and leaving it")
end)

test("macrobar empty button: /cm set keeps the opacity between 10% and 100%", function(t)
    local KCM = h.loader.loadFullAddon()
    KCM:OnSlashCommand("set macroBar.emptyAlpha 0")
    t.eq(KCM.db.profile.macroBar.emptyAlpha, 0.1, "never invisible: an empty button can still be clicked")
    KCM:OnSlashCommand("set macroBar.emptyAlpha 3")
    t.eq(KCM.db.profile.macroBar.emptyAlpha, 1, "nor over full")
end)
