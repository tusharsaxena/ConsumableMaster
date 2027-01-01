-- modules/MacroBar.lua — the CM-only macro bar.
--
-- A movable container holding one SecureActionButtonTemplate slot per managed
-- category (modules/MacroBarButton.lua), each with an optional hover flyout
-- (modules/MacroBarFlyout.lua). On and unlocked by default; everything about it
-- lives in db.profile.macroBar and is edited from the Macro Bar settings tab,
-- `/cm bar`, or `/cm set macroBar.*`.
--
-- Combat contract (the reason this file is structured the way it is):
--   * Creating slots, anchoring them, and showing/hiding them are all
--     protected-frame operations. Every one of them funnels through Update(),
--     which defers to PLAYER_REGEN_ENABLED when InCombatLockdown() is true
--     (KCM:OnRegenEnabled -> FlushPending), so no addon code ever pokes a
--     protected frame mid-fight.
--   * Combat-conditional visibility is NOT done with Show/Hide for that exact
--     reason — it is handed to RegisterStateDriver, so Blizzard's secure
--     environment performs the toggle and the bar can appear/disappear mid-
--     fight with no taint.
--   * The hover fade uses SetAlpha, which is unprotected and safe in combat.
--     Faded slots stay clickable; that is intentional.
--   * Every Show and Hide of the bar goes through the library's fader
--     (LibKa0s-Widgets-1.0 WidgetsFade; standalone-windows, *Fading in and
--     out*), owner this addon's folder, so it fades by the General page's
--     Window tab. The bar is SECURE to the fader (it parents SecureAction
--     buttons): it fades IN only and hides at once, so no fade ever delays a
--     protected state change, and the fader refuses both calls in combat. The
--     state driver's own toggles are the secure environment's and never fade.
--
-- Slot -> category binding is fixed at creation, so nothing here ever writes a
-- secure attribute after the fact. Reordering only moves anchors.

local addonName, NS = ...
local KCM = NS
KCM.MacroBar = KCM.MacroBar or {}
local MB = KCM.MacroBar

-- The perf probe, a LOAD-TIME upvalue rather than a KCM lookup inside the
-- bracket (performance-§2). core/PerfSetup.lua sits near the top of the TOC's
-- # Core section, far ahead of this file. Nil-tolerant for the same reason it is
-- in core/ConsumableMaster.lua: a build without the vendored library publishes
-- no harness at all, and the bar must not care.
local Perf = KCM.Perf

-- The drag-handle widget, a LOAD-TIME upvalue for the same reason Perf is: the
-- TOC's `# Libraries` section loads libs\LibKa0s\LibKa0s.xml long before this
-- file, so the shell is registered by the time this runs, and a build without it
-- answers nil once here rather than on every rebuild of the bar. Nil-tolerant on
-- BOTH rungs -- the major may be absent, and a copy vendored before v1.48.0
-- carries the shell with no `DragHandle` at all; see buildBar for what a build
-- like that draws instead.
local Widgets = LibStub and LibStub("LibKa0s-Widgets-1.0", true)

local BAR_NAME       = "KCMMacroBar"
local LAYERS         = KCM.Constants.LAYERS   -- core/Constants.lua: the one layers table
local FADE_THROTTLE  = 0.1    -- seconds between mouse-over polls in fade mode
local BACKDROP_TEX   = [[Interface\Buttons\WHITE8X8]]
-- No handle number is this file's any more. The strip's height, padding, mark
-- sizes and its gap from the bar (the HANDLE_GAP of 2 this file kept until PS-CM)
-- are `Widgets.DRAG_HANDLE`'s, and where the strip sits is the place spec's (see
-- buildBar).

local bar                     -- container frame, nil until first build
local buttons = {}            -- catKey -> button frame
local pendingUpdate = false   -- an Update() was requested during combat

local function cfg()
    return KCM.MacroBarModel and KCM.MacroBarModel.Config() or nil
end

local function inCombat()
    return InCombatLockdown and InCombatLockdown() and true or false
end

local function isDebugOn()
    return KCM.State and KCM.State.debug and KCM.Debug and true or false
end

-- Park bar work for combat's end (debug-logging-§8's deferred work). The line
-- lands on the not-held -> held EDGE only: a fight re-requests the same work on
-- every refresh, and one hold is one line. MB.FlushPending logs its release.
local function holdUpdate(why)
    if not pendingUpdate and isDebugOn() then
        KCM.Debug("Bar", "%s held for combat", why)
    end
    pendingUpdate = true
end

