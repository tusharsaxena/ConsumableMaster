-- KCMItemRow.lua — Custom AceGUI widget for a single priority-list row.
--
-- Renders [owned icon] [item icon] [quality glyph?] [item name] [pick star] on
-- a mouse-enabled frame, with GameTooltip:SetItemByID on hover. The custom
-- widget exists so the row can:
--   1. Show the real in-game item tooltip on hover.
--   2. Surface the item's crafting-quality tier as a glyph (the same one
--      Blizzard puts inline in consumable tooltips), when applicable.
--   3. Surface a "currently picked" glyph without leaning on `<- pick` text.
--
-- Acquired via `KCM.SkinAcquire(AceGUI, "KCMItemRow")` in settings/Category.lua, then
-- configured with `:SetCustomData({ itemID, owned, isPick, pickMH, pickOH,
-- applicable, fallbackName })`.
-- The SetText / SetFontObject methods are no-op stubs so the widget tolerates
-- any AceGUI consumer that pre-emptively calls them on every child.

local _, NS = ...
local KCM = NS

local Type, Version = "KCMItemRow", 5
local AceGUI = LibStub and LibStub("AceGUI-3.0", true)
if not AceGUI or (AceGUI:GetWidgetVersion(Type) or 0) >= Version then return end

local pairs = pairs
local CreateFrame, UIParent = CreateFrame, UIParent
local GameTooltip = GameTooltip

-- The locale table, taken the way every settings page takes it. The TOC's
-- `# Locales` block loads locales/enUS.lua ahead of the whole `# Modules` block,
-- so KCM.L is the real table by the time this upvalue is bound, and it answers an
-- unset key with the key itself — so every label below renders byte-for-byte what
-- it rendered before.
local L = KCM.L

local OWNED_TEX     = "Interface\\RaidFrame\\ReadyCheck-Ready"
local NOT_OWNED_TEX = "Interface\\RaidFrame\\ReadyCheck-NotReady"
local PICK_TEX      = "Interface\\COMMON\\FavoritesIcon"
local FALLBACK_ICON = 134400 -- INV_Misc_QuestionMark

local ROW_HEIGHT    = 26
-- Item icon (real item texture) at full row size. Owned glyph runs ~10%
-- smaller because ReadyCheck-Ready/NotReady are full-bleed textures with
-- no transparent padding — at the same pixel size they read as visually
-- larger than the padded button glyphs (info / remove) on the right side
-- of the row. Trimming OWNED_ICON_SIZE evens out the perceived size.
local ICON_SIZE       = 22
local OWNED_ICON_SIZE = 20
local ICON_GAP      = 4
local QUALITY_GAP   = 1  -- tighter gap between quality glyph and name
-- Pick star lives on the padded side (FavoritesIcon has significant
-- transparent padding around the glyph) so it needs a slightly larger box
-- than OWNED_ICON_SIZE to read the same visible size as ICON_SIZE / the
-- padded row buttons (score / delete, both 22).
local PICK_SIZE     = 22
local QUALITY_SIZE  = 14
local HAND_TAG_GAP   = 2
-- Reserved width budget for handTag ("MH+OH" is the widest string it shows)
-- so applyLabelWidth can keep the label from overlapping it on perHand rows.
local HAND_TAG_WIDTH = 40
local NOT_APPLICABLE_ALPHA = 0.4

local function iconForItem(itemID)
    if not itemID or not (C_Item and C_Item.GetItemInfoInstant) then
        return FALLBACK_ICON
    end
    local _, _, _, _, tex = C_Item.GetItemInfoInstant(itemID)
    return tex or FALLBACK_ICON
end

local function iconForSpell(spellID)
    if not spellID then return FALLBACK_ICON end
    if C_Spell and C_Spell.GetSpellTexture then
        local t = C_Spell.GetSpellTexture(spellID)
        if t then return t end
    end
    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(spellID)
        if info and info.iconID then return info.iconID end
    end
    return FALLBACK_ICON
