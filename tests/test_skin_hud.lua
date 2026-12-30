-- test_skin_hud.lua — the macro bar's HUD style, read from the skin (skinning-§6; CM-03 of the
-- 2026-10-29 skinning rollout).
--
-- What CM-03 owes, and each case below is red under its loss:
--   * three HUD style settings follow the skin while their `<key>FromSkin` companion is on: the
--     bar's (and the flyout panel's) border style from `bar.borderStyle`, the buttons' border
--     style AND thickness from the icon family (`icon.borderStyle`, `icon.borderSize`), the label
--     face from `hud.font`; with the companion off, the player's own pick draws (X4: the colors,
--     sizes, flags and offset are never the skin's);
--   * the count text takes the skin's HUD face and outline at its font object's size (D6), the
--     unlocked wash `menu.hover` (D4) and the flyout arrow `icon.arrow` (D9);
--   * a skin switch repaints a built bar (OnLooksChanged);
--   * the companions are composed rows (the composer's `fromSkin`), default TRUE (X3);
--   * the one-time reset (O2) is a per-profile v4 migration step through Skin.ResetToSkin that
--     turns the three companions on once, writes no sentinel and keeps a later "off".

local h = _G.KCM_TEST
local test = h.test

local OWNER = "ConsumableMaster"
-- Ka0s Default's HUD face (LibKa0s v1.82.0, SkinDefs minor 17, ruling D-02: Prototype for body,
-- titles and HUD, where it was Oxanium SemiBold).
local HUD_FACE = "Ka0s Prototype"

local support = dofile((_G.KCM_TEST_ROOT or ".") .. "/tests/macrobar_support.lua")

local function skinLib() return LibStub("LibKa0s-Skin-1.0", true) end

