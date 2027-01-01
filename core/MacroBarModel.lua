-- core/MacroBarModel.lua — pure slot bookkeeping for the macro bar.
--
-- Owns the answer to "which KCM macros are on the bar, in what order" without
-- touching a single frame. modules/MacroBar.lua renders whatever this returns;
-- settings/MacroBar.lua and `/cm bar` mutate through it. Keeping it pure means
-- reorder / prune / drift-repair logic is unit-tested headlessly.
--
-- The bar is CM-only by construction: slot identity is a category KEY, never an
-- arbitrary macro or item, so nothing outside KCM.Categories.LIST can ever
-- occupy a slot. NormalizeOrder is the repair seam — a saved order from an
-- older version (or one hand-edited in SavedVariables) gets unknown keys
-- dropped and newly-shipped categories appended rather than silently ignored.

local _, NS = ...
local KCM = NS
KCM.MacroBarModel = KCM.MacroBarModel or {}
local BM = KCM.MacroBarModel

-- Every category key in Categories.LIST order. The bar's *default* order is
-- the cosmetic panel order (dbDefaults.profile.macroBar.order); this is the
-- fallback used to append keys the saved order has never seen.
function BM.AllKeys()
    local out = {}
    local list = KCM.Categories and KCM.Categories.LIST or {}
    for i, row in ipairs(list) do out[i] = row.key end
    return out
end

