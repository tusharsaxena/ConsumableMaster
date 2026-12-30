-- tests/test_disabled.lua — the conformance suite slash-commands-§7 requires:
-- DISABLED MEANS THE ADDON IS NOT RUNNING.
--
-- WHAT THIS FILE ASSERTS ON, AND WHY IT IS NOT THE OBVIOUS THING.
--
-- Every assertion below reads the mock's REGISTRATION SET. None of them calls a
-- handler and checks that it returned early, and that is the whole reason the
-- file exists. Eleven addons in this collection shipped "disabled" as a DRAW
-- GATE — a stored boolean read as one rung of a show ladder, handlers that
-- early-return on it while every event they own is still registered — and from
-- outside that is indistinguishable from an addon that genuinely stood down. The
-- client still walks the registration list on every BAG_UPDATE_COOLDOWN, still
-- builds the argument frame, still enters Lua, still runs the comparison that
-- decides to leave. A suite written against an early return CANNOT tell the two
-- apart, because an early return is what a draw gate does: such a suite does not
-- catch the anti-pattern, it CERTIFIES it (anti-pattern #85, testing-§12).
--
-- THIS ADDON'S OWN VERSION OF THE BUG, for the record, because it is what these
-- cases were written against. Through 1.6.2 `db.profile.enabled` had exactly ONE
-- consumer in the entire addon: `macrosEnabled()` in core/ConsumableMaster.lua,
-- read once per recompute to skip the macro write pass. No bus message, no module
-- teardown, no visibility publish. Nine game events stayed registered, four bus
-- subscriptions stayed live, and `/cm disable` did not take the macro bar off the
-- screen at all — which is the form the owner reported it in.
--
-- WHAT THE MOCK CAN AND CANNOT SEE HERE. The kit's recording registry
-- (tests/_kit/mock_record.lua) is fed by the kit's AceEvent, which this addon
-- uses untouched, so every RegisterEvent and RegisterMessage the addon makes is
-- in `mock.base.__registrations()` and LEAVES it on the matching unregister.
-- FRAMES are this repo's own stub (tests/wow_mock.lua) rather than the kit's, so
-- the kit's `__shownFrames` cannot see them: the frame cases below instrument the
-- bar's own Show / Hide instead, which is the same question asked of the object
-- that would answer it in game.
--
-- `__fire` DISPATCHES AT THE LIVE SET ONLY, which is the honest half of the pair
-- and also a trap: over an empty registry it runs nothing, so "no write, no line"
-- would be true of a correctly stood-down addon AND of a harness that had lost
-- the ability to dispatch at all. `__fireUnconditional` is the falsification
-- half, and step 6 below uses both.

local h = _G.KCM_TEST
local test = h.test
local loader = h.loader
local mock = h.mock

local DISABLED, PERF = "disabled", "perf"

-- ---------------------------------------------------------------------------
-- Surveys
-- ---------------------------------------------------------------------------

--- Every live registration, as sorted `kind:name` strings.
---
--- Names rather than handles, because what a rebuild has to produce is the same
--- SET — the targets are new tables on the way back up only if something went
--- wrong, and comparing identities would make the case fail for the right answer.
local function registrations()
    local out = {}
    for _, r in ipairs(mock.base.__registrations()) do
        out[#out + 1] = r.kind .. ":" .. tostring(r.event) .. (r.unit and ("@" .. r.unit) or "")
    end
    table.sort(out)
    return out
end

local function count(list) return #list end

--- A stable, comparable dump of a stored tree, so "nothing was written" is a
--- string equality rather than a walk written twice.
local function dump(v, out)
    out = out or {}
    if type(v) ~= "table" then
        out[#out + 1] = tostring(v)
        return table.concat(out, "\1")
    end
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = tostring(k) end
    table.sort(keys)
    out[#out + 1] = "{"
    for _, k in ipairs(keys) do
        out[#out + 1] = k .. "="
        dump(rawget(v, k) == nil and v[k] or v[k], out)
    end
    out[#out + 1] = "}"
    return table.concat(out, "\1")
end

local function storedState(KCM)
    return dump({ profile = KCM.db.profile, global = KCM.db.global })
end

--- Everything the addon has said to the player since the last reset.
local function printed()
    return table.concat(mock.output, "\n")
end

local function resetPrinted() mock.output = {} end

-- ---------------------------------------------------------------------------
-- The build
-- ---------------------------------------------------------------------------

--- frame -> true while its last call was Show, false after a Hide. Rebuilt per build().
local shownState = {}

--- Every frame build() recorded, mapped to its parent (or `true`). Rebuilt per build().
local madeFrames = {}

--- Every Show call on a frame build() recorded, since build() last zeroed it: steps 6 and 8
--- count it, so a flyout or a button that shows is caught as surely as the bar itself.
local showCalls = 0

--- Is `f` VISIBLE, in the client's sense: shown, and so is every recorded ancestor? A child
--- of a hidden bar is not on screen whatever its own last call was, which is what IsVisible
--- answers in game. A parent build() did not record (UIParent) counts as visible.
local function visible(f)
    while type(f) == "table" and madeFrames[f] ~= nil do
        if not shownState[f] then return false end
        f = madeFrames[f]
    end
    return true
end

--- The library's off-screen measuring host, if it was built: LibKa0s-Widgets parks a 1x1
--- frame SHOWN at UIParent's edge so the client measures a label in its real face
--- (WidgetsDragHandle.lua). It is the library's, shared by every consumer, and draws nothing,
--- so it is not one of this addon's frames.
local function measureHost()
    local W = LibStub("LibKa0s-Widgets-1.0", true)
    if not (W and W.__DragHandleMeasurer) then return nil end
    return select(2, W.__DragHandleMeasurer())
end

--- The shown-frame set (slash-commands-§7 step 1's F_on): every frame build() recorded that
--- is visible, as sorted names so two snapshots compare as lists.
local function shownFrames()
    local out = {}
    local host = measureHost()
    for f in pairs(madeFrames) do
        if f ~= host and visible(f) then out[#out + 1] = tostring(rawget(f, "_name") or f) end
    end
    table.sort(out)
    return out
end

--- Live one-shot timers: the kit's own survey over its RECORDING C_Timer queue (armed, not
--- canceled, not yet fired), which also counts an AceTimer handle or a kit frame's OnUpdate.
local function liveTimers()
    return #mock.base.__timers()
end

--- The armed-timer set (step 1's T_on): every live timer in the kit's queue, plus every
--- recorded frame holding an OnUpdate script, which is this addon's other way to wake up.
local function armedTimers()
    local out = {}
    for i = 1, liveTimers() do out[#out + 1] = "timer#" .. i end
    for f in pairs(madeFrames) do
        if f:GetScript("OnUpdate") ~= nil then
            out[#out + 1] = "OnUpdate:" .. tostring(rawget(f, "_name") or f)
        end
    end
    table.sort(out)
    return out
end

--- The whole addon, enabled, with the macro bar ON and its frames captured.
---
--- The bar is switched on deliberately: it is the only thing this addon DRAWS,
--- so with it off the "every frame is hidden" step would pass over an addon that
--- never had a frame to hide.
local function build()
    shownState = setmetatable({}, { __mode = "k" })
    madeFrames = setmetatable({}, { __mode = "k" })
    showCalls = 0
    local KCM = loader.loadFullAddon()
    local H = KCM.Settings.Helpers

    -- The recorder goes on BEFORE the row is written, not after: the row's own
    -- onChange builds the bar, so a wrapper installed afterwards would watch a
    -- second Update that has nothing left to create and hand back no frame.
    --
    -- Every frame the window makes also gets a Show / Hide that RECORDS, so step 1 can take
    -- the shown-frame snapshot F_on: the repo's stub swallows both (every capitalized method
    -- chains), and the kit's `__shownFrames` cannot see this stub's frames. `IsShown` is left
    -- alone on purpose, so nothing the addon decides on reads a different answer than before.
    local frames = {}
    local realCreate = _G.CreateFrame
    _G.CreateFrame = function(kind, name, parent, template)
        local f = realCreate(kind, name, parent, template)
        if name then frames[name] = f end
        if type(f) == "table" then
            madeFrames[f] = parent or true
            -- Chained to the stub's own pair so IsShown follows (the fader reads it, FF-2).
            local show, hide = f.Show, f.Hide
            f.Show = function(self)
                shownState[self] = true
                showCalls = showCalls + 1
                return show(self)
            end
            f.Hide = function(self) shownState[self] = false; return hide(self) end
        end
        return f
    end
    H.SetAndRefresh("macroBar.enabled", true)
    KCM.MacroBar.Update()
    _G.CreateFrame = realCreate

    -- The lifecycle tests/run.lua already runs: AceAddon calls OnInitialize at
    -- load and OnEnable a moment later. loadFullAddon does the first; this is the
    -- second, and it is the call that puts the ten game events on.
    KCM:OnEnable()
    return KCM, H, frames
end

--- Instrument the bar so a Show or a Hide is a fact rather than a no-op. The
--- repo's frame stub swallows both by default (every capitalized method chains).
local function watchBar(frames)
    local seen = { shows = 0, hides = 0 }
    local bar = frames.KCMMacroBar
    if not bar then return seen end
    -- Each recorder chains to the stub's own Show / Hide, so the frame's IsShown
    -- follows: the bar's Show and Hide go through the library's fader (FF-2), which
    -- reads IsShown to decide whether a show is due.
    local barShow, barHide = bar.Show, bar.Hide
    bar.Show = function(self) seen.shows = seen.shows + 1; seen.visible = true; return barShow(self) end
    bar.Hide = function(self) seen.hides = seen.hides + 1; seen.visible = false; return barHide(self) end
    return seen
end

-- ---------------------------------------------------------------------------
-- 1. Baseline
-- ---------------------------------------------------------------------------

test("Disabled 1: enabled, the addon registers a non-empty set", function(t)
    local KCM = build()
    local R_on = registrations()

    -- Without this the whole suite is unfalsifiable: an addon that registers
    -- nothing when it is ON passes every later assertion trivially.
    t.truthy(count(R_on) > 0, "the enabled addon is registered for something")

    local names = {}
    for _, r in ipairs(R_on) do names[r] = true end
    -- Every name KCM.EVENTS declares, derived from the list OnEnable walks, so a
    -- pair added there is checked here unasked. The count is pinned too, so a
    -- list that quietly shrinks is a failure here rather than a smaller set
    -- silently passing step 3.
    t.eq(#KCM.EVENTS, 18, "KCM.EVENTS declares the eighteen client event pairs")
    for _, pair in ipairs(KCM.ClientEvents()) do
        local e = "event:" .. pair[1]
        t.truthy(names[e], e .. " is registered while enabled")
    end
    -- And the bus, which is the half a teardown built only on UnregisterAllEvents
    -- would leave behind.
    t.truthy(names["message:Ka0s_ConsumableMaster_Recompute"], "the pipeline is subscribed")
    t.truthy(names["message:Ka0s_ConsumableMaster_MacroBarRefresh"], "the macro bar is subscribed")
    t.truthy(KCM.Lifecycle, "and the latch exists")
    t.falsy(KCM.IsStoodDown(), "with no hold taken")
end)

-- The other two snapshots step 1 takes, T_on and F_on, and what each must come to once the
-- addon is disabled through the write seam (steps 4 and 5 against the baseline, not a guess).
test("Disabled 1b: enabled, the armed-timer set T_on and the shown-frame set F_on", function(t)
    local KCM, H = build()
    -- The fade tick is the addon's one OnUpdate; arm it so T_on is not empty by construction.
    H.SetAndRefresh("macroBar.fadeUnlessHover", true)
    local T_on, F_on = armedTimers(), shownFrames()

    t.truthy(#T_on > 0, "the enabled addon has something armed: " .. table.concat(T_on, ", "))
    t.truthy(#F_on > 0, "and something shown")
    local barShown = false
    for _, name in ipairs(F_on) do if name == "KCMMacroBar" then barShown = true end end
    t.truthy(barShown, "the macro bar is in F_on: " .. table.concat(F_on, ", "))
    t.falsy(KCM.IsStoodDown(), "with no hold taken")

    H.SetAndRefresh("enabled", false)

    -- red under: drop the fade tick's SetScript("OnUpdate", nil) from the bar's disable branch
    -- (modules/MacroBar.lua), or the `KCM.CancelTimers()` call from standDown.
    t.eq(#armedTimers(), 0, "nothing in T_on is still armed (was " .. table.concat(T_on, ", ")
        .. ", left " .. table.concat(armedTimers(), ", ") .. ")")
    -- red under: drop the bar's Hide from MB.Update's disable branch (modules/MacroBar.lua).
    local still = {}
    local now = {}
    for _, name in ipairs(shownFrames()) do now[name] = true end
    for _, name in ipairs(F_on) do if now[name] then still[#still + 1] = name end end
    t.eq(#still, 0, "every frame in F_on is hidden (left " .. table.concat(still, ", ") .. ")")
end)

-- ---------------------------------------------------------------------------
-- 3. The registration set is EMPTY
-- ---------------------------------------------------------------------------
--
-- red under: drop the `KCM:UnregisterAllEvents()` from standDown in
-- core/LifecycleSetup.lua, or drop the `KCM.Bus.StandDown()` beside it, or put
-- the old `macrosEnabled()` draw gate back and nothing else. Each of those leaves
-- a handler that early-returns, which is the shape this case exists to fail on.

test("Disabled 3: the registration set is EMPTY, by count and by name", function(t)
    local _, H = build()
    local R_on = registrations()

    -- THROUGH THE SINGLE WRITE SEAM, never by calling standDown directly: the
    -- test has to exercise the route the checkbox and `/cm disable` take.
    H.SetAndRefresh("enabled", false)

    local R_off = registrations()
    t.eq(count(R_off), 0,
        "nothing the addon registered is still registered (was " .. count(R_on)
        .. ", left " .. table.concat(R_off, ", ") .. ")")
end)

-- Review F-001: a Retail rogue's UNIT_AURA rides a private unit-filter frame, not the AceEvent
-- object, so UnregisterAllEvents alone would leave it registered. The kit's CreateFrame is used for
-- OnEnable so the frame's RegisterUnitEvent is in the registration set at all.
-- red under: drop `KCM.AuraFilterDown()` from standDown in core/LifecycleSetup.lua.
test("Disabled 3c: a Retail rogue's UNIT_AURA unit filter leaves the set, and comes back", function(t)
    h.loader.withClient("retail", function()
        local KCM = loader.loadFullAddon()
        local H = KCM.Settings.Helpers
        h.loader.mock.setPlayerClass("ROGUE")
        local realCreate = _G.CreateFrame
        _G.CreateFrame = mock.base.CreateFrame
        KCM:OnEnable()
        _G.CreateFrame = realCreate
        local function hasAura()
            for _, r in ipairs(registrations()) do
                if r == "unit:UNIT_AURA@player" then return true end
            end
            return false
        end
        t.truthy(hasAura(), "the unit filter is registered while enabled")
        H.SetAndRefresh("enabled", false)
        t.eq(count(registrations()), 0, "the stand-down took it down with everything else")
        H.SetAndRefresh("enabled", true)
        t.truthy(hasAura(), "and the stand-up raised it again")
    end)
end)

test("Disabled 3b: /cm disable takes the same route as the checkbox", function(t)
    local KCM, H = build()
    KCM:OnSlashCommand("disable")
    t.eq(H.Get("enabled"), false, "the verb wrote the same stored path")
    t.eq(count(registrations()), 0, "and the addon stood down for it")
end)

-- ---------------------------------------------------------------------------
-- 4. Nothing is still going to wake up
-- ---------------------------------------------------------------------------

--- Every frame the mock still holds a `kcmCombat` attribute driver on, as a
--- set. These are the flyout containers: modules/MacroBarFlyout.lua registers
--- one per slot so its secure snippets can read combat state, and the secure
--- driver manager keeps evaluating it for as long as it is registered.
local function combatDriverFrames()
    local out, n = {}, 0
    for frame, attrs in pairs(mock.attributeDrivers) do
        if attrs.kcmCombat ~= nil then
            out[frame] = attrs.kcmCombat
            n = n + 1
        end
    end
    return out, n
end

test("Disabled 4: no OnUpdate and no state driver is left armed", function(t)
    local _, H, frames = build()
    -- The fade tick is this addon's OnUpdate, and it only exists while the bar
    -- fades — arm it, or the assertion below passes over a script that was never
    -- set.
    H.SetAndRefresh("macroBar.fadeUnlessHover", true)
    local bar = frames.KCMMacroBar
    t.truthy(bar, "the bar frame was built")
    t.truthy(bar:GetScript("OnUpdate") ~= nil, "and its fade tick is armed while enabled")
    -- A non-empty baseline, or the "none left" assertion below passes over a
    -- bar whose flyouts were never built.
    local armed, n_on = combatDriverFrames()
    t.truthy(n_on > 0, "the flyouts' kcmCombat attribute drivers are armed while enabled")
    for _, value in pairs(armed) do
        t.eq(value, "[combat] 1; 0", "each flyout driver carries the combat conditional")
    end

    H.SetAndRefresh("enabled", false)

    t.eq(bar:GetScript("OnUpdate"), nil, "the fade tick is cleared, not left to find a hidden bar")
    local drivers = mock.stateDrivers[bar]
    t.falsy(drivers and drivers.visibility, "the secure visibility driver is unregistered")
    -- red under: drop FO.StandDown from MB.Update's disable branch
    local _, n_off = combatDriverFrames()
    t.eq(n_off, 0, "no flyout attribute driver is left registered (was " .. n_on .. ")")
end)

-- The timer census (audit CM-102.1). This repo's own C_Timer runs every callback inline, so no arm
-- was ever queued for step 4 to count; the kit's recording C_Timer is swapped in for this case.
-- Each one-shot site is armed while enabled and counted, then the stand-down must leave none live.
--
-- red under: the bare `_G.C_Timer.After(NOTICE_RETRY, ...)` retry in core/SkinSetup.lua (it fired
-- into the stood-down branch and wrote db.global.skinNotice), or any site back on C_Timer.After,
-- or the `KCM.CancelTimers()` call dropped from standDown in core/LifecycleSetup.lua.
test("Disabled 4b: no one-shot timer is left armed, whatever its body checks", function(t)
    local KCM, H = build()
    _G.C_Timer = mock.base.C_Timer
    mock.base.__fireTimers()                                  -- start from an empty queue
    t.eq(liveTimers(), 0, "nothing is queued before the census arms its sites")

    local armed = {}
    local function arm(site, fn)
        local before = liveTimers()
        fn()
        armed[site] = liveTimers() - before
        t.truthy(armed[site] >= 1, site .. " armed a timer while enabled")
    end

    arm("the recompute coalescer", function() KCM.Pipeline.RequestRecompute("census") end)
    arm("the first-run skin picker", function()
        KCM._recomputeScheduled = true                       -- keep PEW's recompute out of this count
        KCM:OnPlayerEnteringWorld("PLAYER_ENTERING_WORLD", true, false)
    end)
    arm("the skin notice's combat retry", function()
        KCM.db.global.skinNotice = nil
        local Options = LibStub("LibKa0s-Options-1.0", true)
        if Options then Options.__noticeClaimed = nil end
        mock.setCombat(true)
        local _, why = KCM.MaybeShowSkinNotice()
        mock.setCombat(false)
        t.eq(why, "combat", "the notice met combat, so it armed its retry")
    end)
    arm("the settings panel's refresh debounce", function()
        KCM.Options._refreshArmed = nil
        KCM.Options.RequestRefresh()
    end)
    arm("the seed probe's re-read sweep", function()
        _G.GameTooltip.GetItem = function() return "Cold Census Item", "item:171099", 171099 end
        KCM:OnSlashCommand("probe seed mouseover")
    end)

    local n_on = liveTimers()
    H.SetAndRefresh("enabled", false)

    t.eq(liveTimers(), 0, "every armed one-shot was canceled by the stand-down (was " .. n_on .. ")")
    local notice = KCM.db.global.skinNotice
    t.eq(mock.base.__fireTimers(), 0, "and draining the queue runs nothing")
    t.eq(KCM.db.global.skinNotice, notice, "the notice retry wrote nothing while stood down")
    -- Each site's cancel hook cleared its own "armed" flag, or it could never arm again.
    t.falsy(KCM._recomputeScheduled, "the recompute coalescer is disarmed")
    t.falsy(KCM.Options._refreshArmed, "and so is the panel debounce")
    KCM.Options.RequestRefresh()
    t.eq(liveTimers(), 1, "so a panel opened while disabled arms a fresh debounce of its own")
end)

-- ---------------------------------------------------------------------------
-- 5. Every frame is hidden, AT THE SOURCE
-- ---------------------------------------------------------------------------

test("Disabled 5: the bar is hidden, and its show ladder answers no", function(t)
    local KCM, H, frames = build()
    local seen = watchBar(frames)
    H.SetAndRefresh("enabled", false)

    t.truthy(seen.hides > 0, "the bar was hidden")
    t.falsy(seen.visible, "and not shown again on the way")
    -- AT THE SOURCE (performance-§6). An imperative hide lasts until the next
    -- combat transition, target swap or settings change re-shows the bar behind
    -- the switch's back, so what is pinned is the LADDER's answer.
    t.falsy(KCM.MacroBarModel.IsEnabled(), "the show ladder itself answers no")
    -- A repaint asked for while disabled must not put it back.
    seen.shows = 0
    KCM.MacroBar.Update()
    t.eq(seen.shows, 0, "and a later Update does not re-show it")
end)

-- ---------------------------------------------------------------------------
-- 6. Fire every event anyway: nothing writes, nothing prints, nothing shows
-- ---------------------------------------------------------------------------
--
-- red under: any survivor at all. Put one RegisterEvent back — the cooldown pair
-- is the cheapest to forget, since it is the only path that runs at near-frame
-- frequency mid-fight — and the repaint it drives makes this case fail.

test("Disabled 6: firing every event it used to watch reaches nothing", function(t)
    local KCM, H, frames = build()
    local R_on = mock.base.__registrations()
    local events = {}
    for _, r in ipairs(R_on) do
        if r.kind == "event" then events[#events + 1] = r.event end
    end
    t.truthy(#events >= 9, "there are events to fire")

    local seen = watchBar(frames)
    H.SetAndRefresh("enabled", false)
    local before = storedState(KCM)
    resetPrinted()
    seen.shows = 0

    local ran = 0
    for _, e in ipairs(events) do ran = ran + (mock.base.__fire(e) or 0) end
    -- Combat entry by name, which is the event one addon in the collection writes
    -- `locked = true` and prints a chat line on while disabled.
    ran = ran + (mock.base.__fire("PLAYER_REGEN_DISABLED") or 0)
    mock.__fireTimers = mock.__fireTimers or mock.base.__fireTimers
    mock.base.__fireTimers()

    t.eq(ran, 0, "no handler ran")
    t.eq(storedState(KCM), before, "no SavedVariables write originated from a game event")
    t.eq(printed(), "", "nothing was said to the player")
    t.eq(seen.shows, 0, "and nothing was shown")

    -- THE STEP ITSELF. Every event in R_on is fired UNCONDITIONALLY at the target that
    -- registered it, so the addon's own handler really runs while the addon is stood down,
    -- and the three zeros are asserted after EACH one. The zeros above cannot go red on
    -- their own: they follow a dispatch that reached nothing, and zero writes after zero
    -- dispatches proves nothing (testing-§12). The count is per event for the same reason,
    -- since a summed total hides an event that reached nothing behind one that reached two.
    --
    -- red under: a handler that acts while stood down. `KCM.db.global.x = 1`, a KCM.Say or a
    -- bar:Show() at the top of KCM:OnBagUpdateDelayed each fails its own line below (the
    -- falsification run of CM-104). Also a harness whose unconditional dispatch reaches
    -- nothing, or an event registered under a handler name KCM does not define.
    local fired = 0
    showCalls = 0
    for _, r in ipairs(R_on) do
        if r.kind ~= "message" then
            fired = fired + 1
            local what = r.kind .. ":" .. r.event
            local n = mock.base.__fireUnconditional(r.target, r.event) or 0
            -- What a handler deferred is part of what the event caused.
            mock.base.__fireTimers()
            t.truthy(n >= 1, what .. " reached a handler (got " .. n .. ")")
            t.eq(storedState(KCM), before, what .. ": its handler wrote no SavedVariables")
            t.eq(printed(), "", what .. ": its handler said nothing")
            t.eq(showCalls, 0, what .. ": its handler showed no frame")
        end
    end
    t.eq(fired, #events, "every event in R_on was fired")
end)

test("Disabled 6b: the harness WOULD have caught a survivor", function(t)
    -- The falsification half. `__fire` over an empty registry runs nothing, so
    -- the case above is also true of a harness that had lost the ability to
    -- dispatch at all. Firing UNCONDITIONALLY at the addon proves it had not.
    local KCM, H = build()
    -- The kit reaches a handler whose registration is gone through `__events`,
    -- or failing that through the method NAMED for the event (AceEvent's
    -- default). KCM names its own ("OnPlayerEnteringWorld"), and unregister
    -- clears that name from `__events`, so a bare fire at KCM answers 0. The
    -- handler map is therefore taken while the addon is up and fired at a view
    -- of KCM that still holds it: the handler is KCM's own, only the
    -- registration is gone, which is exactly what a survivor would look like.
    local registered = {}
    for e, handler in pairs(rawget(KCM, "__events")) do registered[e] = handler end
    t.eq(registered.PLAYER_ENTERING_WORLD, "OnPlayerEnteringWorld", "the handler KCM registered")
    H.SetAndRefresh("enabled", false)
    resetPrinted()
    local reached, real = 0, KCM.OnPlayerEnteringWorld
    KCM.OnPlayerEnteringWorld = function(...) reached = reached + 1; return real(...) end
    local view = setmetatable({ __events = registered }, { __index = KCM })
    local ran = mock.base.__fireUnconditional(view, "PLAYER_ENTERING_WORLD")
    KCM.OnPlayerEnteringWorld = real
    t.truthy((ran or 0) > 0, "the unconditional dispatch reaches OnPlayerEnteringWorld")
    t.eq(reached, 1, "and it was KCM's own handler that ran")
    -- And the live set really is the thing __fire reads: with the addon back up,
    -- the same call reaches a handler.
    H.SetAndRefresh("enabled", true)
    t.truthy(mock.base.__fire("BAG_UPDATE_DELAYED") > 0, "an enabled addon is reached")
end)

-- ---------------------------------------------------------------------------
-- 7. The slash surface — UNCHANGED, and that is the ruling
-- ---------------------------------------------------------------------------
--
-- NOT the stand-down. Steps 1-6 are. A green step 7 says nothing about whether
-- the addon is inert; it says the player can still reach the switch.
--
-- The standard narrowed this surface to `enable` and `help` at v2.56.0 and
-- REVERSED it at v2.57.0, because `/cm` on a disabled addon answered with a
-- refusal instead of opening the settings panel — the one surface a player uses
-- to switch it back on by hand. Every reserved verb answers.

local RESERVED = {
    "help", "config", "version", "enable", "disable", "debug",
    "perf", "diagnostics", "get", "set", "list", "reset", "resetall",
}

-- The verbs whose answer is a WINDOW rather than a line: `debug` toggles the
-- console, `perf` opens the step panel, `config` opens the settings panel and
-- `resetall` raises the confirm popup. All four are on the live list and none of
-- them prints on success, so "it said something" is the wrong question for them.
local SILENT = { debug = true, perf = true, config = true, resetall = true }

local function dispatch(KCM, line)
    resetPrinted()
    KCM:OnSlashCommand(line)
    return printed()
end

test("Disabled 7: every reserved verb still answers normally", function(t)
    local KCM, H = build()
    local refusal = KCM.SlashCommands.instance:DisabledLine()
    H.SetAndRefresh("enabled", false)

    for _, verb in ipairs(RESERVED) do
        local out = dispatch(KCM, verb)
        -- What is asked of every one of the thirteen is the thing the standard
        -- actually fixes: that it was NOT refused.
        if not SILENT[verb] then
            t.truthy(out ~= "", "'" .. verb .. "' answered something")
        end
        -- The one-line refusal, and nothing else, is what a REFUSED verb looks
        -- like. `help` prints the same sentence under its header and then the
        -- whole index, which is not a refusal of help — the player has to be able
        -- to SEE `enable` in the list.
        local onlyRefusal = out:find(refusal, 1, true) ~= nil
            and select(2, out:gsub("\n", "")) == 0
        t.falsy(onlyRefusal, "'" .. verb .. "' was not refused: " .. out)
        H.SetAndRefresh("enabled", false)
    end
end)

test("Disabled 7b: the bare /cm opens the settings panel", function(t)
    local KCM, H = build()
    local opened = 0
    KCM.Options.Open = function() opened = opened + 1; return true end
    H.SetAndRefresh("enabled", false)

    dispatch(KCM, "")
    -- THE CASE THAT SETTLED THE ROUND TRIP. A rule that makes the off switch
    -- harder to find has misunderstood which half of the pair it is protecting.
    t.eq(opened, 1, "the bare verb opened the panel while disabled")
    dispatch(KCM, "config")
    t.eq(opened, 2, "and so did config")
end)

test("Disabled 7c: a feature verb refuses on exactly one line, and reaches no seam", function(t)
    local KCM, H = build()
    local refusal = KCM.SlashCommands.instance:DisabledLine()
    H.SetAndRefresh("enabled", false)

    local before = storedState(KCM)
    local out = dispatch(KCM, "bar on")
    t.truthy(out:find(refusal, 1, true) ~= nil, "it is the collection's line: " .. out)
    t.eq(select(2, out:gsub("\n", "")), 0, "exactly one line")
    -- The addon takes slash-commands-§2's SHOULD, so this suite PINS that choice: an addon that
    -- declined it would assert its feature verbs act normally instead, and either
    -- is conformant. What must not happen is the choice drifting in silence.
    t.eq(storedState(KCM), before, "and no write seam was reached")
end)

-- THE WHOLE TABLE, not a sample. Disabled 7 walks the thirteen reserved verbs and 7c one feature
-- verb; this walks every row of KCM.COMMANDS (settings/Slash.lua) through the real dispatcher,
-- so a verb added to the table is classified here unasked. The live set below is this suite's
-- PIN of settings/Slash.lua's LIVE_VERBS: the reserved thirteen, plus `dump` and `profile`.
-- `skin` is a feature verb and is refused like the rest; slash-commands-§2 MUSTs that whatever
-- the addon chose (tests/test_skin_verb.lua pins its line on its own as well).
local LIVE = { dump = true, profile = true }
for _, verb in ipairs(RESERVED) do LIVE[verb] = true end

-- red under: adding a feature verb to settings/Slash.lua's LIVE_VERBS (it answers instead of
-- refusing), or dropping a live one from it (it answers the one refusal line).
test("Disabled 7g: every NS.COMMANDS row answers or refuses as its class says", function(t)
    local KCM, H = build()
    local refusal = KCM.SlashCommands.instance:DisabledLine()
    H.SetAndRefresh("enabled", false)
    t.truthy(#KCM.COMMANDS > #RESERVED, "the table carries feature verbs to walk")

    local walked, refused = 0, 0
    for _, row in ipairs(KCM.COMMANDS) do
        local verb = row[1]
        local before = storedState(KCM)
        local out = dispatch(KCM, verb)
        local lines = select(2, out:gsub("\n", "")) + 1
        local isRefusal = out:find(refusal, 1, true) ~= nil and lines == 1
        if LIVE[verb] then
            if not SILENT[verb] then
                t.truthy(out ~= "", "'" .. verb .. "' answered something")
            end
            t.falsy(isRefusal, "live '" .. verb .. "' was not refused: " .. out)
        else
            refused = refused + 1
            t.truthy(isRefusal, "feature verb '" .. verb .. "' refused on exactly one line: " .. out)
            t.eq(storedState(KCM), before, "and '" .. verb .. "' reached no write seam")
        end
        walked = walked + 1
        H.SetAndRefresh("enabled", false)
    end
    t.eq(walked, #KCM.COMMANDS, "every row was dispatched")
    t.truthy(refused >= 1, "and at least one was a feature verb")
end)

-- WHICH REFUSAL, BY HOLD (slash-commands-§7 step 7). The perf hold stands the addon down as
-- surely as the disabled one, but the player switched nothing off: a feature verb during a
-- capture's suspended arm answers the perf line, never the disabled line, and does not act.
-- The refusal is the library's since LibKa0s v1.129.0 (Slash minor 24, LIB-ABT-6): the descriptor's
-- isPerfHeld, so the line is lib.PERF_HELD_LINE and the host keeps no wrap of its own.
--
-- red under: drop isPerfHeld from settings/Slash.lua's descriptor (the verb acts under the
-- capture), or route it to the library's DisabledLine (the wrong refusal).
test("Disabled 7h: with the perf hold alone, a feature verb answers the capture line and acts not", function(t)
    local KCM, H = build()
    local refusal = KCM.SlashCommands.instance:DisabledLine()
    H.SetAndRefresh("enabled", false)
    H.SetAndRefresh("enabled", true)
    KCM.Lifecycle:Hold(PERF)
    t.falsy(KCM.Lifecycle:IsHeld(DISABLED), "the perf hold is the only one taken")

    local before = storedState(KCM)
    local out = dispatch(KCM, "bar off")
    t.truthy(out:find("Not available during a performance capture.", 1, true) ~= nil,
        "it is the capture line: " .. out)
    h.assertLibraryConstant("Not available during a performance capture.", "LibKa0s-Slash-1.0",
        "PERF_HELD_LINE")
    t.eq(select(2, out:gsub("\n", "")), 0, "exactly one line")
    t.falsy(out:find(refusal, 1, true), "and not the disabled line")
    t.eq(storedState(KCM), before, "and no write seam was reached")

    -- Every feature verb takes the same line, and every live one still answers as it does.
    for _, row in ipairs(KCM.COMMANDS) do
        local verb = row[1]
        if not LIVE[verb] then
            local line = dispatch(KCM, verb)
            t.eq(select(2, line:gsub("Not available during a performance capture%.", "")), 1,
                "'" .. verb .. "' answered the capture line once: " .. line)
            t.eq(select(2, line:gsub("\n", "")), 0, "'" .. verb .. "' on one line")
        end
    end
    t.eq(storedState(KCM), before, "no feature verb wrote while the capture held the addon")
    local version = dispatch(KCM, "version")
    t.falsy(version:find("performance capture", 1, true), "a live verb is not refused: " .. version)

    KCM.Lifecycle:Release(PERF)
    local after = dispatch(KCM, "bar off")
    t.falsy(after:find("performance capture", 1, true), "released, the verb acts again: " .. after)
    t.eq(H.Get("macroBar.enabled"), false, "and it did")
end)

-- ONE GATE, the dispatcher's. Under the perf hold the refusal is decided before a handler runs
-- (Slash minor 24's isPerfHeld), so the COMMANDS rows hold the bare verb bodies: a row called
-- directly, past the dispatcher, acts, as it does under the disabled gate.
--
-- red under: the host's holdRefusal wrap coming back around every feature row in
-- settings/Slash.lua (a second gate beside the library's, which the two would have to agree on).
test("Disabled 7i: the perf refusal is the dispatcher's alone, no host wrap on the COMMANDS rows", function(t)
    local KCM, H = build()
    KCM.Lifecycle:Hold(PERF)
    local said = {}
    local realSay = KCM.Say
    KCM.Say = function(line) said[#said + 1] = tostring(line) end
    local ok, err = pcall(function()
        for _, row in ipairs(KCM.COMMANDS) do
            if row[1] == "bar" then row[3]("off") end
        end
    end)
    KCM.Say = realSay
    KCM.Lifecycle:Release(PERF)
    if not ok then error(err, 0) end
    for _, line in ipairs(said) do
        t.falsy(line:find("performance capture", 1, true), "the row itself refuses nothing: " .. line)
    end
    t.eq(H.Get("macroBar.enabled"), false, "the bare body acted")
end)

test("Disabled 7e: both forms of the diagnostics report still write one while disabled", function(t)
    local KCM, H = build()
    local D = KCM.DebugLog.instance
    H.SetAndRefresh("enabled", false)
    local function reports()
        local n = 0
        for _, line in ipairs(D.buffer) do
            if line:find("diagnostics begin ====", 1, true) then n = n + 1 end
        end
        return n
    end
    -- debug-logging-§14: the report is for exactly the moment the addon looks
    -- broken, and a player who switched it off to stop the damage is in that moment.
    --
    -- red under: dropping `diagnostics` from settings/Slash.lua's LIVE_VERBS, which
    -- refuses the verb on the dispatcher's one line (the `debug` form still runs,
    -- since `debug` is live, so each form is counted on its own).
    dispatch(KCM, "diagnostics")
    t.eq(reports(), 1, "/cm diagnostics wrote a report while disabled")
    dispatch(KCM, "debug diagnostics")
    t.eq(reports(), 2, "/cm debug diagnostics wrote a second one")
    t.truthy(KCM.IsStoodDown(), "and the addon is still stood down: the report stood nothing up")
end)

test("Disabled 7d: the refusal line is the collection's shape, not a re-spelling", function(t)
    local KCM = build()
    local Sl = KCM.SlashCommands.instance
    local line = Sl:DisabledLine()
    -- Matched against the library's exported FORMAT rather than against the words,
    -- so this case pins the shape and the library owns the sentence.
    local want = LibStub("LibKa0s-Slash-1.0").DISABLED_LINE_FORMAT
        :format("Ka0s Consumable Master", "/cm enable")
    t.eq(line, want, "one wording, built once, collection-wide")
    -- The brand name is the SAME string the LDB object carries as `label`
    -- (launcher-§1), spelled as a literal in both files. Pinned here because
    -- nothing else would notice the day one of the two is edited.
    t.eq(KCM.Launcher:Object().label, "Ka0s Consumable Master", "one brand spelling")
    t.truthy(line:find("Ka0s Consumable Master", 1, true) ~= nil, "and the line carries it")
end)

test("Disabled 7f: /cm profile answers while disabled, and a switch to an enabled profile stands it up",
    function(t)
        local KCM, H = build()
        KCM.db:SetProfile("Raid")
        KCM.db:SetProfile("Default")
        H.SetAndRefresh("enabled", false)
        t.eq(count(registrations()), 0, "stood down on Default")
        local refusal = KCM.SlashCommands.instance:DisabledLine()
        -- `profile` is not a reserved verb, so the library's default live set does not
        -- carry it (Slash minor 17); this addon widens its own liveVerbs by it. The
        -- AceDB callbacks survive the disabled state on purpose (Disabled 10d), which
        -- makes switching into an enabled profile a way back on, and a refused verb
        -- would close that door from the keyboard.
        --
        -- red under: dropping `profile` from settings/Slash.lua's LIVE_VERBS, which
        -- answers both lines below with the dispatcher's one refusal line.
        local listed = dispatch(KCM, "profile")
        t.falsy(listed:find(refusal, 1, true), "the bare list was not refused: " .. listed)
        t.truthy(listed:find("Default (current)", 1, true), "it listed the profiles: " .. listed)
        local switched = dispatch(KCM, "profile Raid")
        t.truthy(switched:find("Switched to profile 'Raid'.", 1, true), "it switched: " .. switched)
        t.eq(KCM.db:GetCurrentProfile(), "Raid", "onto Raid")
        t.truthy(count(registrations()) > 0, "whose enabled=true stood the addon back up")
    end)

-- ---------------------------------------------------------------------------
-- 8. The launcher
-- ---------------------------------------------------------------------------

test("Disabled 8: left-click opens the panel; the menu grays Locked and writes nothing",
    function(t)
        local KCM, H = build()
        local opened = 0
        KCM.Options.Open = function() opened = opened + 1; return true end
        H.SetAndRefresh("enabled", false)

        local object = KCM.Launcher:Object()
        local before = storedState(KCM)
        resetPrinted()
        showCalls = 0
        object.OnClick(object, "LeftButton")

        -- launcher-§2 as of v2.67.0 (LibKa0s-Launcher-1.0 minor 4): the left
        -- button opens the panel in EITHER state -- the panel is setup, not a
        -- feature, and it is where the addon is switched back on. No refusal.
        t.eq(opened, 1, "left-click opened the settings panel")
        t.eq(printed(), "", "and printed no refusal")
        t.eq(storedState(KCM), before, "the click wrote no SavedVariables")
        -- red under: a bar:Show() in either click handler (core/LauncherSetup.lua).
        t.eq(showCalls, 0, "and showed no frame of the addon's")

        -- The right button's menu: the macro bar's lock drives what this addon
        -- draws, a feature, so its entry is grayed and a click forced through
        -- anyway reaches no handler and writes nothing (slash-commands-§7).
        local menu = dofile((_G.KCM_TEST_ROOT or ".") .. "/tests/mock_menu.lua")(_G)
        local ok, err = pcall(function()
            object.OnClick(object, "RightButton")
            local m = menu.last
            t.truthy(m, "right-click opened the options menu")
            t.falsy(m:Find("Locked").enabled, "Locked is grayed while disabled")
            t.truthy(m:Find("Enabled").enabled, "Enabled stays live")
            m:ForceClick("Locked")
            t.eq(storedState(KCM), before, "the grayed entry wrote no SavedVariables")
            t.eq(printed(), "", "and said nothing")
            t.eq(showCalls, 0, "and neither the menu nor the entry showed a frame")
        end)
        menu.remove()
        if not ok then error(err, 0) end
    end)

-- ---------------------------------------------------------------------------
-- 9. Re-enable, and restoration FROM CURRENT STATE
-- ---------------------------------------------------------------------------

test("Disabled 9: re-enabling rebuilds exactly the set it took down", function(t)
    local _, H = build()
    local R_on = registrations()
    local armed, n_on = combatDriverFrames()
    t.truthy(n_on > 0, "the flyout attribute drivers are armed before the disable")
    H.SetAndRefresh("enabled", false)
    t.eq(count(registrations()), 0, "down")
    t.eq(select(2, combatDriverFrames()), 0, "and the flyout attribute drivers with it")
    H.SetAndRefresh("enabled", true)
    t.eqList(registrations(), R_on, "and back up with the same registration set")
    -- The same frames, re-armed: the flyouts are kept across the stand-down,
    -- not rebuilt, so identity is the right comparison here.
    local rearmed, n_back = combatDriverFrames()
    t.eq(n_back, n_on, "every flyout attribute driver is re-armed")
    for frame, value in pairs(armed) do
        t.eq(rearmed[frame], value, "on the same flyout frame, with the same conditional")
    end
end)

test("Disabled 9b: a setting changed while disabled is honored on the way back up", function(t)
    local KCM, H, frames = build()
    local seen = watchBar(frames)
    H.SetAndRefresh("enabled", false)

    -- The whole schema CLI answers while disabled, so this is a thing a player
    -- really can do — and a stand-up that replayed a SNAPSHOT taken on the way
    -- down would bring the bar back anyway (performance-§6).
    KCM:OnSlashCommand("set macroBar.enabled false")
    t.eq(H.Get("macroBar.enabled"), false, "the write landed while disabled")

    seen.shows = 0
    H.SetAndRefresh("enabled", true)
    t.eq(seen.shows, 0, "the bar stayed off, because the rebuild read the setting as it is NOW")
    t.falsy(KCM.MacroBarModel.IsEnabled(), "and the ladder agrees")
end)

-- red under: standUp without DiscoverAndSweep. The stand-down took
-- BAG_UPDATE_DELAYED off, and PLAYER_ENTERING_WORLD does not fire again on a
-- re-enable, so without the stand-up's own discovery pass an item looted while
-- disabled is no candidate until the next bag update happens to arrive.
test("Disabled 9c: an item looted while disabled is discovered on the way back up", function(t)
    local KCM, H = build()
    local LOOTED = 910090
    local function isCandidate()
        for _, id in ipairs(KCM.Selector.GetEffectivePriority("FOOD")) do
            if id == LOOTED then return true end
        end
        return false
    end
    H.SetAndRefresh("enabled", false)

    mock.setItem(LOOTED, { subType = "Food & Drink", tt = { healValue = 500 } })
    mock.setBag(LOOTED, 1)
    -- The full addon runs the real tooltip parser, which the mock feeds no
    -- lines; answer for this one item from its `tt`, as the pure layer's
    -- TooltipCache stub (tests/run.lua) does for every item.
    local realGet = KCM.TooltipCache.Get
    KCM.TooltipCache.Get = function(id)
        if id ~= LOOTED then return realGet(id) end
        return { healValue = 500, itemName = mock.items[id].name }
    end
    t.falsy(isCandidate(), "not a FOOD candidate while disabled")

    H.SetAndRefresh("enabled", true)   -- and no BAG_UPDATE_DELAYED is fired
    t.truthy(isCandidate(), "the stand-up's discovery pass made it a FOOD candidate")
end)

-- ---------------------------------------------------------------------------
-- 10. The latch — two holds, and releasing one must not resurrect the addon
-- ---------------------------------------------------------------------------
--
-- red under: give `P.Suspend` / `P.Resume` a boolean of their own again, or have
-- either release call a bare stand-up. Both bring the addon back to life under a
-- player who switched it off, and the perf arm's own cases would stay green.

test("Disabled 10: releasing perf does not stand up an addon disable still holds", function(t)
    local KCM, H = build()
    local lc = KCM.Lifecycle

    lc:Hold(PERF)
    t.eq(count(registrations()), 0, "the perf hold stood it down")
    H.SetAndRefresh("enabled", false)
    t.truthy(lc:IsHeld(DISABLED) and lc:IsHeld(PERF), "both holds are taken")

    lc:Release(PERF)
    t.eq(count(registrations()), 0, "and it is STILL down, because disable still holds it")

    H.SetAndRefresh("enabled", true)
    t.truthy(count(registrations()) > 0, "the last release stands it up")
end)

test("Disabled 10b: the same, with the holds taken in the other order", function(t)
    local KCM, H = build()
    local lc = KCM.Lifecycle
    local R_on = registrations()

    H.SetAndRefresh("enabled", false)
    lc:Hold(PERF)
    t.eq(count(registrations()), 0, "down")

    H.SetAndRefresh("enabled", true)
    t.eq(count(registrations()), 0, "re-enabling mid-capture does NOT resurrect it")
    t.truthy(lc:IsHeld(PERF), "the perf hold is what is holding it")

    lc:Release(PERF)
    t.eqList(registrations(), R_on, "and the capture's own release brings it back")
end)

test("Disabled 10c: the perf harness takes its hold on this very latch", function(t)
    local KCM = build()
    t.truthy(KCM.Perf, "the probe was built")
    KCM.Perf.Suspend()
    t.truthy(KCM.Lifecycle:IsHeld(PERF), "P.Suspend took the named hold")
    t.eq(count(registrations()), 0, "and the addon is inert for it")
    KCM.Perf.Resume()
    t.falsy(KCM.Lifecycle:IsHeld(PERF), "P.Resume gave it back")
    t.truthy(count(registrations()) > 0, "and the addon came up")
end)

test("Disabled 10d: a profile that arrives disabled stands the addon down", function(t)
    local KCM, H = build()
    t.truthy(count(registrations()) > 0, "up on the outgoing profile")

    KCM.db:SetProfile("off-profile")
    KCM.Settings.Helpers.Set("enabled", false)
    -- The AceDB callbacks SURVIVE the disabled state precisely so this works: a
    -- profile switch can flip the stored path with no verb and no checkbox being
    -- touched (slash-commands-§7).
    KCM.db:SetProfile("Default")
    KCM.db:SetProfile("off-profile")
    t.eq(count(registrations()), 0, "the incoming profile's enabled=false stood it down")

    KCM.db:SetProfile("Default")
    t.truthy(count(registrations()) > 0, "and switching back stood it up")
    t.falsy(H.Get("enabled") == false, "on a profile that is enabled")
end)

-- ---------------------------------------------------------------------------
-- 11. The panel hydrates its own rows, and registers nothing doing it (#40)
-- ---------------------------------------------------------------------------
--
-- red under: KCM.HydrateItem registering GET_ITEM_INFO_RECEIVED (or any message) to learn when
-- the data lands. The owner's ruling is a one-shot LoadItem callback precisely so this count
-- stays zero; a hydration that re-registered would be a survivor the stand-down never sees.

test("Disabled 11: an uncached panel row hydrates while disabled, and the set stays EMPTY",
    function(t)
        local KCM, H = build()
        H.SetAndRefresh("enabled", false)
        t.eq(count(registrations()), 0, "down")

        local requests, repaints = {}, 0
        _G.C_Item.RequestLoadItemDataByID = function(id) requests[#requests + 1] = id end
        local realRepaint = H.RefreshAllPanels
        H.RefreshAllPanels = function(...) repaints = repaints + 1; return realRepaint(...) end
        local ok, err = pcall(function()
            KCM.HydrateItem(424242)
            t.eqList(requests, { 424242 }, "the row's id was requested")
            t.truthy(repaints >= 1, "and the panel repainted on the callback")
            t.eq(count(registrations()), 0,
                "with nothing registered to learn of it: " .. table.concat(registrations(), ", "))
        end)
        H.RefreshAllPanels = realRepaint
        _G.C_Item.RequestLoadItemDataByID = nil
        t.truthy(ok, tostring(err))
    end)

test("Disabled 11b: enabled, a panel row requests nothing on its own", function(t)
    -- The pipeline's GET_ITEM_INFO_RECEIVED path owns hydration while the addon runs.
    local KCM = build()
    local requests = 0
    _G.C_Item.RequestLoadItemDataByID = function() requests = requests + 1 end
    KCM.HydrateItem(424243)
    _G.C_Item.RequestLoadItemDataByID = nil
    t.eq(requests, 0)
end)