-- Whether the bar shows, and why (`[Bar] hidden: visibility never`), logged when the answer moves
-- and never on a pass that left it alone.
local function traceVisibility()
    if not (isDebugOn() and KCM.DebugChanged) then return end
    local BM = KCM.MacroBarModel
    local state, why = BM.VisibilityResult()
    if state == "hidden" then
        KCM.DebugChanged("bar.visibility", "Bar", "hidden: %s", why)
    else
        KCM.DebugChanged("bar.visibility", "Bar", "%s: %s, %s slots", state, why, #BM.Visible())
    end
end

-- The addon-wide master controls (options-ui-§15), read off db.profile rather
-- than off the bar's own config: they are a different setting from
-- `macroBar.scale` / `macroBar.alpha`, and the two COMPOSE. A player who has
-- scaled the whole addon down and then sized this bar within it gets the product
-- of the two, which is what "master" means; letting either win would make one of
-- the two sliders do nothing at one end of the other's range.
local function master()
    return (KCM.db and KCM.db.profile) or nil
end

local function masterScale()
    local p = master()
    return tonumber(p and p.scale) or 1
end

local function masterAlpha()
    local p = master()
    return tonumber(p and p.alpha) or 1
end

-- ---------------------------------------------------------------------------
-- Container
-- ---------------------------------------------------------------------------

-- Place the drag strip again (PS-CM, LibKa0s#120's place spec). The strip is
-- built with `place` and no `onDrop`, so the library places it by itself only on
-- its own show and hide and on the bar's OnSizeChanged. Every other move is this
-- file's to follow: a drag stop (savePosition), a position reset
-- (MB.ResetPosition), and the lock (applyLock), which MB.Update runs after the
-- position and the layout, so a layout pass and a profile change re-place once,
-- at the new size. A programmatic move fires no script, so none of these may be
-- left to the library. `Place` re-reads the growth, re-decides the flip at the
-- screen's edge and refits the width, floored at the bar's.
local function placeHandle()
    local handle = bar and bar.handle
    if handle and handle.Place then handle:Place() end
end

local function savePosition()
    if not bar then return end
    placeHandle()
    local c = cfg()
    if not c then return end
    local point, _, relPoint, x, y = bar:GetPoint(1)
    if not point then return end
    c.point, c.relPoint, c.x, c.y = point, relPoint, x, y
end

local function applyPosition()
    if not bar then return end
    local c = cfg() or {}
    bar:ClearAllPoints()
    bar:SetPoint(c.point or "CENTER", UIParent, c.relPoint or "CENTER",
        tonumber(c.x) or 0, tonumber(c.y) or 0)
end

-- The alpha the bar RESTS at now: its own opacity, or its faded opacity while
-- Fade unless hovered is on and the pointer is off it, times the master
-- opacity. One reading for three readers: the hover poll below, applyAlpha, and
-- the library's fader, which ends every fade-in here (its `spec.alpha`, so an
-- opacity change is never overwritten by a stale resting alpha).
local function targetAlpha(frame)
    local c = cfg() or {}
    local a
    if c.fadeUnlessHover and not (frame and frame:IsMouseOver()) then
        a = tonumber(c.fadeAlpha) or 0.15
    else
        a = tonumber(c.alpha) or 1
    end
    return a * masterAlpha()
end

-- "in" while the fader ramps the bar up after a show, else nil. Read by the two
-- alpha writers so neither jumps the ramp; the fader ends it at targetAlpha.
local function fading(frame)
    return Widgets and Widgets.FadeIsFading and Widgets.FadeIsFading(frame) or nil
end

-- Show and hide the bar through the fader (owner: this addon's folder), the
-- plain calls on a Widgets without one. Every Show and Hide below is one of
-- these: a bare Show during a fade the fader cannot see.
local function showBar()
    if Widgets and Widgets.FadeShow then Widgets.FadeShow(bar, addonName) else bar:Show() end
end

local function hideBar()
    if Widgets and Widgets.FadeHide then Widgets.FadeHide(bar, addonName) else bar:Hide() end
end

-- Poll-based hover detection. IsMouseOver() works regardless of whether the
-- frame itself is mouse-enabled, so it reports hover over the slots too — which
-- an OnEnter/OnLeave pair on the container alone would not.
local function fadeTick(self, elapsed)
    self._fadeAccum = (self._fadeAccum or 0) + elapsed
    if self._fadeAccum < FADE_THROTTLE then return end
    self._fadeAccum = 0
    if not cfg() or fading(self) then return end
    local target = targetAlpha(self)
    if self:GetAlpha() ~= target then self:SetAlpha(target) end
end

-- ---------------------------------------------------------------------------
-- The bar's tooltip window group (AD-92-CM, LibKa0s#92; WowAddonStandards
-- standalone-windows, *Tooltip placement*)
--
-- A slot's and a flyout entry's tooltips are BODY tooltips: they open beside
-- the WHOLE display (core/MacroDisplay.lua's MD.PlaceBody, the library's
-- PlaceBeside), never over a part of it. The display is the bar plus the
-- frames that hang off it: the drag strip above it while unlocked and every
-- open flyout. buildBar registers the bar as a window group whose companions
-- are those frames, read again on each hover so a hidden strip or a closed
-- flyout drops out (the library keeps only the shown ones).
--
-- The drag strip's own four tooltips (the strip's, the ?'s, the X's and the
-- settings mark's) are CHROME: the strip is the bar's title bar, so they are
-- attached centered ABOVE the strip, below only without room above, by the
-- widget's own placement (LibKa0s WidgetsDragHandleTip, the library's
-- PlaceAttached). The spec below hands the widget no `tooltipPlace`. From
-- TP-CM-02 until AD-92-CM that hook was MB.PlaceTooltipBeside, which opened
-- them beside the strip; it is retired.
-- ---------------------------------------------------------------------------