end

local function spellDisplayName(spellID)
    if not spellID then return "[Loading]" end
    local name = KCM and KCM.Compat and KCM.Compat.GetSpellName and KCM.Compat.GetSpellName(spellID)
    return name or "[Loading]"
end

local function itemDisplayName(itemID)
    if not itemID then return "[Loading]" end
    if C_Item and C_Item.GetItemNameByID then
        local n = C_Item.GetItemNameByID(itemID)
        if n then return n end
    end
    local n = KCM.Compat.GetItemInfo(itemID)
    if n then return n end
    -- Uncached. While the addon runs, GET_ITEM_INFO_RECEIVED repaints the panel; while it is
    -- stood down, HydrateItem asks once and repaints on its own callback (core/ItemSetup.lua, #40).
    if KCM.HydrateItem then KCM.HydrateItem(itemID) end
    return "[Loading]"
end

local function isSpellEntry(id)
    return KCM and KCM.ID and KCM.ID.IsSpell(id)
end

local function spellIDFromEntry(id)
    return KCM and KCM.ID and KCM.ID.SpellID(id) or nil
end

-- Sets label width to the exact pixel gap between the left edge (item icon
-- or quality glyph, if shown) and the pick star. Without this, a long name
-- overflows its LEFT+RIGHT anchors and shoves the row's trailing widgets
-- (and the buttons on the next Flow-layout cell) to the next line.
local function applyLabelWidth(widget)
    local frame = widget.frame
    if not frame then return end
    local w = frame.width or frame:GetWidth() or 0
    if w <= 0 then return end
    local leftOffset = OWNED_ICON_SIZE + ICON_GAP + ICON_SIZE + ICON_GAP
    if widget.qualityTex and widget.qualityTex:IsShown() then
        leftOffset = leftOffset + QUALITY_SIZE + QUALITY_GAP
    end
    local rightOffset = PICK_SIZE + ICON_GAP
    if widget.handTag and widget.handTag:IsShown() then
        rightOffset = rightOffset + HAND_TAG_WIDTH + HAND_TAG_GAP
    end
    widget.label:SetWidth(math.max(20, w - leftOffset - rightOffset))
end

-- Returns the small-variant quality-glyph atlas name for itemID, or nil if
-- the item has no crafting quality. The atlas string is obtained directly
-- from C_TradeSkillUI.GetItem{Crafted,Reagent}QualityInfo — the same API
-- Blizzard uses to render the "Quality:" line in item tooltips — so we
-- don't have to guess atlas naming conventions (which differ across
-- DF/TWW/Midnight). Tries Crafted first (for crafted consumables) then
-- Reagent (for reagent-typed consumables).
--
-- Memoized per item ID for the session (issue #12): crafted ranks are distinct
-- item IDs, so the answer never changes, and every panel refresh repaints every
-- visible row. The memo holds the atlas, or false for a definite "no quality".
-- Two misses are NOT memoized, because neither is an answer: a link that has
-- not loaded yet (the GET_ITEM_INFO_RECEIVED repaint asks again) and a client
-- with no C_TradeSkillUI. On Forever neither getter exists, so each item
-- memoizes false on its first loaded render. Never saved; /cm resync and the
-- Force resync button drop it through KCM.ResetQualityAtlasMemo.
local qualityAtlasMemo = {}

local function atlasFrom(fn, link)
    if not fn then return nil end
    local info = fn(link)
    local atlas = info and (info.iconSmall or info.icon)
    if atlas and atlas ~= "" then return atlas end
    return nil
end

local function craftingQualityAtlas(itemID)
    if not itemID then return nil end
    local memo = qualityAtlasMemo[itemID]
    if memo ~= nil then return memo or nil end
    local _, link = KCM.Compat.GetItemInfo(itemID)
    if not link then return nil end
    local tsi = C_TradeSkillUI
    if not tsi then return nil end
    local atlas = atlasFrom(tsi.GetItemCraftedQualityInfo, link)
        or atlasFrom(tsi.GetItemReagentQualityInfo, link)
    qualityAtlasMemo[itemID] = atlas or false
    return atlas
end

--- Drop the crafting-quality memo, so the next render of each row asks the client again.
function KCM.ResetQualityAtlasMemo() wipe(qualityAtlasMemo) end

-- RefreshDisplay, split by concern. It was one 53-NLOC anonymous table value doing icon, glyph,
-- anchor, tag and text in a single body, which is the combination that makes a stack trace
-- useless: every frame error in a row pointed at "function <KCMItemRow.lua:193>". Each half is
-- now named, and the layout decisions (which texture, which anchor) are separable from the text
-- decisions.

-- Owned swatch plus the "picked in macro" star. The star shows for any pick flavor, so a
-- per-hand row that is picked for either hand still gets it.
local function refreshPickIndicators(self)
    if self.owned then
        KCM.SkinPanelMark(self.ownedTex, OWNED_TEX, "confirm", "sem.good")
    else
        KCM.SkinPanelMark(self.ownedTex, NOT_OWNED_TEX, "close", "sem.bad")
    end
    if self.isPick or self.pickMH or self.pickOH then
        KCM.SkinPanelMark(self.pickTex, PICK_TEX, "star", "text.accent")
        self.pickTex:Show()
    else
        self.pickTex:Hide()
    end
end

-- The MH / OH / MH+OH tag. ASCII rather than a middle-dot glyph: WoW's default font (Friz
-- Quadrata TT) has narrow Unicode coverage and renders unsupported glyphs as tofu dots (see
-- feedback notes on WoW glyph rendering). ASCII is guaranteed to render.
--
-- That rationale governs the CHARACTERS, not the routing, which is why the three tags go
-- through L anyway. They abbreviate "main hand" and "off hand" — words a German or French
-- client abbreviates differently — so they are translatable text, and each combination is
-- ONE key rather than a concatenation, so a translator can reorder the pair as well as
-- rename it. What the ASCII argument does buy is a constraint on the translation rather
-- than on the seam, and locales/enUS.lua carries it as a note: a replacement must stay
-- inside the font's coverage or it draws tofu. Leaving the tags unrouted would not have
-- enforced that constraint — it would only have hidden the choice.
local function refreshHandTag(self)
    if self.pickMH and self.pickOH then
        self.handTag:SetText(L["MH+OH"])
    elseif self.pickMH then
        self.handTag:SetText(L["MH"])
    elseif self.pickOH then
        self.handTag:SetText(L["OH"])
    else
        self.handTag:Hide()
        return
    end
    self.handTag:Show()
