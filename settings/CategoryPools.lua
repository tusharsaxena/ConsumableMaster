-- settings/CategoryPools.lua — the Macros page's pooled reorder lists (FU-CM-LISTS).
--
-- What this file owns: every drag list the Macros page draws, on the library's
-- ReorderPool (LibKa0s-Widgets-1.0, WidgetsReorderPool minor 2, LibKa0s v1.139.0).
-- The owner's call C6 of Ka0sAddonsCommonTasks docs/2026-12-22-IR_FOLLOWUPS was
-- "rewrite now, option A: pool the same rows", so each row is still the AceGUI
-- widgets it was -- the handle's gutter slot, KCMItemRow, and the score and Remove
-- buttons or the In macro check box -- laid out by the same Flow layout, but held
-- by a library-owned row frame that is built once and bound again on every render:
--
--   * the HOLD. Each pooled row acquires one Flow SimpleGroup in `create` (the
--     old row widget), parents its FRAME to the row (never AddChild to the page,
--     so the page's ResetScroll never takes it), fills it once, and lays it out
--     again whenever the row's width moves. `release` gives it back. The row's
--     height is the pool's (ROW_H), its box the pool's, its handle the pool's.
--   * the REGISTRY. A page's lists live on its ctx (`ctx.kcmPools`, by name):
--     the single tab's list one per category (each tab steps its own first
--     build), a composite's two sections and Retail Poison's two lists one per
--     section slot, shared by the tabs that draw that slot. A render places the
--     named list on a fresh AceGUI holder and refreshes it; the top of every
--     render parks every list BEFORE H.ResetScroll hands the holders back to
--     AceGUI's pool (settings/StatPriority.lua's pattern, promoted as Park).
--   * the TOGGLE ROW. A composite section's and Retail Poison's rows: handle |
--     the pick's item cell | In macro. Drawn here once for both tabs.
--
-- Without the library (options-ui-§18) every list draws as it did: plain Flow
-- rows in the page's scroll with no handle, the same fill and bind.
--
-- THE SEAM. Inward it takes the page's helpers off KCM.Settings.MacrosPage, which
-- settings/Category.lua publishes at load (the TOC loads this file right after
-- it). Outward it adds its own to the same table, which settings/CategoryComposite.lua
-- and settings/CategoryPoison.lua take as file-scope locals (they load after this
-- file) and settings/Category.lua reaches at render time.

local addonName, NS = ...
local KCM = NS
local L = KCM.L
local H = KCM.Settings.Helpers
-- Silent-mode (library-stack-§4): nothing here is reachable without the panel.
local AceGUI = LibStub("AceGUI-3.0", true)

KCM.Options = KCM.Options or {}
local O = KCM.Options

local Page = KCM.Settings.MacrosPage
local ROW_H, ROW_GAP, ROW_STRIDE = Page.ROW_H, Page.ROW_GAP, Page.ROW_STRIDE
local newRow       = Page.NewRow
local makeItemRow  = Page.MakeItemRow
local makeCheckbox = Page.MakeCheckbox
local isOwned      = Page.IsOwned

local HANDLE_ICON           = "segment"
local ITEM_ROW_RW_TOGGLE    = 0.72
local CHECK_W               = 78
-- The handle's gutter is the LIBRARY'S (lib.ROW_BOX.HANDLE_W), read and never restated, and
-- `handleSize` is not passed; this is only the rung for a library too old to publish it.
local HANDLE_W_FALLBACK = 30

--- The pooled list with minor 2's host widgets and stepped build (LibKa0s v1.139.0), or nil.
local function reorderWidgets()
    local W = LibStub and LibStub("LibKa0s-Widgets-1.0", true)
    return (W and W.ReorderPool and W.REORDER_POOL) and W or nil
end

local function handleGutter()
    local W = LibStub and LibStub("LibKa0s-Widgets-1.0", true)
    local box = W and W.ROW_BOX
    return (box and box.HANDLE_W) or HANDLE_W_FALLBACK
end

--- The handle's slot, added FIRST so Flow puts it at the left edge of the row. It only reserves the
--- gutter: the handle itself is the pool row's, anchored LEFT on the row under it.
local function renderRowHandle(hold)
    local slot = KCM.SkinAcquire(AceGUI, "SimpleGroup")
    slot:SetLayout(nil)
    slot:SetWidth(handleGutter())
    slot:SetHeight(ROW_H)
    hold:AddChild(slot)
    return slot
end

-- ---------------------------------------------------------------------
-- The hold: a pooled row's AceGUI widgets
-- ---------------------------------------------------------------------

--- Lay the hold out at the row's width, when it has one and it moved: the item cell's width is
--- relative, so Flow needs the width before it can place anything.
local function fitHold(row, w)
    w = w or row:GetWidth()
    if not (type(w) == "number" and w > 0) or w == row.kcmHoldW then return end
    row.kcmHoldW = w
    row.kcmHold:SetWidth(w)
    row.kcmHold:DoLayout()
