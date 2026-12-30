-- core/MacroDisplay.lua — read-only display resolution for a KCM macro.
--
-- One place that answers "what icon / tooltip / count / cooldown belongs to
-- KCM_FOOD right now", shared by the macro-bar buttons (modules/MacroBar*.lua)
-- and the per-category drag icon (modules/KCMMacroDragIcon.lua). Read-only by
-- design: it never *writes* a macro, so it stays on the same taint-free footing
-- as the rest of the pure layer (MacroManager remains the sole caller of
-- CreateMacro / EditMacro). The one exception is MD.Pickup at the bottom — the
-- shared, combat-guarded entry point to PickupMacro that both drag surfaces
-- call, kept here so neither can forget the guard.
--
-- The pick itself comes from `db.profile.macroState[macroName].lastItemID`,
-- which MacroManager stamps on every write. That value is an opaque KCM ID:
-- positive = itemID, negative = spell sentinel (see KCM.ID). Active macros
-- store the `?` icon sentinel so `#showtooltip` can drive an action-bar button,
-- which is meaningless for a custom frame — hence resolving the real texture
-- from the pick here instead of reading the stored macro icon first.

local _, NS = ...
local KCM = NS
KCM.MacroDisplay = KCM.MacroDisplay or {}
local MD = KCM.MacroDisplay

-- The client's empty-state icon (KCM.EMPTY_ICON, core/Compat.lua): Retail's cooking
-- pot, Forever's note. The shipped default of the profile's `emptyMacroIcon`.
MD.FALLBACK_ICON = KCM.EMPTY_ICON

function MD.MacroIndex(macroName)
    if not (macroName and GetMacroIndexByName) then return 0 end
    return GetMacroIndexByName(macroName) or 0
end

-- The opaque KCM ID the macro currently resolves to, or nil for an empty-state
-- macro (no item in bags) or one that has never been written.
function MD.PickID(macroName)
    if not macroName then return nil end
    local state = KCM.db and KCM.db.profile and KCM.db.profile.macroState
    local entry = state and state[macroName]
    return entry and entry.lastItemID or nil
end

-- Texture for a pick: item icon, spell icon, or nil when the ID can't be
-- resolved yet (item data not hydrated).
function MD.TextureForID(id)
    local ID = KCM.ID
    if not (id and ID) then return nil end
    if ID.IsSpell(id) then
        if C_Spell and C_Spell.GetSpellTexture then
            return C_Spell.GetSpellTexture(ID.SpellID(id))
        end
        return nil
    end
    local getIcon = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
    return getIcon and getIcon(id) or nil
end

-- Icon for a macro, resolved pick-first and degrading to the stored macro icon
-- and then the empty-state icon an empty macro would store (the Macros page's
-- chooser, MacroManager.EmptyIcon; FALLBACK_ICON before that module loads), so a
-- button always has something to draw.
function MD.Texture(macroName)
    local tex = MD.TextureForID(MD.PickID(macroName))
    if tex then return tex end
    local idx = MD.MacroIndex(macroName)
    if idx ~= 0 and GetMacroInfo then
        local _, icon = GetMacroInfo(idx)
        if icon then return icon end
    end
    local MM = KCM.MacroManager
    return (MM and MM.EmptyIcon and MM.EmptyIcon()) or MD.FALLBACK_ICON
end

-- Owned count for an opaque KCM ID, or nil when a count is meaningless (spells).
-- Returns nil rather than 0 so callers can tell "nothing to show" from "you have
-- zero left".
function MD.CountForID(id)
    local ID = KCM.ID
    if not (id and ID and ID.IsItem(id)) then return nil end
    local getCount = (C_Item and C_Item.GetItemCount) or GetItemCount
    if not getCount then return nil end
    return getCount(id)
end

