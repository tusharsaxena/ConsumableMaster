-- KCMMacroDragIcon.lua — Custom AceGUI widget rendering a draggable macro
-- button with an inline "Drag to action bar →" label. Used at the top of each
-- category tab on the Macros page so users can place the auto-managed KCM_*
-- macro on an action
-- bar without opening the macro UI.
--
-- Drag / click behavior is the standard Blizzard macro-pickup pattern:
-- PickupMacro(index) on OnDragStart + left-click, which puts the macro on the
-- cursor. Dropping on an action slot calls Blizzard's own PlaceAction flow, so
-- the drop stays taint-free. The pickup itself is protected in combat, so it
-- goes through core/MacroDisplay.lua's guarded MD.Pickup, which refuses with a
-- chat line under InCombatLockdown() instead of erroring.
--
-- Acquired via `KCM.SkinAcquire(AceGUI, "KCMMacroDragIcon")` in settings/Category.lua,
-- then configured with `:SetCustomData({ macroName = "KCM_FOO" })`. Icon and
-- tooltip are pulled fresh on each refresh so they track the current macro
-- body (which auto-rewrites as bags change).

local _, NS = ...
local KCM = NS

local Type, Version = "KCMMacroDragIcon", 3
local AceGUI = LibStub and LibStub("AceGUI-3.0", true)
if not AceGUI or (AceGUI:GetWidgetVersion(Type) or 0) >= Version then return end

local pairs = pairs
local CreateFrame, UIParent = CreateFrame, UIParent

-- The locale table, taken the way every settings page takes it. The TOC's
-- `# Locales` block loads locales/enUS.lua ahead of the whole `# Modules` block,
-- so KCM.L is the real table by the time this upvalue is bound. It answers an
-- unset key with the key itself, so the two labels below render byte-for-byte
-- what they rendered before; the color escapes stay OUTSIDE the key, because a
-- translator must never have to carry `|c…|r` through a translation.
local L = KCM.L

local ICON_SIZE      = 36
local ROW_HEIGHT     = 40
local LABEL_GAP      = 8

-- Icon / tooltip resolution (pick-first, degrading to the stored macro icon and
-- then the cooking pot) lives in core/MacroDisplay.lua so this widget and the
-- macro bar's buttons can't drift apart.
local function macroIndex(name)
    return KCM.MacroDisplay and KCM.MacroDisplay.MacroIndex(name) or 0
end

local function macroIcon(macroName)
    return KCM.MacroDisplay and KCM.MacroDisplay.Texture(macroName) or nil
end

local function showMacroTooltip(owner, macroName)
    if KCM.MacroDisplay then KCM.MacroDisplay.SetTooltip(owner, macroName) end
end

local methods = {
    ["OnAcquire"] = function(self)
        self.macroName = nil
        KCM.SkinUntrackOnRelease(self, self.label, self.iconEdge)
        KCM.SkinPanelHoverArt(self.highlight)
        self.frame.height = ROW_HEIGHT
        self:SetHeight(ROW_HEIGHT)
        self:SetWidth(220)
        self:RefreshDisplay()
    end,

    -- No-op stubs so the widget tolerates any AceGUI consumer that
    -- pre-emptively calls SetText / SetFontObject on every child. The
    -- widget builds its own label.
    ["SetText"]       = function(self, _) end,
    ["SetFontObject"] = function(self, _) end,

    ["SetCustomData"] = function(self, data)
        if type(data) ~= "table" then return end
        self.macroName = data.macroName
        self:RefreshDisplay()
    end,

    ["RefreshDisplay"] = function(self)
        local idx = macroIndex(self.macroName)
        self.icon:SetTexture(macroIcon(self.macroName))
        -- The icon rule (skinning-§11): cropped the library's 0.08, and edged in the window outline while the panel is skinned.
        KCM.SkinPanelIcon(self.icon, self.iconEdge)
        -- The two states' colors are the skin's (skinning-§1): a macro not made yet
        -- in the not-yet gray (`sem.unknown`), a draggable one in the accent gold, each
        -- through KCM.SkinPanelText (S.Text, which records the label for the skin's
        -- replay; the stock look while the Scope ignores the settings panel).
        if idx == 0 then
            KCM.SkinPanelText(self.label, "sem.unknown")
            self.label:SetText(L["Macro not created yet"])
            self.frame:Disable()
        else
            KCM.SkinPanelText(self.label, "accent")
            self.label:SetText(L["Drag to action bar"])
            self.frame:Enable()
        end
    end,
}

local function Constructor()
    local frame = CreateFrame("Button", nil, UIParent)
    frame:Hide()
    frame:SetHeight(ROW_HEIGHT)
    frame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    frame:RegisterForDrag("LeftButton")

    local icon = frame:CreateTexture(nil, "ARTWORK")
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    icon:SetPoint("LEFT", 0, 0)

    -- Subtle button-press highlight so the icon reads as interactive.
    local highlight = frame:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    highlight:SetBlendMode("ADD")
    highlight:SetAllPoints(icon)

    -- The icon's edge (R5-ICON): a plain frame of the widget's own over the art, so the edge is never
    -- a record on the art (KCM.SkinPanelIcon). It takes no mouse, so the drag and the click stand.
    local iconEdge = CreateFrame("Frame", nil, frame)
    iconEdge:SetAllPoints(icon)
    iconEdge:Hide()

    local label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", icon, "RIGHT", LABEL_GAP, 0)
    label:SetJustifyH("LEFT")
    label:SetJustifyV("MIDDLE")

    local widget = {
        frame = frame,
        icon  = icon,
        iconEdge = iconEdge,
        label = label,
        highlight = highlight,
        type  = Type,
    }

    local function pickup()
        if not widget.macroName then return end
        if KCM.MacroDisplay then KCM.MacroDisplay.Pickup(widget.macroName) end
    end

    frame:SetScript("OnClick", pickup)
    frame:SetScript("OnDragStart", pickup)

    frame:SetScript("OnEnter", function(self)
        if not widget.macroName then return end
        showMacroTooltip(self, widget.macroName)
    end)
    frame:SetScript("OnLeave", function(self)
        if KCM.MacroDisplay then KCM.MacroDisplay.HideTooltip(self) end
    end)

    for method, func in pairs(methods) do
        widget[method] = func
    end

    return AceGUI:RegisterAsWidget(widget)
end

AceGUI:RegisterWidgetType(Type, Constructor, Version)