-- A frame that records every call, as tests/test_macrobar_chrome.lua's recFrame does. `font` is
-- what GetFont answers: the face and the size a font object gave the string.
local function recFrame(name, font)
    local f = { _name = name or "MockFrame", calls = {}, _shown = false }
    local special = {
        GetName        = function() return f._name end,
        GetFrameLevel  = function() return 1 end,
        GetStringWidth = function() return 0 end,
        GetFont        = function() return "Fonts\\ARIALN.TTF", font end,
        IsShown        = function() return f._shown end,
    }
    setmetatable(f, { __index = function(_, key)
        if special[key] then return special[key] end
        return function(_, ...)
            f.calls[#f.calls + 1] = { key, ... }
            if key == "Show" then f._shown = true elseif key == "Hide" then f._shown = false end
            return f
        end
    end })
    return f
end

local function lastCall(f, name)
    for i = #f.calls, 1, -1 do
        if f.calls[i][1] == name then return f.calls[i] end
    end
    return nil
end

local function styleButton()
    local btn = recFrame("KCMMacroBarButton1")
    btn.catKey      = "FOOD"
    btn.border      = recFrame("border")
    btn.icon        = recFrame("icon")
    btn.backdropTex = recFrame("backdropTex")
    btn.count       = recFrame("count", 14)
    btn.label       = recFrame("label")
    return btn
end

-- The bar's stored style as a profile carries it, over the shipped defaults.
local function barCfg(KCM, over)
    local c = {}
    for k, v in pairs(KCM.dbDefaults.profile.macroBar) do c[k] = v end
    c.buttonLabel = true
    for k, v in pairs(over or {}) do c[k] = v end
    return c
end

-- The LibSharedMedia fake knows the client's own media only; the library's registration of its
-- shipped faces is a no-op there, so tests/wow_mock.lua lists the HUD face, the shipped default
-- since FS-CM-FLIP. This puts the skin back after a case.
local function withHudFace(fn)
    local ok, err = pcall(fn)
    local Skin = skinLib()
    if Skin then Skin:SetChoice(OWNER, "ka0s", "ka0s") end
    return ok, err
end

-- ---------------------------------------------------------------------------
-- What the HUD draws
-- ---------------------------------------------------------------------------

-- red under: the button border reading its stored style while the companion is on, the bar's
-- family in place of the icon one, or the thickness left the player's under the icon family.
test("Skin HUD: the buttons' border follows the skin's icon family while its companion is on", function(t)
    local KCM = h.loader.wearKa0s(h.loader.loadFullAddon())
    local BB = KCM.MacroBarButton
    local followed = styleButton()
    BB.ApplyStyle(followed, barCfg(KCM))
    local bd = lastCall(followed.border, "SetBackdrop")
    t.truthy(bd, "the border is drawn")
    t.eq(bd and bd[2].edgeFile, [[Interface\Buttons\WHITE8X8]],
        "Ka0s Default: icon.borderStyle 'Solid', the flat edge")
    t.eq(bd and bd[2].edgeSize, 1, "at icon.borderSize (1 px in every skin since LibKa0s R3-FIX), not the stored 4")
    local col = lastCall(followed.border, "SetBackdropBorderColor")
    t.eq(col and col[2], 0, "the color is icon.border's black, no longer a white of its own (SF1-CM)")

    local own = styleButton()
    BB.ApplyStyle(own, barCfg(KCM, { buttonBorderStyleFromSkin = false }))
    local mine = lastCall(own.border, "SetBackdrop")
    t.eq(mine and mine[2].edgeFile, "border:Blizzard Tooltip", "companion off: the stored style")
    t.eq(mine and mine[2].edgeSize, 4, "and the stored thickness")
end)

-- red under: a skin's "None" drawn as a texture rather than as no edge.
test("Skin HUD: a border style of None hides the button edge", function(t)
    local KCM = h.loader.loadFullAddon()
    local btn = styleButton()
    KCM.MacroBarButton.ApplyStyle(btn, barCfg(KCM, {
        buttonBorderStyleFromSkin = false, buttonBorderStyle = "None",
    }))
    t.falsy(btn.border._shown, "no edge, so the border child is hidden")
    t.falsy(lastCall(btn.border, "SetBackdrop"), "and no backdrop is applied to it")
end)

-- red under: the flyout panel (and so the bar, which shares the reader) drawing its stored edge
-- while the bar's companion is on.
test("Skin HUD: the flyout panel's edge follows the skin's bar border style", function(t)
    local KCM = h.loader.wearKa0s(h.loader.loadFullAddon())
    local flyout = { bg = recFrame("bg") }
    KCM.MacroBarFlyout.ApplyBackdrop(flyout, barCfg(KCM))
    local bd = lastCall(flyout.bg, "SetBackdrop")
    t.eq(bd and bd[2].edgeFile, [[Interface\Buttons\WHITE8X8]], "Ka0s Default: its None gives the one thin solid edge")
    t.eq(bd and bd[2].edgeSize, 1, "one pixel")
    local fill = lastCall(flyout.bg, "SetBackdropColor")
    t.eq(fill and fill[5], 0.85, "the fill is today's pixel, through its owner token")

    KCM.MacroBarFlyout.ApplyBackdrop(flyout, barCfg(KCM, { barBorderStyle = "Blizzard Tooltip" }))
    bd = lastCall(flyout.bg, "SetBackdrop")
    t.eq(bd and bd[2].edgeFile, "border:Blizzard Tooltip", "a stored style draws under a skin's None")
end)

-- red under: the label face read from the stored pick while its companion is on, or the count
-- text left on its font object's face, or its size compounded pass over pass.
test("Skin HUD: the label and count faces are the skin's HUD font", function(t)
    local KCM = h.loader.wearKa0s(h.loader.loadFullAddon())
    local ok, err = withHudFace(function()
        local btn = styleButton()
        KCM.MacroBarButton.ApplyStyle(btn, barCfg(KCM))
        local label = lastCall(btn.label, "SetFont")
        t.eq(label and label[2], "font:" .. HUD_FACE, "Ka0s Default: the label in hud.font")
        t.eq(label and label[4], "OUTLINE", "with the player's flags")
        local count = lastCall(btn.count, "SetFont")
        t.eq(count and count[2], "font:" .. HUD_FACE, "the count in hud.font too")
        t.eq(count and count[3], 14, "at the size its font object gave it")
        t.eq(count and count[4], "OUTLINE", "with hud.outline")
        KCM.MacroBarButton.ApplyStyle(btn, barCfg(KCM))
        t.eq(lastCall(btn.count, "SetFont")[3], 14, "a second pass keeps the size")

        local own = styleButton()
        KCM.MacroBarButton.ApplyStyle(own, barCfg(KCM, { labelFontFromSkin = false,
            labelFont = "Friz Quadrata TT" }))
        t.eq(lastCall(own.label, "SetFont")[2], "font:Friz Quadrata TT",
            "companion off: the stored face")
    end)
    t.truthy(ok, tostring(err))
end)

-- red under: the count or the followed label kept on hud.font while the Scope's Ignore fonts is
-- on. The library's Token answers nil for hud.font then and Resolve the stored value (Skin minor
-- 8), but the count's SetFont is not a recorded paint, so its put-back is this addon's.
test("Skin HUD: Ignore fonts puts the count and label back on their own faces, live", function(t)
    local KCM = h.loader.wearKa0s(h.loader.loadFullAddon())
    local Skin = skinLib()
    local ok, err = withHudFace(function()
        local btn = styleButton()
        local stored = { labelFont = "Friz Quadrata TT" }
        KCM.MacroBarButton.ApplyStyle(btn, barCfg(KCM, stored))
        t.eq(lastCall(btn.count, "SetFont")[2], "font:" .. HUD_FACE, "first the skin's HUD face")
        Skin:SetIgnore(OWNER, nil, true)
        t.eq(select(2, Skin:GetIgnore(OWNER)), true, "the exception is applied")
        local mark = #btn.count.calls
        KCM.MacroBarButton.ApplyStyle(btn, barCfg(KCM, stored))
        local put
        for i = mark + 1, #btn.count.calls do
            local c = btn.count.calls[i]
            if c[1] == "SetFont" or c[1] == "SetFontObject" then put = c end
        end
        t.truthy(put, "the count's face is put back")
        t.truthy(put and put[2] ~= "font:" .. HUD_FACE, "off the skin's HUD face")
        t.eq(put and put[1] == "SetFont" and put[2], "Fonts\\ARIALN.TTF",
            "onto the face its font object gave it")
        t.eq(put and put[1] == "SetFont" and put[3], 14, "at its own size")
        t.eq(lastCall(btn.label, "SetFont")[2], "font:Friz Quadrata TT",
            "the followed label draws the player's stored face")

        local fresh = styleButton()
        KCM.MacroBarButton.ApplyStyle(fresh, barCfg(KCM))
        t.falsy(lastCall(fresh.count, "SetFont"), "a count never skinned is left on its font object")
    end)
    if Skin then Skin:SetIgnore(OWNER, false, false) end
    t.truthy(ok, tostring(err))
    t.falsy(Skin and select(2, Skin:GetIgnore(OWNER)), "the exception put back")
end)