-- Cooldown state for an opaque KCM ID, in the only shape Midnight lets a tainted
-- addon paint with: `active, durationObject, start, duration`.
--
-- C_Spell.GetSpellCooldown carries the SecretWhenCooldownsRestricted predicate,
-- so from the moment combat (or an encounter / M+ / PvP match) begins its
-- startTime, duration and modRate come back as SECRET numbers. Tainted code may
-- not compare or do arithmetic on those, and every raw-number Cooldown setter
-- refuses them from a tainted caller — so neither the old `duration > 0` gate
-- nor a straight SetCooldown(start, duration) can work in a fight.
--
-- Two fields of that info table are documented NeverSecret, isEnabled and
-- isActive, and C_Spell.GetSpellCooldownDuration returns an opaque duration
-- OBJECT that carries the secret internally. Between them the frame layer gets
-- a boolean it may branch on and a value SetCooldownFromDurationObject accepts.
-- This is the same split LibActionButton-1.0 uses, i.e. what Bartender4 and
-- ElvUI's bars do.
--
-- Items are not cooldown-restricted at all (C_Item.GetItemCooldown declares no
-- secret predicate), so their plain triple is still readable. It gets wrapped in
-- a duration object anyway so the frame layer has one path, and the raw numbers
-- ride along for a client too old to have duration objects.
-- The client's own reading of "is this timer running", in one place rather than
-- in an `and` chain inside the caller. Every clause is a guard and every one of
-- them earns its place: `enable` is 0 rather than false on a cooldown the client
-- knows and is not counting, the triple comes back nil on an ID the client has
-- never seen, and a zero start or a zero duration is how a finished cooldown
-- reads. None of the four may be dropped -- a missing guard here shows a slot
-- swirling forever over an item that is ready.
local function cooldownIsRunning(start, duration, enable)
    if not (enable and enable ~= 0) then return false end
    if not (start and duration) then return false end
    return start > 0 and duration > 0
end

local function itemCooldown(id)
    local getCD = (C_Item and C_Item.GetItemCooldown) or GetItemCooldown
    if not getCD then return false end
    local start, duration, enable = getCD(id)
    local active = cooldownIsRunning(start, duration, enable)
    local obj
    if active and C_DurationUtil and C_DurationUtil.CreateDuration then
        obj = C_DurationUtil.CreateDuration()
        if obj then obj:SetTimeFromStart(start, duration, 1) end
    end
    return active, obj, start, duration
end

local function spellCooldown(spellID)
    local obj
    if C_Spell and C_Spell.GetSpellCooldownDuration then
        obj = C_Spell.GetSpellCooldownDuration(spellID)
    end
    local info = C_Spell and C_Spell.GetSpellCooldown and C_Spell.GetSpellCooldown(spellID)
    if not info then return false, obj end
    -- isActive/isEnabled are NeverSecret, so this test is safe mid-fight; the
    -- numbers beside them are not, and are only handed on when the client says
    -- they are plain.
    local active = (info.isActive and info.isEnabled) and true or false
    if KCM.Compat.IsSecret(info.duration) then return active, obj end
    return active, obj, info.startTime, info.duration
end

function MD.CooldownForID(id)
    local ID = KCM.ID
    if not (id and ID) then return false end
    if ID.IsSpell(id) then return spellCooldown(ID.SpellID(id)) end
    return itemCooldown(id)
end

-- ---------------------------------------------------------------------------
-- Where the macro bar's tooltips open (AD-92-CM, LibKa0s#92; WowAddonStandards
-- standalone-windows, *Tooltip placement*)
--
-- A bar slot and a flyout entry are BODY elements of a HUD display, so their
-- tooltip opens BESIDE the display's window group (the bar, its drag strip and
-- every open flyout; modules/MacroBar.lua registers it with
-- LibKa0s-Tooltip-1.0's SetGroup), right when it fits, else left, its top level
-- with the hovered element's top (a flyout entry's: on the flyout's side of the
-- bar, as a companion panel's): the library's PlaceOr (minor 2, RV124A-CM), after
-- Show, on a tooltip owned at ANCHOR_NONE. Never at the cursor, never at a corner
-- of the slot (the ANCHOR_RIGHT this file used until then sat the tooltip over
-- the next slot). When the element cannot be read, PlaceOr attaches the tooltip
-- centered above it (BOTTOM on its TOP, TIP_GAP up); FollowGrowth places it again
-- when the client refills it after Show. Every OnLeave hides only the tooltip
-- its own element owns (MD.HideTooltip, the library's HideFor).
--
-- The Macros page's drag icon (modules/KCMMacroDragIcon.lua) shares
-- MD.SetTooltip and passes no placer, so it keeps ANCHOR_RIGHT: a Settings
-- canvas page is outside the rule (*What it does not bind*).
-- ---------------------------------------------------------------------------

local TIP_GAP = 2   -- LibKa0s-Tooltip-1.0's TIP_GAP, for the library-absent attach

-- No side is forced. A slot is in the main window, so the library prefers the
-- right and falls back to the left. An open flyout is a companion docked to the
-- bar (Flyout side Left or Right reaches past the bar's edge), so an entry's
-- tooltip prefers the flyout's side of the bar's center, away from the bar, and
-- when that side has no room it goes outside the group's other edge (body
-- rule 1). Either way it sits outside the whole group.

-- The placement major at minor 2 or later, read at call time (a newer vendored
-- copy, or none; a minor-1 copy winning LibStub counts as none).
local function tipLib()
    local Tip = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)
    if type(Tip) == "table" and type(Tip.PlaceOr) == "function" then return Tip end
    return nil
