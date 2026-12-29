-- tests/test_fade.lua — the fade (LibKa0s#98; standalone-windows, *Fading in and out*;
-- options-ui-§24), FF-2 of Ka0sAddonsCommonTasks docs/2026-12-15-FADE_AND_FOLDED_MARKER.
--
-- Three things are this addon's: the General page's Window tab (the library's O.FadeRows at
-- `general.fade|fadeIn|fadeOut|toolScale`), the config registered for the addon's folder in OnInitialize
-- (core/ConsumableMaster.lua), and the macro bar, its one HUD display, routed through the
-- fader (modules/MacroBar.lua). The library's own windows fade with that config; the debug
-- console stands for them here. The flyouts are popups the secure environment opens and are
-- not routed; the per-slot buttons inside the bar never fade (C8).
--
-- The kit runs every fade instant headless (revision 76). Each ramp case below switches the
-- fader to "live", steps it with FadeStep, and restores with an explicit FadeMode(nil).
--
-- Every "red under" names 91e4a92 (FF-1, the re-vendor alone): the library is in, nothing of
-- this addon's is wired to it.

local h = _G.KCM_TEST
local test = h.test
local loader = h.loader

local OWNER = "ConsumableMaster"

local function W() return LibStub("LibKa0s-Widgets-1.0", true) end

local function near(t, got, want, msg)
    t.truthy(type(got) == "number" and math.abs(got - want) < 1e-6,
        msg .. " (want " .. tostring(want) .. ", got " .. tostring(got) .. ")")
end