--- The frames docked to `frame` (the bar) for tooltip placement: its drag strip
--- and every flyout built (the library keeps the shown ones). A flyout whose own
--- shown flag outlived its slot's hide (IsShown is the frame's own flag, not
--- whether it draws) is left out by IsVisible, so it never widens the group.
local function tipCompanions(frame)
    local out = {}
    if frame.handle then out[#out + 1] = frame.handle end
    local FO = KCM.MacroBarFlyout
    for _, flyout in ipairs(FO and FO.Built and FO.Built() or {}) do
        if not flyout.IsVisible or flyout:IsVisible() then out[#out + 1] = flyout end
    end
    return out
end

--- Register `frame` (the bar) as a tooltip window group with tipCompanions.
--- Read at call time: a build without the major registers nothing and every
--- body tooltip falls back to attaching above its element.
local function registerTipGroup(frame)
    local Tip = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)
    if type(Tip) == "table" and type(Tip.SetGroup) == "function" then
        Tip.SetGroup(frame, function() return tipCompanions(frame) end)
    end
end

-- The drag handle's close mark (X-01, X-02). It turns off the smallest thing the
-- strip drags -- this bar -- through MB.SetEnabled, the same write as
-- `/cm bar off` and the Macro Bar page's Enabled row. Never `profile.enabled`:
-- that stops the macro writes the player's own action bars rely on. The lock
-- and the position are untouched, so `/cm bar on` puts the bar back where it
-- was, and in combat the hide waits for combat end like any other bar-off
-- (MB.ApplyEnabled). A refused write says nothing here: nothing was hidden.
local function closeBar()
    if not MB.SetEnabled(false) then return end
    KCM.Say(KCM.L["Macro bar hidden. /cm bar on brings it back."])
end

-- The drag handle's settings mark (AF-STRIP-CM; the owner's ruling of
-- 2026-11-19: a strip's gear opens that display's own settings). The bar's
-- page is the Macro Bar subcategory, panelKey "macrobar" (settings/MacroBar.lua),
-- opened through KCM.Options.Open, the launcher's opener with a page named.
-- Resolved at click time: settings/ loads after this file. An open that did
-- not happen says why: the library prints its own combat refusal, and a build
-- with no panel gets the launcher's line.
local function openBarSettings()
    local Options = KCM.Options
    if not (Options and Options.Open) then
        KCM.Say("Settings panel unavailable.")
        return
    end
    Options.Open("macrobar")
end