end

--- The Flow group a pooled row's widgets go in, parented to the row by FRAME only. AceGUI's own
--- SetParent order (nil first, then the frame) so the group takes the row's strata and level, and
--- before any child is added, so each child's AddChild levels it under the group.
local function holdRow(row)
    local hold = KCM.SkinAcquire(AceGUI, "SimpleGroup")
    hold:SetLayout("Flow")
    local f = hold.frame
    f:SetParent(nil)
    f:SetParent(row)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    f:Show()
    row.kcmHold, row.kcmHoldW = hold, nil
    row:SetScript("OnSizeChanged", function(self, w) fitHold(self, w) end)
    return hold
end

--- The pool's `release`: the hold and every widget in it back to AceGUI.
local function releaseHold(row)
    row:SetScript("OnSizeChanged", nil)
    if row.kcmHold then AceGUI:Release(row.kcmHold) end
    row.kcmHold, row.kcmHoldW = nil, nil
end

-- ---------------------------------------------------------------------
-- The registry: the page's lists, by name, on its ctx
-- ---------------------------------------------------------------------

--- A pooled list's debug sink, `[Prio]` unless `tag` says otherwise: a CALL-TIME forwarder, because
--- a list is built once and the debug flag can change after it (the library logs nothing while it is
--- off). The library says "bound N rows" on every repaint, and an open page repaints after every
--- pass, so that line is written only when it differs from the list's last one. A drag's lines
--- (grab, drop) are acts and always land. Published for the Stat Priority page's list and the Macro
--- Bar's slot list (`[Bar]`). `name` is the list's own, unique in the addon.
function KCM.Settings.ListDebug(name, tag)
    local key = "list:" .. name
    tag = tag or "Prio"
    return function(fmt, ...)
        if not (KCM.State and KCM.State.debug and KCM.Debug) then return end
        if fmt:find("^bound ") then
            KCM.DebugChanged(key, tag, fmt, ...)
        else
            KCM.Debug(tag, fmt, ...)
        end
    end
end