end

local function refreshIcon(self, spellID)
    if spellID then
        self.itemTex:SetTexture(iconForSpell(spellID))
    else
        self.itemTex:SetTexture(iconForItem(self.itemID))
    end
    -- The icon rule (skinning-§11): cropped the library's 0.08, and edged in the window outline while the panel is skinned.
    KCM.SkinPanelIcon(self.itemTex, self.itemEdge)
end

-- Crafting-quality glyph, and the label anchor that depends on whether it is showing. Only
-- applies to items; spells never carry one.
local function refreshQualityGlyph(self, spellID)
    local qualityAtlas = (not spellID) and craftingQualityAtlas(self.itemID) or nil
    self.label:ClearAllPoints()
    -- LEFT anchor only — width is enforced by applyLabelWidth's SetWidth.
    -- Setting both LEFT and RIGHT alongside SetWidth made truncation
    -- unreliable on some layout passes.
    -- Pass useAtlasSize=false so SetAtlas respects our SetSize(14,14);
    -- without it the texture snaps to the atlas's native size.
    if qualityAtlas then
        self.qualityTex:SetAtlas(qualityAtlas, false)
        self.qualityTex:Show()
        self.label:SetPoint("LEFT", self.qualityTex, "RIGHT", QUALITY_GAP, 0)
    else
        self.qualityTex:Hide()
        self.label:SetPoint("LEFT", self.itemTex, "RIGHT", ICON_GAP, 0)
    end
