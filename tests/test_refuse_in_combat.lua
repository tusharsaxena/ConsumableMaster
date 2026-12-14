-- test_refuse_in_combat.lua — the settings-page confirmations refuse in combat through the
-- library (options-ui-§2, "A host confirmation is refused in combat too"; anti-pattern #132).
--
-- Three host-owned acts open a StaticPopup from a settings-page control: the Macros page's
-- Defaults (KCM_RESET_MACROS_PAGE), each tab's Reset category… (KCM_RESET_CATEGORY) and the
-- General page's Reset all priorities… (KCM_RESET_PRIORITIES). A popup sits at DIALOG above the
-- page's combat cover, so its accept can land mid-pull where the library's write seam never sees
-- it. Each press and each accept asks O.RefuseInCombat (Options minor 41, LibKa0s v1.130.0): one
-- gray notice per combat, one Cfg line, and nothing written. The Defaults PRESS is the library's
-- own refusal, at the control (Options.lua, EnsureDefaultsButton), so only its accept is the
-- host's. The slash verbs keep the addon's own rule and are not pinned here.

local h = _G.KCM_TEST
local test = h.test
local loader = h.loader

-- Every O.RefuseInCombat call, as "kind subject", recorded through the live instance while still
-- answering with the library's own refusal.
local function spyRefusals(KCM)
    local UI = KCM.Settings.Helpers.instance
    local real, calls = UI.RefuseInCombat, {}
    UI.RefuseInCombat = function(kind, subject, ...)
        calls[#calls + 1] = tostring(kind) .. " " .. tostring(subject)
        return real(kind, subject, ...)
    end
    return calls, function() UI.RefuseInCombat = real end
end

-- Every StaticPopup_Show, by its `which`.
local function recordPopups()
    local shown, real = {}, _G.StaticPopup_Show
    _G.StaticPopup_Show = function(which) shown[#shown + 1] = which end
    return shown, function() _G.StaticPopup_Show = real end
end

-- The button spec named `text` that rendering `page` (on `tab`) hands H.Button.
local function buttonOn(KCM, page, tab, text)
    local H, UI = KCM.Settings.Helpers, KCM.Settings.Helpers.instance
    local real, found = H.Button, nil
    H.Button = function(ctx, spec)
        if spec.text == text then found = spec end
        return real(ctx, spec)
    end
    local ok, err = pcall(function()
        if not UI.__panelFor(page) then KCM.Settings.builders[page]({}) end
        local ctx = UI.__panelFor(page)
        if page == "macros" then KCM.Options.SetMacroTab(tab)
        elseif tab then ctx.activeTab = tab end
        ctx.panel.IsShown = function() return true end
        H.RefreshAllPanels()
        ctx.panel.IsShown = function() return false end
    end)
    H.Button = real
    if not ok then error(err, 0) end
    return found
end

local function said(mock, from, needle)
    for i = from + 1, #mock.output do
        if tostring(mock.output[i]):find(needle, 1, true) then return true end
    end
    return false
end

local function notice()
    return LibStub("LibKa0s-Options-1.0").STRINGS.COMBAT_LOCKED_NOTICE
end

-- red under: the accept asking InCombatLockdown() and printing its own sentence again.
test("Combat refusal: the Macros page reset's accept is the library's refusal, and writes nothing", function(t)
    local KCM = loader.loadFullAddon()
    local mock = loader.mock
    local drink = KCM.Selector.GetBucket("DRINK")
    drink.added = { 111 }
    t.truthy(KCM.Schema:Set("emptyMacroIcon", 136243), "a chosen icon")
    local calls, restore = spyRefusals(KCM)
    local from = #mock.output
    mock.setCombat(true)
    StaticPopupDialogs["KCM_RESET_MACROS_PAGE"].OnAccept()
    mock.setCombat(false)
    restore()
    t.eqList(calls, { "defaults macros" }, "the accept asks O.RefuseInCombat")
    t.eq(drink.added[1], 111, "the lists are untouched")
    t.eq(KCM.db.profile.emptyMacroIcon, 136243, "and so are the rows")
    t.truthy(said(mock, from, notice()), "the library's gray notice is what the player reads")
    t.falsy(said(mock, from, "was not reset"), "and the host prints no sentence of its own")
end)

-- red under: promptResetCategory opening its popup in combat, or the accept resetting the bucket.
test("Combat refusal: Reset category… is refused on the press and on the accept", function(t)
    local KCM = loader.loadFullAddon()
    local mock = loader.mock
    local button = buttonOn(KCM, "macros", "DRINK", "Reset category…")
    t.truthy(button, "the tab draws Reset category…")
    local drink = KCM.Selector.GetBucket("DRINK")
    drink.added = { 111 }
    local calls, restoreSpy = spyRefusals(KCM)
    local shown, restorePopups = recordPopups()
    mock.setCombat(true)
    button.onClick()
    StaticPopupDialogs["KCM_RESET_CATEGORY"].OnAccept(nil, { catKey = "DRINK", composite = false })
    mock.setCombat(false)
    t.eq(#shown, 0, "no popup opens in combat")
    t.eq(drink.added[1], 111, "and an accept left open into the pull resets nothing")
    t.eqList(calls, { "reset DRINK", "reset DRINK" }, "both halves ask O.RefuseInCombat")
    button.onClick()
    restorePopups()
    restoreSpy()
    t.eqList(shown, { "KCM_RESET_CATEGORY" }, "out of combat the press opens the popup as before")
end)

-- red under: the Maintenance button opening KCM_RESET_PRIORITIES in combat, or its accept wiping.
test("Combat refusal: Reset all priorities… is refused on the press and on the accept", function(t)
    local KCM = loader.loadFullAddon()
    local mock = loader.mock
    local button = buttonOn(KCM, "general", "Maintenance", "Reset all priorities…")
    t.truthy(button, "Maintenance draws Reset all priorities…")
    local drink = KCM.Selector.GetBucket("DRINK")
    drink.added = { 111 }
    KCM.db.profile.statPriority = { ["8_262"] = { primary = "AGI" } }
    local calls, restoreSpy = spyRefusals(KCM)
    local shown, restorePopups = recordPopups()
    local from = #mock.output
    mock.setCombat(true)
    button.onClick()
    StaticPopupDialogs["KCM_RESET_PRIORITIES"].OnAccept()
    mock.setCombat(false)
    t.eq(#shown, 0, "no popup opens in combat")
    t.eq(drink.added[1], 111, "the lists are untouched")
    t.eq(KCM.db.profile.statPriority["8_262"].primary, "AGI", "and so are the stat priorities")
    t.eqList(calls, { "reset priorities", "reset priorities" }, "both halves ask O.RefuseInCombat")
    t.falsy(said(mock, from, "deferred until regen"), "the host prints no sentence of its own")
    t.falsy(said(mock, from, "reset not run"), "not even the reworded one (RV130-1)")
    button.onClick()
    restorePopups()
    restoreSpy()
    t.eqList(shown, { "KCM_RESET_PRIORITIES" }, "out of combat the press opens the popup as before")
end)

-- LibKa0s#135 RV130-1: Force resync and Force rewrite macros refused in combat used to print
-- "<act> deferred until regen.", but nothing is queued and nothing runs when combat ends.
-- red under: the old "deferred until regen" wording, or a refusal that runs the act anyway.
test("Combat refusal: Force resync and Force rewrite macros say not run, never deferred", function(t)
    local KCM = loader.loadFullAddon()
    local mock = loader.mock
    -- The two are drawn as one H.ButtonPair, so buttonOn (H.Button) never sees them: record the
    -- pair's two specs by text while the Maintenance tab renders.
    local H = KCM.Settings.Helpers
    local realPair, specs = H.ButtonPair, {}
    H.ButtonPair = function(ctx, a, b, ...)
        specs[a.text], specs[b.text] = a, b
        return realPair(ctx, a, b, ...)
    end
    local ok, err = pcall(buttonOn, KCM, "general", "Maintenance", "Reset all priorities…")
    H.ButtonPair = realPair
    t.truthy(ok, tostring(err))
    for _, case in ipairs({ { "Force resync", "in combat — resync not run." },
                            { "Force rewrite macros", "in combat — macro writes not run." } }) do
        local button = specs[KCM.L[case[1]]]
        t.truthy(button, "Maintenance draws " .. case[1])
        local from = #mock.output
        mock.setCombat(true)
        button.onClick()
        mock.setCombat(false)
        t.truthy(said(mock, from, case[2]), case[1] .. ": the line says the act did not run")
        t.falsy(said(mock, from, "deferred"), case[1] .. ": and promises nothing for later")
        t.falsy(said(mock, from, "rewrote all macros"), case[1] .. ": and reports no completion")
    end
end)

-- The degraded arm owes the member: the popups' accepts are file-level and call it unconditionally.
test("Combat refusal: a build without LibKa0s answers RefuseInCombat false", function(t)
    local KCM = loader.loadWithSchemaDegraded()
    local H = KCM.Settings.Helpers
    t.eq(type(H.RefuseInCombat), "function", "the stub carries the member")
    t.eq(H.RefuseInCombat("reset", "priorities"), false, "and refuses nothing, having no combat cover")
end)