local function buildBar()
    local frame = CreateFrame("Frame", BAR_NAME, UIParent, "BackdropTemplate")
    -- Built HIDDEN, so the first show is the fader's and fades in like every
    -- later one (applyVisibility shows it, or hands it to the state driver).
    frame:Hide()
    -- The fader (WidgetsFade minor 1): this addon's config, SECURE (fade in only,
    -- hide at once, nothing in combat; see the combat contract at the top), and
    -- the resting alpha read from the bar's opacity settings at every fade.
    if Widgets and Widgets.Fader then
        Widgets.Fader(frame, { owner = addonName, secure = true, alpha = targetAlpha })
    end
    frame:SetFrameStrata(LAYERS.STRATA.HUD)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        local c = cfg()
        if not c or c.locked then return end
        self:StartMoving()
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        savePosition()
    end)

    -- Unlocked hint: a translucent gold wash over the whole bar so it is
    -- obvious which frame is grabbable. A CHILD FRAME above every slot's band
    -- (LEVEL.WASH), not a texture on the bar: a region on the bar draws under
    -- every child button, so the old texture showed only in the padding and
    -- spacing gaps and not at all on a bar with neither. Mouse-off, so the slots
    -- under it still take clicks and drag-swaps.
    local wash = CreateFrame("Frame", BAR_NAME .. "Wash", frame)
    wash:SetAllPoints(frame)
    wash:SetFrameLevel(frame:GetFrameLevel() + LAYERS.LEVEL.WASH)
    wash:EnableMouse(false)
    wash.tex = wash:CreateTexture(nil, "OVERLAY")
    wash.tex:SetAllPoints(wash)
    -- Painted by applyLock from `menu.hover` (Ka0s Default's is this gold at
    -- 0.15 exactly, the inventory's D4), so a skin switch repaints it.
    wash:Hide()
    frame.moveHint = wash

    -- Drag handle. A labeled strip centered on the bar's edge (above it, or
    -- under it for a bar that grows up), shown only while unlocked. It exists
    -- because a full bar leaves no bare container to grab -- every pixel inside
    -- is a button, and a button swallows the drag to run PickupMacro. The handle is a sibling grab point with no such conflict.
    --
    -- THE STRIP ITSELF IS THE LIBRARY'S NOW (LibKa0s-Widgets-1.0 `DragHandle`,
    -- version 9.2). The dark fill and gold edge, the centered gold label, the
    -- help mark and its texture ladder, the two drag scripts, the three-band
    -- tooltip and the width arithmetic were all written out here and were the
    -- same widget AuraMaster drew over each of its containers. What this file
    -- still owns is what it always should have: every string, when it shows
    -- (applyLock), whether a drag is allowed (`canDrag`, which asks the lock) and
    -- where the moved bar is saved (savePosition). Where the strip sits and how
    -- wide it is moved into the library too, with the place spec (PS-CM).
    --
    -- A BUILD WITHOUT THE WIDGET DRAWS NO STRIP, and that is the decision rather
    -- than an oversight: a hand-built fallback here would be the second copy the
    -- adoption exists to delete, and it would be the copy nobody looks at.
    -- Nothing raises -- `bar.handle` stays nil and applyLock already guards on it
    -- -- and the bar can still be placed: the bar frame's own OnDragStart still
    -- moves it from any pixel the slots leave bare, and a reset (`/cm bar reset`,
    -- the General page's Reset position) still puts back the default. `/cm set`
    -- cannot reach the position: point, relPoint, x and y have no schema row.
    local handle = Widgets and Widgets.DragHandle and Widgets.DragHandle(frame, {
        name      = BAR_NAME .. "Handle",
        -- The skin owner (skinning-§1): this addon's folder, so the strip's fill, edge, label and
        -- mark tints come from the skin it wears (WidgetsDragHandle minor 6).
        owner     = addonName,
        label     = KCM.L["Consumable Master"],
        moveFrame = frame,
        -- The last rung of the mark's ladder is the widget's own, and it is the
        -- same Blizzard texture this file used to name: a nil here falls back
        -- there rather than drawing nothing.
        helpIcon  = KCM.Icon and KCM.Icon("ph:question") or nil,
        -- Dragging is the LOCK's business, not the handle's. The bar's own
        -- OnDragStart asks the lock; the handle asks it too, so nothing that
        -- reaches the handle on a locked bar can move it.
        canDrag = function()
            local c = cfg()
            return not (not c or c.locked)
        end,
        onDragStop = savePosition,
        -- The place spec (WidgetsDragHandle 18, LibKa0s#120; PS-CM). The library
        -- puts the strip centered on the edge the bar grows away from, `GAP` (2)
        -- clear: under the bar while Vertical growth direction is Up (the first row is at
        -- the bottom then), on top otherwise, and on the other edge when that one
        -- would leave the screen. Its width is max(the bar's width, its own label
        -- and marks). `grow` is a getter, so a growth change is read on the next
        -- placement. No `onDrop` and no `snap`: savePosition keeps saving the
        -- bar's own point, so a saved position means what it always did. Without
        -- `onDrop` the library places only on show, hide and the bar's resize,
        -- so placeHandle follows every other move.
        place = {
            extent = frame,
            grow   = function() return (cfg() or {}).growthV end,
        },
        -- The bar fades by setting (alpha, fade unless hovered, the master
        -- alpha); the strip does not, so the one control that moves the bar is
        -- never a near-invisible click target (frame-layering-§2, DragHandle
        -- minor 5).
        ignoreParentAlpha = true,
        -- The close mark, in the strip's corner (Widgets 10.3; the corner from
        -- DragHandle minor 15). Its tooltip carries both ways back: the chat
        -- line's slash and the Macro Bar page's Enabled row. The line names
        -- /cm config, not the gear: once the X is clicked the strip is gone.
        onClose      = closeBar,
        closeIcon    = KCM.Icon and KCM.Icon("close") or nil,
        closeTooltip = {
            title  = KCM.L["Hide the macro bar"],
            body   = {
                KCM.L["Click to hide the macro bar. Its layout and position are kept."],
                KCM.L["/cm bar on brings it back."],
                KCM.L["Or tick Enable macro bar on the Macro Bar settings page (/cm config, then Macro Bar)."],
            },
        },
        -- The settings mark, left of the X (DragHandle minor 14, LibKa0s#86,
        -- AD-86-CM; on by default from minor 15). A function (AF-STRIP-CM):
        -- the bar's own page, not the addon's root, which is where `true`
        -- took it through LibKa0s-Core-1.0's opener registry.
        settings        = openBarSettings,
        settingsIcon    = KCM.Icon and KCM.Icon("settings") or nil,
        settingsTooltip = {
            title = KCM.L["Open settings"],
            body  = { KCM.L["Click to open the Macro Bar settings."] },
        },
        -- No `tooltipPlace`: all four tooltips (the strip's, the ?'s, the X's
        -- and the settings mark's) are the widget's to place, attached above the
        -- strip (AD-92-CM). No descriptor names an owner or an anchor.
        -- The STRIP's tooltip: titled for the addon. Its one body line is a
        -- FUNCTION rather than a string because it is read on every hover, and
        -- the lock can change between two hovers of the same strip.
        tooltip = {
            title  = KCM.L["Consumable Master"],
            body   = {
                function()
                    local locked = (cfg() or {}).locked
                    return locked and KCM.L["Locked. Unlock the bar to move it — /cm unlock."]
                        or KCM.L["Drag to move the bar."]
                end,
            },
        },
        -- The MARK's own, and the reason there are two descriptors rather than
        -- one: a different title and a different body. The blank spacer above
        -- the footer is the widget's, drawn only when a footer line survives
        -- the hover.
        helpTooltip = {
            title  = KCM.L["Macro bar"],
            body   = {
                KCM.L["Drag this handle to move the bar."],
                KCM.L["Drag a button onto another to swap them."],
                KCM.L["Drag a button off the bar to put its macro on an action bar."],
            },
            footer = {
                KCM.L["Only Consumable Master macros can sit on this bar."],
                function()
                    local locked = (cfg() or {}).locked
                    return locked
                        and KCM.L["Locked. Unlock the bar to drag this handle — /cm unlock."]
                        or KCM.L["Lock the bar to hide this handle — /cm lock."]
                end,
            },
        },
    }) or nil

    frame.handle = handle
    registerTipGroup(frame)

    return frame
end

-- ---------------------------------------------------------------------------
-- Apply passes. Each is safe to call repeatedly; none of them may run in
-- combat except ApplyAlpha (see the combat contract at the top).
-- ---------------------------------------------------------------------------

-- The backdrop table one config asks for. Every `~= false` here is a guard and
-- means what it says: the rows default to ON, so a profile that has never been
-- to the Macro Bar page (nil) draws the fill and the edge, and only an explicit
-- false takes one away.
--
-- Border style comes from LibSharedMedia (same picker the buttons use), so the
-- bar frame and its slots can be given a matching edge, or from a skin that states
-- a real `bar.borderStyle` (BB.BarEdge; the flyout panel reads the same).
local function backdropFor(c, edgeFile, size)
    return {
        bgFile   = c.barBackdrop ~= false and BACKDROP_TEX or nil,
        edgeFile = edgeFile,
        edgeSize = math.max(1, tonumber(size) or 4),
    }
end

local function applyBackdrop()
    if not (bar and bar.SetBackdrop) then return end
    local c = cfg() or {}
    local BB = KCM.MacroBarButton
    -- Show border is read through BB.BarEdge, never ahead of it: a real style in a
    -- skin draws with the stored toggle off.
    local edgeFile, size = BB.BarEdge(c)
    if c.barBackdrop == false and not edgeFile then
        bar:SetBackdrop(nil)
        return
    end
    bar:SetBackdrop(backdropFor(c, edgeFile, size))
    -- The skin's color while its companion is on, else the stored swatch over the
    -- setting's own shipped default (defaults/Profile.lua), never re-typed here.
    if c.barBackdrop ~= false then
        bar:SetBackdropColor(BB.Swatch(c.barBackdropColor, c.useClassColorBarBackdrop,
            c.barBackdropColorFromSkin, "bar.bg", "barBackdropColor"))
    end
    if edgeFile or c.barBorder ~= false then
        bar:SetBackdropBorderColor(BB.Swatch(c.barBorderColor, c.useClassColorBarBorder,
            c.barBorderColorFromSkin, "bar.border", "barBorderColor"))
    end
end

local function applyAlpha()
    if not bar then return end
    local c = cfg() or {}
    bar:SetScript("OnUpdate", c.fadeUnlessHover and fadeTick or nil)
    -- A fade-in under way is left to the fader, which ends it at targetAlpha.
    if not fading(bar) then bar:SetAlpha(targetAlpha(bar)) end
end

local function applyLock()
    if not bar then return end
    local c = cfg() or {}
    local unlocked = not c.locked
    bar:EnableMouse(unlocked)
    -- An unprotected texture on a mouse-off child, so safe in combat too.
    local tex = bar.moveHint.tex
    if tex and tex.SetColorTexture then tex:SetColorTexture(KCM.SkinColor("menu.hover")) end
    if unlocked then bar.moveHint:Show() else bar.moveHint:Hide() end
    -- The strip shows while unlocked. Its place and its width (never narrower
    -- than the bar, so a one-button bar still gets a grabbable strip) are the
    -- place spec's: `Place` after the show, because a strip already shown fires
    -- no OnShow, and this pass also follows a layout pass that resized the bar.
    --
    -- Called from HERE and not from the widget: geometry beside a protected
    -- frame is this file's to schedule (see the combat contract at the top).
    local handle = bar.handle
    if handle then
        handle:SetShown(unlocked)
        placeHandle()
    end
end

-- Secure visibility driver. ALWAYS clears the driver entirely so a plain
-- Show()/Hide() governs; the two combat modes hand the toggle to Blizzard's
-- secure state manager so it also works mid-fight.
local function applyVisibility()
    if not bar then return end
    local c = cfg() or {}
    if UnregisterStateDriver then UnregisterStateDriver(bar, "visibility") end
    -- Through MacroBarModel.IsEnabled for the reason MB.Update takes that route:
    -- a stood-down addon draws nothing, and a second reading of `c.enabled` here
    -- would be a rung of the ladder that had not heard about it.
    if not (KCM.MacroBarModel.IsEnabled and KCM.MacroBarModel.IsEnabled()) then
        hideBar()
        return
    end
    -- The addon-wide General visibility and this bar's own Combat visibility are
    -- INTERSECTED, in one pure function, rather than one of them being applied and
    -- the other quietly ignored -- see MacroBarModel.ResolveVisibility. The lock
    -- goes in too: the unlocked bar is the test mode and shows out of combat.
    local p = master() or {}
    local driver = KCM.MacroBarModel.ResolveVisibility(p.visibility, c.combatMode, not c.locked)
    if driver == "hide" then
        hideBar()
    elseif driver == "show" then
        showBar()
    elseif RegisterStateDriver then
        -- Out of combat, the driver's out-of-combat half goes through the fader
        -- FIRST: the secure environment would otherwise show the bar at once and
        -- unfaded (anti-pattern #134), and the unlock under General Never, the test
        -- mode's own show, is exactly such a show. A secure hide is at once either
        -- way, but hideBar also ends a running ramp. The driver then finds the bar
        -- already in that state and keeps only the in-combat half, which stays the
        -- secure environment's. docs/test-sim/2026-12-16 TS-1.
        if not inCombat() then
            if driver:find("; show$") then showBar()
            elseif driver:find("; hide$") then hideBar() end
        end
        RegisterStateDriver(bar, "visibility", driver)
    else
        showBar()
    end
end

local function applyLayout()
    if not bar then return end
    local c = cfg() or {}
    local visible = KCM.MacroBarModel.Visible()
    local grid = KCM.MacroBarLayout.Grid(#visible, c)

    bar:SetScale((tonumber(c.scale) or 1) * masterScale())
    bar:SetSize(grid.width, grid.height)

    for _, btn in pairs(buttons) do btn:Hide() end
    for i, key in ipairs(visible) do
        local btn = buttons[key]
        local pos = grid.positions[i]
        if btn and pos then
            KCM.MacroBarButton.ApplyStyle(btn, c)
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", bar, "TOPLEFT", pos.x, pos.y)
            btn:Show()
        end
    end
end

-- ---------------------------------------------------------------------------
-- Public surface
-- ---------------------------------------------------------------------------

function MB.Refresh()
    if not bar then return end
    local c = cfg() or {}
    -- Icons and counts are unprotected, so they track the macro rewrite even
    -- mid-fight. Flyout CONTENT can't: binding an entry writes a secure
    -- attribute. Queue it for regen instead, which is why a flyout's entries are
    -- frozen for the duration of a fight (see modules/MacroBarFlyout.lua).
    local combat = inCombat()
    -- One scoreCache per out-of-combat refresh, shared by every slot's flyout:
    -- HP_POT's slot and the HP_AIO composite's rank the same potions, and each
    -- candidate's item fields are filled once, not once per slot that lists it
    -- (CM-R-03). A local, never stored on the module, so the next refresh (a
    -- bag change, a spec change) ranks from fresh data.
    local scoreCache = not combat and { fields = {} } or nil
    for _, btn in pairs(buttons) do
        KCM.MacroBarButton.Refresh(btn)
        -- Hidden slots (macros toggled off the bar) have nothing to show, so
        -- skip the candidate walk for them entirely.
        if not combat and KCM.MacroBarFlyout and btn:IsShown() then
            KCM.MacroBarFlyout.Apply(btn, c, scoreCache)
        end
    end
    if combat and c.flyout then holdUpdate("flyout rebuild") end
end

--- Ask each button again whether it has nothing to use, at the edge of a fight: an AIO macro's two
--- halves differ, and no macro is rewritten there to refresh the bar. `fighting` is the side being
--- entered. Nothing at 100%, the default *Empty button opacity*.
function MB.RefreshEmpty(fighting)
    local c = bar and cfg()
    if not c or (tonumber(c.emptyAlpha) or 1) >= 1 then return end
    for _, btn in pairs(buttons) do KCM.MacroBarButton.FadeEmpty(btn, c, fighting) end
end

-- The one path that runs at near-frame frequency in combat: SPELL_UPDATE_COOLDOWN
-- and BAG_UPDATE_COOLDOWN both land here, and each one walks every bar button
-- plus every shown flyout row. That makes it the bucket worth attributing when a
-- perf capture shows a delta.
--
-- The gate is an upvalue read, a nil test and a field read when no capture is
-- running — no table lookup through KCM at all — and it MUST be a gate:
-- Note() records unconditionally, so an ungated bracket would accumulate outside
-- any window and poison the next report.
function MB.RefreshCooldowns()
    if not bar then return end
    local t0 = (Perf and Perf.on) and debugprofilestop() or nil
    for _, btn in pairs(buttons) do
        KCM.MacroBarButton.RefreshCooldown(btn)
        -- Flyout cooldowns too: a potion's cooldown starting mid-fight is the
        -- common case, and repainting a Cooldown frame is unprotected.
        if KCM.MacroBarFlyout then KCM.MacroBarFlyout.RefreshCooldowns(btn) end
    end
    if t0 then Perf.Note("cooldown", debugprofilestop() - t0) end
end

-- Build (once) the container and every slot. Slots are created for ALL
-- categories, not just the visible ones, so toggling a macro on later is a
-- Show() rather than a mid-session secure-frame creation.
local function ensure()
    if not bar then
        bar = buildBar()
        applyPosition()
    end
    -- Frame names are keyed by the slot's ORDER INDEX at creation time, which
    -- is stable enough to be unique (every category is created in one pass) and
    -- gives /framestack a readable name.
    for i, key in ipairs(KCM.MacroBarModel.Order()) do
        if not buttons[key] then
            local btn = KCM.MacroBarButton.Create(bar, key, i)
            if btn then buttons[key] = btn end
        end
    end
end

-- The single seam every caller uses after mutating db.profile.macroBar.
-- Deferred wholesale when in combat: the frame work below is protected.
function MB.Update()
    if not KCM.MacroBarModel then return false end
    local c = cfg()
    if not c then return false end
    -- One combat gate for the whole function, including the disable path: both
    -- Hide() and the anchoring below touch protected frames.
    if inCombat() then
        holdUpdate("update")
        return false
    end
    -- ONE SHOW LADDER for both reasons the bar can be off: the player's own
    -- `macroBar.enabled` row and the addon standing down (slash-commands-§7).
    -- MacroBarModel.IsEnabled answers for both, so this branch cannot disagree
    -- with the one the refresh subscription takes.
    if not (KCM.MacroBarModel.IsEnabled and KCM.MacroBarModel.IsEnabled()) then
        if bar then
            if UnregisterStateDriver then UnregisterStateDriver(bar, "visibility") end
            -- The flyouts' `kcmCombat` attribute drivers are secure-side
            -- subscriptions too; the frames are kept, the drivers come off.
            if KCM.MacroBarFlyout then KCM.MacroBarFlyout.StandDown() end
            -- The fade tick is an OnUpdate, and an OnUpdate left on a frame is a
            -- timer that is still going to wake up. Cleared rather than left
            -- armed to find a hidden bar.
            bar:SetScript("OnUpdate", nil)
            hideBar()
        end
        traceVisibility()
        return true
    end
    ensure()
    applyPosition()
    applyBackdrop()
    applyLayout()
    applyLock()
    applyVisibility()
    traceVisibility()
    -- Re-arm what the disable branch took off. Idempotent on a bar that never
    -- stood down: re-registering a driver replaces it.
    if KCM.MacroBarFlyout then KCM.MacroBarFlyout.StandUp() end
    applyAlpha()
    MB.Refresh()
    return true
end

-- Called from KCM:OnRegenEnabled alongside MacroManager.FlushPending.
function MB.FlushPending()
    if not pendingUpdate then return false end
    pendingUpdate = false
    if isDebugOn() then KCM.Debug("Bar", "flushed the held update") end
    return MB.Update()
end

-- Read-only, for the diagnostics report (debug-logging-§14, DX-CM): is an Update()
-- waiting on combat end? The flag stays file-local so nothing but Update and
-- FlushPending can move it.
function MB.IsUpdatePending()
    return pendingUpdate
end

-- ---------------------------------------------------------------------
-- The two Bar-section flags: one write path, two apply halves
-- ---------------------------------------------------------------------
--
-- CM-R-05. `macroBar.enabled` and `macroBar.locked` are schema rows like every
-- other `macroBar.*` field, and options-ui-§1 wants one write seam per setting.
-- These two used to have two: the page's checkbox went through
-- Helpers.SetAndRefresh, while `/cm bar on|off|lock|unlock` assigned
-- `c.enabled` / `c.locked` here directly. The consequences were both real —
-- `/cm bar lock` with the Macro Bar page open left the checkbox showing the old
-- state until the page was rebuilt, and `macroBar.locked` had no `onChange`, so
-- `/cm set macroBar.locked true` wrote the flag and never applied it.
--
-- Now: `MB.Apply*` are apply-only and are what settings/MacroBar.lua's two rows
-- name as their `onChange`. `MB.Set*` are write-then-apply and route through
-- the schema seam, so validation, the onChange and the panel's in-place
-- re-sync all happen exactly once no matter who called.

-- Apply-only. The value is already in the profile; make the screen agree.
function MB.ApplyEnabled()
    local c = cfg()
    if not c then return false end
    local applied = MB.Update()
    if not applied and inCombat() then
        KCM.Say("in combat — the macro bar will %s when combat ends.",
            c.enabled and "appear" or "hide")
    end
    return true
end

-- Apply-only. EnableMouse and a texture toggle on the (unprotected) container
-- are safe mid-combat; only anchoring and visibility have to wait for regen.
-- Visibility re-runs because the lock is one of its inputs (the unlocked bar is
-- the test mode, MacroBarModel.ResolveVisibility); in combat the state-driver
-- change is protected, so it is parked for regen like any other update.
function MB.ApplyLock()
    if not bar then return true end
    applyLock()
    if inCombat() then
        holdUpdate("lock visibility")
    else
        applyVisibility()
        traceVisibility()
    end
    return true
end

-- THE write path for both flags. Schema:Set is the published unified setter
-- (architecture-§5); it validates, writes through Helpers.Set, fires the row's
-- onChange — which is the matching MB.Apply* above — and re-syncs the open
-- page's widget in place.
local function writeFlag(field, value)
    if not cfg() then return false end
    local setter = KCM.Schema
    if not (setter and setter.Set) then return false end
    return setter:Set("macroBar." .. field, value and true or false) and true or false
end

function MB.SetEnabled(on)     return writeFlag("enabled", on) end
function MB.SetLocked(locked)  return writeFlag("locked", locked) end

function MB.ResetPosition()
    local c = cfg()
    if not c then return false end
    local d = KCM.dbDefaults and KCM.dbDefaults.profile and KCM.dbDefaults.profile.macroBar or {}
    c.point, c.relPoint, c.x, c.y = d.point or "CENTER", d.relPoint or "CENTER", d.x or 0, d.y or 0
    if not bar then return true end
    if inCombat() then
        holdUpdate("position reset")      -- re-anchoring moves protected children
    else
        applyPosition()
        placeHandle()
    end
    return true
end

-- Drag-drop reorder entry point (modules/MacroBarButton.lua). Blocked in
-- combat because the relayout that follows anchors protected frames. The swap is
-- made on a copy and written WHOLE through the schema helper (architecture-§5):
-- `macroBar.order` is a row, and its onChange is what re-applies the bar.
function MB.SwapSlots(fromKey, toKey)
    local c = cfg()
    if not c then return false end
    if inCombat() then
        if isDebugOn() then KCM.Debug("Cmd", "macro bar reorder refused: in combat") end
        KCM.Say("in combat — macro bar reorder is blocked until combat ends.")
        return false
    end
    local order = KCM.MacroBarModel.Order()
    if not KCM.MacroBarModel.Swap(order, fromKey, toKey) then return false end
    local setter = KCM.Schema
    if not (setter and setter.Set and setter:Set("macroBar.order", order)) then return false end
    if KCM.Options and KCM.Options.RequestRefresh then KCM.Options.RequestRefresh() end
    return true
end

-- ---------------------------------------------------------------------------
-- Bus receivers (architecture-§4), both on the bar's own target -- two
-- DIFFERENT messages, so neither can clobber the other (CallbackHandler keys a
-- callback by message AND target).
--
-- MACROBAR_REFRESH: the pipeline publishes it after every recompute so icons
-- and counts track the freshly-written macro bodies. A repaint, nothing more.
--
-- PROFILE_CHANGED: the profile handler (core/ConsumableMaster.lua) publishes it
-- after a switch, copy or reset. Every `macroBar` field is different at once, so
-- the bar is RE-APPLIED whole -- anchor, backdrop, grid, order, shown slots,
-- lock, visibility, alpha -- through the one seam that does all of it. Update
-- takes the disable path when the incoming profile has the bar off, and defers
-- itself wholesale to regen in combat, exactly as for any other caller.
-- ---------------------------------------------------------------------------
-- Registered on a TRACKED bus target (core/Bus.lua, LibKa0s-Bus-1.0) so the
-- latch drops both registrations on the way down and replays them on the way
-- back up. The bar is
-- the one thing this addon draws, so these are feature registrations in the
-- plainest sense (slash-commands-§7).
-- A SKIN CHANGE re-applies the bar the same way (CM-03): the border families, the
-- faces, the colors and the shadow read the skin, and the wash its hover token.
-- OnLooksChanged fires after the new skin is resolved. Only a bar already built
-- is repainted -- the skin is applied in OnInitialize, before the first build,
-- which paints from the skin anyway -- and Update holds itself to regen in
-- combat, so a /cm profile verb or another addon's copy mid-fight never touches
-- a protected frame.
if KCM.Skin and KCM.Skin.OnLooksChanged then
    KCM.Skin.OnLooksChanged(function()
        if bar then MB.Update() end
    end)
end

if KCM.NewBusTarget and KCM.MSG and KCM.MSG.MACROBAR_REFRESH then
    KCM._macroBarBusTarget = KCM.NewBusTarget(function(target)
        target:RegisterMessage(KCM.MSG.MACROBAR_REFRESH, function()
            if KCM.MacroBarModel and KCM.MacroBarModel.IsEnabled() then MB.Refresh() end
        end)
        if KCM.MSG.PROFILE_CHANGED then
            target:RegisterMessage(KCM.MSG.PROFILE_CHANGED, function() MB.Update() end)
        end
    end)
end