-- red under: the appliers reading the skin once and caching it, so another skin draws Ka0s
-- Default's border.
test("Skin HUD: another skin's icon border reaches the buttons", function(t)
    local KCM = h.loader.loadFullAddon()
    local Skin = skinLib()
    -- Every shipped skin's icon border is Solid 1px since LibKa0s v1.85.0's R3-FIX (WoW Default's
    -- was the Blizzard Tooltip art), so a skin whose icon border is art is the test's own.
    Skin:RegisterSkin({ key = "tooltipedge", tokens = { ["icon.borderStyle"] = "Blizzard Tooltip", ["icon.borderSize"] = 2 } })
    local ok, err = withHudFace(function()
        Skin:SetChoice(OWNER, "ka0s", "tooltipedge")
        local btn = styleButton()
        KCM.MacroBarButton.ApplyStyle(btn, barCfg(KCM))
        local bd = lastCall(btn.border, "SetBackdrop")
        local style, size = KCM.Skin.Token("icon.borderStyle"), KCM.Skin.Token("icon.borderSize")
        t.eq(style, "Blizzard Tooltip", "that skin's icon border is the tooltip edge")
        t.eq(bd and bd[2].edgeFile, "border:" .. style, "and the button draws it")
        t.eq(bd and bd[2].edgeSize, size, "at that skin's thickness")
    end)
    t.truthy(ok, tostring(err))
end)