--- The addon with the bar ON and unlocked, the bar frame captured off its first build, and
--- the fader in `mode` ("live" or nil for the kit's instant) BEFORE that build, so the first
--- show is a fade the case can watch.
local function build(mode)
    local KCM = loader.loadFullAddon()
    local w = W()
    if mode then w.FadeMode(mode) end
    local frames = {}
    local realCreate = _G.CreateFrame
    _G.CreateFrame = function(kind, name, parent, template)
        local f = realCreate(kind, name, parent, template)
        if name then frames[name] = f end
        return f
    end
    KCM.db.profile.macroBar.enabled = true
    KCM.db.profile.macroBar.locked = false
    KCM.MacroBar.Update()
    _G.CreateFrame = realCreate
    return KCM, w, frames.KCMMacroBar
end

--- Run `fn`, then put the fade mode back whatever happened.
local function live(fn)
    local ok, err = pcall(fn)
    local w = W()
    if w and w.FadeMode then w.FadeMode(nil) end
    if not ok then error(err, 0) end
end

-- ---------------------------------------------------------------------------
-- The Window tab and the config
-- ---------------------------------------------------------------------------

-- red under: 91e4a92 (no Window rows on the General page, no `general` defaults)
test("fade: the Window tab is the library's rows, per profile, at its defaults", function(t)
    local KCM = loader.loadFullAddon()
    local H = KCM.Settings.Helpers
    local w = W()
    local want = {
        { "general.fade",    "bool",   w.FADE_DEFAULTS.fade },
        { "general.fadeIn",  "number", w.FADE_DEFAULTS.fadeIn },
        { "general.fadeOut", "number", w.FADE_DEFAULTS.fadeOut },
    }
    local onTab = {}
    for _, row in ipairs(KCM.Settings.Schema) do
        if row.panel == "general" and row.group == "Window" then onTab[#onTab + 1] = row.path end
    end
    t.eqList(onTab, { "general.fade", "general.fadeIn", "general.fadeOut", "general.toolScale" },
        "the Window group holds the four rows, in the library's order")
    for _, r in ipairs(want) do
        local def = H.FindSchema(r[1])
        t.eq(def and def.type, r[2], r[1] .. " is a " .. r[2] .. " row")
        t.eq(def and def.default, r[3], r[1] .. " defaults to the library's value")
        t.eq(KCM.dbDefaults.profile.general[r[1]:match("%.(%w+)$")], r[3],
            r[1] .. " is in defaults/Profile.lua at the same value")
    end
    local slider = H.FindSchema("general.fadeIn")
    t.eq(slider and slider.min, w.FADE.MIN, "the sliders start at 0 (no fade)")
    t.eq(slider and slider.max, w.FADE.MAX, "and end at 1 s")
    t.eq(slider and slider.step, w.FADE.STEP, "in 0.05 s steps")
    t.eq(slider and slider.label, "Fade-in duration (s)", "the library's words, not reworded")
end)

-- LK-167 (LibKa0s#167, v1.148.0): FadeRows' opt-in fourth row, the size of the library's own windows.
test("window tab: Tool window scale is the fourth row, 0.5 to 2, default 1", function(t)
    -- red under: FadeRows without `toolScale = true` (three rows), or a profile default without the key
    local KCM = loader.loadFullAddon()
    local H, w = KCM.Settings.Helpers, W()
    local rows = {}
    for _, r in ipairs(KCM.Settings.Schema) do
        if r.panel == "general" and r.group == "Window" then rows[#rows + 1] = r end
    end
    t.eq(#rows, 4, "the Window tab holds four rows")
    local row = rows[4]
    t.eq(row.path, "general.toolScale"); t.eq(row.type, "number")
    t.eq(row.label, "Tool window scale")
    t.eq(row.default, 1); t.eq(row.min, 0.5); t.eq(row.max, 2); t.eq(row.step, 0.05)
    t.eq(row.disabledIf, nil, "the fade switch does not dim it")
    t.eq(KCM.db.profile.general.toolScale, 1, "stored in the profile")
    t.eq(w.ToolScale(OWNER), 1, "the fade source answers it")
    H.SetAndRefresh("general.toolScale", 1.5)
    t.eq(w.ToolScale(OWNER), 1.5, "a write reaches the library")
end)

-- LK-179 (LibKa0s#179, v1.149.0): the tooltip is composed from the windows settings/General.lua names. This addon
-- opens five of the library's seven, and its Master controls hold a Master scale row.
test("window tab: Tool window scale's tooltip names this addon's own tool windows and Master scale", function(t)
    -- red under: `toolScale = true` (no window named), a window this addon cannot open named, one it opens
    -- left out, or masterScale left out
    local H = loader.loadFullAddon().Settings.Helpers
    local tip = H.FindSchema("general.toolScale").desc
    for word, here in pairs({ ["debug console"] = true, copy = true, performance = true, icon = true,
        ["skin picker"] = true, export = false, simulator = false }) do
        t.eq(tip:find(word, 1, true) ~= nil, here, word .. ": " .. tip)
    end
    t.eq(H.FindSchema("scale").label, "Master scale", "the row the last sentence speaks of")
    t.eq(tip, "Scales this addon's debug console, copy, performance, icon and skin picker windows. "
        .. "Separate from Master scale.")
end)

test("window tab: a new Tool window scale reaches the open debug console at once", function(t)
    -- red under: a host onChange in place of the library's (the console keeps its size until reopened)
    local KCM = loader.loadFullAddon()
    local H = KCM.Settings.Helpers
    KCM.DebugLog.Show()
    local f = KCM.DebugLog.instance and KCM.DebugLog.instance._frameForTest
    t.truthy(f ~= nil and f:IsShown(), "the console is open")
    local got = {}
    f.SetScale = function(_, s) got[#got + 1] = s end
    f.GetScale = function() return got[#got] or 1 end
    H.SetAndRefresh("general.toolScale", 1.5)
    t.eq(#got, 1, "resized while open"); t.eq(got[1], 1.5, "the new scale")
    H.SetAndRefresh("general.toolScale", 1)
    t.eq(#got, 2, "and back"); t.eq(got[2], 1, "the default")
end)

-- red under: 91e4a92 (nothing registered: FadeConfig answers the library defaults whatever the
-- profile says, and the sliders never gray)
test("fade: the config is registered for the addon's folder and follows the profile", function(t)
    local KCM = loader.loadFullAddon()
    local H = KCM.Settings.Helpers
    local w = W()
    local on, fin, fout = w.FadeConfig(OWNER)
    t.eq(on, true, "on by default")
    near(t, fin, 0.2, "0.2 s in")
    near(t, fout, 0.2, "0.2 s out")
    H.SetAndRefresh("general.fadeIn", 0.5)
    H.SetAndRefresh("general.fadeOut", 0)
    on, fin, fout = w.FadeConfig(OWNER)
    t.eq(on, true, "still on")
    near(t, fin, 0.5, "a Window tab write reaches the fader at once")
    near(t, fout, 0, "0 s is stored and read as no fade")
    local slider = H.FindSchema("general.fadeIn")
    t.falsy(slider.disabledIf and slider.disabledIf(), "the sliders are live while the fade is on")
    H.SetAndRefresh("general.fade", false)
    on = w.FadeConfig(OWNER)
    t.eq(on, false, "Fade windows and displays off reaches the fader")
    t.truthy(slider.disabledIf and slider.disabledIf(), "and grays the sliders")
end)

-- red under: 91e4a92 (no Window rows for the page's Defaults to walk)
test("fade: the General page's Defaults puts the Window tab back", function(t)
    local KCM = loader.loadFullAddon()
    local H = KCM.Settings.Helpers
    KCM.Settings.builders["general"]({})
    local reset = H.instance.__panelFor("general").panel.defaultsOnClick
    local g = KCM.db.profile.general
    g.fade, g.fadeIn, g.fadeOut, g.toolScale = false, 0.75, 0, 1.5
    reset()
    t.eq(g.fade, true, "fade back on")
    near(t, g.fadeIn, 0.2, "fade-in back to 0.2 s")
    near(t, g.fadeOut, 0.2, "fade-out back to 0.2 s")
    t.eq(g.toolScale, 1, "Tool window scale back to 1")
end)

-- ---------------------------------------------------------------------------
-- The macro bar
-- ---------------------------------------------------------------------------

-- red under: 91e4a92 (the bar built shown and shown with a bare Show: no fader, no ramp)
test("fade: the macro bar fades in on show and rests at its opacity", function(t)
    live(function()
        local KCM, w, bar = build("live")
        t.truthy(bar, "the bar was built")
        local fd = w.FaderOf(bar)
        t.truthy(fd, "the bar has a fader")
        t.eq(fd and fd.spec.owner, OWNER, "owned by this addon's folder, so it reads the Window tab")
        t.eq(bar:IsShown(), true, "shown")
        t.eq(w.FadeIsFading(bar), "in", "and fading in")
        t.truthy(fd:Alpha() < fd:RestingAlpha(), "below its resting alpha at the start")
        w.FadeStep(0.1)
        near(t, fd:Alpha(), 0.5, "half way after half the 0.2 s")
        w.FadeStep(0.2)
        t.eq(w.FadeIsFading(bar), nil, "the ramp ends")
        near(t, fd:Alpha(), 1, "at the bar's resting alpha")
        t.eq(w.FadeShown(bar), true, "and the logical state reads shown")
        local _ = KCM
    end)
end)

-- red under: 91e4a92 (no fader, so no resting alpha to state)
test("fade: the bar's resting alpha is its opacity times the master opacity, hover-aware", function(t)
    local KCM, w, bar = build()
    local H = KCM.Settings.Helpers
    H.SetAndRefresh("macroBar.alpha", 0.6)
    H.SetAndRefresh("alpha", 0.5)
    local fd = w.FaderOf(bar)
    near(t, fd:RestingAlpha(), 0.3, "Bar opacity 0.6 x Master opacity 0.5")
    bar.IsMouseOver = function() return false end
    H.SetAndRefresh("macroBar.fadeUnlessHover", true)
    H.SetAndRefresh("macroBar.fadeAlpha", 0.2)
    near(t, fd:RestingAlpha(), 0.1, "Faded opacity 0.2 x 0.5 while the pointer is off the bar")
    KCM.MacroBar.SetEnabled(false)
    KCM.MacroBar.SetEnabled(true)
    near(t, fd:Alpha(), 0.1, "a show ends at that resting alpha, not at 1")
end)

-- red under: 91e4a92 (no fader: a show is a bare Show with no fade to reverse)
test("fade: the bar is secure to the fader, hides at once, and a double toggle ends shown", function(t)
    live(function()
        local KCM, w, bar = build("live")
        local fd = w.FaderOf(bar)
        t.eq(fd and fd.spec.secure, true, "stated secure: it parents SecureAction buttons (C4)")
        w.FadeFinish()
        KCM.MacroBar.SetEnabled(false)
        t.eq(bar:IsShown(), false, "the hide is immediate (a secure frame never fades out)")
        t.eq(w.FadeIsFading(bar), nil, "with no fade left running")
        KCM.MacroBar.SetEnabled(true)
        t.eq(w.FadeIsFading(bar), "in", "on again: fading in")
        KCM.MacroBar.SetEnabled(false)
        t.eq(bar:IsShown(), false, "off during the fade-in: hidden at once")
        KCM.MacroBar.SetEnabled(true)
        t.eq(w.FadeIsFading(bar), "in", "on again: a fresh fade-in")
        w.FadeStep(0.3)
        t.eq(bar:IsShown(), true, "ends shown")
        near(t, fd:Alpha(), fd:RestingAlpha(), "at its resting alpha")
    end)
end)

-- red under: 91e4a92 (no fader reading the Window tab)
test("fade: Fade off, or a 0 s fade-in, shows the bar at once", function(t)
    live(function()
        local KCM, w, bar = build("live")
        local H = KCM.Settings.Helpers
        w.FadeFinish()
        H.SetAndRefresh("general.fade", false)
        KCM.MacroBar.SetEnabled(false)
        KCM.MacroBar.SetEnabled(true)
        t.eq(w.FadeIsFading(bar), nil, "fade off: no ramp")
        t.eq(bar:IsShown(), true, "shown")
        near(t, w.FaderOf(bar):Alpha(), 1, "at its resting alpha at once")
        H.SetAndRefresh("general.fade", true)
        H.SetAndRefresh("general.fadeIn", 0)
        KCM.MacroBar.SetEnabled(false)
        KCM.MacroBar.SetEnabled(true)
        t.eq(w.FadeIsFading(bar), nil, "0 s: no ramp either")
        t.eq(bar:IsShown(), true, "shown")
    end)
end)

-- red under: 91e4a92 (no fade-in to protect; on a routed bar without the guard, the hover poll
-- and the apply pass write the resting alpha over the ramp's first frame)
test("fade: the hover poll and the apply pass leave a fade-in's ramp alone", function(t)
    live(function()
        local KCM, w, bar = build("live")
        local H = KCM.Settings.Helpers
        w.FadeFinish()
        -- A resting alpha the stub's GetAlpha (1) is not, so an unguarded poll would write it.
        H.SetAndRefresh("macroBar.alpha", 0.5)
        H.SetAndRefresh("macroBar.fadeUnlessHover", true)
        KCM.MacroBar.SetEnabled(false)
        local writes, last = 0, nil
        local real = bar.SetAlpha
        bar.SetAlpha = function(self, a) writes = writes + 1; last = a; return real(self, a) end
        KCM.MacroBar.SetEnabled(true)
        t.eq(w.FadeIsFading(bar), "in", "fading in")
        t.eq(last, 0, "the apply pass after the show left the ramp at its start")
        writes = 0
        local poll = bar:GetScript("OnUpdate")
        t.truthy(poll, "the hover poll is armed")
        if poll then poll(bar, 0.5) end
        t.eq(writes, 0, "the poll wrote no alpha during the fade-in")
        bar.SetAlpha = real
    end)
end)

-- red under: applyVisibility handing General Never's unlocked driver ("[combat] hide; show") to
-- RegisterStateDriver alone, with no out-of-combat pre-apply through the fader. In the client the
-- secure environment then shows the bar at once and unfaded (anti-pattern #134 on the test mode's
-- own show route); here the mock's driver evaluates nothing, so the bar is neither shown nor
-- fading. docs/test-sim/2026-12-16 TS-1.
test("fade: unlocking the bar under General visibility Never fades it in, and the driver keeps the in-combat half", function(t)
    live(function()
        local KCM, w, bar = build("live")
        local fd = w.FaderOf(bar)
        w.FadeFinish()
        KCM.MacroBar.SetLocked(true)
        KCM.db.profile.visibility = "never"
        KCM.MacroBar.Update()
        t.eq(bar:IsShown(), false, "locked under Never: hidden")
        KCM.MacroBar.SetLocked(false)
        t.eq(bar:IsShown(), true, "unlocked: shown out of combat, to be placed")
        t.eq(w.FadeIsFading(bar), "in", "through the fader: fading in")
        t.truthy(fd and fd:Alpha() < fd:RestingAlpha(), "below its resting alpha at the start")
        local d = h.mock.stateDrivers[bar]
        t.eq(d and d.visibility, "[combat] hide; show",
            "the driver is still registered, and keeps the in-combat half")
        w.FadeStep(0.3)
        t.eq(w.FadeIsFading(bar), nil, "the ramp ends")
        t.eq(bar:IsShown(), true, "shown")
        near(t, fd:Alpha(), fd:RestingAlpha(), "at its resting alpha")
    end)
end)

-- The lock as a routed toggle (standalone-windows, *Fading in and out*, Testing): MB.SetLocked
-- -> MB.ApplyLock -> applyVisibility -> the fader, under the live fader.
-- red under: applyVisibility's "show" branch with a bare bar:Show() (no ramp on the unlock);
-- hideBar fading out a secure frame (a ramp left running on the re-lock); or a driver registered
-- without TS-1's pre-apply (locked Only in combat stays shown, and the re-lock leaves the fade-in
-- running on a bar the driver hides). The unlock half characterizes shipped behavior; the
-- re-lock half is red before TS-1. docs/test-sim/2026-12-16 TS-2.
test("fade: unlocking a bar Only in combat hid fades it in, and re-locking hides it at once", function(t)
    live(function()
        local KCM, w, bar = build("live")
        local fd = w.FaderOf(bar)
        w.FadeFinish()
        KCM.MacroBar.SetLocked(true)
        KCM.db.profile.macroBar.combatMode = "ONLY_IN_COMBAT"
        KCM.MacroBar.Update()
        local d = h.mock.stateDrivers[bar]
        t.eq(d and d.visibility, "[combat] show; hide", "locked Only in combat: the driver holds the fight")
        t.eq(bar:IsShown(), false, "and the bar is off screen out of combat, hidden through the fader")
        t.eq(w.FadeIsFading(bar), nil, "with no ramp")

        KCM.MacroBar.SetLocked(false)
        d = h.mock.stateDrivers[bar]
        t.eq(d and d.visibility, nil, "unlocked: no driver (it shows in and out of combat)")
        t.eq(bar:IsShown(), true, "shown, to be placed")
        t.eq(w.FadeIsFading(bar), "in", "fading in")
        t.truthy(fd and fd:Alpha() < fd:RestingAlpha(), "below its resting alpha")

        w.FadeStep(0.05)
        KCM.MacroBar.SetLocked(true)
        d = h.mock.stateDrivers[bar]
        t.eq(d and d.visibility, "[combat] show; hide", "re-locked mid-ramp: the driver is back")
        t.eq(bar:IsShown(), false, "the bar is hidden at once (a secure frame never fades out)")
        t.eq(w.FadeIsFading(bar), nil, "and no ramp is left running")

        KCM.db.profile.macroBar.combatMode = "ALWAYS"
        KCM.MacroBar.Update()
        t.eq(w.FadeIsFading(bar), "in", "Combat visibility Always: locked, it fades back in")
        KCM.db.profile.visibility = "never"
        KCM.MacroBar.Update()
        t.eq(bar:IsShown(), false, "General Never, locked: hidden at once, mid-ramp")
        t.eq(w.FadeIsFading(bar), nil, "with no ramp left running")
    end)
end)

-- ---------------------------------------------------------------------------
-- A library window, by this addon's config
-- ---------------------------------------------------------------------------

-- red under: 91e4a92 (the console fades at the library's defaults, so Fade off still fades it out)
test("fade: the debug console fades by the Window tab, and its row reads the logical state", function(t)
    live(function()
        local KCM, w = build("live")
        local H = KCM.Settings.Helpers
        local DL = KCM.DebugLog
        DL.Show()
        local frame = DL.instance and DL.instance._frameForTest
        t.truthy(frame, "the console was built")
        t.eq(w.FadeIsFading(frame), "in", "it fades in")
        w.FadeFinish()
        DL.Hide()
        t.eq(w.FadeIsFading(frame), "out", "and out")
        t.eq(DL.IsWindowShown(), false, "the Debug console row's read is hidden during the fade-out")
        DL.Show()
        t.eq(w.FadeIsFading(frame), "in", "a show during the fade-out reverses it")
        w.FadeFinish()
        t.eq(frame:IsShown(), true, "and it ends shown")
        H.SetAndRefresh("general.fade", false)
        DL.Hide()
        t.eq(w.FadeIsFading(frame), nil, "Fade off: the console hides at once")
        t.eq(frame:IsShown(), false, "hidden")
    end)
end)