-- Repair a saved order in place-safe fashion: drop unknown / duplicate keys,
-- append any known key that's missing (in `allKeys` order). Returns the new
-- array plus a `changed` flag so callers can skip a pointless DB write.
function BM.NormalizeOrder(order, allKeys)
    allKeys = allKeys or BM.AllKeys()
    local known = {}
    for _, k in ipairs(allKeys) do known[k] = true end

    local out, seen, changed = {}, {}, false
    for _, k in ipairs(order or {}) do
        if known[k] and not seen[k] then
            seen[k] = true
            out[#out + 1] = k
        else
            changed = true      -- unknown key or duplicate — dropped
        end
    end
    for _, k in ipairs(allKeys) do
        if not seen[k] then
            seen[k] = true
            out[#out + 1] = k
            changed = true      -- category shipped after this order was saved
        end
    end
    return out, changed
end

-- ---------------------------------------------------------------------------
-- Visibility: the addon-wide master setting INTERSECTED with the bar's own
-- ---------------------------------------------------------------------------
--
-- Two combat-conditional settings govern whether the bar is on screen, and they
-- are different settings: `db.profile.visibility` is options-ui-§15's addon-wide
-- General visibility, `macroBar.combatMode` is this one instance's Combat
-- visibility. Applying one and ignoring the other is what makes a control look
-- broken, so they are INTERSECTED -- the bar shows only where both say show.
--
-- Answers what to hand Blizzard's secure visibility driver, or the literal
-- "show" / "hide" where the answer does not depend on combat at all. A driver
-- string rather than a Show()/Hide() decision wherever combat is involved,
-- because only the secure manager can flip it mid-fight.
--
-- `unlocked` (the bar's `locked` flag, negated): the unlocked bar is this
-- addon's test mode (options-ui-§15's lockIsPreview exception), so it shows OUT
-- of combat whatever either setting says, to be seen and placed. The in-combat
-- half stays the player's. Omitted or false is the locked bar. This is the rule
-- preview-mode states from standard v2.129.0 (*Placement outranks a visibility
-- rule out of combat*; anti-pattern #80 for a view a visibility rule hides).
--
-- Pure, and here rather than in modules/MacroBar.lua, because the intersection
-- is a truth table and a truth table is exactly what a headless suite can pin.
local MASTER_IN_COMBAT  = { inCombat = true }
local MASTER_OUT_COMBAT = { outOfCombat = true }

-- The driver for each (shows in combat, shows out of combat) pair.
local DRIVER = {
    [true]  = { [true] = "show",                [false] = "[combat] show; hide" },
    [false] = { [true] = "[combat] hide; show", [false] = "hide" },
}

function BM.ResolveVisibility(master, combatMode, unlocked)
    if master == "never" then return unlocked and "[combat] hide; show" or "hide" end

    master = master or "always"
    -- What the bar's own mode says about each half of the fight. Every term is a
    -- strict boolean, so the pair indexes DRIVER directly.
    local showIn  = combatMode ~= "HIDE_IN_COMBAT" and not MASTER_OUT_COMBAT[master]
    local showOut = (combatMode ~= "ONLY_IN_COMBAT" and not MASTER_IN_COMBAT[master]) or not not unlocked

    return DRIVER[showIn][showOut]
end

-- Index of `key` in `order`, or nil.
function BM.IndexOf(order, key)
    for i, k in ipairs(order or {}) do
        if k == key then return i end
    end
    return nil
end

-- Swap two slots by category key — the drag-and-drop reorder primitive.
-- Mutates `order` and returns true, or returns false if either key is absent
-- (or both name the same slot, which is a no-op the caller can skip).
function BM.Swap(order, a, b)
    if not (order and a and b) or a == b then return false end
    local ia, ib = BM.IndexOf(order, a), BM.IndexOf(order, b)
    if not (ia and ib) then return false end
    order[ia], order[ib] = order[ib], order[ia]
    return true
end

-- The ordered keys the bar actually renders. `shown[key] == false` hides a
-- slot; an unset key defaults to visible so a category shipped after the
-- profile was written shows up rather than vanishing.
function BM.VisibleKeys(order, shown)
    shown = shown or {}
    local out = {}
    for _, k in ipairs(order or {}) do
        if shown[k] ~= false then out[#out + 1] = k end
    end
    return out
end

-- ---------------------------------------------------------------------------
-- db-backed convenience wrappers. Everything above is data-in/data-out; these
-- three read db.profile.macroBar so the UI layers don't each
-- reimplement the nil ladder.
-- ---------------------------------------------------------------------------

function BM.Config()
    return KCM.db and KCM.db.profile and KCM.db.profile.macroBar or nil
end

--- THE SHOW LADDER'S SOURCE, and the one rung the stand-down answers at.
---
--- slash-commands-§7 requires a disabled addon's frames be hidden AT THE SOURCE
--- rather than imperatively, and this is that source: every surface that decides
--- whether the bar exists on screen asks here. Hiding the bar in a teardown
--- function instead would last until the next combat transition, target swap or
--- settings change re-showed it behind the switch's back (performance-§6).
---
--- KCM.IsStoodDown is the LATCH, so `disabled` and the perf harness's suspended
--- arm give the same answer rather than two -- which is the reason there is one
--- latch and not a boolean per reason (core/LifecycleSetup.lua).
function BM.IsEnabled()
    if KCM.IsStoodDown and KCM.IsStoodDown() then return false end
    local cfg = BM.Config()
    return (cfg and cfg.enabled) and true or false
end

-- What a combat driver does, in words. The only two DRIVER holds.
local BY_COMBAT = {
    ["[combat] show; hide"] = "show in combat",
    ["[combat] hide; show"] = "hide in combat",
}

-- Which setting holds a bar hidden that is switched on: both, or the master alone.
local function hiddenBy(master, combatMode)
    if master == "never" then return "visibility never" end
    return ("visibility %s with combat mode %s"):format(tostring(master), tostring(combatMode))
end

--- What the settings add up to for the bar, in words, for the debug log and the diagnostics
--- report: "hidden", "shown" or "by combat"; why; and the driver behind a "by combat". Words only,
--- so a caller on the live path asks behind its debug gate. An answer the unlocked bar (the test
--- mode) changed says so.
function BM.VisibilityResult()
    if not BM.IsEnabled() then
        local down = KCM.IsStoodDown and KCM.IsStoodDown()
        return "hidden", down and "the addon is stood down" or "macroBar.enabled is off"
    end
    local cfg = BM.Config()
    local master = KCM.db.profile.visibility
    local unlocked = not cfg.locked
    local driver = BM.ResolveVisibility(master, cfg.combatMode, unlocked)
    local note = unlocked and driver ~= BM.ResolveVisibility(master, cfg.combatMode, false)
    if driver == "hide" then return "hidden", hiddenBy(master, cfg.combatMode) end
    if driver == "show" then return "shown", note and "unlocked" or "always" end
    return "by combat", BY_COMBAT[driver] .. (note and ", unlocked" or ""), driver
end

-- Saved order, repaired against the shipped category list. A READ, and it writes
-- nothing: `macroBar.order` is a whole-value schema row (architecture-§5), so its
-- one writer is the helper, which normalizes on the way in. A stored order that
-- predates a newly-shipped category is repaired here on every read, and stored
-- repaired by the next write.
function BM.Order()
    local cfg = BM.Config()
    if not cfg then return {} end
    return (BM.NormalizeOrder(cfg.order))
end

function BM.Visible()
    local cfg = BM.Config()
    if not cfg then return {} end
    return BM.VisibleKeys(BM.Order(), cfg.shown)
end

-- Macro name for a slot, e.g. "FOOD" -> "KCM_FOOD". Returns nil for a key that
-- isn't a shipped category.
function BM.MacroName(catKey)
    local cat = KCM.Categories and KCM.Categories.Get and KCM.Categories.Get(catKey)
    return cat and cat.macroName or nil
end

-- Both label forms for a slot: the full display name and the abbreviation used
-- when the full one won't fit a button. `shortName` is optional metadata in
-- defaults/Categories.lua and falls back to the display name.
function BM.Labels(catKey)
    local cat = KCM.Categories and KCM.Categories.Get and KCM.Categories.Get(catKey)
    if not cat then return catKey or "", catKey or "" end
    local full = cat.displayName or cat.key
    return full, cat.shortName or full
end

-- Reverse lookup used by the drag-drop handler: a macro name off the cursor
-- back to the category key that owns it, or nil if it isn't a KCM macro.
function BM.KeyForMacroName(macroName)
    if not macroName then return nil end
    local list = KCM.Categories and KCM.Categories.LIST or {}
    for _, row in ipairs(list) do
        if row.macroName == macroName then return row.key end
    end
    return nil
end