-- red under: the arrow left untinted, or tinted from a literal.
h.retailTest("Skin HUD: the flyout arrow takes icon.arrow", function(t)
    local KCM = h.loader.wearKa0s(h.loader.loadFullAddon())
    local mock = h.loader.mock
    local seed = KCM.SEED.HP_POT
    mock.setItem(seed[1], { name = "Pot", subType = "Potions" })
    mock.setBag(seed[1], 3)
    local button = recFrame("KCMMacroBarButton1")
    button.catKey = "HP_POT"
    local flyout = recFrame("KCMMacroBarFlyout1")
    flyout.bg, flyout.entries = recFrame("bg"), {}
    flyout.GetAttribute, flyout.SetAttribute = function() return 0 end, function() end
    local ind = recFrame("KCMMacroBarFlyout1Indicator")
    ind.shade, ind.arrow = recFrame("shade"), recFrame("arrow")
    ind.SetAttribute = function() end
    button.flyout, button.indicator = flyout, ind
    KCM.MacroBarFlyout.Apply(button, support.fcfg{ flyout = true })
    local tint = lastCall(ind.arrow, "SetVertexColor")
    t.truthy(tint, "the arrow is tinted")
    t.eq(tint and tint[2], 1, "Ka0s Default: icon.arrow's gold, red")
    t.eq(tint and tint[3], 0.82, "green")
    t.eq(tint and tint[4], 0, "blue")
end)