end

local function refreshLabelText(self, spellID)
    if spellID then
        self.label:SetText(spellDisplayName(spellID))
    elseif self.itemID then
        local name = itemDisplayName(self.itemID)
        local count = (self.itemID and _G.GetItemCount) and _G.GetItemCount(self.itemID) or 0
        if count and count > 0 then
            self.label:SetText(("[%d] %s"):format(count, name))
        else
            self.label:SetText(name)
        end
    elseif self.fallbackName then
        -- AIO panel rows pass their sub-category displayName here so a
        -- row with no current pick still reads as "Healthstone" rather
        -- than the generic "[Loading]" placeholder.
        self.label:SetText(self.fallbackName)
    else
        self.label:SetText(L["[Loading]"])
    end
end

local function refreshDisplay(self)
    refreshPickIndicators(self)
    refreshHandTag(self)
    self.frame:SetAlpha(self.applicable and 1.0 or NOT_APPLICABLE_ALPHA)

    local spellID = isSpellEntry(self.itemID) and spellIDFromEntry(self.itemID) or nil
    refreshIcon(self, spellID)
    refreshQualityGlyph(self, spellID)
    refreshLabelText(self, spellID)
    applyLabelWidth(self)
end

local methods = {
    ["OnAcquire"] = function(self)
        self.itemID = nil
        self.owned  = false
        self.isPick = false
        self.pickMH = false
        self.pickOH = false
        self.applicable = true
        self.fallbackName = nil
        KCM.SkinUntrackOnRelease(self, self.label, self.handTag, self.itemEdge)
        self.frame.height = ROW_HEIGHT
        self:SetHeight(ROW_HEIGHT)
        self:SetWidth(300)
        -- The two strings take the skin (skinning-§1): the name in the white the
        -- GameFontHighlight template drew (`text.highlight`), the hand tag in the gold
        -- GameFontNormalSmall drew (`text.accent`), each in the skin's body face at the
        -- template's size. S.Text records them, so a skin switch replays both. While
        -- the Scope ignores the settings panel, both stay on their templates in the
        -- stock colors (KCM.SkinPanelText).
        KCM.SkinPanelText(self.label, "text.highlight")
        KCM.SkinPanelText(self.handTag, "accent")
        self:RefreshDisplay()
    end,

    -- No-op stubs so the widget tolerates any AceGUI consumer that
    -- pre-emptively calls SetText / SetFontObject on every child. The widget
    -- builds its own label from itemID and uses a fixed font.
    ["SetText"]       = function(self, _) end,
    ["SetFontObject"] = function(self, _) end,

    -- Receives the option table's `arg` field. Expected shape:
    --   { itemID = <number>, owned = <bool>, isPick = <bool>,
    --     pickMH = <bool?>, pickOH = <bool?>, applicable = <bool?>,
    --     fallbackName = <string?> }
    -- fallbackName is rendered when itemID is nil, so a row that's logically
    -- "for the Healthstone sub-category but currently has no pick" still
    -- identifies itself instead of showing "[Loading]".
    -- pickMH/pickOH are the per-hand pick flags used by perHand categories
    -- (Weapon Enchant); non-perHand pages leave them nil and rely solely on
    -- isPick, preserving the original single-star behavior. applicable
    -- defaults to true so non-perHand rows never dim.
    ["SetCustomData"] = function(self, data)
        if type(data) ~= "table" then return end
        self.itemID = data.itemID
        self.owned  = data.owned  and true or false
        self.isPick = data.isPick and true or false
        self.pickMH = data.pickMH and true or false
        self.pickOH = data.pickOH and true or false
        self.applicable = (data.applicable == nil) and true or (data.applicable and true or false)
        self.fallbackName = data.fallbackName
        self:RefreshDisplay()
    end,

    ["RefreshDisplay"] = refreshDisplay,

    ["OnWidthSet"] = function(self, width)
        self.frame.width = width
        applyLabelWidth(self)
    end,
}

