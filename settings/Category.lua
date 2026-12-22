-- settings/Category.lua — the Macros page (single + composite categories).
--
-- ONE settings page, with one TAB per row in KCM.Categories.LIST, generated in
-- KCM.Settings.macroOrder (options-ui-§13). It was one sub-page per category
-- until the strip replaced them; the bodies below are unchanged, and the render
-- function still dispatches to the single or composite layout on cat.composite.
--
-- Above the strip, in the page band (options-ui-§14): the Empty macro icon row,
-- drawn ONCE, because it is one setting shared by every macro on every tab
-- (settings rework 2026-12-09, D-4). The header Defaults resets the WHOLE page
-- behind a confirmation popup; Reset category… on each tab is the per-tab reset
-- (options-ui-§13; same rework, D-1).
--
-- Single category layout:
--   1. Section "Macro" — KCMMacroDragIcon row, then the spec-aware line (FLASK /
--      CMBT_POT / STAT_FOOD / WPN_ENCH: "Spec-aware. Showing the list for <spec>.
--      Change the spec in the Stat Priority page's banner.") and, on Battle Rez,
--      the Cast on mouseover checkbox.
--   2. (folded into 1 by item 020, CON-L18.)
--   3. Section "Add an item or spell" — Type dropdown, then LibKa0s-Options-1.0's
--      IdInput line: an ID, a shift-clicked link or a name | Add, over a status line,
--      with a list of the category's matching IDs under the box as the player types.
--   4. Section "Priority list" — legend label + one row per item:
--        drag handle | KCMItemRow | KCMScoreButton | X
--      The handle drags the row to a new priority. The gesture is
--      LibKa0s-Widgets-1.0's ReorderList, shared with MultiMeters' Columns page.
--   5. Inline "Reset category…" button (StaticPopup-confirmed, hence the ellipsis).
--
-- Composite layout (HP_AIO / MP_AIO), drawn by settings/CategoryComposite.lua:
--   1. Section "Macro" — KCMMacroDragIcon row, the description and the legend.
--   2. (folded into 1 by item 020, CON-L18.)
--   3. Section "In combat"     — sub-cat rows (drag handle | KCMItemRow | In macro).
--   4. Section "Out of combat" — same shape, its OWN controller.
--   5. Inline "Reset category…" button (StaticPopup-confirmed).
--
-- Reads from Selector / Categories / Ranker / BagScanner / SpecHelper; writes
-- via Selector mutators (AddItem / Block / MoveTo / MoveUp / MoveDown). Every mutation
-- calls afterMutation so the macro pipeline and panels stay in sync.

local addonName, NS = ...
local KCM = NS
local L      = KCM.L
local H      = KCM.Settings.Helpers
-- Silent-mode (library-stack-§4): AceGUI is an OptionalDep and the hard form
-- raises during load on an install that lacks it. Nothing on this page is
-- reachable without the panel, which settings/OptionsSetup.lua already refuses
-- to build when AceGUI is nil.
local AceGUI = LibStub("AceGUI-3.0", true)

KCM.Options = KCM.Options or {}
local O = KCM.Options

-- Row-widget proportions. KCMItemRow takes the bulk of each row and the four
-- 32px square buttons cluster on the right. Tuned for the standard Settings
-- sub-panel content width (~540px); narrower windows still fit because the
-- buttons remain pixel-fixed and the item row is relative.
local ITEM_ROW_RW_SINGLE    = 0.76
local ROW_BTN_W             = 32
-- ROW_H is the BOX's height -- also the height of the copy the drag carries under the cursor.
-- ROW_GAP is the space between one row's box and the next's, drawn as a spacer child after each
-- row, and ROW_STRIDE is what the library's drop arithmetic runs on: top of one row to top of the
-- next. The three are declared together because they are one measurement in three parts -- a stride
-- that disagrees with the pitch the page actually draws lands every drop short by the bottom of the
-- list. Same trio, same reason, as settings/StatPriority.lua's and MultiMeters' BLOCK_* pair.
local ROW_H                 = 28
local ROW_GAP               = 4
local ROW_STRIDE            = ROW_H + ROW_GAP

-- The drag handle's art, and the library that owns the gesture behind it.
-- LibKa0s-Widgets-1.0 minor 8 shares this drag with MultiMeters' Columns page:
-- the handle, the copy carried under the cursor, the insertion line and the
-- index arithmetic are all its, and every row above is still entirely ours.
local HANDLE_ICON = "segment"

-- The handle's GUTTER IS THE LIBRARY'S, not ours (options-ui-§18): lib.ROW_BOX.HANDLE_W is the
-- fixed width every draggable list in the collection reads at, and it moved 24 -> 30 for this pass.
-- Read, never restated -- and never confused with ROW_BTN_W above, which is the width of the
-- row's square ACTION buttons and was only ever the same number by coincidence.
--
-- The slot is sized from it rather than from a literal so the cell Flow reserves and the handle the
-- library draws into it are the same width; `handleSize` is deliberately NOT passed to ReorderList,
-- so the widget's own default is the one thing that decides.
local HANDLE_W_FALLBACK = 30

local function reorderWidgets()
    local W = LibStub and LibStub("LibKa0s-Widgets-1.0", true)
    return (W and W.ReorderList) and W or nil
end

local OWNED_ICON     = "|TInterface\\RaidFrame\\ReadyCheck-Ready:20|t"
local NOT_OWNED_ICON = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:20|t"
local PICK_ICON      = "|TInterface\\COMMON\\FavoritesIcon:20|t"
local LEGEND_SIZE    = 20
local REMOVE_ART     = "atlas:transmog-icon-remove"
-- No `art`: the score button's image is the catalog mark already, so S.Mark only tints it.
local SCORE_MARK     = { panel = true, token = "btn.icon" }

--- The legend's three marks as this render draws them (cause L6): a string cannot be repainted,
--- so they are written when the line is.
local function legendMarks()
    return KCM.SkinPanelMarkText(OWNED_ICON, "confirm", LEGEND_SIZE, "sem.good"),
        KCM.SkinPanelMarkText(NOT_OWNED_ICON, "close", LEGEND_SIZE, "sem.bad"),
        KCM.SkinPanelMarkText(PICK_ICON, "star", LEGEND_SIZE, "text.accent")
end

-- ---------------------------------------------------------------------
-- Ownership + number formatting, for the priority rows
-- ---------------------------------------------------------------------
--
-- The spell-name lookup that used to head this section went to
-- settings/CategoryAddByID.lua with the block that was its only caller.

--- Does the player have this entry right now -- the priority row's ready / not-ready icon.
---
--- A SPELL IS THE SELECTOR'S QUESTION, NOT THIS FILE'S. It read `IsPlayerSpell` alone, which is
--- only half the selector's rule: `spellAvailable` also accepts a spell the seed data gates to the
--- player's class (`KCM.SEED.CLASS_GATE`), and Primal Rage is exactly that -- gated to HUNTER and
--- living in the pet's book, so `IsPlayerSpell` is false for the hunter who can cast it. The row
--- said NOT OWNED while the selector happily picked it.
---
--- Asked of `KCM.Selector.SpellAvailable` so there is one answer. A local copy of the gate would be
--- a second one, free to drift from the selector's as this file's already had.
local function isOwned(id)
    if not id then return false end
    if KCM.ID and KCM.ID.IsSpell(id) then
        local S = KCM.Selector
        if S and S.SpellAvailable then return S.SpellAvailable(id) and true or false end
        local sid = KCM.ID.SpellID(id)
        return sid and IsPlayerSpell and IsPlayerSpell(sid) or false
    end
    return KCM.BagScanner and KCM.BagScanner.HasItem and KCM.BagScanner.HasItem(id) or false
end

local function formatNumber(n)
    if type(n) ~= "number" then return tostring(n) end
    local isWhole = (n == math.floor(n))
    local abs = math.abs(n)
    local body = isWhole and tostring(math.floor(abs)) or ("%.1f"):format(abs)
    local int, rest = body:match("^(%d+)(.*)$")
    if not int then return tostring(n) end
    -- Walk the integer part forward in 3-digit groups so we don't need to
    -- reverse the string. The first group is shorter when len % 3 ~= 0.
    local len = #int
    local first = ((len - 1) % 3) + 1
    local pieces = { int:sub(1, first) }
    for i = first + 1, len, 3 do
        pieces[#pieces + 1] = int:sub(i, i + 2)
    end
    local sepd = table.concat(pieces, ",") .. (rest or "")
    return (n < 0) and ("-" .. sepd) or sepd
end

-- The tooltip's three inline colors are the skin's, rendered to escapes when the body is built
-- (skinning-§1; a page re-renders on a skin switch): the value white (`gtip.value`), and the owner
-- tokens for the note's and the summary's grays, which no library token holds exactly.
local function formatScoreTooltipDesc(explain)
    if not explain then return "" end
    local lines = {}
    local value, noteGray = KCM.SkinPanelEscape("gtip.value") or "", KCM.SkinPanelEscape("cm.tipNote") or ""
    for _, s in ipairs(explain.signals or {}) do
        local note = s.note and ("  " .. noteGray .. "(" .. s.note .. ")|r") or ""
        table.insert(lines, ("  %s: %s%s|r%s")
            :format(s.label or "?", value, formatNumber(s.value or 0), note))
    end
    if explain.summary and explain.summary ~= "" then
        table.insert(lines, "")
        table.insert(lines, (KCM.SkinPanelEscape("cm.tipSummary") or "") .. explain.summary .. "|r")
    end
    return table.concat(lines, "\n")
end

--- A settings-page warning's lead-in, in the warning orange (the owner token `cm.warn`). The key
--- is the words alone, so a translator never carries a color escape through a translation.
local function warnText(text)
    return (KCM.SkinPanelEscape("cm.warn") or "") .. text .. "|r"
end

--
-- ONE REBUILD A MUTATION (fix-list item 4 of the 2026-12-19 perf audit). The page paints FIRST, a
-- structural rebuild of the changed list; the recompute is asked for after it, and the pass's
-- PANEL_REFRESH then finds the list it would draw already on screen and only re-dresses the rows
-- (repaintInPlace below). Asked the other way round, a pass that lands at once (a recompute already
-- due this frame) rebuilt the tab and this paint rebuilt it again: two full rebuilds for one click.
local function afterMutation(reason)
    H.RefreshAllPanels()
    if KCM.Pipeline and KCM.Pipeline.RequestRecompute then
        KCM.Pipeline.RequestRecompute(reason or "options_mutation")
    end
end

-- ---------------------------------------------------------------------
-- The schema rows (architecture-§5)
-- ---------------------------------------------------------------------
--
-- What a category tab SETS, as opposed to the item list it edits (that is the
-- structural registry, and Selector writes it): a composite's sub-category flags
-- and its two section orders, and a targeted category's mouseover toggle. Each is
-- a row, so this tab's controls, `/cm aio` and `/cm get|set|list|reset` write it
-- through the one helper. The flags are a whole-value flag map over the
-- composite's own sub-categories, and each section a whole-value order over its
-- shipped members: lists over a FIXED member set, which the player reorders or
-- toggles and never adds to. Mouseover is a plain bool.
--
-- Generated from KCM.Categories.LIST, like the tab strip, so a composite or a
-- targeted category added there gets its rows without a line here. Every row
-- shares ONE apply, so a batch across a composite's three rows recomputes once.
local CATEGORY_DEFAULTS = (KCM.dbDefaults and KCM.dbDefaults.profile
    and KCM.dbDefaults.profile.categories) or {}

local MOUSEOVER_LABEL   = L["Cast on mouseover"]
local MOUSEOVER_TOOLTIP = L["Rez whoever you are hovering (raid frame or corpse), falling back to "
    .. "your target. Turn off to act on your target only."]

local function recomputeAfterRow()
    if KCM.Pipeline and KCM.Pipeline.RequestRecompute then
        KCM.Pipeline.RequestRecompute("options_category_setting")
    end
end

local function categoryRow(cat, field, spec)
    spec.path     = ("categories.%s.%s"):format(cat.key, field)
    spec.panel    = "macros"
    spec.section  = "macros"
    spec.group    = cat.key
    spec.default  = CATEGORY_DEFAULTS[cat.key] and CATEGORY_DEFAULTS[cat.key][field]
    spec.apply    = recomputeAfterRow
    H.AddRow(spec)
end

-- Both sections' sub-categories: the keys a composite's `enabled` map may carry.
local function compositeMembers(cat)
    local out = {}
    for _, list in ipairs({ cat.components.inCombat or {}, cat.components.outOfCombat or {} }) do
        for _, ref in ipairs(list) do out[#out + 1] = ref end
    end
    return out
end

local function declareCompositeRows(cat)
    local name = cat.displayName or cat.key
    categoryRow(cat, "enabled", {
        type = "map", valueType = "bool", members = compositeMembers(cat),
        label   = (L["%s: sub-categories in the macro"]):format(name),
        tooltip = L["Which sub-categories the composite macro includes. One this does not name is included."],
    })
    categoryRow(cat, "orderInCombat", {
        type = "order", members = cat.components.inCombat or {},
        label   = (L["%s: In Combat order"]):format(name),
        tooltip = L["The order the in-combat sub-categories take in the macro body."],
    })
    categoryRow(cat, "orderOutOfCombat", {
        type = "order", members = cat.components.outOfCombat or {},
        label   = (L["%s: Out of Combat order"]):format(name),
        tooltip = L["The order the out-of-combat sub-categories take in the macro body."],
    })
end

for _, cat in ipairs((KCM.Categories and KCM.Categories.LIST) or {}) do
    if cat.composite and cat.components then declareCompositeRows(cat) end
    if cat.targeted then
        categoryRow(cat, "mouseover", {
            type = "bool", label = MOUSEOVER_LABEL, tooltip = MOUSEOVER_TOOLTIP,
        })
    end
end

-- The page's one profile-wide setting (IC-CM): the icon every EMPTY-STATE macro stores,
-- read only by MacroManager.EmptyIcon. A FileDataID, never a path or a glyph: CreateMacro and
-- EditMacro store a fileID, and an active macro keeps 134400 for #showtooltip whatever this
-- says. A row, so `/cm get|set emptyMacroIcon` and the global reset reach it; its apply is
-- the recompute that rewrites the empties (an icon-only change is a rewrite, MacroManager's
-- alreadyApplied compares the icon). Drawn ONCE, by renderEmptyIconBand below, in the
-- page band above the strip (options-ui-§14), never inside a tab.
local PROFILE_DEFAULTS   = (KCM.dbDefaults and KCM.dbDefaults.profile) or {}
local EMPTY_ICON_PATH    = "emptyMacroIcon"
local EMPTY_ICON_LABEL   = L["Empty macro icon"]
local EMPTY_ICON_TOOLTIP = L["The icon every macro shows while it has nothing to use. A macro with a pick always shows that pick's own icon. Shared by every macro on every tab."]

H.AddRow({
    path = EMPTY_ICON_PATH, type = "number",
    panel = "macros", section = "macros", group = "macros",
    label = EMPTY_ICON_LABEL, tooltip = EMPTY_ICON_TOOLTIP,
    default = PROFILE_DEFAULTS.emptyMacroIcon,
    validate = function(v)
        local MM = KCM.MacroManager
        if MM and MM.IsFileId and MM.IsFileId(v) then return true end
        return false, L["expected an icon FileDataID (a whole number above 0)"]
    end,
    apply = recomputeAfterRow,
})

-- ---------------------------------------------------------------------
-- StaticPopup for per-category reset. One popup, shared across all
-- category tabs — the active catKey is parked in popup.data on show.
-- ---------------------------------------------------------------------

-- The session debug gate for this file's reset diagnostics, in one place
-- instead of once per log site. It stays a PREDICATE rather than a logging
-- wrapper on purpose: Lua evaluates call arguments before the callee runs, so a
-- `dbg(fmt, ...)` wrapper would make KCM.Debug's arguments allocate even with
-- debug off — the debug-logging-§4 zero-alloc rule these paths are written to.
-- Today's two call sites pass only a plain string, but the wrapper shape is
-- what makes the NEXT diagnostic (a tostring, a concat, a table) pay silently.
-- Same shape as core/ConsumableMaster.lua's and modules/MacroManager.lua's
-- isDebugOn, and it reads KCM.State directly exactly as the inline sites did.
local function isDebugOn()
    if KCM.State and KCM.State.debug then return true end
    return false
end

-- The composite arm resets exactly these three fields and nothing else.
local AIO_RESET_FIELDS = { "enabled", "orderInCombat", "orderOutOfCombat" }

-- Composite reset: restore the enabled flags and both section orders from the
-- shipped defaults, as ONE batch through the schema helper. Each row's validator
-- stores a copy, never an alias — aliasing dbDefaults would let a later edit
-- corrupt the defaults for the rest of the session. The batch's one reactor is
-- this popup's own recompute, and it rebuilds the tab once. A bulk reset, so its
-- one log line is `[Set] reset category <KEY>: N rows` (debug-logging-§10) --
-- `/cm aio <key> reset` is the same act and logs the same line.
local function resetCompositeCategory(catKey)
    local defaults = KCM.dbDefaults and KCM.dbDefaults.profile
        and KCM.dbDefaults.profile.categories
        and KCM.dbDefaults.profile.categories[catKey]
    local cfg = KCM.db and KCM.db.profile and KCM.db.profile.categories
        and KCM.db.profile.categories[catKey]
    if not (defaults and cfg) then return end
    local entries = {}
    for i, f in ipairs(AIO_RESET_FIELDS) do
        entries[i] = { path = ("categories.%s.%s"):format(catKey, f), value = defaults[f] or {} }
    end
    H.SetManyAndRefresh(entries, {
        onChange = function()
            if KCM.Pipeline and KCM.Pipeline.RequestRecompute then
                KCM.Pipeline.RequestRecompute("options_aio_reset_cat")
            end
        end,
        structural = true,
        bulk = { act = "reset", scope = "category " .. catKey },
    })
end

-- Single-category reset: clear the user's own edits, through the registry
-- writer (architecture-§5). `discovered` is deliberately left alone —
-- auto-discovery findings survive a category reset — and that rule is
-- Selector.ResetBucket's, not this popup's.
local function resetSingleCategory(catKey, specKey)
    if not (KCM.Selector and KCM.Selector.ResetBucket
            and KCM.Selector.ResetBucket(catKey, specKey)) then
        return
    end
    afterMutation("options_reset_cat")
end

-- Shared between single + composite reset paths. Caller passes the prompt
-- as the second arg to StaticPopup_Show, which substitutes into %s, and
-- the catKey/specKey/composite payload as the fourth arg (popup.data).
StaticPopupDialogs["KCM_RESET_CATEGORY"] = {
    text         = "%s",
    button1      = L["Yes"],
    button2      = L["No"],
    timeout      = 0,
    whileDead    = true,
    hideOnEscape = true,
    OnAccept = function(self, data)
        if not data then return end
        -- The popup can sit open into a pull, so the accept refuses as the press did (options-ui-§2).
        if H.RefuseInCombat("reset", data.catKey) then return end
        if data.composite then
            resetCompositeCategory(data.catKey)
        elseif data.poison and KCM.Settings.CategoryPoison then
            -- The poison tab's own rows as well as its list (settings/CategoryPoison.lua).
            KCM.Settings.CategoryPoison.Reset()
        else
            resetSingleCategory(data.catKey, data.specKey)
        end
    end,
}

-- Show the per-category reset confirmation. Shared by the inline "Reset
-- category" buttons and the top-right Defaults button (options-ui-§5) so both
-- entry points land on the same popup with identical scope. For spec-aware
-- single categories the viewed spec is resolved at call time, matching the
-- panel the user is looking at.
local function promptResetCategory(cat)
    -- A host button, so the refusal is ours to ask before the popup opens (options-ui-§2).
    if H.RefuseInCombat("reset", cat.key) then return end
    if cat.composite then
        local prompt = (L["Reset %s to defaults?"]):format(cat.displayName)
        StaticPopup_Show("KCM_RESET_CATEGORY", prompt, nil, {
            catKey    = cat.key,
            composite = true,
        })
    else
        local specKey = cat.specAware and (O.ResolveViewedSpec and O.ResolveViewedSpec()) or nil
        local prompt = (L["Reset %s%s to defaults?"]):format(
            cat.displayName,
            cat.specAware and L[" (viewed spec)"] or "")
        StaticPopup_Show("KCM_RESET_CATEGORY", prompt, nil, {
            catKey    = cat.key,
            specKey   = specKey,
            composite = false,
            poison    = cat.poison and true or false,
        })
    end
end

-- ---------------------------------------------------------------------
-- The page's Defaults: every tab, behind a confirmation (options-ui-§13)
-- ---------------------------------------------------------------------
--
-- PAGE-WIDE, NOT THE TAB ON SCREEN. options-ui-§13: the page's Defaults "MUST NOT narrow to the
-- visible tab". It did until the settings rework of 2026-12-09 (D-1), and then it was the same act
-- as the tab's own Reset category…, so no button reset the page. Now it resets every row this page
-- declares (`panel == "macros"`: Empty macro icon, Cast on mouseover, both composites' choices and
-- order, the Poison rows) as ONE batch through the schema helper, and then every category's added,
-- blocked and pinned items, every spec's bucket included (Selector.ResetAllBuckets, which keeps
-- what the bags discovered). Stat priorities are a different page's and are not touched.
--
-- Confirmed first, because the lists are the player's curation and sixteen tabs of it go at once
-- (options-ui-§13, *A page Defaults that reaches player-curated data confirms first*, standard
-- v2.129.0; the per-tab Reset category… is the separate per-instance act that bullet names).
-- The press is refused in combat by the library at the Defaults control before the popup opens;
-- the ACCEPT is refused here as well, because a popup can sit open into a pull. Both are the
-- library's refusal (O.RefuseInCombat, Options minor 41): one gray notice a combat, one Cfg line,
-- and no sentence of this addon's own beside it (options-ui-§2, anti-pattern #132).
local function resetMacrosPage()
    if H.RefuseInCombat("defaults", "macros") then return end
    local entries = {}
    for _, def in ipairs(KCM.Settings.Schema) do
        if def.panel == "macros" and def.default ~= nil then
            local v = def.default
            entries[#entries + 1] = { path = def.path, value = type(v) == "table" and CopyTable(v) or v }
        end
    end
    -- The batch is all or nothing and runs FIRST: a refused batch leaves the lists alone too.
    -- One recompute for the batch, instead of each row's own.
    if not H.SetManyAndRefresh(entries, {
        onChange   = function()
            if KCM.Pipeline and KCM.Pipeline.RequestRecompute then
                KCM.Pipeline.RequestRecompute("options_reset_macros_page")
            end
        end,
        structural = true,
        bulk       = { act = "reset", scope = "Macros page" },
    }) then return end
    if KCM.Selector and KCM.Selector.ResetAllBuckets then KCM.Selector.ResetAllBuckets() end
    afterMutation("options_reset_macros_page")
end

-- The popup names the scope in its own text, so the confirmation says what the button's tooltip
-- said (A-2 of the 2026-12-09 rework).
StaticPopupDialogs["KCM_RESET_MACROS_PAGE"] = {
    text         = L["Reset every tab on the Macros page? Every category's added, blocked and pinned items (all specs) and every choice on its tabs go back to their defaults. Discovered items and stat priorities are kept."],
    button1      = L["Yes"],
    button2      = L["No"],
    timeout      = 0,
    whileDead    = true,
    hideOnEscape = true,
    OnAccept     = function() resetMacrosPage() end,
}

-- ---------------------------------------------------------------------
-- Small AceGUI builders shared by single + composite renderers
-- ---------------------------------------------------------------------

local function newRow(scroll, height)
    local row = KCM.SkinAcquire(AceGUI, "SimpleGroup")
    row:SetLayout("Flow")
    row:SetFullWidth(true)
    if height then row:SetHeight(height) end
    scroll:AddChild(row)
    return row
end

-- ONE click handler for every icon button on the page, bound to its button at click time (fix-list
-- item 6 of the 2026-12-19 perf audit). The action and its label ride on the widget's AceGUI user
-- data, which Release clears, so a render builds no closure a button: the per-row pair it used to
-- build was much of the ~1 MB a big tab's repaint left behind.
local function iconBtnClicked(widget)
    local fn = widget:GetUserData("kcmClick")
    if not fn then return end
    local ok, err = pcall(fn, widget)
    if not ok then
        H.TraceCaught("icon-button '" .. tostring(widget:GetUserData("kcmLabel")) .. "'", err)
        KCM.Say("icon-button onClick failed: " .. tostring(err))
    end
end

--- `opts.onClick(widget)` is a function shared across buttons; what it acts on is read off the
--- widget (`opts.data`, written into its user data).
local function makeIconBtn(parent, opts)
    local btn = KCM.SkinAcquire(AceGUI, "KCMIconButton")
    btn:SetImageSize(opts.size or 24, opts.size or 24)
    btn:SetImage(opts.image)
    if opts.mark then btn:SetMark(opts.mark) end
    btn:SetWidth(opts.width or ROW_BTN_W)
    if opts.disabled then btn:SetDisabled(true) end
    if opts.onClick then
        btn:SetUserData("kcmClick", opts.onClick)
        btn:SetUserData("kcmLabel", opts.label)
        for k, v in pairs(opts.data or {}) do btn:SetUserData(k, v) end
        btn:SetCallback("OnClick", iconBtnClicked)
    end
    if opts.tooltip then H.AttachTooltip(btn, opts.label, opts.tooltip) end
    parent:AddChild(btn)
    return btn
end

local function makeScoreBtn(parent, opts)
    local btn = KCM.SkinAcquire(AceGUI, "KCMScoreButton")
    btn:SetImageSize(22, 22)
    btn:SetImage(opts.image)
    if opts.mark then btn:SetMark(opts.mark) end
    btn:SetWidth(ROW_BTN_W)
    if opts.tooltip or opts.label then
        H.AttachTooltip(btn, opts.label, opts.tooltip)
    end
    parent:AddChild(btn)
    return btn
end

local function makeItemRow(parent, data, rw)
    local row = KCM.SkinAcquire(AceGUI, "KCMItemRow")
    row:SetRelativeWidth(rw or ITEM_ROW_RW_SINGLE)
    row:SetCustomData(data)
    parent:AddChild(row)
    return row
end

local function makeMacroDragIcon(scroll, macroName)
    local w = KCM.SkinAcquire(AceGUI, "KCMMacroDragIcon")
    w:SetFullWidth(true)
    w:SetCustomData({ macroName = macroName })
    scroll:AddChild(w)
    return w
end

local function makeCheckbox(parent, opts)
    local cb = KCM.SkinAcquire(AceGUI, "CheckBox")
    cb:SetLabel(opts.label or "")
    if opts.width then cb:SetWidth(opts.width)
    elseif opts.relativeWidth then cb:SetRelativeWidth(opts.relativeWidth)
    else cb:SetFullWidth(true) end
    cb:SetValue(opts.value and true or false)
    if opts.onChange then
        cb:SetCallback("OnValueChanged", function(_, _, v) opts.onChange(v and true or false) end)
    end
    if opts.tooltip then H.AttachTooltip(cb, opts.label, opts.tooltip) end
    parent:AddChild(cb)
    return cb
end

-- The two helpers settings/CategoryAddByID.lua borrows, published rather than
-- copied. That file owns the Add-by-ID line -- peeled out whole at layout-§1's
-- 1500-line cap -- and it draws its Type row with this page's `newRow` and
-- reports its writes through this page's `afterMutation`, so both halves of one
-- page agree about what a row looks like and what a mutation costs. It loads
-- immediately after this file and takes both as file-scope locals, which is why
-- the table is published HERE, at load, rather than built on demand.
KCM.Settings.MacrosPage = KCM.Settings.MacrosPage or {}
KCM.Settings.MacrosPage.NewRow        = newRow
KCM.Settings.MacrosPage.AfterMutation = afterMutation

-- ---------------------------------------------------------------------
-- Single-category render
-- ---------------------------------------------------------------------

-- The "Macro" section: drag icon, spec line and the mouseover toggle. It has a
-- heading of its own (item 020, CON-L18), so every tab reads Macro / Add an item or
-- spell / Priority list, and the one schema-backed setting on a single tab (Cast on
-- mouseover) sits under a heading that says it is this macro's behavior rather than
-- floating above the Add block.
local function renderCategoryHeader(ctx, scroll, cat, specKey)
    H.Section(ctx, L["Macro"])
    -- Kept for the in-place repaint: the icon is the pick's and the created state can move on a
    -- pass that leaves the list alone (repaintInPlace re-resolves it).
    ctx.__macroIcon = { widget = makeMacroDragIcon(scroll, cat.macroName), tab = cat.key,
        data = { macroName = cat.macroName } }
    H.AddSpacer(scroll, 6)

    if cat.specAware then
        H.Label(ctx,
            (L["Spec-aware. Showing the list for %s. Change the spec in the Stat Priority page's banner."])
                :format(O.FormatSpec and O.FormatSpec(specKey) or tostring(specKey)),
            "medium")
    end

    -- Mouseover toggle — gated on the row field (cat.targeted), not on the
    -- category key, so any future targeted category gets the control for
    -- free. MacroManager.targetClauseFor treats only an explicit `false` as
    -- off, so the write below must always land a real boolean.
    if cat.targeted then
        local bucket = KCM.db.profile.categories[cat.key]
        makeCheckbox(scroll, {
            label = MOUSEOVER_LABEL,
            tooltip = MOUSEOVER_TOOLTIP,
            value = bucket.mouseover ~= false,
            -- Through the `categories.<KEY>.mouseover` row (see the rows above).
            onChange = function(v)
                if KCM.Schema and KCM.Schema:Set(("categories.%s.mouseover"):format(cat.key),
                        v and true or false) then
                    afterMutation("options_mouseover_toggle")
                end
            end,
        })
        H.AddSpacer(scroll, 4)
    end
end

-- Does this tab's list feed two weapon hands: Weapon Enchant, and WoW Forever's poisons (issue
-- #47, modules/Poison.lua's `hands` model), whose hands pick by family rather than by affinity.
local function poisonHands(cat)
    local P = cat.poison and KCM.Poison
    return (P and P.Model and P.Model() == "hands") and true or false
end

local function handsOf(cat)
    return cat.perHand or poisonHands(cat)
end

-- Per-hand picks + affinity (Weapon Enchant, Forever's poisons). Computed once up front so both
-- the header note and the per-row pickMH/pickOH/applicable flags use the same numbers.
local function computePerHand(cat)
    if not handsOf(cat) then return nil, nil, nil, nil end
    local Sel = KCM.Selector
    local WS  = KCM.WeaponSlots
    local mh, oh
    if cat.perHand then
        mh = (Sel and Sel.PickBestForSlot and Sel.PickBestForSlot(cat.key, 16)) or nil
        oh = (Sel and Sel.PickBestForSlot and Sel.PickBestForSlot(cat.key, 17)) or nil
    else
        mh, oh = KCM.Poison.HandPicks()
    end
    return mh, oh,
           (WS and WS.SlotAffinity and WS.SlotAffinity(16)) or nil,
           (WS and WS.SlotAffinity and WS.SlotAffinity(17)) or nil
end

-- Affinity token -> what the player reads. "other" is a weapon that takes no
-- whetstone and no weightstone -- a bow, a gun, a wand -- and saying "other"
-- to a player explains nothing, where saying it takes oils explains the row
-- of red crosses beside every stone on the page. nil is a slot with no weapon
-- in it and stays "(none)"; the two are different facts (core/WeaponSlots.lua).
local function affinityLabel(aff)
    if not aff then return L["(none)"] end
    if aff == "other" then return L["no stone (oils only)"] end
    return L[aff]
end

-- The icon legend above the list, plus the main/off-hand affinity line when per-hand.
local function renderPriorityLegend(ctx, cat, mhAff, ohAff)
    if handsOf(cat) then
        -- The stone affinity is Weapon Enchant's; a poison fits any weapon.
        if cat.perHand then
            H.Label(ctx,
                (L["Main hand: %s | Off hand: %s"]):format(affinityLabel(mhAff), affinityLabel(ohAff)),
                "medium")
        end
        H.Label(ctx,
            (L["%s in bags    %s not in bags    %s picked (MH/OH) in macro"]):format(legendMarks()),
            "medium")
    else
        H.Label(ctx,
            (L["%s in bags    %s not in bags    %s picked in macro"]):format(legendMarks()),
            "medium")
    end
end

-- Per-hand pick/applicability flags for one row. Nil across the board for categories that are
-- not per-hand, which is what makeItemRow expects for "this axis does not apply".
local function perHandFlags(cat, rowID, p)
    if not handsOf(cat) then return nil, nil, nil end
    local tt  = KCM.TooltipCache and KCM.TooltipCache.Get(rowID)
    local aff = (tt and (tt.weaponAffinity or tt.weaponWordAffinity)) or "any"
    return (p.mh and rowID == p.mh) and true or false,
           (p.oh and rowID == p.oh) and true or false,
           (aff == "any" or aff == p.mhAff or aff == p.ohAff)
end

-- The drag handle and Remove. Each guards the Selector call and only reports a mutation when the
-- Selector says something actually changed.
--
-- THE UP AND DOWN ARROWS ARE GONE, and what replaced them is one handle. Two buttons that each
-- moved a row one place meant reordering a ten-item list was nine clicks and nine macro rebuilds,
-- and the arrows could not express what a player actually wanted -- "put this one third" -- without
-- being clicked until it was. `Selector.MoveTo` says it in one call, and the drag is how a player
-- says it.
--
-- The handle is parented into a fixed-width Flow slot rather than anchored onto the row directly:
-- AceGUI's Flow layout places its own children left to right and knows nothing about a raw frame
-- dropped on top of one, so a handle anchored to the row would sit over the item cell. A slot is a
-- child Flow understands, and it lands exactly where the up arrow used to.
--- The handle's slot, added FIRST so Flow puts it at the left edge of the row.
---
--- Returned rather than registered here, because the carried copy reads the item's NAME and the
--- widget that resolves that name does not exist yet -- it is the next child Flow places. So the
--- slot is claimed now, in the position the layout needs, and the row is handed to the library
--- once there is something to call it.
--- Stop every drag the previous render started and give its handles and row boxes back.
---
--- CALLED BEFORE H.ResetScroll, ON EVERY DISPATCH, and that order is the whole of it. Releasing a
--- handle is what takes it off the AceGUI container it was parented to, and ResetScroll hands every
--- container on this page back to AceGUI's process-wide pool -- where the next thing to ask for a
--- SimpleGroup gets one with a live handle still sitting on it. Canceling afterwards is how drag
--- handles turned up on the "Drag to action bar" row, on the ID entry row, and on a dropdown.
---
--- A LIST, NOT A CONTROLLER. A composite page builds TWO -- one per combat-state section, because
--- the two are separate stored arrays -- and a seam that held a single controller would have kept
--- only the second, leaking the first section's handles and boxes onto the recycled widgets of
--- whatever the page drew next. A single-list page simply has one entry.
local function cancelReorder(ctx)
    local lists = ctx and ctx.kcmReorder
    if not lists then return end
    for _, list in ipairs(lists) do list:Cancel() end
    ctx.kcmReorder = nil
end

--- Remember one controller for the cancel above. Returns it, so a caller can keep using it as an
--- expression. Nil-tolerant: with LibKa0s-Widgets absent there is no controller to track and the
--- page degrades to an undraggable list (options-ui-§18).
local function trackReorder(ctx, list)
    if not list then return nil end
    ctx.kcmReorder = ctx.kcmReorder or {}
    ctx.kcmReorder[#ctx.kcmReorder + 1] = list
    return list
end

local function handleGutter()
    local W = reorderWidgets()
    local box = W and W.ROW_BOX
    return (box and box.HANDLE_W) or HANDLE_W_FALLBACK
end

local function renderRowHandle(row)
    local slot = KCM.SkinAcquire(AceGUI, "SimpleGroup")
    slot:SetLayout(nil)
    slot:SetWidth(handleGutter())
    slot:SetHeight(ROW_H)
    row:AddChild(slot)
    return slot
end

-- Remove: the row it is on is read off the button at click time. Reports a mutation only when the
-- Selector says something changed.
local function removeRowClicked(widget)
    local catKey, rowID = widget:GetUserData("kcmCat"), widget:GetUserData("kcmRow")
    local fn = KCM.Selector and KCM.Selector.Block
    if fn and catKey and rowID ~= nil and fn(catKey, rowID, widget:GetUserData("kcmSpec")) then
        afterMutation("options_remove")
    end
end

local REMOVE_TIP = L["Remove from this category. Blocks the item so auto-discovery won't re-add it."]
local removeData = {}   -- the user data each Remove carries, written into the widget (no table a row)

local function renderRowButtons(row, cat, specKey, rowID)
    removeData.kcmCat, removeData.kcmRow, removeData.kcmSpec = cat.key, rowID, specKey
    makeIconBtn(row, {
        image    = REMOVE_ART,
        mark     = KCM.SkinPanelMarkOpts(REMOVE_ART, "close", "btn.icon"),
        size     = 22,
        label    = L["Remove"],
        tooltip  = REMOVE_TIP,
        onClick  = removeRowClicked,
        data     = removeData,
    })
end

-- The score button's descriptor for one row: its title and its tooltip body.
--
-- Its own function because the Ranker ladder is four short-circuits and lizard
-- counts every one as a decision, which is what put renderPriorityRow over the
-- CCN cap with no branching a reader would see (performance-§10).
local function scoreDescriptor(cat, rowID, rankerCtx)
    local explain = KCM.Ranker and KCM.Ranker.Explain
        and KCM.Ranker.Explain(cat.key, rowID, rankerCtx) or nil
    local title = explain
        and (L["Rank score: %s"]):format(formatNumber(explain.score))
        or L["Rank score"]
    return title, formatScoreTooltipDesc(explain)
end

-- The name the carried copy reads, off the item cell that has just resolved it.
local function ghostTextOf(itemRow)
    return itemRow and itemRow.label and itemRow.label:GetText() or nil
end

-- One priority row: the item cell, its score tooltip, and the move/remove buttons.
-- `p` carries the list-wide facts the row reads: rankerCtx, pick, mh, oh, mhAff, ohAff.
-- The item cell's data for one row, written into ONE scratch table: KCMItemRow's SetCustomData
-- copies the fields out, so a render or an in-place re-sync of fifty rows builds no table a row.
local rowScratch = {}
local function rowData(cat, rowID, p)
    local d = rowScratch
    d.itemID = rowID
    d.owned  = isOwned(rowID)
    d.isPick = (p.pick and rowID == p.pick) and true or false
    d.pickMH, d.pickOH, d.applicable = perHandFlags(cat, rowID, p)
    return d
end

local function renderPriorityRow(scroll, cat, specKey, rowID, list, p)
    local scoreTitle, scoreDesc = scoreDescriptor(cat, rowID, p.rankerCtx)

    local row = newRow(scroll, ROW_H)
    -- HANDLE FIRST, at the left edge, then the item, then the actions on the right. Flow places
    -- its children in the order they are added, so this order IS the layout.
    local slot = list and renderRowHandle(row) or nil
    local itemRow = makeItemRow(row, rowData(cat, rowID, p), ITEM_ROW_RW_SINGLE)
    local scoreBtn = makeScoreBtn(row, {
        -- The catalog mark first, Blizzard's underneath. LootHistory draws the same glyph for the
        -- same job through the same catalog, and a player reads both panels in one session -- one
        -- addon's info mark being the library's and the other's the client's was reported as the
        -- inconsistency it is. The fallback rung stays, because a catalog lookup that silently
        -- draws nothing when the library is absent is worse than the hardcoded path it replaced.
        image   = KCM.Icon("info") or "Interface\\FriendsFrame\\InformationIcon",
        mark    = SCORE_MARK,
        label   = scoreTitle,
        tooltip = scoreDesc,
    })
    renderRowButtons(row, cat, specKey, rowID)

    -- Registered LAST, once the item row has resolved the name the carried copy reads: a ghost
    -- naming a different string than the row it came from is worse than one naming nothing. The
    -- slot it goes into was claimed before any of this, so the layout is unaffected by the order
    -- these two things happen in.
    if slot then
        -- NO `parent`: the box and the handle both default to the frame registered here, which is
        -- the whole row. Naming the handle's SLOT -- which this used to do -- drew the library's
        -- fill and 1px edge around the 30px gutter and left the row itself with no background at
        -- all, so this list looked nothing like the same control on the Stat Priority page or on
        -- MultiMeters' Columns tab (options-ui-§8, options-ui-§18: one row, learned once).
        list:AddRow(row.frame, {
            ghostText = ghostTextOf(itemRow),
            height    = ROW_H,
        })
    end

    -- The gap. Drawn as a spacer AFTER the row rather than by making the row itself taller,
    -- because the box fills the frame it is parented to -- a taller row is a taller box, not a
    -- space between two of them. This is what makes the drawn pitch equal ROW_STRIDE.
    H.AddSpacer(scroll, ROW_GAP)

    -- What an in-place re-sync needs of this row (fix-list item 3 of the 2026-12-19 perf audit).
    -- `ghost` is what the drag ghost was registered with: a re-sync that moves the name (an item
    -- that was "[Loading]" at draw time) cannot re-register it, so it asks for a rebuild instead.
    return { itemRow = itemRow, scoreBtn = scoreBtn, title = scoreTitle, desc = scoreDesc,
        ghost = slot and ghostTextOf(itemRow) or nil }
end

-- Ranker context shared across rows so every score tooltip uses the same numbers as the
-- effective sort.
local function buildRankerCtx(cat, specKey, priority)
    local rankerCtx
    if cat.specAware and specKey and KCM.SpecHelper and KCM.SpecHelper.GetStatPriority then
        rankerCtx = { specPriority = KCM.SpecHelper.GetStatPriority(specKey) }
    end
    if KCM.Ranker and KCM.Ranker.BuildContext then
        rankerCtx = KCM.Ranker.BuildContext(cat.key, priority, rankerCtx)
    end
    return rankerCtx
end

-- The two states that have no rows to draw. Returns the message, or nil when
-- there IS a list -- so the caller reads as "empty state, else draw", and the
-- guard ladder is not counted against the drawing function's complexity.
local function priorityEmptyState(cat, specKey, priority)
    if cat.specAware and not specKey then
        return warnText(L["No active spec."]) .. " "
            .. L["Pick one in the Stat Priority page's banner to see this list."]
    end
    if #priority == 0 then
        return warnText(L["(empty)"]) .. " "
            .. L["— no candidates yet. Add an item or spell above, or pick up a matching item to trigger auto-discovery."]
    end
    return nil
end

-- The list-wide facts every row reads, gathered once so fifteen rows do not each
-- re-ask the Selector who the pick is.
local function priorityRowContext(cat, specKey, priority, mh, oh, mhAff, ohAff)
    return {
        rankerCtx = buildRankerCtx(cat, specKey, priority),
        pick = (not handsOf(cat)) and KCM.Selector and KCM.Selector.PickBestForCategory
            and KCM.Selector.PickBestForCategory(cat.key, specKey) or nil,
        mh = mh, oh = oh, mhAff = mhAff, ohAff = ohAff,
    }
end

-- ONE CONTROLLER PER RENDER, built here so the drawing function below reads as the
-- draw. The one before it was canceled at the top of the dispatch, before
-- ResetScroll -- see cancelReorder for why it cannot be done here instead.
-- STAYS ON ReorderList, not LibKa0s#161's ReorderPool (IR-R-ConsumableMaster; docs/ARCHITECTURE.md's
-- *Reorder lists*): each row is AceGUI widgets the Flow layout measures -- KCMItemRow, the score button and the remove button --
-- which a pool's library-owned row frames cannot hold, so the migration would not keep the row.
local function makePriorityList(ctx, cat, specKey, priority)
    local W = reorderWidgets()
    if not W then return nil end

    return trackReorder(ctx, W.ReorderList({
        stride     = ROW_STRIDE,
        -- The skin owner (skinning-§1): this addon's folder, so the list's boxes, drop line, ghost
        -- and handle tints come from the skin it wears (WidgetsReorder minor 2), and its
        -- minor-1 colors while the Scope ignores the settings panel (panel-scoped by default, minor 3).
        owner      = addonName,

        -- No boundary. This list is flat -- every row is a priority and they are all one group --
        -- which is the common case the library defaults to. MultiMeters' Columns page is the one
        -- that divides, because a shown column may not be dragged among the hidden ones.
        handleIcon = KCM.Icon and KCM.Icon(HANDLE_ICON) or nil,
        handleTooltip = L["Drag to reorder"],
        onMove     = function(from, to)
            local id = priority[from]
            if not id then return end
            -- MoveTo, not repeated MoveUp: a drag past several rows is one move, and saying it as
            -- a run of swaps would leave the rows it passed in an order nobody asked for -- and
            -- rebuild the macro once per step on the way.
            if KCM.Selector and KCM.Selector.MoveTo
                and KCM.Selector.MoveTo(cat.key, id, to, specKey) then
                afterMutation("options_move_drag")
            end
        end,
        debug      = (KCM.State and KCM.State.debug and KCM.Debug)
            and function(fmt, ...) KCM.Debug("Prio", fmt, ...) end or nil,
    }))
end

-- The page's paint line, once per change of what it shows (debug-logging-§9): an
-- open page repaints after every pipeline pass, so an unchanged list would
-- otherwise say the same thing after every bag update. A different category,
-- spec or row count is a change and logs.
local function tracePaint(catKey, rows, specKey)
    if not KCM.DebugChanged then return end
    KCM.DebugChanged("prio.paint", "Prio", "paint %s rows=%s spec=%s", catKey, rows, tostring(specKey))
end

-- ── the first screenful now, the rest in steps (fix-list item 7 of the 2026-12-19 perf audit) ──
--
-- A tab switch built every row in one frame: Forever's Elixir tab is 48 rows, ~317 widgets, 17-25
-- ms of Lua offline and an estimated 50-100 ms in the client with a cold pool. The page now draws
-- the first FIRST_ROWS rows (what shows under the header without scrolling) in the frame the tab
-- opens in, and LibKa0s-Stepper-1.0 adds the rest STEP_ROWS a frame, under its 5 ms step budget,
-- paused in combat. A new render cancels a build still in flight before it clears the scroll, and
-- the in-place repaint waits until the build is whole. The visible-rows pool the audit ranked
-- first (item 2) is not taken: performance.md says why.
local FIRST_ROWS = 8
local STEP_ROWS  = 3

local function stepperLib()
    local S = LibStub and LibStub("LibKa0s-Stepper-1.0", true)
    return (S and S.New) and S or nil
end

local function newListGroup(scroll)
    local g = KCM.SkinAcquire(AceGUI, "SimpleGroup")
    g:SetLayout("List")
    g:SetFullWidth(true)
    scroll:AddChild(g)
    return g
end

-- Draw up to `n` more rows of `build` into its parent.
local function buildRows(build, n)
    local ids, last = build.ids, math.min(#build.ids, build.nextRow + n - 1)
    for i = build.nextRow, last do
        build.drawn.rows[i] = renderPriorityRow(build.parent, build.cat, build.specKey, ids[i],
            build.list, build.p)
    end
    build.nextRow = last + 1
end

-- ── repainting in place (fix-list items 3 and 4 of the 2026-12-19 perf audit) ────────────────
--
-- Every pipeline pass publishes PANEL_REFRESH -- each loot, each bag move, each item-info arrival,
-- each spec change -- and that refresh used to rebuild the whole tab: every row released and
-- acquired again, ~300 widgets and ~1 MB on Forever's Elixir tab, in one frame. Most passes change
-- no row: the same candidates in the same order, with at most an owned mark, the pick star or a
-- score moved. So the PIPELINE'S refresh (settings/OptionsShim.lua's debounce, which sets
-- O._refreshInPlace around its O.Refresh) first asks whether the list on screen is the list it
-- would draw, and if so re-dresses the drawn rows and touches nothing else. Any other refresh --
-- a mutation, a profile change, a skin switch, a page Defaults -- stays structural, because what
-- those change is not only the rows' data. The paint a mutation runs at once is therefore the one
-- rebuild, and the pipeline's follow-up paint about a second later is the in-place one (item 4).
--
-- The signature holds everything the structural render draws OUTSIDE the rows that a pass can
-- move: the tab, the viewed spec (the spec line), the two hands' affinities (the legend), Cast on
-- mouseover, and the candidate list itself in order.
local function listSignature(cat, specKey, priority, mhAff, ohAff)
    local bucket = cat.targeted and KCM.db and KCM.db.profile.categories[cat.key]
    return table.concat({ cat.key, tostring(specKey), tostring(mhAff), tostring(ohAff),
        tostring(bucket and bucket.mouseover), table.concat(priority, ",") }, "|")
end

-- One drawn row brought up to date: the item cell's marks, and the score tooltip only when its
-- words moved (re-attaching it costs the library's two closures). Answers false when the row's
-- name moved under a registered drag ghost, which only a rebuild can re-register.
local function resyncRow(row, cat, id, p)
    row.itemRow:SetCustomData(rowData(cat, id, p))
    local title, desc = scoreDescriptor(cat, id, p.rankerCtx)
    if title ~= row.title or desc ~= row.desc then
        H.AttachTooltip(row.scoreBtn, title, desc)
        row.title, row.desc = title, desc
    end
    return row.ghost == nil or row.ghost == ghostTextOf(row.itemRow)
end

-- The Macro section's drag icon, re-resolved: its icon is the pick's, and its created / not
-- created state (label, Enable) is read only when its data is set.
local function resyncMacroIcon(ctx, cat)
    local m = ctx.__macroIcon
    if m and m.tab == cat.key and m.widget and m.widget.SetCustomData then
        m.widget:SetCustomData(m.data)   -- the widget copies the name out: one table a render
    end
end

--- Re-dress the drawn list in place when the pipeline's refresh finds it unchanged. Answers true
--- when it did, false when the caller must rebuild. Plain single tabs only: a composite's two
--- sections and the poison tabs (their hand families) draw more than rows.
local function repaintInPlace(ctx)
    local drawn = ctx.__prio
    if not (O._refreshInPlace and drawn and drawn.tab == ctx.activeTab) then return false end
    if ctx.__prioBuild then return false end   -- still stepping: a rebuild restarts it
    local cat = KCM.Categories.Get(ctx.activeTab)
    if not cat or cat.composite or cat.poison then return false end
    local specKey = cat.specAware and (O.ResolveViewedSpec and O.ResolveViewedSpec()) or nil
    local priority = (KCM.Selector and KCM.Selector.GetEffectivePriority
        and KCM.Selector.GetEffectivePriority(cat.key, specKey)) or {}
    local mh, oh, mhAff, ohAff = computePerHand(cat)
    if listSignature(cat, specKey, priority, mhAff, ohAff) ~= drawn.sig then return false end
    -- A record with fewer rows than the list is a build cut short (the stand-down's cancel).
    if #drawn.rows ~= #priority then return false end
    local p = priorityRowContext(cat, specKey, priority, mh, oh, mhAff, ohAff)
    local ghostsHold = true
    for i, id in ipairs(priority) do
        if not resyncRow(drawn.rows[i], cat, id, p) then ghostsHold = false end
    end
    -- A name resolved since the draw: the drag ghosts need the rebuild (a hydration burst, once).
    if not ghostsHold then return false end
    resyncMacroIcon(ctx, cat)
    -- The page's own in-place refreshers too (the band's icon preview), as RefreshScalars would.
    for _, fn in ipairs(type(ctx.refreshers) == "table" and ctx.refreshers or {}) do pcall(fn) end
    return true
end

-- The priority list proper: the no-spec and empty states, or one row per candidate.
local function renderPriorityList(ctx, scroll, cat, specKey, mh, oh, mhAff, ohAff)
    local priority = (KCM.Selector and KCM.Selector.GetEffectivePriority
        and KCM.Selector.GetEffectivePriority(cat.key, specKey)) or {}

    local empty = priorityEmptyState(cat, specKey, priority)
    if empty then
        H.Label(ctx, empty, "medium")
        return
    end

    local p = priorityRowContext(cat, specKey, priority, mh, oh, mhAff, ohAff)
    local list = makePriorityList(ctx, cat, specKey, priority)

    if isDebugOn() and KCM.Debug then tracePaint(cat.key, #priority, specKey) end

    -- The drawn list, for the in-place re-sync below: what it shows and the row widgets.
    local drawn = { tab = cat.key, sig = listSignature(cat, specKey, priority, mhAff, ohAff), rows = {} }
    ctx.__prio = drawn
    -- A list longer than a screenful goes into its own group, so the rows the later steps add land
    -- above Reset category… (item 7; the group's List layout keeps the page's pitch).
    local stepped = #priority > FIRST_ROWS and stepperLib() ~= nil
    local parent = stepped and newListGroup(scroll) or scroll
    local build = { cat = cat, specKey = specKey, ids = priority, list = list, p = p, drawn = drawn,
        parent = parent, scroll = scroll, nextRow = 1 }
    buildRows(build, stepped and FIRST_ROWS or #priority)

    -- The insertion line lives on what every row shares as an ancestor.
    if list then list:Finish(parent.content or parent.frame) end
    -- The rest, for renderSingle to step (nil when the list is whole).
    if build.nextRow <= #priority then return build end
end

-- ── keeping your place across a repaint ───────────────────────────────────────────────────────
--
-- Every mutation on this page repaints it, and a repaint rebuilds the scroll's children from
-- nothing -- which drops the scroll offset and throws the list back to the top. That is merely
-- untidy when the list is short and genuinely hostile when it is not: drag the eleventh item, and
-- the row you were working on is off screen before you can look at it. (The macro pipeline's paint
-- about a second later re-dresses the rows in place and leaves the scroll alone: repaintInPlace.)
--
-- The offset is read off AceGUI's own status table -- the same one its scrollbar drives -- and put
-- back once the new children are in and laid out. Restoring it BEFORE the render would be
-- restoring it onto content that is not there yet, and AceGUI would clamp it straight back to zero.
local function scrollOffset(ctx)
    -- A tab switch is not a repaint of the same list, so the offset is dropped
    -- rather than carried: row 11 of Food is nothing in particular in Drink.
    -- Consumed here, on the first render after the switch, so a later repaint of
    -- the NEW tab keeps its place normally.
    if ctx and ctx.__tabSwitched then
        ctx.__tabSwitched = nil
        return nil
    end
    local sc = ctx and ctx.scroll
    local st = sc and (sc.status or sc.localstatus)
    return st and st.scrollvalue or nil
end

local function restoreScroll(ctx, value)
    if not value or value <= 0 then return end
    local sc = ctx and ctx.scroll
    if not (sc and sc.SetScroll) then return end
    sc:SetScroll(value)
    -- The bar carries its own value and does not follow SetScroll, so a restore that skipped it
    -- would move the content and leave the thumb at the top saying otherwise.
    if sc.scrollbar and sc.scrollbar.SetValue then sc.scrollbar:SetValue(value) end
end

-- One step of a build in flight: STEP_ROWS more rows, then the layout; the last step puts a kept
-- scroll offset back, now that the rows it pointed into exist. Answers true when the list is whole.
local function stepBuild(ctx)
    local b = ctx.__prioBuild
    if not b then return true end
    local g = b.parent
    if g.PauseLayout then g:PauseLayout() end
    buildRows(b, STEP_ROWS)
    if g.ResumeLayout then g:ResumeLayout() end
    if g.DoLayout then g:DoLayout() end
    if b.scroll.DoLayout then b.scroll:DoLayout() end
    if b.nextRow <= #b.ids then return false end
    ctx.__prioBuild = nil
    restoreScroll(ctx, b.keepScroll)
    return true
end

--- Stop a build still in flight. CALLED BEFORE ANY RENDER CLEARS THE SCROLL: a step that ran after
--- would add rows to containers AceGUI has already handed back to its pool.
local function cancelBuild(ctx)
    if ctx.__prioStepper then ctx.__prioStepper:Cancel() end
    -- A cut-short build's record goes with it, so no in-place repaint re-dresses rows never drawn.
    if ctx.__prioBuild then ctx.__prio = nil end
    ctx.__prioBuild = nil
end

-- The stand-down's cancel (core/LifecycleSetup.lua): no step left armed while the addon is down.
-- A list it cut short is drawn whole by the page's next render (its record is dropped above).
function O.CancelListBuild()
    if O._macrosCtx then cancelBuild(O._macrosCtx) end
end

local function startBuild(ctx, build)
    local S = stepperLib()
    if not S then return end
    ctx.__prioBuild = build
    ctx.__prioStepper = ctx.__prioStepper or S:New({
        name  = "macros-list",
        step  = function() return stepBuild(ctx) end,
        -- [TIMING] in the debug console: the steps a build took and its largest step.
        debug = function(tag, msg) if KCM.Debug then KCM.Debug(tag, "%s", msg) end end,
    })
    -- Cancel first: a stepper whose last run ended inside its own arm (a client timer that fires
    -- at once, as the headless harness's does) still reads "armed", and Start would keep that.
    ctx.__prioStepper:Cancel()
    ctx.__prioStepper:Start()
end

local function renderSingle(ctx, cat)
    local keepScroll = scrollOffset(ctx)
    cancelReorder(ctx)
    H.ResetScroll(ctx)
    local scroll = H.EnsureScroll(ctx)

    local specKey = cat.specAware and (O.ResolveViewedSpec and O.ResolveViewedSpec()) or nil

    renderCategoryHeader(ctx, scroll, cat, specKey)
    -- WoW Forever's poison tab: the two hand families above the list (settings/CategoryPoison.lua,
    -- reached at render time and guarded, as the Add-by-ID line is).
    local poisonTab = cat.poison and KCM.Settings.CategoryPoison
    if poisonTab and poisonTab.RenderHands then poisonTab.RenderHands(ctx, scroll) end
    -- settings/CategoryAddByID.lua's, reached at RENDER time so this file has
    -- no load-order dependency on the one that loads after it.
    --
    -- GUARDED, like every other cross-file reach this peel created. The Add-by-ID
    -- line is ONE block on this page; a load that lost that file should cost the
    -- page that block, not raise index-of-nil and take the whole Macros tab with
    -- it. Unguarded, this was the one reach in the cut that could not degrade.
    local addByID = KCM.Settings.AddByID
    if addByID and addByID.Render then
        addByID.Render(ctx, scroll, cat, specKey)
    end

    local mh, oh, mhAff, ohAff = computePerHand(cat)

    H.Section(ctx, L["Priority list"])
    renderPriorityLegend(ctx, cat, mhAff, ohAff)
    H.AddSpacer(scroll, H.ROW_VSPACER)
    local build = renderPriorityList(ctx, scroll, cat, specKey, mh, oh, mhAff, ohAff)

    -- Inline reset
    H.AddSpacer(scroll, 12)
    H.Button(ctx, {
        text    = L["Reset category…"],
        tooltip = L["Clear added/blocked items and pin overrides for this category"]
                  .. (cat.specAware and L[" (viewed spec only)"] or "")
                  .. L[". Discovered items (from bag scans) are preserved."],
        onClick = function() promptResetCategory(cat) end,
    })

    if scroll.DoLayout then scroll:DoLayout() end
    -- AFTER the layout, or it is restored onto content that is not there yet and clamped back to
    -- zero for its trouble.
    restoreScroll(ctx, keepScroll)
    -- The rows past the first screenful, a step a frame; the last step restores the offset again.
    if build then
        build.keepScroll = keepScroll
        startBuild(ctx, build)
    end
end

-- ---------------------------------------------------------------------
-- The composite tabs' half (settings/CategoryComposite.lua)
-- ---------------------------------------------------------------------

-- That file loads immediately after this one and takes these as file-scope
-- locals, so they are published here at load, past the last definition. They
-- join NewRow and AfterMutation above for the same reason those two are shared.
local Page = KCM.Settings.MacrosPage
Page.ROW_H, Page.ROW_GAP, Page.ROW_STRIDE = ROW_H, ROW_GAP, ROW_STRIDE
Page.OWNED_ICON       = OWNED_ICON
Page.NOT_OWNED_ICON   = NOT_OWNED_ICON
Page.IsOwned          = isOwned
Page.WarnText         = warnText
-- Also read by the skin-switch guard (tests/skin_switch_facts.lua): the score tooltip's escapes.
Page.ScoreTooltipDesc = formatScoreTooltipDesc
Page.MakeItemRow      = makeItemRow
Page.MakeCheckbox     = makeCheckbox
Page.MakeMacroDragIcon = makeMacroDragIcon
Page.ReorderWidgets   = reorderWidgets
Page.CancelReorder    = cancelReorder
Page.TrackReorder     = trackReorder
Page.RenderRowHandle  = renderRowHandle
Page.ScrollOffset     = scrollOffset
Page.RestoreScroll    = restoreScroll
Page.PromptResetCategory = promptResetCategory

-- ---------------------------------------------------------------------
-- The Macros page — one page, one tab per category (options-ui-§13)
-- ---------------------------------------------------------------------
--
-- Every macro category used to be its own Blizzard sub-page: fifteen entries in
-- the AddOns sidebar for fifteen variations on ONE surface. They are one page
-- now, and the category is chosen from a pinned tab strip instead of from the
-- sidebar. Nothing about a category's body changed — renderSingle and
-- renderComposite above are the same two renderers the fifteen pages used, and
-- the sub-page keys they were registered under survive as the strip's tab keys.
--
-- The strip is GENERATED from KCM.Categories.LIST in KCM.Settings.macroOrder,
-- exactly as the fifteen builders were, and there is no hand-written tab list:
-- a list of tabs declared apart from the data is a list that goes stale the
-- first time a category is added or renamed, and nothing would say so
-- (options-ui-§13). A sixteenth category is still a row in Categories.LIST plus
-- a key in macroOrder, and it gets a tab for free.
--
-- Tab labels are `displayName`, not `shortName`. shortName exists for the macro
-- bar's 32px buttons, where "Brez" and "Lust" are the only thing that fits; a
-- settings tab has room for the words, and "Rune" would sit two tabs from
-- "Vantus Rune" saying nothing about which rune it meant.

local function macroTabs()
    local tabs = {}
    for _, key in ipairs((KCM.Settings and KCM.Settings.macroOrder) or {}) do
        local cat = KCM.Categories and KCM.Categories.Get and KCM.Categories.Get(key:upper())
        if cat then
            tabs[#tabs + 1] = {
                key     = cat.key,
                label   = cat.displayName,
                tooltip = (cat.composite
                    and L["Which categories the %s macro uses, in and out of combat, and their order."]
                    or L["Add-by-ID and the priority list for the %s macro."])
                    :format(cat.macroName),
            }
        end
    end
    return tabs
end
-- Published for the suite, which has no way to read a strip back off a mocked
-- AceGUI button, and for anything that wants to know what the page offers
-- without rendering it.
O.MacroTabs = macroTabs

-- The category the page is currently showing. `ctx.activeTab` is the library's
-- own field name for this (see O.RenderTabbedSchema), so the strip's healing of
-- a stale pointer works the same way here.
local function activeCategory(ctx)
    local tabs = macroTabs()
    if not (ctx.activeTab and KCM.Categories.Get(ctx.activeTab)) then
        ctx.activeTab = tabs[1] and tabs[1].key
    end
    return KCM.Categories.Get(ctx.activeTab), tabs
end

--- The empty state, drawn as CONTENT INSIDE the page rather than as a branch that
--- skips the strip (options-ui-§13, contract step 2.5). Unreachable in the shipped
--- configuration -- KCM.Categories.LIST is a constant of sixteen and macroTabs maps
--- every entry -- but "unreachable today" is not the same as "cannot render
--- strip-less", and the guard it replaces was the second kind.
local function renderNoCategories(ctx)
    cancelReorder(ctx)
    H.ResetScroll(ctx)
    H.EnsureScroll(ctx)
    H.Label(ctx, warnText(L["(no categories)"]) .. " "
        .. L["— nothing to configure. This is a broken install; /reload, and reinstall the addon if it persists."], "medium")
end

-- ---------------------------------------------------------------------
-- The page band: the Empty macro icon row, once (options-ui-§14)
-- ---------------------------------------------------------------------
--
-- LibKa0s-Options-1.0's icon chooser (OptionsIconChooser 1), FileDataID only, on the instance's own
-- IconBrowser lease, built on the first click and closed by a profile change through `db`. It sets
-- ONE value for every macro on every tab and the bar's unwritten-slot fallback, so it is drawn in
-- the band above the strip, where options-ui-§14 puts a control that applies to every tab, through
-- O.PageHeader (the band, not the banner: there is no picker here). It was drawn inside every tab's
-- Macro section until the settings rework of 2026-12-09 (D-4), where it read as per-category.
--
-- The band's AceGUI container is the library's (O.PageHeader{ layout = "Flow" }, OptionsHeader
-- minor 2, LibKa0s v1.130.0, G-36): parented to the band frame, shown, sized, re-flowed on resize
-- and released one render late, so the chooser is drawn straight into the group the builder is
-- handed. Until that re-vendor this file hand-built the SimpleGroup, its resize hook and its release.
-- Feature-detected: a library copy without IconChooser or PageHeader draws no row, and
-- `/cm set emptyMacroIcon` still writes it.
--
-- The chooser's label line over its 44px preview row, plus air under it.
local EMPTY_ICON_BAND_H = 64

local function emptyIconSpec()
    return {
        label      = EMPTY_ICON_LABEL,
        tooltip    = EMPTY_ICON_TOOLTIP,
        get        = function() return KCM.db and KCM.db.profile and KCM.db.profile.emptyMacroIcon end,
        -- The clear hands nil: back to the shipped icon, through the same seam.
        choose     = function(icon)
            if KCM.Schema then KCM.Schema:Set(EMPTY_ICON_PATH, icon or PROFILE_DEFAULTS.emptyMacroIcon) end
        end,
        default    = PROFILE_DEFAULTS.emptyMacroIcon,
        fileIdOnly = true,
        db         = KCM.db,
        -- the browser's title bar: the bare name, not the settings parentTitle's brand (WT-CM)
        title      = KCM.BRAND_SHORT,
    }
end

local function renderEmptyIconBand(ctx)
    ctx.__emptyIconChooser = nil
    local UI = H.instance
    if not (AceGUI and UI and type(UI.IconChooser) == "function"
            and type(UI.PageHeader) == "function") then
        return
    end
    UI.PageHeader(ctx, {
        height = EMPTY_ICON_BAND_H,
        layout = "Flow",
        -- No group (no AceGUI behind the library) draws no row.
        build  = function(_, _, group)
            if group then ctx.__emptyIconChooser = UI.IconChooser(ctx, emptyIconSpec(), group) end
        end,
    })
end

-- The active tab's body. Each body clears the scroll, which reassigns ctx.refreshers, so the band's
-- repaint is put back on the list after it: a profile change or `/cm set emptyMacroIcon` repaints
-- the band's preview through RefreshAllPanels like any row.
local function renderMacrosBody(ctx, cat)
    if not cat then return renderNoCategories(ctx) end
    -- Retail's poison tab is settings/CategoryPoison.lua's whole (its two spell lists).
    local poisonTab = cat.poison and KCM.Settings.CategoryPoison
    if poisonTab and poisonTab.OwnsTab() then return poisonTab.Render(ctx, cat) end
    if not cat.composite then return renderSingle(ctx, cat) end
    -- settings/CategoryComposite.lua's, reached at RENDER time and guarded for
    -- the reason renderSingle gives for the Add-by-ID line.
    local composite = KCM.Settings.CategoryComposite
    if composite and composite.Render then composite.Render(ctx, cat) end
end

local function renderMacros(ctx)
    -- The pipeline's refresh of an unchanged list re-dresses the rows and stops here (item 3).
    if repaintInPlace(ctx) then return end
    -- Anything else rebuilds: a build in flight stops first, and the rows recorded for the re-sync
    -- go with the widgets.
    cancelBuild(ctx)
    ctx.__prio = nil
    local cat, tabs = activeCategory(ctx)
    -- The in-game timer (DebugLogTiming, performance-§13): one [TIMING] line a structural render in
    -- the debug console, the page's first draw against the first-open budget and every later one
    -- (a tab switch, a mutation's repaint) against the transition budget. The rows a build steps
    -- in later are the stepper's own [TIMING] line.
    local D = KCM.DebugLog and KCM.DebugLog.instance
    local timer = D and D.OpenTimer
        and D:OpenTimer("macros:" .. tostring(ctx.activeTab), ctx.__timedOnce and "transition" or "open")
    ctx.__timedOnce = true

    -- The band FIRST, then the strip: the strip's reservation reads the band's height
    -- (O.PageHeader's own instruction).
    renderEmptyIconBand(ctx)

    -- THE STRIP IS DRAWN FIRST AND UNCONDITIONALLY. It is chrome, not data: a page
    -- that skips it for some state teaches the player that the strip is optional,
    -- and this one used to skip it whenever the category list was empty. With no
    -- tabs the library's own guard (O.TabStrip's `#spec.tabs > 0`) draws nothing,
    -- because a zero-tab strip is not a strip -- but the decision is the library's
    -- now, taken on the same terms for all nine addons, rather than a host branch
    -- that also skipped the page's whole body.
    H.TabStrip(ctx, {
        tabs     = tabs,
        value    = ctx.activeTab,
        onSelect = function(key)
            if key == ctx.activeTab then return end
            ctx.activeTab = key
            -- A different category is a different list, so the scroll offset
            -- kept across a REPAINT (see scrollOffset above) must not be kept
            -- across a tab switch: row 11 of Food is nothing in particular in
            -- Drink. The flag is consumed by scrollOffset on the very next
            -- render, which is this one.
            ctx.__tabSwitched = true
            renderMacros(ctx)
        end,
    })

    renderMacrosBody(ctx, cat)
    if timer then timer:Done() end
    local chooser = ctx.__emptyIconChooser
    if chooser and chooser.Paint and type(ctx.refreshers) == "table" then
        ctx.refreshers[#ctx.refreshers + 1] = chooser.Paint
    end
end

-- Select a tab from outside the strip. Answers false for an unknown category
-- and for a page that has not been built, so a caller can tell "no such
-- category" from "done".
-- Kept as a deliberate test seam: only the suites call it (ConsumableMaster-R-16).
function O.SetMacroTab(catKey)
    local ctx = O._macrosCtx
    if not (ctx and catKey and KCM.Categories.Get(catKey)) then return false end
    if ctx.activeTab ~= catKey then
        ctx.activeTab     = catKey
        ctx.__tabSwitched = true
    end
    return true
end

local function Build(mainCategory)
    if not (Settings and Settings.RegisterCanvasLayoutSubcategory) then
        return nil
    end
    -- Forward-declared, because the Defaults action below has to close over the
    -- ctx that the very call building it returns.
    local ctx
    ctx = H.CreatePanel("KCMMacrosPanel", L["Macros"], {
        panelKey = "macros",
        -- Top-right Defaults button (options-ui-§5) → EVERY tab of this page, behind
        -- the confirmation popup that names the scope (resetMacrosPage above). It was
        -- scoped to the tab on screen until the settings rework of 2026-12-09, which
        -- options-ui-§13 forbids; the per-tab reset is each tab's Reset category….
        defaultsAction = function()
            StaticPopup_Show("KCM_RESET_MACROS_PAGE")
        end,
        defaultsTooltip = L["Restore every tab on this page to its defaults: every category's added, blocked and pinned items (all specs), and every choice its tabs offer (the AIO macros' choices and order, the Poison choices, Cast on mouseover where a tab has it, and Empty macro icon). Discovered items and stat priorities are kept. To reset one category, use Reset category… on its tab."],
    })
    O._macrosCtx = ctx
    H.SetRenderer(ctx, renderMacros)
    return Settings.RegisterCanvasLayoutSubcategory(mainCategory, ctx.panel, L["Macros"])
end

if KCM.Settings and KCM.Settings.RegisterTab then
    KCM.Settings.RegisterTab("macros", Build)
end
