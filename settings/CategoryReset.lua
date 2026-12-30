-- settings/CategoryReset.lua — the Macros page's two resets and the popups that confirm them.
--
-- What this file owns: the per-tab "Reset category…" prompt (KCM_RESET_CATEGORY, shared by the
-- single, composite and Poison tabs) and the page's own Defaults (KCM_RESET_MACROS_PAGE), with
-- what each of them resets.
--
-- WHY IT IS ITS OWN FILE. It was a block inside settings/Category.lua until that file,
-- accepted on the watch list for three releases, passed its own 1300-line re-check
-- (automated-tests-§4; CM-111). The block draws nothing on the page, and the renderers reach it
-- through one call.
--
-- THE SEAM. Inward it takes one of the page's helpers off KCM.Settings.MacrosPage, `AfterMutation`,
-- which settings/Category.lua publishes at load (the TOC loads this file right after it). Outward
-- it adds `PromptResetCategory` to the same table: settings/CategoryComposite.lua and
-- settings/CategoryPoison.lua take it as a file-scope local, so this file loads before both, and
-- settings/Category.lua reaches it when the button is clicked. The page popup is reached by name.

local _, NS = ...
local KCM = NS
local L = KCM.L
local H = KCM.Settings.Helpers
local O = KCM.Options

local Page = KCM.Settings.MacrosPage
local afterMutation = Page.AfterMutation

-- ---------------------------------------------------------------------
-- StaticPopup for per-category reset. One popup, shared across all
-- category tabs — the active catKey is parked in popup.data on show.
-- ---------------------------------------------------------------------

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

Page.PromptResetCategory = promptResetCategory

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