local function Constructor()
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:Hide()
    frame:EnableMouse(true)
    frame:SetHeight(ROW_HEIGHT)

    local ownedTex = frame:CreateTexture(nil, "ARTWORK")
    ownedTex:SetSize(OWNED_ICON_SIZE, OWNED_ICON_SIZE)
    ownedTex:SetPoint("LEFT", 0, 0)

    local itemTex = frame:CreateTexture(nil, "ARTWORK")
    itemTex:SetSize(ICON_SIZE, ICON_SIZE)
    itemTex:SetPoint("LEFT", ownedTex, "RIGHT", ICON_GAP, 0)

    -- The item icon's edge (R5-ICON): a plain frame of the row's own over the art, so the edge is
    -- never a record on the art (KCM.SkinPanelIcon). It takes no mouse, so the row's tooltip stands.
    local itemEdge = CreateFrame("Frame", nil, frame)
    itemEdge:SetAllPoints(itemTex)
    itemEdge:Hide()

    -- Crafting-quality tier glyph. Pinned to the item icon; the label anchors
    -- past this texture only when it's visible (see RefreshDisplay).
    local qualityTex = frame:CreateTexture(nil, "ARTWORK")
    qualityTex:SetSize(QUALITY_SIZE, QUALITY_SIZE)
    qualityTex:SetPoint("LEFT", itemTex, "RIGHT", ICON_GAP, 0)
    qualityTex:Hide()

    local pickTex = frame:CreateTexture(nil, "ARTWORK")
    pickTex:SetTexture(PICK_TEX)
    pickTex:SetSize(PICK_SIZE, PICK_SIZE)
    pickTex:SetPoint("RIGHT", frame, "RIGHT", 0, 0)
    pickTex:Hide()

    -- Per-hand marker ("MH" / "OH" / "MH+OH") for perHand categories (Weapon
    -- Enchant). Sits just left of pickTex; hidden for every non-perHand page
    -- since RefreshDisplay only shows it when pickMH/pickOH is set.
    local handTag = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    handTag:SetPoint("RIGHT", pickTex, "LEFT", -HAND_TAG_GAP, 0)
    handTag:Hide()

    local label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetJustifyH("LEFT")
    label:SetJustifyV("MIDDLE")
    label:SetHeight(ROW_HEIGHT)
    -- Truncate long names instead of wrapping — a wrapped row would blow out
    -- the row height and break Flow layout alignment with the buttons.
    -- LEFT+RIGHT SetPoints alone weren't reliably bounding the label's
    -- natural width, so we ALSO set an explicit SetWidth in applyLabelWidth
    -- and use SetMaxLines(1) as a hard cap.
    label:SetWordWrap(false)
    label:SetNonSpaceWrap(false)
    if label.SetMaxLines then label:SetMaxLines(1) end
    -- Anchors are set each RefreshDisplay based on qualityTex visibility.

    local widget = {
        frame      = frame,
        ownedTex   = ownedTex,
        itemTex    = itemTex,
        itemEdge   = itemEdge,
        qualityTex = qualityTex,
        pickTex    = pickTex,
        handTag    = handTag,
        label      = label,
        type       = Type,
    }

    -- Direct frame script — bypasses the AceGUI "OnEnter" callback chain
    -- so we can drive the real in-game item / spell tooltip ourselves
    -- instead of whatever generic tooltip a callback consumer might
    -- attach.
    frame:SetScript("OnEnter", function(self)
        if not widget.itemID then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local spellID = isSpellEntry(widget.itemID) and spellIDFromEntry(widget.itemID) or nil
        if spellID then
            GameTooltip:SetSpellByID(spellID)
        else
            GameTooltip:SetItemByID(widget.itemID)
        end
        GameTooltip:Show()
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
