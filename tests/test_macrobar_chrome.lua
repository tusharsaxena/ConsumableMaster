-- tests/test_macrobar_chrome.lua — the macro bar's chrome appliers
-- (MacroBarButton.ApplyStyle), the flyout's bind/apply pass, and the
-- options-ui-§15/options-ui-§16/options-ui-§17 rows those appliers are what honors.
-- Since the drag-handle adoption it also carries the unlocked strip's own
-- chrome: the three tooltips the strip and its marks draw (attached above the strip), the mark's
-- hover tint, and the close mark that hides the bar (X-01, X-02, X-05).
--
-- Peeled out of tests/test_macrobar.lua at the seam issue #32 named, which the
-- cap census in docs/ARCHITECTURE.md carried. NOT the same suite as
-- tests/test_macrobar_buttons.lua (plural), which is the Macro Bar page's
-- Buttons TAB — the reorder list over the bar's slots. This one is the drawing
-- code that paints a single button.
--
-- Every case moved whole: not one assertion changed in the peel.

local h = _G.KCM_TEST
local test = h.test

-- `fcfg` is shared rather than copied — tests/macrobar_support.lua says why.
local support = dofile((_G.KCM_TEST_ROOT or ".") .. "/tests/macrobar_support.lua")
local fcfg = support.fcfg

-- ---------------------------------------------------------------------------
-- Chrome appliers (MacroBarButton.ApplyStyle) and the flyout's bind/apply pass
--
-- The mock's generic frame stub answers every method with itself, so it cannot
-- say WHICH setter ran with WHICH arguments — and that is exactly what these
-- appliers own. `recFrame` records every call instead, which is enough to pin
-- the defaulting, the clamps and the show/hide decisions headlessly. The
-- secure-frame behavior around them stays an in-game smoke test.
-- ---------------------------------------------------------------------------