--- The page's ONE ReorderPool call: every list on it shares the row measurements, the skin owner
--- and the handle; `o` brings the rest (count, create, bind, release, restyle, onMove, and for the
--- single tab's list its stepped first build).
local function newPool(W, parent, key, o)
    return W.ReorderPool(parent, {
        -- The STRIDE, not the row height: the box and its gap, as the old spacer after each row drew.
        stride        = ROW_STRIDE,
        rowHeight     = ROW_H,
        -- The skin owner (skinning-§1): this addon's folder, so the list's boxes, drop line, ghost
        -- and handle tints come from the skin it wears, re-read on every Refresh.
        owner         = addonName,

        handleIcon    = KCM.Icon and KCM.Icon(HANDLE_ICON) or nil,
        handleTooltip = L["Drag to reorder"],
        count         = o.count,
        create        = o.create,
        bind          = o.bind,
        release       = o.release,
        restyle       = o.restyle,
        onMove        = o.onMove,
        firstRows     = o.firstRows,
        stepRows      = o.stepRows,
        step          = o.step,
        onStep        = o.onStep,
        debug         = KCM.Settings.ListDebug(key),
    })
end

--- The list named `key`, placed on a fresh holder in `scroll` and bound again from `data`, which
--- the list's closures read off the ctx on every Refresh (`ctx.kcmPoolData[key]`). Built on the
--- first render that asks for it, from `spec(key)`. Answers the list and its holder, or nil
--- without the library (the caller draws its degraded rows).
local function placePool(ctx, scroll, key, data, spec)
    local W = reorderWidgets()
    if not W then return nil end
    ctx.kcmPools, ctx.kcmPoolData, ctx.kcmPoolHolders =
        ctx.kcmPools or {}, ctx.kcmPoolData or {}, ctx.kcmPoolHolders or {}
    ctx.kcmPoolData[key] = data
    local holder = KCM.SkinAcquire(AceGUI, "SimpleGroup")
    holder:SetLayout(nil)
    holder:SetFullWidth(true)
    scroll:AddChild(holder)
    ctx.kcmPoolHolders[key] = holder
    local parent = holder.content or holder.frame
    local list = ctx.kcmPools[key]
    if list then
        list:Attach(parent)
        list:Refresh()
    else
        list = newPool(W, parent, key, spec(key))
        ctx.kcmPools[key] = list
    end
    -- One stride a row, as the stacked rows and their spacers were: Height() stops at the last
    -- row's box, so without the trailing gap the content below sits 4 px (the gap) closer.
    holder:SetHeight(list:Height() + ROW_GAP)
    return list, holder
end

--- Park every list the page holds. CALLED AT THE TOP OF EVERY RENDER, BEFORE H.ResetScroll: a
--- list's frame sits on an AceGUI holder, and ResetScroll hands that holder back to AceGUI's
--- process-wide pool. Parked, a list keeps every row it built (and Park ends a drag in flight and
--- stops a stepped build, which the list's next Refresh takes up again).
local function parkPools(ctx)
    for _, list in pairs(ctx and ctx.kcmPools or {}) do list:Park() end
end

-- The stand-down's cancel (core/LifecycleSetup.lua): no step left armed while the addon is down. A
-- list it cut short goes on from where it stopped at the page's next render.
function O.CancelListBuild()
    local ctx = O._macrosCtx
    for _, list in pairs(ctx and ctx.kcmPools or {}) do list:Cancel() end
end

-- ---------------------------------------------------------------------
-- The toggle row: a composite section's and Retail Poison's
-- ---------------------------------------------------------------------

--- handle slot | the pick's item cell | In macro. The check box's callback reads what to do off
--- `refs` at click time (`refs.kcmToggle`), never off an upvalue, because a pooled row serves
--- whatever index it is bound to.
local function fillToggleRow(refs, hold, withSlot)
    if withSlot then renderRowHandle(hold) end
    refs.kcmItem = makeItemRow(hold, nil, ITEM_ROW_RW_TOGGLE)
    local cb = makeCheckbox(hold, { label = L["In macro"], width = CHECK_W })
    cb:SetCallback("OnValueChanged", function(_, _, v)
        local fn = refs.kcmToggle
        if fn then fn(v and true or false) end
    end)
    refs.kcmCheck = cb
end

-- The item cell's data, written into ONE scratch table: KCMItemRow's SetCustomData copies it out.
-- A toggle row's cell draws no pick star and no hand tag: every row on the tab is in the macro.
local toggleScratch = { isPick = false }

--- Dress a toggle row for `d` = { id, label, tooltip, value, onToggle }.
local function bindToggleRow(refs, d)
    toggleScratch.itemID, toggleScratch.owned, toggleScratch.fallbackName = d.id, isOwned(d.id), d.label
    refs.kcmItem:SetCustomData(toggleScratch)
    refs.kcmCheck:SetValue(d.value and true or false)
    refs.kcmToggle = d.onToggle
    -- Re-attached only when the words moved: attaching costs the library's two closures.
    if refs.kcmTip ~= d.tooltip then
        H.AttachTooltip(refs.kcmCheck, L["In macro"], d.tooltip)
        refs.kcmTip = d.tooltip
    end
end

--- The options a toggle section's list is built with. Every closure reads the section's data off
--- the ctx by name at fire time, since one list serves the same slot on every tab that draws it.
local function toggleSpec(ctx)
    return function(key)
        local function data() return ctx.kcmPoolData and ctx.kcmPoolData[key] end
        return {
            count   = function() local s = data(); return s and #s.ids or 0 end,
            create  = function(row)
                fillToggleRow(row, holdRow(row), true)
                fitHold(row)
            end,
            bind    = function(row, i)
                local s = data()
                local id = s and s.ids[i]
                if id == nil then return nil end
                local d = s.row(id)
                bindToggleRow(row, d)
                return { ghostText = d.label }
            end,
            release = releaseHold,
            -- The check box is the one widget in the row with a library painter; the item cell
            -- repaints itself on every bind (KCMItemRow, from KCM.Skin).
            restyle = function(row)
                if row.kcmCheck and KCM.SkinPaintAce then KCM.SkinPaintAce(row.kcmCheck) end
            end,
            onMove  = function(from, to)
                local s = data()
                if s then s.onMove(from, to) end
            end,
        }
    end
end

--- One section of toggle rows. `sec` = { key, ids, row = fn(id) -> { id, label, tooltip, value,
--- onToggle }, onMove = fn(from, to) }. ONE LIST A SECTION: the sections are separate stored
--- arrays, so a drag never crosses between them. Without the library, plain rows with no handle.
local function renderToggleSection(ctx, scroll, sec)
    if placePool(ctx, scroll, sec.key, sec, toggleSpec(ctx)) then return end
    for _, id in ipairs(sec.ids) do
        local refs = {}
        fillToggleRow(refs, newRow(scroll, ROW_H), false)
        bindToggleRow(refs, sec.row(id))
        -- The gap: a taller row would be a taller box, not a space between two.
        H.AddSpacer(scroll, ROW_GAP)
    end
end

Page.ReorderWidgets      = reorderWidgets
Page.RenderRowHandle     = renderRowHandle
Page.HoldRow             = holdRow
Page.FitHold             = fitHold
Page.ReleaseHold         = releaseHold
Page.PlacePool           = placePool
Page.ParkPools           = parkPools
Page.RenderToggleSection = renderToggleSection