end

--- Own GameTooltip for a placement: by `owner`, at ANCHOR_NONE.
local function ownForPlacement(owner)
    local Tip = tipLib()
    if Tip and Tip.Own then Tip.Own(GameTooltip, owner) else GameTooltip:SetOwner(owner, "ANCHOR_NONE") end
end

--- The body rule on the SHOWN GameTooltip for `element` (a bar slot or a flyout
--- entry): the library's PlaceOr, beside the bar's window group (its GroupOf
--- walks up to the registered bar), else attached above the element; then
--- FollowGrowth, so a tooltip the client refills after Show (an uncached item)
--- is placed again at its new size while `element` owns it. Answers the side
--- placed: "right", "left", the library's "above" / "below", or "attached".
--- @param tip table GameTooltip, shown
--- @param element table the hovered slot or entry
--- @return string
function MD.PlaceBody(tip, element)
    local Tip = tipLib()
    if not Tip then
        tip:ClearAllPoints()
        tip:SetPoint("BOTTOM", element, "TOP", 0, TIP_GAP)
        return "attached"
    end
    local side = Tip.PlaceOr(tip, element, "body")
    if type(Tip.FollowGrowth) == "function" then Tip.FollowGrowth(tip, element) end
    return side
end

--- An OnLeave's hide: GameTooltip goes only while `owner` still owns it (the
--- library's HideFor), so crossing a slot with Show tooltips off, or a canvas
--- row whose tooltip never opened, leaves another frame's tooltip up. With the
--- library absent it hides bare, as every OnLeave did before RV124A-CM.
--- @param owner table the element being left
function MD.HideTooltip(owner)
    if not GameTooltip then return end
    local Tip = tipLib()
    if Tip and type(Tip.HideFor) == "function" then
        Tip.HideFor(GameTooltip, owner)
    else
        GameTooltip:Hide()
    end
end

-- Point GameTooltip at one opaque KCM ID. Used by the flyout, where the entry
-- is a specific candidate rather than "whatever the macro resolves to". A flyout
-- entry is a bar body element, so it is always placed by MD.PlaceBody.
function MD.SetTooltipForID(owner, id)
    if not (GameTooltip and owner and id) then return end
    local ID = KCM.ID
    ownForPlacement(owner)
    if ID and ID.IsSpell(id) and GameTooltip.SetSpellByID then
        GameTooltip:SetSpellByID(ID.SpellID(id))
    elseif GameTooltip.SetItemByID then
        GameTooltip:SetItemByID(id)
    end
    GameTooltip:Show()
    MD.PlaceBody(GameTooltip, owner)
end

-- The same three, keyed by macro name (i.e. against whatever the macro
-- currently resolves to) for the main bar buttons and the panel drag icon.
function MD.Count(macroName)
    return MD.CountForID(MD.PickID(macroName))
end

function MD.Cooldown(macroName)
    return MD.CooldownForID(MD.PickID(macroName))
end

-- Set the tooltip from a resolved pick, reporting whether it managed to. The
-- API-presence checks stay inside the conditions rather than being hoisted to
-- load time: Classic/Midnight builds may not have SetSpellByID at all, and a
-- spell pick on such a build must fall through to the macro-name fallback
-- rather than to the item setter.
local function setTooltipForID(id)
    local ID = KCM.ID
    if not (ID and id) then return false end
    if ID.IsSpell(id) and GameTooltip.SetSpellByID then
        GameTooltip:SetSpellByID(ID.SpellID(id))
        return true
    end
    if ID.IsItem(id) and GameTooltip.SetItemByID then
        GameTooltip:SetItemByID(id)
        return true
    end
    return false
end