local function recFrame(name)
    local f = { _name = name or "MockFrame", calls = {}, _attrs = {}, _shown = false }
    local special = {
        GetName        = function() return f._name end,
        GetFrameLevel  = function() return 1 end,
        GetStringWidth = function() return 0 end,
        GetFont        = function() return "Fonts\\FRIZQT__.TTF" end,
        IsShown        = function() return f._shown end,
        SetAttribute   = function(_, k, v) f._attrs[k] = v end,
        GetAttribute   = function(_, k) return f._attrs[k] end,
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

-- First recorded call named `name`, as { name, arg1, arg2, ... }, or nil.
local function firstCall(f, name)
    for _, c in ipairs(f.calls) do
        if c[1] == name then return c end
    end
    return nil
end

-- Every recorded call named `name`, in order.
local function allCalls(f, name)
    local out = {}
    for _, c in ipairs(f.calls) do
        if c[1] == name then out[#out + 1] = c end
    end
    return out
end

local function styleButton()
    local btn = recFrame("KCMMacroBarButton1")
    btn.catKey      = "FOOD"
    btn.border      = recFrame("border")
    btn.icon        = recFrame("icon")
    btn.backdropTex = recFrame("backdropTex")
    btn.count       = recFrame("count")
    btn.label       = recFrame("label")
    return btn
end

test("macrobar button: ApplyStyle sizes the slot and paints the border child", function(t)
    local KCM = h.loader.loadFullAddon()
    local btn = styleButton()
    KCM.MacroBarButton.ApplyStyle(btn, {
        buttonSize = 44, buttonBorderOffset = 3, buttonBorderSize = 6,
        buttonBorderStyle = "Blizzard Tooltip", buttonBorderColor = { 0.2 },
    })
    local size = firstCall(btn, "SetSize")
    t.eq(size[2], 44, "width from buttonSize")
    t.eq(size[3], 44, "height from buttonSize")

    local pts = allCalls(btn.border, "SetPoint")
    -- The offset pushes the edge slices OUTWARD, so the two corners take
    -- opposite signs.
    t.eq(pts[1][2], "TOPLEFT", "border anchors top-left first")
    t.eq(pts[1][5], -3, "top-left x is -offset")
    t.eq(pts[1][6], 3, "top-left y is +offset")
    t.eq(pts[2][5], 3, "bottom-right x is +offset")
    t.eq(pts[2][6], -3, "bottom-right y is -offset")

    local bd = firstCall(btn.border, "SetBackdrop")
    t.eq(bd[2].edgeSize, 6, "edge thickness from buttonBorderSize")
    t.truthy(bd[2].edgeFile, "an edge texture is resolved")

    local col = firstCall(btn.border, "SetBackdropBorderColor")
    t.eq(col[2], 0.2, "the stored red component is used")
    t.eq(col[3], 0, "a missing green falls back on its own, to the shipped dark edge (SF1-CM)")
    t.eq(col[5], 1, "a missing alpha falls back on its own")
    t.truthy(btn.border._shown, "the border is shown")
end)

test("macrobar button: ApplyStyle hides the border child when the border is off", function(t)
    local KCM = h.loader.loadFullAddon()
    local btn = styleButton()
    KCM.MacroBarButton.ApplyStyle(btn, { buttonSize = 36, buttonBorder = false })
    t.falsy(btn.border._shown, "border hidden")
    t.falsy(firstCall(btn.border, "SetBackdrop"), "and no backdrop is applied to it")
end)

test("macrobar button: ApplyStyle floors the edge thickness at one pixel", function(t)
    local KCM = h.loader.loadFullAddon()
    local btn = styleButton()
    KCM.MacroBarButton.ApplyStyle(btn, { buttonSize = 36, buttonBorderSize = 0 })
    t.eq(firstCall(btn.border, "SetBackdrop")[2].edgeSize, 1, "0 clamps to 1")
end)

test("macrobar button: ApplyStyle clamps the icon zoom to the 8% floor..40 percent", function(t)
    local KCM = h.loader.loadFullAddon()

    local hi = styleButton()
    KCM.MacroBarButton.ApplyStyle(hi, { buttonSize = 36, iconZoom = 90 })
    local c = firstCall(hi.icon, "SetTexCoord")
    t.eq(c[2], 0.4, "left crop clamped to 40%")
    t.eq(c[3], 0.6, "right crop mirrors it")

    local lo = styleButton()
    KCM.MacroBarButton.ApplyStyle(lo, { buttonSize = 36, iconZoom = -10 })
    local d = firstCall(lo.icon, "SetTexCoord")
    t.truthy(math.abs(d[2] - 0.08) < 1e-9, "negative zoom floored at the library's 0.08 crop")
    t.truthy(math.abs(d[3] - 0.92) < 1e-9, "so the icon's bevel never shows")
end)

-- red under: a stored zoom below the crop (0, or the old 0..7) drawing the bevel; R11 of
-- Ka0sAddonsCommonTasks docs/2026-12-21-IS_REDESIGN_LK140 floors it at draw time, unrewritten.
test("macrobar button: a stored icon zoom below 8% draws at the floor, one above it stands", function(t)
    local KCM = h.loader.loadFullAddon()
    for _, case in ipairs({ { 0, 0.08 }, { 5, 0.08 }, { 8, 0.08 }, { 10, 0.10 } }) do
        local b = styleButton()
        local cfg = { buttonSize = 36, iconZoom = case[1] }
        KCM.MacroBarButton.ApplyStyle(b, cfg)
        local c = firstCall(b.icon, "SetTexCoord")
        t.truthy(math.abs(c[2] - case[2]) < 1e-9, ("zoom %d draws at %.2f, got %s"):format(case[1], case[2], tostring(c[2])))
        t.eq(cfg.iconZoom, case[1], "the stored value is not rewritten")
    end
end)

test("macrobar button: ApplyStyle fills the backdrop and follows its toggle", function(t)
    local KCM = h.loader.loadFullAddon()
    local on = styleButton()
    KCM.MacroBarButton.ApplyStyle(on, { buttonSize = 36, buttonBackdrop = true })
    local fill = firstCall(on.backdropTex, "SetColorTexture")
    t.eq(fill[2], 0, "default fill is black...")
    t.eq(fill[5], 0.6, "...at 60% alpha")
    t.truthy(on.backdropTex._shown, "backdrop shown when enabled")

    local off = styleButton()
    KCM.MacroBarButton.ApplyStyle(off, { buttonSize = 36, buttonBackdrop = false })
    t.falsy(off.backdropTex._shown, "backdrop hidden when disabled")

    local custom = styleButton()
    KCM.MacroBarButton.ApplyStyle(custom, {
        buttonSize = 36, buttonBackdropColor = { 0.1, 0.2, 0.3, 0.4 },
    })
    local c = firstCall(custom.backdropTex, "SetColorTexture")
    t.eq(c[2], 0.1, "stored red")
    t.eq(c[5], 0.4, "stored alpha")
end)

-- --- The flyout's apply pass -----------------------------------------------

local function flyoutEntry(name)
    local e = recFrame(name)
    e.icon        = recFrame("icon")
    e.count       = recFrame("count")
    e.backdropTex = recFrame("backdropTex")
    e.border      = recFrame("border")
    e.cooldown    = recFrame("cooldown")
    return e
end

-- A bar slot with its flyout already built, and `n` entries already pooled as
-- recording frames, so the chrome calls below can be asserted. The real create
-- path is exercised by the "macrobar click" cases above.
local function flyoutButton(catKey, n)
    local button = recFrame("KCMMacroBarButton1")
    button.catKey = catKey
    local flyout = recFrame("KCMMacroBarFlyout1")
    flyout.bg = recFrame("bg")
    flyout.entries = {}
    for i = 1, n do flyout.entries[i] = flyoutEntry("Entry" .. i) end
    local ind = recFrame("KCMMacroBarFlyout1Indicator")
    ind.shade = recFrame("shade")
    ind.arrow = recFrame("arrow")
    button.flyout    = flyout
    button.indicator = ind
    return button, flyout, ind
end

test("macrobar flyout: Apply tears the strip down when the feature is off", function(t)
    local KCM = h.loader.loadFullAddon()
    local button, flyout, ind = flyoutButton("HP_POT", 2)
    flyout.entries[1]:Show()

    t.eq(KCM.MacroBarFlyout.Apply(button, fcfg{ flyout = false }), true, "reports handled")
    t.falsy(flyout._shown, "container hidden")
    t.falsy(ind._shown, "indicator hidden")
    t.falsy(flyout.entries[1]._shown, "pooled entries hidden, never released")
    t.eq(flyout:GetAttribute("kcmEntries"), 0, "the snippet sees an empty flyout")
    t.eq(ind:GetAttribute("kcmEntries"), 0, "on the indicator too")
end)

h.retailTest("macrobar flyout: Apply binds an owned item entry with its chrome", function(t)
    local KCM  = h.loader.loadFullAddon()
    local mock = h.loader.mock
    local seed = KCM.SEED.HP_POT
    mock.setItem(seed[1], { name = "Pot", subType = "Potions" })
    mock.setBag(seed[1], 3)

    local button, flyout = flyoutButton("HP_POT", 3)
    KCM.MacroBarFlyout.Apply(button, fcfg{
        flyout = true, iconZoom = 90, buttonBackdrop = true,
        buttonBorderOffset = 2, buttonBorderSize = 5,
    })

    local e = flyout.entries[1]
    t.eq(e.kcmID, seed[1], "entry 1 points at the owned candidate")
    t.eq(e:GetAttribute("type"), "item", "items click through the item attribute")
    t.eq(e:GetAttribute("item"), "item:" .. seed[1],
        "by id, so a localized name cannot break it")
    t.eq(firstCall(e.icon, "SetTexCoord")[2], 0.4, "the entry takes the same 40% zoom clamp")
    t.eq(firstCall(e.count, "SetText")[2], 3, "the owned count is shown")
    t.eq(firstCall(e.backdropTex, "SetColorTexture")[5], 0.6, "default backdrop alpha")
    t.truthy(e.backdropTex._shown, "backdrop shown with the setting on")
    t.eq(allCalls(e.border, "SetPoint")[1][5], -2, "border offset pushes outward")
    t.eq(firstCall(e.border, "SetBackdrop")[2].edgeSize, 5, "border thickness")
    t.eq(firstCall(e.border, "SetBackdropBorderColor")[2], 0, "border color defaults to the dark edge (SF1-CM)")
    t.truthy(e._shown, "entry shown")

    t.falsy(flyout.entries[2]._shown, "surplus entries stay hidden")
    t.eq(flyout:GetAttribute("kcmEntries"), 1, "the snippet is told how many entries there are")
    t.eq(flyout:GetAttribute("kcmGrace"), 0, "and what the leave grace period is")
end)

test("macrobar flyout: Apply binds a known spell entry by name", function(t)
    local KCM  = h.loader.loadFullAddon()
    local mock = h.loader.mock
    local SPELL_ID = 1231411
    mock.setSpell(SPELL_ID, { name = "Healthstone", known = true })
    KCM.Selector.AddItem("HP_POT", KCM.ID.AsSpell(SPELL_ID))

    local button, flyout = flyoutButton("HP_POT", 2)
    KCM.MacroBarFlyout.Apply(button, fcfg{ flyout = true })

    local e = flyout.entries[1]
    t.eq(e:GetAttribute("type"), "spell", "spells click through the spell attribute")
    t.eq(e:GetAttribute("spell"), "Healthstone", "by NAME, which is what the attribute takes")
    t.falsy(firstCall(e.count, "Show"), "a spell carries no stack count")
end)

test("macrobar flyout: Apply hides everything when nothing is available", function(t)
    local KCM = h.loader.loadFullAddon()
    local button, flyout, ind = flyoutButton("HP_POT", 1)

    t.eq(KCM.MacroBarFlyout.Apply(button, fcfg{ flyout = true }), true, "reports handled")
    t.eq(flyout:GetAttribute("kcmEntries"), 0, "no entries to open with")
    t.falsy(flyout._shown, "container hidden")
    t.falsy(ind._shown, "and no arrow teasing an empty popup")
end)

test("macrobar flyout: Apply declines in combat", function(t)
    local KCM = h.loader.loadFullAddon()
    local button = flyoutButton("HP_POT", 1)
    h.loader.mock.setCombat(true)
    t.eq(KCM.MacroBarFlyout.Apply(button, fcfg{ flyout = true }), false,
        "false is the signal callers defer on")
end)

-- ---------------------------------------------------------------------------
-- options-ui-§15 / options-ui-§16 / options-ui-§17 — the settings that were ADDED, and the code that
-- honors them
-- ---------------------------------------------------------------------------
--
-- A setting that is declared and not honored is worse than one that is absent,
-- so every row this adoption added is pinned against the drawing code that reads
-- it rather than against the schema that declares it.

test("macrobar label: the font FACE, FLAGS and SHADOW reach the FontString", function(t)
    -- The canonical font block (options-ui-§16) mandates a face, a flags string
    -- and a shadow; this addon had none of the three and a hard-wired
    -- `labelOutline ~= false and "OUTLINE" or ""`.
    --
    -- red under: reverting applyLabel to the boolean, dropping the fontFile
    -- resolver so the stored face is ignored, or clearing the shadow branch (the
    -- "off" half is what stops a shadow set once from being sticky).
    local KCM = h.loader.loadFullAddon()

    local btn = styleButton()
    KCM.MacroBarButton.ApplyStyle(btn, {
        buttonSize = 36, buttonLabel = true, labelScale = 25,
        labelFlags = "THICKOUTLINE", labelShadow = true,
    })
    local font = firstCall(btn.label, "SetFont")
    t.truthy(font, "the label's font is set")
    t.eq(font[4], "THICKOUTLINE", "the stored flags string is what is applied, verbatim")
    local offset = firstCall(btn.label, "SetShadowOffset")
    t.truthy(offset, "a shadow offset is written")
    t.ne(offset[2], 0, "and it is a real offset while the shadow is on")

    -- "" is a REAL stored value — the one the "None" label names — and must not
    -- fall through to the default the way nil does.
    local plain = styleButton()
    KCM.MacroBarButton.ApplyStyle(plain, {
        buttonSize = 36, buttonLabel = true, labelScale = 25,
        labelFlags = "", labelShadow = false,
    })
    t.eq(firstCall(plain.label, "SetFont")[4], "",
        "an empty flags string means no flags, not 'fall back to OUTLINE'")
    t.eq(firstCall(plain.label, "SetShadowOffset")[2], 0,
        "and the shadow is CLEARED rather than left from a previous pass")

    -- A cfg with no labelFlags at all -- which AceDB never hands the drawing code,
    -- since defaults/Profile.lua ships one, but a direct caller can -- keeps the
    -- outline, because that is what the setting always was before v3.
    local legacy = styleButton()
    KCM.MacroBarButton.ApplyStyle(legacy, { buttonSize = 36, buttonLabel = true, labelScale = 25 })
    t.eq(firstCall(legacy.label, "SetFont")[4], "OUTLINE",
        "an absent flags string keeps the shipped outline")
end)

-- Label text Auto (applyLabelText): the full name, measured on the real FontString
-- against the button's width, and the short form only when an INSIDE label does not
-- fit (docs/test-sim/2026-12-09 TS-4). A label whose width tracks its text, at seven
-- pixels a character, stands in for the client's measurement.
--
-- red under: the fallback removed (Auto always full), applied to outside labels
-- too, or applied without measuring (Auto always short).
test("macrobar label: Auto falls back to the short name only when the full one does not fit inside", function(t)
    local KCM = h.loader.loadFullAddon()
    local full, short = KCM.MacroBarModel.Labels("HP_POT")
    t.ne(full, short, "a category whose two forms differ")

    local function labelAfter(cfg)
        local btn = styleButton()
        btn.catKey = "HP_POT"
        btn.label.SetText = function(self, s) self._text = s end
        btn.label.GetStringWidth = function(self) return 7 * #(self._text or "") end
        cfg.buttonLabel, cfg.labelScale = true, cfg.labelScale or 25
        KCM.MacroBarButton.ApplyStyle(btn, cfg)
        return btn.label._text
    end

    t.eq(labelAfter({ buttonSize = 36, labelText = "AUTO" }), short,
        "inside a 36 px button the full name does not fit: the short form")
    t.eq(labelAfter({ buttonSize = 120, labelText = "AUTO" }), full,
        "inside a button wide enough for it: the full name")
    t.eq(labelAfter({ buttonSize = 36, labelText = "AUTO", labelPlacement = "OUTSIDE" }), full,
        "an outside label may overflow: the full name")
    t.eq(labelAfter({ buttonSize = 36 }), short, "an unset mode is Auto")
    t.eq(labelAfter({ buttonSize = 36, labelText = "FULL" }), full, "Full never falls back")
    t.eq(labelAfter({ buttonSize = 120, labelText = "SHORT" }), short, "Short is short whatever fits")
end)

test("macrobar label: the class-color companion repaints the label, alpha and all", function(t)
    -- options-ui-§17: the stored ALPHA survives the mode, because no class-color
    -- source carries one — which is also why the swatch is never disabled.
    --
    -- red under: resolving the label color with the raw stored table again, or
    -- letting the class color carry its own alpha through.
    local KCM = h.loader.loadFullAddon()
    local mock = h.loader.mock
    _G.RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
    mock.setPlayerClass("MAGE")
    local Core = LibStub("LibKa0s-Core-1.0")
    Core.__ResetClassColor()

    local off = styleButton()
    KCM.MacroBarButton.ApplyStyle(off, {
        buttonSize = 36, buttonLabel = true, labelScale = 25,
        labelColor = { 1, 0.82, 0, 0.4 }, useClassColorLabel = false,
    })
    local c = firstCall(off.label, "SetTextColor")
    t.near(c[2], 1, 0.001, "the swatch paints while the companion is off")
    t.near(c[5], 0.4, 0.001, "with its stored alpha")

    Core.__ResetClassColor()
    local on = styleButton()
    KCM.MacroBarButton.ApplyStyle(on, {
        buttonSize = 36, buttonLabel = true, labelScale = 25,
        labelColor = { 1, 0.82, 0, 0.4 }, useClassColorLabel = true,
    })
    local cc = firstCall(on.label, "SetTextColor")
    t.near(cc[2], 0.25, 0.001, "the class color replaces the stored rgb")
    t.near(cc[5], 0.4, 0.001, "and the stored alpha is still what is applied")

    Core.__ResetClassColor()
    _G.RAID_CLASS_COLORS = nil
end)

test("macrobar button: an unresolvable class falls through to the stored swatch", function(t)
    -- Not to white, not to gray, and not to a tenth color invented for the
    -- occasion (options-ui-§17).
    --
    -- red under: making KCM.SwatchColor answer a substitute hue when
    -- LibKa0s-Core cannot resolve a class.
    local KCM = h.loader.loadFullAddon()
    _G.RAID_CLASS_COLORS = nil
    LibStub("LibKa0s-Core-1.0").__ResetClassColor()

    local btn = styleButton()
    KCM.MacroBarButton.ApplyStyle(btn, {
        buttonSize = 36, buttonBackdrop = true,
        buttonBackdropColor = { 0.1, 0.2, 0.3, 0.7 }, useClassColorButtonBackdrop = true,
    })
    local fill = firstCall(btn.backdropTex, "SetColorTexture")
    t.near(fill[2], 0.1, 0.001, "the stored red survives an unresolvable class")
    t.near(fill[3], 0.2, 0.001, "…and the green")
    t.near(fill[5], 0.7, 0.001, "…and the alpha, which always applies")
    LibStub("LibKa0s-Core-1.0").__ResetClassColor()
end)

-- ---------------------------------------------------------------------------
-- The drag handle's three tooltips, where they sit, and the mark's tint
--
-- The strip above the bar is `LibKa0s-Widgets-1.0`'s `DragHandle`, and this
-- addon is the host whose separate descriptors the widget's shape was drawn
-- around: `tooltip` for the strip, `helpTooltip` for the ? mark and
-- `closeTooltip` for the X, each with its own title and body.
--
-- WHERE they sit (AD-92-CM, LibKa0s#92): the strip is the bar's title bar, a
-- CHROME element (WowAddonStandards standalone-windows, *Tooltip placement*), so
-- every one of its tooltips is ATTACHED to the strip: centered on it, 2 px
-- (TIP_GAP) above it, flipped below only when the screen has no room above,
-- never at the cursor and never at a corner offset. The widget places them
-- itself (WidgetsDragHandleTip minor 1, LibKa0s-Tooltip-1.0's PlaceAttached on
-- the strip): one absolute point on UIParent's BOTTOMLEFT in screen units. The
-- spec hands it no `tooltipPlace` hook.
--
-- What is observed is what a hover puts on screen -- the frame the tooltip is
-- owned BY, where it is anchored, and its lines in order -- rather than the
-- shape of the table handed to the widget.
-- ---------------------------------------------------------------------------

local TIP_GAP = 2   -- LibKa0s-Tooltip-1.0's TIP_GAP

--- A GameTooltip that records which setter fired with which arguments, and
--- answers the reads the placement makes: its width (`width`, 200 unless given),
--- its height (80) and its effective scale (1). The shared frame stub answers
--- every method with itself, so it can say a tooltip was built but not what it
--- says, who owns it or where it sits.
local function recordingTooltip(width)
    local gt = { calls = {}, points = {} }
    local function record(name)
        return function(_, ...) gt.calls[#gt.calls + 1] = { name, ... } end
    end
    gt.SetOwner = record("SetOwner")
    gt.SetText  = record("SetText")
    gt.AddLine  = record("AddLine")
    gt.Show     = record("Show")
    gt.Hide     = record("Hide")
    gt.ClearAllPoints    = function() gt.points = {} end
    gt.SetPoint          = function(_, ...) gt.points[#gt.points + 1] = { ... } end
    gt.GetWidth          = function() return width or 200 end
    gt.GetHeight         = function() return 80 end
    gt.GetEffectiveScale = function() return 1 end
    return gt
end

--- Give the placement real numbers to read: a 1000 x 800 screen at scale 1 and
--- the strip at `g.left`, `g.bottom`, `g.width` x `g.height` in its own units at
--- effective scale `g.scale` (1 unless given). By default the strip sits
--- mid-screen, 400..600 x 500..516, with room above it.
local function armGeometry(handle, g)
    g = g or {}
    local l, b = g.left or 400, g.bottom or 500
    local w, hgt = g.width or 200, g.height or 16
    _G.UIParent.GetWidth          = function() return 1000 end
    _G.UIParent.GetHeight         = function() return 800 end
    _G.UIParent.GetRight          = function() return 1000 end
    _G.UIParent.GetTop            = function() return 800 end
    _G.UIParent.GetEffectiveScale = function() return 1 end
    handle.GetLeft           = function() return l end
    handle.GetBottom         = function() return b end
    handle.GetRight          = function() return l + w end
    handle.GetTop            = function() return b + hgt end
    handle.GetEffectiveScale = function() return g.scale or 1 end
end

--- The full addon, its bar built, and the strip's geometry armed (`g`, as
--- armGeometry's).
-- On Ka0s Default by name: the handle's tints below are its values, and the forever kit profile's
-- default skin is WoW Forever (skinning-§2).
local function bench(g)
    local KCM = h.loader.wearKa0s(h.loader.loadFullAddon())
    local _, bar, handle = support.buildBar(KCM)
    armGeometry(handle, g)
    return KCM, handle, bar
end

--- Hover `frame` and read back every owner it was given, the last one, the
--- point it was anchored at, and the lines it ended up with, title first. The
--- widget reads its descriptor on every OnEnter, so each call is a fresh answer
--- rather than a replay of the first.
local function hover(frame)
    _G.GameTooltip = recordingTooltip()
    frame:GetScript("OnEnter")(frame)
    local rec = { lines = {}, owners = {} }
    for _, c in ipairs(_G.GameTooltip.calls) do
        if c[1] == "SetOwner" then
            rec.owner, rec.anchor = c[2], c[3]
            rec.owners[#rec.owners + 1] = c[3]
        elseif c[1] == "SetText" or c[1] == "AddLine" then
            rec.lines[#rec.lines + 1] = c[2]
        elseif c[1] == "Show" then
            rec.shown = true
        elseif c[1] == "Hide" then
            rec.hidden = true
        end
    end
    rec.point = _G.GameTooltip.points[1]
    return rec
end

local function hasLine(rec, needle)
    for _, l in ipairs(rec.lines) do if l == needle then return true end end
    return false
end

--- Assert `rec` is a chrome tooltip attached ABOVE the default mid-screen strip:
--- owned once, by UIParent at ANCHOR_NONE, its BOTTOM on one absolute point of
--- UIParent's BOTTOMLEFT, centered on the strip (x 500) and TIP_GAP over its top
--- (516 + 2).
local function assertAboveStrip(t, rec, what)
    t.eq(#rec.owners, 1, what .. ": owned once")
    t.eq(rec.owner, _G.UIParent, what .. ": owned by UIParent")
    t.eq(rec.anchor, "ANCHOR_NONE", what .. ": never the cursor, never a corner anchor")
    t.truthy(rec.point, what .. ": anchored")
    t.eq(rec.point and rec.point[1], "BOTTOM", what .. ": its bottom edge")
    t.truthy(rec.point and rawequal(rec.point[2], _G.UIParent), what .. ": one absolute point")
    t.eq(rec.point and rec.point[3], "BOTTOMLEFT", what)
    t.eq(rec.point and rec.point[4], 500, what .. ": centered on the strip, not on the frame hovered")
    t.eq(rec.point and rec.point[5], 516 + TIP_GAP, what .. ": the gap above the strip's top")
end

local MARK_BODY   = "Drag a button onto another to swap them."
local MARK_FOOTER = "Only Consumable Master macros can sit on this bar."
local LOCKED_LINE = "Locked. Unlock the bar to drag this handle — /cm unlock."
local UNLOCK_LINE = "Lock the bar to hide this handle — /cm lock."

-- RE-PINNED by AD-92-CM (this case and the mark's, the X's and the settings
-- mark's below): they asserted the tooltip TOPLEFT on the strip's TOPRIGHT, the
-- beside-the-strip placement of MB.PlaceTooltipBeside (TP-CM-02); the rule now
-- reads that as a body placement on a chrome element.
-- red under: dropping `tooltip` so the mark's descriptor is drawn for both, or a
-- spec that hands the widget a beside-the-strip `tooltipPlace` again.
test("macrobar handle: the strip's tooltip is the addon's, attached above the strip",
    function(t)
        local _, handle = bench()
        local rec = hover(handle)
        t.eq(rec.lines[1], "Consumable Master", "the addon's name heads the strip's tooltip")
        assertAboveStrip(t, rec, "strip")
        t.truthy(rec.shown, "the tooltip is actually shown")
    end)

-- red under: dropping `helpTooltip`, which would fall the mark back to the
-- strip's descriptor -- same title, none of the long-form help -- or a mark
-- whose tooltip is attached to the mark rather than to its strip.
test("macrobar handle: the mark's tooltip is the bar's, attached above the strip",
    function(t)
        local _, handle = bench()
        local help = handle.help
        t.truthy(help, "the widget drew the help mark")
        local rec = hover(help)
        t.eq(rec.lines[1], "Macro bar", "the mark carries its own title")
        assertAboveStrip(t, rec, "? mark")
        t.truthy(hasLine(rec, MARK_BODY), "…with the mark's own body")
        t.truthy(hasLine(rec, MARK_FOOTER), "…and its own footer")
    end)

-- The descriptors exist to be different in what they SAY; where they sit is
-- one rule. Asserting each alone would pass a build where one quietly became
-- the other.
test("macrobar handle: the strip and the mark draw two distinct tooltips in one place",
    function(t)
        local _, handle = bench()
        local strip = hover(handle)
        local mark  = hover(handle.help)
        t.ne(strip.lines[1], mark.lines[1], "two titles")
        t.falsy(hasLine(strip, MARK_BODY), "the strip does not carry the mark's body")
        t.truthy(#mark.lines > #strip.lines, "the mark is the long-form one of the pair")
        t.truthy(strip.point, "the strip's tooltip was placed")
        t.eqList(strip.point, mark.point, "one position for the strip and its mark, not two")
    end)

-- ---------------------------------------------------------------------------
-- Where the strip's tooltips sit: the chrome rule (AD-92-CM, LibKa0s#92)
--
-- RE-PINNED by AD-92-CM. Until then the strip handed the widget
-- MB.PlaceTooltipBeside (TP-CM-02) as its `tooltipPlace`, and six cases drove
-- that function directly: right when it fits, left near the screen's right edge,
-- a mark resolving to its strip, screen pixels on a scaled strip, a secret read
-- and a nil read. The function is retired, and the six became the cases below,
-- one for one, driven through a real hover: above mid-screen, below at the
-- screen's top, every mark placed by its strip, screen units on a scaled strip,
-- and a secret and a nil read falling back to the widget's attached point; plus
-- the hook being gone.
-- ---------------------------------------------------------------------------

test("macrobar handle: the retired beside-the-strip hook is gone", function(t)
    local KCM = bench()
    t.eq(KCM.MacroBar.PlaceTooltipBeside, nil, "MB.PlaceTooltipBeside is retired")
end)

-- red under: the retired beside placement (TOPLEFT on the strip's TOPRIGHT).
test("macrobar handle: mid-screen, the strip's tooltip sits centered above the strip",
    function(t)
        local _, handle = bench()
        local rec = hover(handle)
        t.eq(rec.point and rec.point[1], "BOTTOM")
        t.eq(rec.point and rec.point[4], 500, "centered on the strip's 400..600")
        t.eq(rec.point and rec.point[5], 518, "its bottom TIP_GAP over the strip's top (516)")
    end)

-- red under: a placement that always opens above (778 + 80 runs off an 800 px
-- screen).
test("macrobar handle: at the screen's top, the strip's tooltip flips below the strip",
    function(t)
        local _, handle = bench({ bottom = 760 })
        local rec = hover(handle)
        t.eq(rec.point and rec.point[1], "TOP", "its top edge")
        t.truthy(rec.point and rawequal(rec.point[2], _G.UIParent), "one absolute point")
        t.eq(rec.point and rec.point[4], 500, "still centered on the strip")
        t.eq(rec.point and rec.point[5], 760 - TIP_GAP, "TIP_GAP under the strip's bottom")
    end)

-- The widget hands the placement the strip whichever of its frames is hovered:
-- one position for the strip and all three marks, not four. The marks' own
-- edges read 0 here, so a mark placed by itself would land at x 100.
test("macrobar handle: every mark's tooltip is placed by its strip", function(t)
    local _, handle = bench()
    local strip = hover(handle)
    for _, key in ipairs({ "help", "close", "settings" }) do
        local mark = handle[key]
        t.truthy(mark, key .. " mark drawn")
        if mark then
            t.eqList(hover(mark).point, strip.point, key .. " mark: placed by the strip")
        end
    end
end)

-- red under: reading the strip's raw edges (its own units) as screen units. At
-- scale 2 a strip of 200..300 x 250..258 own units spans 400..600 x 500..516 on
-- screen, the default strip's place. The bar takes the master scale and the
-- strip inherits it.
test("macrobar handle: a scaled strip is placed in screen units", function(t)
    local _, handle = bench({ left = 200, bottom = 250, width = 100, height = 8, scale = 2 })
    assertAboveStrip(t, hover(handle), "scaled strip")
end)

--- Give the strip's parent (the bar frame) a readable rect: 300..700 x 480..540 at
--- scale 1, so a strip that cannot be read has a readable ancestor to place by. The
--- shared frame stub answers GetParent with the frame itself, so the link the
--- client keeps (the strip is built on the bar) is restored here.
local function armParent(handle, bar)
    handle.GetParent      = function() return bar end
    bar.GetParent         = function() return _G.UIParent end
    bar.GetLeft           = function() return 300 end
    bar.GetBottom         = function() return 480 end
    bar.GetRight          = function() return 700 end
    bar.GetTop            = function() return 540 end
    bar.GetEffectiveScale = function() return 1 end
    return bar
end

--- Assert `rec` was placed ABOVE the bar, the strip's nearest readable ancestor
--- (WidgetsDragHandleTip minor 3, LibKa0s v1.108.0, LibKa0s#99, the owner's R-3):
--- owned by UIParent at ANCHOR_NONE, its BOTTOM on one absolute point of
--- UIParent's BOTTOMLEFT, centered on the bar (x 500) and TIP_GAP over its top
--- (540 + 2). Nothing anchors into the strip it could not read.
local function assertAboveParent(t, rec, what)
    t.truthy(rawequal(rec.owner, _G.UIParent), what .. ": still owned by UIParent")
    t.eq(rec.anchor, "ANCHOR_NONE", what .. ": at ANCHOR_NONE")
    for _, a in ipairs(rec.owners) do
        t.truthy(a ~= "ANCHOR_CURSOR", what .. ": never re-owned at the cursor")
    end
    t.truthy(rec.point, what .. ": anchored")
    t.eq(rec.point and rec.point[1], "BOTTOM", what .. ": its bottom edge")
    t.truthy(rec.point and rawequal(rec.point[2], _G.UIParent), what .. ": one absolute point, not the strip")
    t.eq(rec.point and rec.point[3], "BOTTOMLEFT", what)
    t.eq(rec.point and rec.point[4], 500, what .. ": centered on the bar")
    t.eq(rec.point and rec.point[5], 540 + TIP_GAP, what .. ": the gap above the bar's top")
    t.truthy(rec.shown, what .. ": and shown")
    t.falsy(rec.hidden, what .. ": never hidden")
end

-- RE-PINNED at SD-RV-CM (LibKa0s v1.108.0, WidgetsDragHandleTip minor 3,
-- LibKa0s#99, the owner's ruling R-3): through minor 2 a strip whose rect did not
-- read fell back to a relative point on the strip (BOTTOM on its TOP), which the
-- restricted tree refuses in an instance. Now the placement walks the strip's
-- ancestors and attaches above the nearest one whose rect reads, by an absolute
-- point on UIParent; with none readable the tooltip is hidden, with no error.
-- red under: a placement that anchors on a guess, or into the unreadable strip.
test("macrobar handle: a secret strip read places above the bar, its nearest readable ancestor",
    function(t)
        local _, handle, bar = bench()
        armParent(handle, bar)
        local secret = {}
        handle.GetTop = function() return secret end
        local prior = rawget(_G, "issecretvalue")
        _G.issecretvalue = function(v) return rawequal(v, secret) end
        local rec = hover(handle)
        _G.issecretvalue = prior
        assertAboveParent(t, rec, "secret top")
    end)

test("macrobar handle: a nil strip read with no readable ancestor hides the tooltip", function(t)
    -- A strip not yet laid out answers nil for its edges in the client; here its bar
    -- is unplaced too, and UIParent is never a placement target.
    local _, handle, bar = bench()
    armParent(handle, bar)
    handle.GetTop = function() return nil end
    bar.GetTop    = function() return nil end
    local rec = hover(handle)
    t.eq(rec.point, nil, "nil top: no point, never a guess")
    t.truthy(rec.hidden, "nil top: the tooltip is hidden")
end)

-- A hover whose placement cannot read the strip still shows its tooltip, with the
-- same lines: never at the cursor (LibKa0s#92, anti-pattern #119), and from
-- v1.108.0 above the strip's nearest readable ancestor (LibKa0s#99).
test("macrobar handle: an unreadable strip places above the bar with the same tooltip",
    function(t)
        local _, handle, bar = bench()
        armParent(handle, bar)
        handle.GetRight = function() return nil end
        local rec = hover(handle)
        assertAboveParent(t, rec, "unreadable right")
        t.truthy(hasLine(rec, "Consumable Master"), "the same tooltip, still shown")
    end)

-- The lock can change between two hovers of the same strip, which is why both
-- lock-dependent lines are written as FUNCTIONS in the descriptor. A plain
-- string would be resolved once, at build, and then be wrong for the rest of
-- the session.
--
-- red under: writing either line as a string computed when the handle is built.
test("macrobar handle: the mark's lock line is re-read on every hover", function(t)
    local KCM, handle = bench()
    local help = handle.help

    KCM.MacroBar.SetLocked(true)
    local locked = hover(help)
    KCM.MacroBar.SetLocked(false)
    local unlocked = hover(help)

    t.truthy(hasLine(locked, LOCKED_LINE), "locked, the footer says how to unlock")
    t.falsy(hasLine(locked, UNLOCK_LINE), "and not the other way round")
    t.truthy(hasLine(unlocked, UNLOCK_LINE), "unlocked, it says how to put the strip away")
    t.falsy(hasLine(unlocked, LOCKED_LINE), "the first hover's line did not survive the second")
end)

-- The mark lights under the cursor on every strip, as a window header's marks
-- do (DragHandle minor 15, LibKa0s v1.107.0, AF-LK-01: `text.link` under the
-- pointer, `icon.tint` at rest). Through minor 14 it lit only where a
-- right-click was wired, so this addon's unwired mark held its resting gray;
-- RE-PINNED at AF-RV-CM, since the owner ruled the strip's marks take the
-- header's tints.
--
-- red under: a hover that leaves the mark at rest, or a leave that does not
-- put the resting gray back.
test("macrobar handle: the mark lights under the cursor and rests gray again on leave",
    function(t)
        local _, handle = bench()
        local help = handle.help
        -- The mock's CreateTexture hands the FRAME back, so the widget's icon IS
        -- `help`; recording on it records every tint the mark takes.
        local tints = {}
        help.SetVertexColor = function(_, r, g, b) tints[#tints + 1] = { r, g, b } end

        _G.GameTooltip = recordingTooltip()
        help:GetScript("OnEnter")(help)
        t.eq(#tints, 1, "the hover tinted the art once")
        local rest = { 0.7, 0.7, 0.72 }
        t.truthy(tints[1][1] ~= rest[1] or tints[1][2] ~= rest[2] or tints[1][3] ~= rest[3],
            "…away from the resting gray")

        help:GetScript("OnLeave")(help)
        t.eqList(tints[2], rest, "and leaving it puts the resting gray back")
    end)

-- The strip's fit (LibKa0s#68). `applyLayout` moves the bar's scale and width, and the strip measures
-- its title at that scale (WidgetsDragHandle minor 10), so a fit taken before the layout pass is stale
-- until the next show. `MB.Update` is applyLayout's one caller, and it runs applyLock straight after.
--
-- red under: dropping applyLock from MB.Update, or running it ahead of applyLayout.
test("macrobar handle: a layout pass while unlocked refits the strip at the new scale and width",
    function(t)
        local KCM = h.loader.loadFullAddon()
        local _, bar, handle = support.buildBar(KCM)
        local c = KCM.db.profile.macroBar
        c.locked = false

        local log, width = {}, nil
        bar.SetScale = function(_, v) log[#log + 1] = "scale " .. v end
        bar.SetSize  = function(_, w) width = w; log[#log + 1] = "size" end
        bar.GetWidth = function() return width end
        handle.ApplyWidth = function(_, w) log[#log + 1] = "fit " .. tostring(w) end

        c.scale = 1.5
        KCM.MacroBar.Update()

        t.truthy(width and width > 0, "the pass sized the bar")
        t.eqList(log, { "scale 1.5", "size", "fit " .. width },
            "the strip is fitted once, after the scale and the width, floored at the new width")
    end)

-- ---------------------------------------------------------------------------
-- Where the strip sits: the place spec (PS-CM; LibKa0s#120, WidgetsDragHandle 18,
-- WidgetsDragPlace 1)
--
-- The strip is built with `place = { extent = bar, grow = growthV }` and no
-- `onDrop` or snap, so the library anchors and sizes it and this file's
-- `savePosition` still saves the point. The library re-places only on the strip's
-- show and hide and on the bar's OnSizeChanged, so every host move path (a drag
-- stop, a position reset, a layout pass, a profile change, the lock) calls
-- `handle:Place()`.
--
-- What is observed is the strip's anchor, recorded from the moment the widget is
-- built (it is created inside the bar's first build, so the recorder goes on in
-- CreateFrame), and the strip's own answers.
-- ---------------------------------------------------------------------------

local GAP = 2   -- LibKa0s-Widgets-1.0's DRAG_HANDLE.GAP (this file's HANDLE_GAP until PS-CM)

--- The full addon, unlocked, with `over` written into its bar config, and its bar
--- built mid-screen: an 800-tall screen at scale 1 and the bar's edges at 454 and
--- 500, so the strip has room on either edge. This suite's frames answer 0 for
--- every edge, which reads as a bar at the screen's very bottom.
local function anchorBench(over)
    local KCM = h.loader.loadFullAddon()
    local c = KCM.db.profile.macroBar
    c.locked = false
    for k, v in pairs(over or {}) do c[k] = v end
    local UI = _G.UIParent
    rawset(UI, "GetTop", function() return 800 end)
    rawset(UI, "GetBottom", function() return 0 end)
    rawset(UI, "GetEffectiveScale", function() return 1 end)
    local frames, realCreate = {}, _G.CreateFrame
    _G.CreateFrame = function(kind, name, parent, template)
        local f = realCreate(kind, name, parent, template)
        if name then frames[name] = f end
        if name == "KCMMacroBar" then
            f.GetTop            = function() return 500 end
            f.GetBottom         = function() return 454 end
            f.GetEffectiveScale = function() return 1 end
        end
        if name == "KCMMacroBarHandle" then
            f.GetEffectiveScale = function() return 1 end
            -- Only the points taken ON THE BAR: the mock's CreateTexture hands the
            -- frame back, so the strip's own art and label anchor through here too.
            -- And its shown state, which this suite's frame stub does not keep: the
            -- flip counts the strip into the stack only while it shows.
            f.SetShown = function(self, on) self.__on = on and true or false end
            f.Show     = function(self) self.__on = true end
            f.Hide     = function(self) self.__on = false end
            f.IsShown  = function(self) return self.__on == true end
            f.__points = {}
            f.SetPoint = function(self, ...)
                local rel = select(2, ...)
                if rel ~= nil and rel == frames.KCMMacroBar then
                    self.__points[#self.__points + 1] = { ... }
                end
            end
        end
        return f
    end
    KCM.MacroBar.Update()
    _G.CreateFrame = realCreate
    return KCM, frames.KCMMacroBar, frames.KCMMacroBarHandle, c
end

--- The strip's last anchor on the bar, against `want` = { its point, the bar's edge, the gap }.
local function assertAnchor(t, handle, bar, want, what)
    local p = handle.__points[#handle.__points] or {}
    t.eq(p[1], want[1], what .. ": the strip's point")
    t.truthy(p[2] == bar, what .. ": on the bar")
    t.eq(p[3], want[2], what .. ": the bar's edge")
    t.eq(p[4], 0, what .. ": centered")
    t.eq(p[5], want[3], what .. ": the gap")
end

-- Characterization: today's default layout (Vertical growth Down) puts the strip
-- centered on the bar's top edge, 2 px clear. The place spec keeps that exactly.
test("macrobar handle: growing down, the strip sits centered on the bar's top edge, 2 px clear",
    function(t)
        local _, bar, handle = anchorBench()
        t.truthy(handle, "the strip was built")
        assertAnchor(t, handle, bar, { "BOTTOM", "TOP", GAP }, "growing down")
    end)

-- red under: the host's fixed `SetPoint("BOTTOM", frame, "TOP", 0, HANDLE_GAP)`.
test("macrobar handle: growing up, the strip sits under the bar, where the first row is",
    function(t)
        local _, bar, handle = anchorBench({ growthV = "UP" })
        assertAnchor(t, handle, bar, { "TOP", "BOTTOM", -GAP }, "growing up")
        t.eq(handle.Side and handle:Side(), "BOTTOM", "the strip answers its side")
        t.falsy(handle.IsFlipped and handle:IsFlipped(), "the side growth picked, not a flip")
    end)

-- red under: a grow read once at build, or a layout pass that does not re-place.
test("macrobar handle: switching Vertical growth moves the strip to the other edge", function(t)
    local KCM, bar, handle = anchorBench()
    t.truthy(KCM.Schema:Set("macroBar.growthV", "UP"), "the row took the write")
    assertAnchor(t, handle, bar, { "TOP", "BOTTOM", -GAP }, "after Up")
    t.truthy(KCM.Schema:Set("macroBar.growthV", "DOWN"), "and back")
    assertAnchor(t, handle, bar, { "BOTTOM", "TOP", GAP }, "after Down")
end)

-- The stack and the flip are the library's: a strip that would leave the screen
-- goes to the other edge. No host constant stacks the strip any more (HANDLE_GAP
-- was the library's GAP, 2, and is retired), so a flipped strip sits the same
-- 2 px under the bar.
--
-- red under: the host's fixed anchor, which left the strip above the screen's top.
test("macrobar handle: a bar against the screen's top edge flips its strip under the bar",
    function(t)
        local KCM, bar, handle = anchorBench()
        -- 4 px under the screen's top: no room for the 2 px gap and the 18 px strip.
        bar.GetTop    = function() return 796 end
        bar.GetBottom = function() return 750 end
        KCM.MacroBar.Update()
        assertAnchor(t, handle, bar, { "TOP", "BOTTOM", -GAP }, "flipped")
        t.truthy(handle:IsFlipped(), "the strip answers that it flipped")

        bar.GetTop    = function() return 500 end
        bar.GetBottom = function() return 454 end
        KCM.MacroBar.ResetPosition()
        assertAnchor(t, handle, bar, { "BOTTOM", "TOP", GAP }, "back mid-screen")
        t.falsy(handle:IsFlipped(), "no longer flipped")
    end)

-- Without `onDrop` the library places only on the strip's show and hide and the
-- bar's resize, so a move made by code (which fires no script) is the host's to
-- follow with `handle:Place()`.
--
-- red under: any one of these paths without a `handle:Place()`.
test("macrobar handle: every move path places the strip again", function(t)
    local KCM, bar, handle = anchorBench()
    local placed = 0
    local realPlace = handle.Place
    t.eq(type(realPlace), "function", "the strip carries the place spec")
    handle.Place = function(self) placed = placed + 1; return realPlace and realPlace(self) end
    local function count(fn)
        placed = 0
        fn()
        return placed
    end

    t.truthy(count(function() bar:GetScript("OnDragStop")(bar) end) >= 1, "the bar's own drag stop")
    t.truthy(count(function()
        handle:GetScript("OnDragStart")(handle)
        handle:GetScript("OnDragStop")(handle)
    end) >= 1, "the strip's drag stop")
    t.truthy(count(function() KCM.MacroBar.ResetPosition() end) >= 1, "a position reset")
    t.truthy(count(function() KCM.MacroBar.Update() end) >= 1, "a layout pass")
    t.truthy(count(function() KCM.MacroBar.SetLocked(true) end) >= 1, "the lock")
    t.truthy(count(function() KCM.MacroBar.SetLocked(false) end) >= 1, "the unlock")
    t.truthy(count(function() KCM.bus:SendMessage(KCM.MSG.PROFILE_CHANGED, "test") end) >= 1,
        "a profile change")
end)

-- The save path stays the host's: no `onDrop`, so a drag stop stores the bar's own
-- point as it always did, never a grow-origin record.
test("macrobar handle: a drag stop still saves the bar's own point", function(t)
    local _, bar, handle, c = anchorBench()
    bar.GetPoint = function() return "TOPLEFT", _G.UIParent, "BOTTOMLEFT", 120, 640 end
    handle:GetScript("OnDragStart")(handle)
    handle:GetScript("OnDragStop")(handle)
    t.eq(c.point, "TOPLEFT", "the point")
    t.eq(c.relPoint, "BOTTOMLEFT", "the relative point")
    t.eq(c.x, 120, "x")
    t.eq(c.y, 640, "y")
end)

-- ---------------------------------------------------------------------------
-- The drag handle's close mark (X-01, X-02, X-05)
--
-- The X turns off the smallest thing the strip drags: the macro bar, through
-- `macroBar.enabled` and the same seam as `/cm bar off` and the Macro Bar
-- page's Enabled row. Never `profile.enabled` -- that would stop the macro
-- writes the player's action bars rely on -- never the lock, and never the
-- position, so `/cm bar on` puts the bar back where it was.
-- ---------------------------------------------------------------------------

local X_ACK  = "Macro bar hidden. /cm bar on brings it back."
local X_BACK = "/cm bar on brings it back."
local X_PAGE = "Or tick Enable macro bar on the Macro Bar settings page (/cm config, then Macro Bar)."

--- Every path written through the schema seam while `fn` runs, in order.
local function recordWrites(KCM, fn)
    local paths = {}
    local realSet = KCM.Schema.Set
    KCM.Schema.Set = function(self, path, ...)
        paths[#paths + 1] = path
        return realSet(self, path, ...)
    end
    fn()
    KCM.Schema.Set = realSet
    return paths
end

local function clickX(handle)
    handle.close:GetScript("OnClick")(handle.close, "LeftButton")
end

-- red under: a strip built without `onClose`, or an X that writes
-- `profile.enabled`, the lock or the position, or writes the flag by hand.
test("macrobar handle: the X hides the bar through macroBar.enabled and says the way back",
    function(t)
        local KCM = h.loader.loadFullAddon()
        local seen, _, handle = support.buildBar(KCM)
        t.truthy(handle.close, "the strip carries a close mark")
        local c = KCM.db.profile.macroBar
        local pos = { c.point, c.relPoint, c.x, c.y }
        local locked = c.locked
        h.loader.mock.output = {}

        local paths = recordWrites(KCM, function() clickX(handle) end)

        t.eqList(paths, { "macroBar.enabled" }, "exactly the bar's enable row, through the seam")
        t.eq(c.enabled, false, "the bar's flag is off")
        t.eq(KCM.db.profile.enabled, true, "the addon stays on: its macros are still written")
        t.eq(c.locked, locked, "the lock is untouched")
        t.eqList({ c.point, c.relPoint, c.x, c.y }, pos, "the position is untouched")
        t.eq(seen.barVisible, false, "the bar left the screen")
        local said = table.concat(h.loader.mock.output, "\n")
        t.truthy(said:find(X_ACK, 1, true), "the chat line names the way back")

        KCM.MacroBar.SetEnabled(true)
        t.eq(seen.barVisible, true, "/cm bar on brings it back")
        t.eqList({ c.point, c.relPoint, c.x, c.y }, pos, "…where it was")
    end)

-- red under: dropping `closeTooltip` (the X would show the strip's tooltip)
-- or a tooltip that no longer names the way back.
test("macrobar handle: the X's tooltip says what the click does and the way back", function(t)
    local _, handle = bench()
    local rec = hover(handle.close)
    t.eq(rec.lines[1], "Hide the macro bar", "the X carries its own title")
    assertAboveStrip(t, rec, "X mark")
    t.truthy(hasLine(rec, "Click to hide the macro bar. Its layout and position are kept."),
        "…says what the click does")
    t.truthy(hasLine(rec, X_BACK), "…and carries the chat line's way back")
    t.truthy(hasLine(rec, X_PAGE), "…and the settings page's way back (AF-STRIP-CM)")
end)

-- The X and the settings mark widen the strip: the widget reserves each mark's
-- frame on both sides of the label (Widgets 10.3, `handle:Reserve()`; the
-- settings mark's share since DragHandle minor 14, AD-86-CM). This addon pins
-- no Measure literal; the reserve is read from the library's own constants.
-- RE-PINNED at AD-86-CM: it was RESERVE + one mark's frame (the X alone).
test("macrobar handle: the X and the settings mark widen the label's reserve by a frame each",
    function(t)
        local KCM = h.loader.loadFullAddon()
        local _, _, handle = support.buildBar(KCM)
        local D = LibStub("LibKa0s-Widgets-1.0").DRAG_HANDLE
        t.eq(handle:Reserve(), D.RESERVE + 2 * (D.HELP_HIT + D.CLOSE_GAP),
            "the reserve is the strip's with a close mark and a settings mark")
    end)

-- ---------------------------------------------------------------------------
-- The drag handle's settings mark (AD-86-CM, LibKa0s#86, DragHandle minor 14;
-- AF-STRIP-CM, minor 15)
--
-- The strip hands the mark a function: the bar's own settings page, the Macro
-- Bar subcategory (`macrobar`, settings/MacroBar.lua's panelKey), through
-- KCM.Options.Open(pageKey), the launcher's opener with a page named. The owner
-- ruled (2026-11-19) that a strip's gear opens that display's own settings.
-- Until AF-STRIP-CM it passed `settings = true` and opened the addon's root.
-- ---------------------------------------------------------------------------

-- red under: a strip built without `settings`.
test("macrobar handle: the strip carries a settings mark left of the X", function(t)
    local KCM = h.loader.loadFullAddon()
    local _, _, handle = support.buildBar(KCM)
    t.truthy(handle.settings, "the widget drew the settings mark")
    t.truthy(handle.settings ~= handle.close and handle.settings ~= handle.help,
        "…as its own frame, not the X or the ?")
end)

-- red under: a strip without `settings`, one whose click opens anything but
-- the published panel seam (KCM.Options.Open), or one that opens the root
-- rather than the Macro Bar page.
test("macrobar handle: the settings mark's left click opens the Macro Bar settings page",
    function(t)
        local KCM = h.loader.loadFullAddon()
        local _, _, handle = support.buildBar(KCM)
        local opens, page = 0, nil
        KCM.Options.Open = function(key) opens = opens + 1; page = key; return true end
        t.truthy(handle.settings, "the strip carries a settings mark")
        local c = KCM.db.profile.macroBar
        local enabled, locked = c.enabled, c.locked
        handle.settings:GetScript("OnClick")(handle.settings, "LeftButton")
        t.eq(opens, 1, "the panel was asked to open, once")
        t.eq(page, "macrobar", "…at the Macro Bar page, the bar's own settings")
        t.eq(c.enabled, enabled, "the bar is not hidden")
        t.eq(c.locked, locked, "the lock is untouched")
    end)

-- red under: a gear whose click errors, or stays silent, when the build has no
-- panel opener (KCM.Options.Open missing): it says the launcher's line instead.
test("macrobar handle: the settings mark says so when no settings panel can open",
    function(t)
        local KCM = h.loader.loadFullAddon()
        local _, _, handle = support.buildBar(KCM)
        t.truthy(handle.settings, "the strip carries a settings mark")
        local said = {}
        local realSay = KCM.Say
        KCM.Say = function(msg) said[#said + 1] = msg end
        KCM.Options.Open = nil
        local ok = pcall(handle.settings:GetScript("OnClick"), handle.settings, "LeftButton")
        KCM.Say = realSay
        t.truthy(ok, "the click raised no error")
        t.eqList(said, { "Settings panel unavailable." }, "...and printed the launcher's line once")
    end)

-- A right-click opens what the gear opens (SRC-CM-01; standalone-windows *The
-- drag strip's marks*, standard v2.118.0; WidgetsDragHandle minor 17): the strip
-- passes no `onRightClick`, so the widget runs `settings` on a right-click on the
-- strip and on every mark.
--
-- red under: LibKa0s v1.109.0's DragHandle, which registered no click without
-- `onRightClick` (a right-click did nothing), or a host `onRightClick` that opens
-- another page.
test("macrobar handle: a right-click on the strip or any mark opens the Macro Bar page",
    function(t)
        local KCM = h.loader.loadFullAddon()
        local _, _, handle = support.buildBar(KCM)
        local pages = {}
        KCM.Options.Open = function(key) pages[#pages + 1] = key; return true end
        local c = KCM.db.profile.macroBar
        local enabled, locked = c.enabled, c.locked
        for _, f in ipairs({ handle, handle.help, handle.settings, handle.close }) do
            local script = f:GetScript("OnClick")
            t.truthy(script, "every part of the strip answers a click")
            script(f, "RightButton")
        end
        t.eqList(pages, { "macrobar", "macrobar", "macrobar", "macrobar" },
            "the strip, the ?, the gear and the X each open the gear's page once")
        t.eq(c.enabled, enabled, "the X's right-click hides nothing")
        t.eq(c.locked, locked, "the lock is untouched")
    end)

-- red under: dropping `settingsTooltip` (the mark would show the strip's
-- tooltip, titled for the addon, with the drag line).
test("macrobar handle: the settings mark's tooltip says what the click does", function(t)
    local _, handle = bench()
    t.truthy(handle.settings, "the strip carries a settings mark")
    local rec = hover(handle.settings)
    t.eq(rec.lines[1], "Open settings", "the mark carries its own title")
    assertAboveStrip(t, rec, "settings mark")
    t.truthy(hasLine(rec, "Click to open the Macro Bar settings."),
        "…says what the click does")
end)

-- The bar is a secure frame: its hide waits for PLAYER_REGEN_ENABLED, through
-- the same deferral `/cm bar off` takes. The flag lands at once.
--
-- red under: an X that hides the frame directly, or one that drops the write
-- in combat instead of letting the apply seam defer it.
test("macrobar handle: in combat the X stores the flag and the bar hides at combat end",
    function(t)
        local KCM = h.loader.loadFullAddon()
        local seen, _, handle = support.buildBar(KCM)
        seen.barVisible = true
        h.loader.mock.setCombat(true)
        clickX(handle)
        t.eq(KCM.db.profile.macroBar.enabled, false, "the flag is written at once")
        t.eq(seen.barVisible, true, "the secure bar is not hidden mid-combat")
        h.loader.mock.setCombat(false)
        KCM.MacroBar.FlushPending()
        t.eq(seen.barVisible, false, "the bar hides when combat ends")
    end)