-- red under: the wash typed again, or painted once at build so a skin switch leaves it stale;
-- or a built bar not re-applied on a skin change.
test("Skin HUD: the unlocked wash is menu.hover and a skin switch repaints the bar", function(t)
    local KCM = h.loader.wearKa0s(h.loader.loadFullAddon())
    local Skin = skinLib()
    local _, bar = support.buildBar(KCM)
    local wash = bar.moveHint.tex
    local painted = {}
    wash.SetColorTexture = function(_, ...) painted[#painted + 1] = { ... } end
    local backdrops = 0
    bar.SetBackdrop = function() backdrops = backdrops + 1 end
    KCM.MacroBar.ApplyLock()
    local c = painted[#painted]
    t.eq(c and c[1], 1, "Ka0s Default: the gold wash")
    t.eq(c and c[2], 0.82, "green")
    t.eq(c and c[4], 0.15, "at 0.15, today's pixel exactly")

    local before = #painted
    Skin:SetChoice(OWNER, "ka0s", "obsidian")
    t.truthy(#painted > before, "the skin switch repainted the wash")
    t.truthy(backdrops > 0, "and re-applied the bar's backdrop")
    local want = { KCM.Skin.Color("menu.hover") }
    c = painted[#painted]
    t.eq(c and c[4], want[4], "in Obsidian's own hover wash")
    Skin:SetChoice(OWNER, "ka0s", "ka0s")
end)

-- ---------------------------------------------------------------------------
-- The rows
-- ---------------------------------------------------------------------------

-- red under: a companion with no row (so no `/cm set` and no checkbox to turn it off), a
-- default of false (a new profile back on the pre-skin look, X3), or a picker it does not govern.
test("Skin HUD: the three companions are composed rows, on by default, governing their pickers", function(t)
    local KCM = h.loader.loadFullAddon()
    local H = KCM.Settings.Helpers
    for _, pair in ipairs({
        { "macroBar.buttonBorderStyleFromSkin", "macroBar.buttonBorderStyle" },
        { "macroBar.buttonBorderStyleFromSkin", "macroBar.buttonBorderSize" },
        { "macroBar.labelFontFromSkin", "macroBar.labelFont" },
    }) do
        local companion, picker = H.FindSchema(pair[1]), H.FindSchema(pair[2])
        t.truthy(companion, pair[1] .. " is a schema row")
        t.eq(companion and companion.type, "bool", pair[1] .. " is a bool")
        t.eq(companion and companion.default, true, pair[1] .. " defaults on (X3)")
        -- A settings path, or a predicate where the row's own switch grays it as well.
        local cond, key = picker.disabledIf, pair[1]:match("([^.]+)$")
        local function gray()
            if type(cond) == "function" then return cond(picker) and true or false end
            return H.Get(cond) == true
        end
        t.truthy(gray(), pair[2] .. " is governed by it")
        KCM.db.profile.macroBar[key] = false
        t.falsy(gray(), pair[2] .. " is live without it")
        KCM.db.profile.macroBar[key] = true
    end
    t.truthy(KCM.Schema:Set("macroBar.labelFontFromSkin", false), "a bare /cm set is accepted")
    t.eq(KCM.db.profile.macroBar.labelFontFromSkin, false, "and stored")
end)

-- ---------------------------------------------------------------------------
-- The one-time reset (O2): the v4 migration step
-- ---------------------------------------------------------------------------

local COMPANIONS = { "barBorderStyleFromSkin", "buttonBorderStyleFromSkin", "labelFontFromSkin" }

-- red under: the step missing, gated on anything but the profile's stamp, or listing a key that
-- is not a border style or a face.
test("Skin HUD: the v4 step puts the HUD style back on the skin and keeps the picks", function(t)
    local KCM = h.loader.loadFullAddon()
    local p = KCM.db.profile
    p.schemaVersion = 3
    for _, k in ipairs(COMPANIONS) do p.macroBar[k] = false end
    p.macroBar.barBorderStyle, p.macroBar.labelFont = "Blizzard Dialog", "JetBrains Mono"
    p.macroBar.labelShadow, p.macroBar.barBorderSize = false, 7
    KCM.Database.RunMigrations()
    for _, k in ipairs(COMPANIONS) do t.eq(p.macroBar[k], true, k .. " is on after the reset") end
    t.eq(p.macroBar.barBorderStyle, "Blizzard Dialog", "the stored pick is kept, not overwritten")
    t.eq(p.macroBar.labelFont, "JetBrains Mono", "the stored face too")
    t.eq(p.macroBar.labelShadow, false, "a bool style key is not switched on")
    t.eq(p.macroBar.barBorderSize, 7, "a size is not reset")
    t.eq(p.schemaVersion, KCM.Database.CURRENT_SCHEMA, "the profile is stamped v4, and walked on to current")
end)

-- red under: the step running again on a profile already at v4, stomping a deliberate "off".
test("Skin HUD: the reset runs once, and a later pick is kept", function(t)
    local KCM = h.loader.loadFullAddon()
    local p = KCM.db.profile
    p.schemaVersion = 3
    KCM.Database.RunMigrations()
    t.eq(p.schemaVersion, KCM.Database.CURRENT_SCHEMA, "walked to v4 and on")
    p.macroBar.labelFontFromSkin = false
    p.macroBar.barBorderStyleFromSkin = false
    KCM.Database.RunMigrations()
    KCM.Database.RunMigrations()
    t.eq(p.macroBar.labelFontFromSkin, false, "the player's later 'off' survives every login")
    t.eq(p.macroBar.barBorderStyleFromSkin, false, "on every companion")
end)

-- red under: ResetToSkin handed a key whose companion it cannot see, so the FROM_SKIN sentinel
-- lands in an LSM key no picker can show.
test("Skin HUD: the reset writes no sentinel into a raw profile", function(t)
    local KCM = h.loader.loadPure()
    local raw = { macroBar = { barBorderStyle = "Blizzard Tooltip", buttonBorderStyle = "None",
                               labelFont = "Friz Quadrata TT" } }
    t.eq(KCM.Database.MigrateHudSkinV4(raw), true, "the step reports done")
    t.eq(raw.macroBar.barBorderStyle, "Blizzard Tooltip", "the style key keeps its pick")
    t.eq(raw.macroBar.buttonBorderStyle, "None", "on every key")
    t.eq(raw.macroBar.labelFont, "Friz Quadrata TT", "the face too")
    for _, k in ipairs(COMPANIONS) do t.eq(raw.macroBar[k], true, k .. " is on") end
    t.eq(KCM.Database.MigrateHudSkinV4({}), false, "a profile with no bar table is left alone")
end)

-- red under: the degraded arm (no library, so no ResetToSkin) raising or skipping the reset.
test("Skin HUD: the reset runs without the library too", function(t)
    local KCM = h.loader.loadPureDegraded()
    local raw = { macroBar = { labelFont = "Friz Quadrata TT" } }
    t.eq(KCM.Database.MigrateHudSkinV4(raw), true, "the step reports done")
    for _, k in ipairs(COMPANIONS) do t.eq(raw.macroBar[k], true, k .. " is on") end
    t.eq(raw.macroBar.labelFont, "Friz Quadrata TT", "and the pick is kept")
end)

-- red under: the degraded facade's Resolve answering nil for a followed style, so a no-library
-- install draws the bar with no border at all.
test("Skin HUD: without the library the bar draws the player's stored style", function(t)
    local full = h.loader.loadFullAddon(true)
    t.eq(full.Skin.Resolve("icon.borderStyle", "Blizzard Tooltip", true), nil,
        "the degraded facade carries no HUD strings")
    t.eq(full.MacroBarButton.Follow("icon.borderStyle", "Blizzard Tooltip", true), "Blizzard Tooltip",
        "so BB.Follow falls back on the stored pick")
    t.eq(full.MacroBarButton.Follow("hud.font", full.Skin.FROM_SKIN, false), nil,
        "and a stored sentinel with no token answers nil, the reader's own default")
end)

-- ---------------------------------------------------------------------------
-- The font settings (LibKa0s v1.82.0; CM-01 of Ka0sAddonsCommonTasks
-- docs/2026-10-30-SKIN_FONTS_AND_FEEDBACK, rulings D-07 and D-09, Addendum 01)
-- ---------------------------------------------------------------------------
--
-- The label's font block is the minimum set D-07 asks of every font setting (face with Use the
-- skin's font, size, color with Use class color, flags, shadow), its flags led by From skin
-- ("@skin", the default), drawn through S.FontFlags, so they follow the Skin tab's Font outline;
-- a picked flag wins. A stored "OUTLINE", the old default, moves to From skin once per profile
-- (the v5 step); a flag the player changed stays. Every HUD string in the skin's face draws at
-- S.HudFontSize(stored, fromSkin): scaled by the skin's HUD size while it uses the skin's face,
-- as stored otherwise and under Ignore fonts, and the stored value is never rewritten.

local FROM_SKIN = "@skin"

-- Like withHudFace, for any set of faces (Obsidian draws Ka0s Expressway).
local function withFaces(names, fn)
    local LSM = LibStub("LibSharedMedia-3.0")
    local fonts = LSM.media.font
    for _, n in ipairs(names) do fonts[#fonts + 1] = n end
    local ok, err = pcall(fn)
    for _, n in ipairs(names) do
        for i = #fonts, 1, -1 do if fonts[i] == n then table.remove(fonts, i); break end end
    end
    local Skin = skinLib()
    if Skin then
        Skin:SetChoice(OWNER, "ka0s", "ka0s")
        Skin:SetOutline(OWNER, "all")
        Skin:SetIgnore(OWNER, nil, false)
    end
    return ok, err
end

-- red under: a flags row without From skin, or a default other than it.
test("Skin fonts: the label's flags lead with From skin, the default, beside the whole font set", function(t)
    local KCM = h.loader.loadFullAddon()
    local H = KCM.Settings.Helpers
    t.eq(KCM.dbDefaults.profile.macroBar.labelFlags, FROM_SKIN, "the shipped default is From skin")
    local row = H.FindSchema("macroBar.labelFlags")
    t.truthy(row, "the flags row")
    t.eq(row and row.default, FROM_SKIN, "the row's default too")
    t.truthy(row and type(row.values) == "table" and row.values[FROM_SKIN], "From skin is a value")
    t.eq(row and row.sorting and row.sorting[1], FROM_SKIN, "and leads the list")
    for _, path in ipairs({ "macroBar.labelFont", "macroBar.labelFontFromSkin", "macroBar.labelScale",
                            "macroBar.labelColor", "macroBar.useClassColorLabel", "macroBar.labelShadow" }) do
        t.truthy(H.FindSchema(path), path .. " is in the block (D-07's minimum set)")
    end
end)

-- red under: the label drawing the stored "@skin" string as its flags, or ignoring the Font outline.
test("Skin fonts: From skin flags follow the Font outline, and a picked flag wins", function(t)
    local KCM = h.loader.wearKa0s(h.loader.loadFullAddon())
    local Skin = skinLib()
    local ok, err = withFaces({ HUD_FACE }, function()
        local btn = styleButton()
        KCM.MacroBarButton.ApplyStyle(btn, barCfg(KCM, { labelFlags = FROM_SKIN }))
        t.eq(lastCall(btn.label, "SetFont")[4], "OUTLINE", "All text: outlined")
        Skin:SetOutline(OWNER, "hud")
        KCM.MacroBarButton.ApplyStyle(btn, barCfg(KCM, { labelFlags = FROM_SKIN }))
        t.eq(lastCall(btn.label, "SetFont")[4], "OUTLINE", "HUD text only: the bar is HUD text")
        Skin:SetOutline(OWNER, "off")
        KCM.MacroBarButton.ApplyStyle(btn, barCfg(KCM, { labelFlags = FROM_SKIN }))
        t.eq(lastCall(btn.label, "SetFont")[4], "", "Off: no outline")
        t.eq(lastCall(btn.count, "SetFont")[4], "", "on the count too")
        KCM.MacroBarButton.ApplyStyle(btn, barCfg(KCM, { labelFlags = "THICKOUTLINE" }))
        t.eq(lastCall(btn.label, "SetFont")[4], "THICKOUTLINE", "a picked flag wins over Off")
        KCM.MacroBarButton.ApplyStyle(btn, barCfg(KCM, { labelFlags = "" }))
        t.eq(lastCall(btn.label, "SetFont")[4], "", "and None is a pick, not From skin")
    end)
    t.truthy(ok, tostring(err))
end)

-- red under: no v5 step, a step that moves a flag the player changed, or one that runs twice.
test("Skin fonts: the v5 step moves the old default flag to From skin once, and keeps a pick", function(t)
    local KCM = h.loader.loadFullAddon()
    local p = KCM.db.profile
    p.schemaVersion = 4
    p.skin.fullSkinReset = true    -- this case is about v5, and v6 moves any flag once
    p.macroBar.labelFlags = "OUTLINE"
    KCM.Database.RunMigrations()
    t.eq(p.macroBar.labelFlags, FROM_SKIN, "the old default moved to From skin")
    t.eq(p.schemaVersion, KCM.Database.CURRENT_SCHEMA, "the profile is stamped and walked on")
    p.macroBar.labelFlags = "OUTLINE"
    KCM.Database.RunMigrations()
    t.eq(p.macroBar.labelFlags, "OUTLINE", "a later pick of Outline survives every login")

    for _, pick in ipairs({ "", "THICKOUTLINE", "MONOCHROME", "OUTLINE, MONOCHROME" }) do
        local raw = { macroBar = { labelFlags = pick } }
        t.eq(KCM.Database.MigrateLabelFlagsV5(raw), true, "the step reports done")
        t.eq(raw.macroBar.labelFlags, pick, "a changed flag stays: '" .. pick .. "'")
    end
    t.eq(KCM.Database.MigrateLabelFlagsV5({}), false, "a profile with no bar table is left alone")
end)

-- red under: a profile switched to for the first time keeping the old default (the step gated on
-- the account stamp).
test("Skin fonts: the v5 step runs per profile, on a profile switched to later", function(t)
    local KCM = h.loader.loadFullAddon()
    KCM.db:SetProfile("Alt")
    local alt = KCM.db.profile
    alt.schemaVersion = 4
    alt.macroBar.labelFlags = "OUTLINE"
    KCM.db:SetProfile("Default")
    KCM.db:SetProfile("Alt")
    t.eq(KCM.db.profile.macroBar.labelFlags, FROM_SKIN, "migrated on arrival")
end)

-- red under: the label or count drawn at the stored size in a skin whose HUD face is wider or
-- narrower, the scale applied with Use the skin's font off or under Ignore fonts, or the stored
-- size rewritten.
test("Skin fonts: HUD text in the skin's face draws at S.HudFontSize, the stored size untouched", function(t)
    local KCM = h.loader.loadFullAddon()
    local Skin = skinLib()
    local BL = KCM.MacroBarLayout
    local ok, err = withFaces({ HUD_FACE, "Ka0s Expressway" }, function()
        Skin:SetChoice(OWNER, "ka0s", "obsidian")
        local cfg = barCfg(KCM)
        local pts = BL.LabelFontSize(cfg.buttonSize, cfg.labelScale)
        local want = KCM.Skin.HudFontSize(pts, true)
        t.truthy(want ~= pts, "Obsidian's HUD size differs from Ka0s Default's (" .. tostring(want) .. ")")
        local btn = styleButton()
        KCM.MacroBarButton.ApplyStyle(btn, cfg)
        t.eq(lastCall(btn.label, "SetFont")[3], want, "the followed label is scaled")
        t.eq(lastCall(btn.count, "SetFont")[3], KCM.Skin.HudFontSize(14, true), "the count too")
        KCM.MacroBarButton.ApplyStyle(btn, cfg)
        t.eq(lastCall(btn.count, "SetFont")[3], KCM.Skin.HudFontSize(14, true), "and never compounded")
        t.eq(cfg.labelScale, 25, "the stored size is never rewritten")
        t.eq(KCM.db.profile.macroBar.labelScale, 25, "nor the profile's")

        local own = styleButton()
        KCM.MacroBarButton.ApplyStyle(own, barCfg(KCM, { labelFontFromSkin = false }))
        t.eq(lastCall(own.label, "SetFont")[3], pts, "its own face: as stored")

        Skin:SetIgnore(OWNER, nil, true)
        local ign = styleButton()
        KCM.MacroBarButton.ApplyStyle(ign, barCfg(KCM))
        t.eq(lastCall(ign.label, "SetFont")[3], pts, "Ignore fonts: as stored")
    end)
    t.truthy(ok, tostring(err))
end)

-- red under: a degraded facade whose FontFlags or HudFontSize answers nil (SetFont would draw no
-- flags, or refuse the height).
test("Skin fonts: without the library the label draws its stored size and an outline", function(t)
    local KCM = h.loader.loadFullAddon(true)
    t.eq(KCM.Skin.FontFlags(FROM_SKIN), "OUTLINE", "From skin reads as Outline")
    t.eq(KCM.Skin.FontFlags(""), "", "a pick as stored")
    t.eq(KCM.Skin.HudFontSize(9, true), 9, "a size as stored")
    t.eq(KCM.Skin.HudFontSize(nil), 12, "and never nil")
    local btn = styleButton()
    KCM.MacroBarButton.ApplyStyle(btn, barCfg(KCM, { labelFlags = FROM_SKIN }))
    local label = lastCall(btn.label, "SetFont")
    t.eq(label and label[4], "OUTLINE", "the label is outlined")
end)