-- Fallback for a macro with no resolvable pick: the name, plus the body text so
-- the button is never a mystery. MacroIndex returning 0 means "no such macro",
-- which is a skip and not an index-0 call.
-- The two lines are the skin's tooltip title and value colors (skinning-§7: the lines this
-- addon writes take the skin; the GameTooltip frame stays the client's).
local function setTooltipFromMacro(macroName)
    local tr, tg, tb = KCM.SkinColor("gtip.title")
    GameTooltip:SetText(macroName or "", tr, tg, tb)
    local idx = MD.MacroIndex(macroName)
    if idx ~= 0 and GetMacroInfo then
        local _, _, body = GetMacroInfo(idx)
        if body and body ~= "" then
            local r, g, b = KCM.SkinColor("gtip.value")
            GameTooltip:AddLine(body, r, g, b, true)
        end
    end
end

-- A composite (AIO) macro stores no pick, so ask MacroManager which step its
-- `#showtooltip` is showing. Resolved at hover time only: it ranks the
-- sub-categories, which is fine once per hover but not on every refresh tick,
-- so Count and Cooldown deliberately do not route through here. MD.IsEmpty does run on a
-- refresh, and passes a `pickFor` that ranks nothing. `inCombat` picks the half; nil reads lockdown.
local function compositePickFor(macroName, inCombat, pickFor)
    local MM, cats = KCM.MacroManager, KCM.Categories
    if not (MM and MM.CompositeDisplayPick and cats and cats.LIST) then return nil end
    for _, cat in ipairs(cats.LIST) do
        if cat.macroName == macroName then
            if not cat.composite then return nil end
            if inCombat == nil then inCombat = InCombatLockdown and InCombatLockdown() or false end
            return MM.CompositeDisplayPick(cat, inCombat, pickFor)
        end
    end
    return nil
end

-- The pick a sub-category's own macro already stores, so asking an AIO macro costs no ranking.
local function storedPick(refKey)
    local cat = KCM.Categories and KCM.Categories.Get and KCM.Categories.Get(refKey)
    return cat and MD.PickID(cat.macroName) or nil
end

--- Whether a macro has nothing to use, for the bar's *Empty button opacity* (settings review
--- 2026-12-30, D-2): no stored pick, and for an AIO macro no step in its current half either.
--- `inCombat` names the half for a caller at the combat edge, where lockdown does not answer yet.
--- @param macroName string
--- @param inCombat boolean|nil
--- @return boolean
function MD.IsEmpty(macroName, inCombat)
    if MD.PickID(macroName) then return false end
    return compositePickFor(macroName, inCombat, storedPick) == nil
end

-- Point GameTooltip at whatever the macro currently resolves to. Item and spell
-- picks get their real in-game tooltip, and so does the step an AIO macro is
-- showing; anything unresolved falls back to the macro name plus its body so
-- the button is never a mystery.
--
-- `place` is where it opens: the bar slot passes MD.PlaceBody (owned at
-- ANCHOR_NONE, placed after Show, beside the bar's group); with none (the
-- Macros page's drag icon, a Settings canvas page the placement rule does not
-- bind) it keeps the canvas's ANCHOR_RIGHT.
function MD.SetTooltip(owner, macroName, place)
    if not (GameTooltip and owner) then return end
    if place then ownForPlacement(owner) else GameTooltip:SetOwner(owner, "ANCHOR_RIGHT") end
    local id = MD.PickID(macroName) or compositePickFor(macroName)
    if not setTooltipForID(id) then
        setTooltipFromMacro(macroName)
    end
    -- Show() runs on every path including the fallback — an early return that
    -- skipped it would leave a stale tooltip anchored to the button.
    GameTooltip:Show()
    if place then place(GameTooltip, owner) end
end

-- Put a KCM macro on the cursor, for both drag surfaces (the macro-bar slot and
-- the settings drag icon).
--
-- PickupMacro is PROTECTED: calling it under InCombatLockdown() raises
-- ADDON_ACTION_BLOCKED and the drag dies with a Lua error in the user's face.
-- So the combat case is a refusal with a chat line, the same shape the settings
-- panel and the macro bar use when combat blocks them. Returns true only when
-- the macro actually reached the cursor.
function MD.Pickup(macroName)
    local idx = MD.MacroIndex(macroName)
    if idx == 0 or not PickupMacro then return false end
    if InCombatLockdown and InCombatLockdown() then
        if KCM.State and KCM.State.debug and KCM.Debug then
            KCM.Debug("Cmd", "pickup %s refused: in combat", macroName)
        end
        if KCM.Say then
            KCM.Say("in combat — drag a macro to an action bar once combat ends.")
        end
        return false
    end
    PickupMacro(idx)
    return true
end
