-- tests/test_debugcoverage.lua — what the debug log carries, and what it does not
-- (debug-logging-§8's diagnosis list, debug-logging-§9's quiet steady state).
--
-- The flows each have their own suite (test_events, test_macromanager,
-- test_pipeline, test_bulklog). This one pins the lines a support read of the
-- log leans on that no single flow owns: the addon's own stand-down edges, held
-- work and its flush, refusals naming their guard, errors caught once, the
-- dependency and stand-down clauses of [Init] -- and, from the other side, that
-- a repeating path whose summary did not move writes nothing.

local h = _G.KCM_TEST
local test = h.test

-- Record every KCM.Debug line as "[Tag] message", formatted as the sink formats
-- it (each argument stringified first). A pure load has no sink, so install
-- one; the full load's call sites reach KCM.Debug at call time too, so the same
-- recorder captures them. Each case loads afresh, so every gate starts clean.
--
-- The console's change gates (KCM.DebugOnce / KCM.DebugChanged, LibKa0s
-- v1.65.0) write through the console instance's Add, not through KCM.Debug, so
-- where there IS a console (loadConsole, loadFullAddon) its Add is recorded
-- too. The two paths are disjoint -- the recorder above replaces the sink that
-- would otherwise reach Add -- so no line is recorded twice. A pure load has no
-- console and so no gates: a case pinning a gated line loads the console.
local function record(KCM)
    local lines = {}
    KCM.State = KCM.State or {}
    KCM.State.debug = true
    KCM.Debug = setmetatable({ IsOn = function() return true end }, {
        __call = function(_, tag, fmt, ...)
            local n = select("#", ...)
            local args = { ... }
            for i = 1, n do args[i] = tostring(args[i]) end
            lines[#lines + 1] = "[" .. tostring(tag) .. "] " .. tostring(fmt):format(unpack(args, 1, n))
        end,
    })
    local D = KCM.DebugLog and KCM.DebugLog.instance
    if D then
        local add = D.Add
        D.Add = function(self, tag, msg)
            lines[#lines + 1] = "[" .. tostring(tag) .. "] " .. tostring(msg)
            return add(self, tag, msg)
        end
    end
    return lines
end

local function count(lines, needle)
    local n = 0
    for _, l in ipairs(lines) do
        if l:find(needle, 1, true) then n = n + 1 end
    end
    return n
end

local function find(lines, needle)
    for _, l in ipairs(lines) do
        if l:find(needle, 1, true) then return l end
    end
    return nil
end

local function ownFood(mock, id)
    mock.setItem(id, { subType = "Food & Drink", tt = { healValue = 500 } })
    mock.setBag(id, 1)
end

-- ---------------------------------------------------------------------------
-- The quiet gate itself
-- ---------------------------------------------------------------------------

-- red under: core/DebugLogSetup.lua not passing unchangedSuffix = true (LibKa0s
-- v1.129.0, DebugLogGates minor 2, CM-17), or a host counted gate (the old
-- KCM.DebugQuiet) coming back beside the console's. The console's change gate
-- counts the calls it held back and the line that finally writes says so.
test("the console's change gate counts what it held back, and the host keeps no gate of its own", function(t)
    local KCM = h.loader.loadConsole()
    local lines = record(KCM)
    t.eq(KCM.DebugQuiet, nil, "no host counted gate (CM-17)")
    t.truthy(KCM.DebugChanged("k", "T", "state %s", "a"), "the first line writes")
    t.falsy(KCM.DebugChanged("k", "T", "state %s", "a"), "the same line is held")
    t.falsy(KCM.DebugChanged("k", "T", "state %s", "a"), "and held again")
    t.truthy(KCM.DebugChanged("k", "T", "state %s", "b"), "a change writes")
    t.truthy(find(lines, "[T] state b (after 2 unchanged passes)"), "naming the two passes it held back")
    t.falsy(KCM.DebugChanged("k", "T", "state %s", "b"), "held once")
    t.truthy(KCM.DebugChanged("k", "T", "state %s", "c"), "then a change")
    t.truthy(find(lines, "[T] state c (after 1 unchanged pass)"), "in the singular for one")
    t.truthy(KCM.DebugChanged("k", "T", "state %s", "d"), "a change straight after a change")
    t.truthy(find(lines, "[T] state d"), "writes")
    t.falsy(find(lines, "[T] state d ("), "with no suffix when nothing was held back")
    KCM.DebugForget("k")
    t.truthy(KCM.DebugChanged("k", "T", "state %s", "d"), "a forgotten key writes whatever it says next")
    local lib = LibStub("LibKa0s-DebugLog-1.0")
    h.assertLibraryConstant(lib.UNCHANGED_SUFFIX_FORMAT, "LibKa0s-DebugLog-1.0", "UNCHANGED_SUFFIX_FORMAT")
end)

-- red under: KCM.DebugOnce / KCM.DebugChanged binding a memo of the host's own
-- rather than the console's gates, so a Clear left a gate holding a line nobody
-- can see, or the held count surviving the Clear.
test("a Clear re-arms both change gates and the count they hold", function(t)
    local KCM = h.loader.loadConsole()
    local D = KCM.DebugLog.instance
    local lines = record(KCM)
    t.truthy(KCM.DebugOnce("k1", "T", "once %s", 1), "the first once line writes")
    t.falsy(KCM.DebugOnce("k1", "T", "once %s", 1), "the second is held")
    t.truthy(KCM.DebugChanged("k2", "T", "changed %s", "a"), "the first changed line writes")
    t.falsy(KCM.DebugChanged("k2", "T", "changed %s", "a"), "the same line is held")
    t.falsy(KCM.DebugChanged("k2", "T", "changed %s", "a"), "and held again, counted")
    D:Clear()
    t.truthy(KCM.DebugOnce("k1", "T", "once %s", 1), "after a Clear the once line writes again")
    t.truthy(KCM.DebugChanged("k2", "T", "changed %s", "a"), "and the changed line")
    t.eq(count(lines, "[T] once 1"), 2, "each once line landed in the console")
    t.eq(count(lines, "[T] changed a"), 2, "each changed line too")
    t.eq(count(lines, "unchanged pass"), 0, "and the line after the Clear carries no count from before it")
end)

test("the console's gates write nothing, and remember nothing, while logging is off", function(t)
    local KCM = h.loader.loadConsole()
    local lines = record(KCM)
    KCM.State.debug = false
    t.falsy(KCM.DebugOnce("k", "T", "once"), "off: nothing written")
    KCM.State.debug = true
    t.truthy(KCM.DebugOnce("k", "T", "once"), "on: the key was never spent while off")
    t.eq(count(lines, "[T] once"), 1, "one line")
end)

test("without a console the gates answer false and write nothing", function(t)
    local KCM = h.loader.loadConsole(true)
    KCM.State = KCM.State or {}
    KCM.State.debug = true
    local said = 0
    local realSay = KCM.Say
    KCM.Say = function() said = said + 1 end
    t.falsy(KCM.DebugOnce("k", "T", "once"), "DebugOnce")
    t.falsy(KCM.DebugChanged("k", "T", "changed"), "DebugChanged")
    t.falsy(KCM.DebugAtEnable("T", "state"), "DebugAtEnable")
    KCM.DebugForget("k")
    KCM.Say = realSay
    t.eq(said, 0, "no chat fallback for a gated line")
end)

-- ---------------------------------------------------------------------------
-- Quiet steady state (debug-logging-§9)
-- ---------------------------------------------------------------------------

-- red under: traceScan / traceCalc logging every pass. Five bag updates that
-- change nothing were five [Scan] and five [Calc] lines, which a dungeon turns
-- into hundreds and which evict the lines that matter from the buffer.
test("repeated bag-update passes that change nothing log one [Scan] and one [Calc] line", function(t)
    local KCM, mock = h.loader.loadConsole(), h.loader.mock
    ownFood(mock, 950001)
    KCM.Pipeline.RunAutoDiscovery("setup")   -- discover it and write every macro once, logging off
    KCM.Pipeline.Recompute("setup")
    local lines = record(KCM)
    for _ = 1, 5 do
        KCM.Pipeline.RunAutoDiscovery("bag_update_delayed")
        KCM.Pipeline.Recompute("bag_update_delayed")
    end
    t.eq(count(lines, "[Scan] "), 1, "one [Scan] line for five identical passes")
    t.eq(count(lines, "[Calc] "), 1, "one [Calc] line for five no-write passes")

    -- A new item is a change, and the line that reports it says how many
    -- identical passes it follows.
    ownFood(mock, 950002)
    KCM.Pipeline.RunAutoDiscovery("bag_update_delayed")
    t.eq(count(lines, "[Scan] "), 2, "a pass that finds a new item is logged")
    t.truthy(find(lines, "(after 4 unchanged passes)"), "and names the passes left unlogged")
end)

test("a pass that writes, or a pass on an edge reason, always logs its [Calc] line", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 950003)
    local lines = record(KCM)
    KCM.Pipeline.Recompute("bag_update_delayed")     -- first pass writes every macro
    KCM.Pipeline.Recompute("spec_changed")           -- an edge, even with nothing to write
    KCM.Pipeline.Recompute("spec_changed")
    t.eq(count(lines, "[Calc] reason=bag_update_delayed rewrote"), 1, "the writing pass")
    t.eq(count(lines, "[Calc] reason=spec_changed"), 2, "each edge pass, unchanged or not")
end)

test("a gated line logs again after logging is switched off and back on", function(t)
    local KCM = h.loader.loadConsole()
    local DL = KCM.DebugLog
    local lines = record(KCM)
    KCM.Pipeline.RunAutoDiscovery("bag_update_delayed")
    KCM.Pipeline.RunAutoDiscovery("bag_update_delayed")
    t.eq(count(lines, "[Scan] "), 1, "the repeat is held back")
    DL.SetEnabled(false)
    DL.SetEnabled(true)
    KCM.Pipeline.RunAutoDiscovery("bag_update_delayed")
    -- red under: the change gate surviving a logging window, so a fresh one
    -- hides the current state as "the same as an earlier window's line".
    t.eq(count(lines, "[Scan] "), 2, "a fresh logging window shows the current state")
    DL.SetEnabled(false)
end)

-- ---------------------------------------------------------------------------
-- Deferred work: held for combat, then flushed (debug-logging-§8)
-- ---------------------------------------------------------------------------

-- red under: the per-macro "deferred <macro> (combat)" line. A forced rewrite
-- in combat marks every macro stale, and the old line fired once per macro per
-- pass: fifteen lines at once, then fifteen more on every pass until regen.
-- Since PF-CM-01 a pass in combat queues nothing (the walk waits for regen), so
-- the held queue is filled the one way left: a write made under lockdown.
test("writes held in combat are one held line, quiet on repeat, and a flush line at regen", function(t)
    local KCM, mock = h.loader.loadConsole(), h.loader.mock
    ownFood(mock, 950004)
    KCM.Pipeline.Recompute("setup")
    local lines = record(KCM)

    mock.setCombat(true)
    KCM.MacroManager.MarkAllStale()
    KCM.MacroManager.SetMacro("KCM_FOOD", 950004, "FOOD")
    KCM.MacroManager.TraceHeld()
    KCM.MacroManager.SetMacro("KCM_FOOD", 950004, "FOOD")
    KCM.MacroManager.TraceHeld()
    KCM.Pipeline.Recompute("restriction_lifted")
    t.eq(count(lines, "deferred KCM_"), 0, "no per-macro deferral line")
    t.eq(count(lines, "[Macro] held "), 1, "one held line for the same queue asked twice")
    t.truthy(find(lines, "[Macro] held 1 write(s) for combat: "), "naming how many writes wait")
    t.truthy(find(lines, "[Calc] deferred to regen: reason=restriction_lifted"),
        "the pass itself waits for regen and says why")

    mock.setCombat(false)
    KCM:OnRegenEnabled("PLAYER_REGEN_ENABLED")
    t.truthy(find(lines, "flushed=1 held=0"),
        "regen says how many it flushed and that none are left held")
    t.truthy(find(lines, "[Calc] reason=regen_deferred:restriction_lifted"),
        "and the deferred pass runs, naming why: " .. tostring(find(lines, "[Calc] reason=")))
    t.eq(#KCM.MacroManager.PendingSnapshot(), 0, "leaving nothing queued")
end)

-- ---------------------------------------------------------------------------
-- Errors caught once per distinct error
-- ---------------------------------------------------------------------------

-- red under: runMacroPass logging its pcall's error on every pass.
test("a category whose recompute raises on every pass is one line per distinct error", function(t)
    local KCM = h.loader.loadConsole()
    local real = KCM.Pipeline.RecomputeOne
    KCM.Pipeline.RecomputeOne = function(catKey, ...)
        if catKey == "FOOD" then error("scorer broke", 0) end
        return real(catKey, ...)
    end
    local lines = record(KCM)
    for _ = 1, 4 do KCM.Pipeline.Recompute("bag_update_delayed") end
    t.eq(count(lines, "FOOD recompute failed: scorer broke"), 1, "four passes, one line")
    KCM.Pipeline.RecomputeOne = real
end)

-- red under: commitMacro logging `<macro> failed — <err>` on every pass, and
-- runMacroPass counting the "error" answer as a rewrite. A full account macro
-- quota refuses every CreateMacro, the refused write stores no fingerprint, so
-- every bag update retried it: fifteen [Macro] lines plus a [Calc] line that
-- claimed fifteen writes (and so bypassed the no-write gate) on every pass.
test("writes refused on every pass log one failed line per macro and one [Calc] line", function(t)
    local KCM, mock = h.loader.loadConsole(), h.loader.mock
    ownFood(mock, 950010)
    local total = #KCM.Categories.LIST
    local saved = _G.GetNumMacros
    _G.GetNumMacros = function() return 120 end
    local lines = record(KCM)
    for _ = 1, 4 do KCM.Pipeline.Recompute("bag_update_delayed") end
    _G.GetNumMacros = saved
    t.eq(count(lines, "[Macro] KCM_FOOD failed — account macro quota full (120)"), 1,
        "four refused passes, one failed line for the macro")
    t.eq(count(lines, " failed — "), total, "and one per macro, not one per macro per pass")
    t.eq(count(lines, "[Calc] "), 1, "the no-write pass is change-gated")
    t.truthy(find(lines, ("[Calc] reason=bag_update_delayed rewrote 0/%d (skipped 0, failed %d)"):format(total, total)),
        "and counts the refusals as failed, not as rewritten")
end)

-- red under: applyBodyLimit logging the oversize line (with the whole body) on
-- every pass. The check runs before the unchanged early-out, so an oversized
-- pick wrote its body to the log on every bag update while nothing changed.
test("an oversized body that stays picked logs its oversize line once", function(t)
    local KCM, mock = h.loader.loadConsole(), h.loader.mock
    ownFood(mock, 950011)
    local realBuild = KCM.MacroManager.BuildBody
    KCM.MacroManager.BuildBody = function() return string.rep("x", 300) end
    local lines = record(KCM)
    for _ = 1, 4 do KCM.MacroManager.SetMacro("KCM_FOOD", 950011, "FOOD") end
    t.eq(count(lines, "FOOD body exceeds 255 bytes"), 1, "four passes over the same body, one line")
    KCM.MacroManager.BuildBody = function() return string.rep("y", 300) end
    KCM.MacroManager.SetMacro("KCM_FOOD", 950011, "FOOD")
    t.eq(count(lines, "FOOD body exceeds 255 bytes"), 2, "a different oversized body logs again")
    t.truthy(find(lines, "(after 3 unchanged passes)"), "naming the passes left unlogged")
    KCM.MacroManager.BuildBody = realBuild
    KCM.MacroManager.SetMacro("KCM_FOOD", 950011, "FOOD")
    KCM.MacroManager.BuildBody = function() return string.rep("y", 300) end
    KCM.MacroManager.SetMacro("KCM_FOOD", 950011, "FOOD")
    KCM.MacroManager.BuildBody = realBuild
    t.eq(count(lines, "FOOD body exceeds 255 bytes"), 3, "after the body fits once, the same oversize logs again")
end)

-- ---------------------------------------------------------------------------
-- The addon's own state edges and refusals
-- ---------------------------------------------------------------------------

-- The stand-down and stand-up EDGES are the library's lines from LibKa0s
-- v1.65.0 (Lifecycle minor 3); tests/test_librarylines.lua pins them landing in
-- this log once each, and no host copy beside them. What stays the host's is
-- the held teardown and its finish.
test("a stand-down in combat says its bar teardown is held, and regen says it finished", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    local lines = record(KCM)
    mock.setCombat(true)
    KCM.OnEnabledChanged(false)
    mock.setCombat(false)
    KCM:OnRegenEnabled("PLAYER_REGEN_ENABLED")
    t.truthy(find(lines, "[State] stood down: bar teardown held for combat"), "the hold")
    t.truthy(find(lines, "stood down: held bar teardown finished"), "and its finish")
end)

test("a stand-down out of combat writes no host [State] line: the edge is the library's", function(t)
    local KCM = h.loader.loadPure()
    local lines = record(KCM)
    KCM.OnEnabledChanged(false)
    KCM.OnEnabledChanged(true)
    t.eq(count(lines, "[State] "), 0, "no host edge line")
end)

-- red under: KCM.ResetAllToDefaults refusing silently in the log.
test("a reset refused in combat names the guard", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    local lines = record(KCM)
    mock.setCombat(true)
    local ok = KCM.ResetAllToDefaults("test")
    mock.setCombat(false)
    t.falsy(ok, "refused")
    t.truthy(find(lines, "[Cmd] reset profile refused: in combat"), "and the log says why")
end)

test("a refused settings write names the rule, under [Cmd] and never [Set]", function(t)
    local KCM = h.loader.loadFullAddon()
    local lines = record(KCM)
    t.falsy(KCM.Settings.Helpers.SetAndRefresh("enabled", "yes please"), "refused")
    t.truthy(find(lines, "[Cmd] enabled refused: expected boolean"), "the path and the rule")
    t.eq(count(lines, "[Set] "), 0, "a refusal wrote nothing, so no [Set] line")
end)

test("every slash command leaves one [Cmd] line as typed", function(t)
    local KCM = h.loader.loadFullAddon()
    local lines = record(KCM)
    KCM:OnSlashCommand("  version  ")
    t.truthy(find(lines, "[Cmd] /cm version"), "the command, trimmed")
end)

-- ---------------------------------------------------------------------------
-- The macro bar: held work, and the flyout cap
-- ---------------------------------------------------------------------------

test("the macro bar's combat hold is one line however often it is asked, and its flush one more", function(t)
    local KCM, mock = h.loader.loadFullAddon(), h.loader.mock
    local lines = record(KCM)
    mock.setCombat(true)
    KCM.MacroBar.Update()
    KCM.MacroBar.Update()
    KCM.MacroBar.Update()
    mock.setCombat(false)
    KCM.MacroBar.FlushPending()
    t.eq(count(lines, "[Bar] update held for combat"), 1, "the hold, on its edge only")
    t.eq(count(lines, "[Bar] flushed the held update"), 1, "and the release")
end)

-- red under: FO.Candidates logging the cap on every call. Every bar refresh
-- re-runs it for every slot, so an unchanged cap repeated after each bag update.
test("a flyout cap is logged once while it holds, and again when it moves", function(t)
    local KCM = h.loader.loadFullAddon()
    local realList = KCM.Selector.ListAvailable
    KCM.Selector.ListAvailable = function() return { 1, 2, 3, 4 } end
    local lines = record(KCM)
    for _ = 1, 3 do KCM.MacroBarFlyout.Candidates("FOOD", { flyoutMax = 2 }) end
    KCM.MacroBarFlyout.Candidates("FOOD", { flyoutMax = 3 })
    KCM.Selector.ListAvailable = realList
    t.eq(count(lines, "FOOD flyout capped at 2 of 4"), 1, "three identical refreshes, one line")
    t.eq(count(lines, "FOOD flyout capped at 3 of 4"), 1, "a new cap is a change")
end)

-- ---------------------------------------------------------------------------
-- [Init]: the stand-down and the dependencies (debug-logging-§8)
-- ---------------------------------------------------------------------------

-- red under: initSummary naming neither. Logging is off every session, so a
-- stand-down taken before it was switched on has no edge line: only the
-- summary can say the addon is down, and which optional library is missing.
test("[Init] names a stand-down and a missing optional library, and neither when all is well", function(t)
    local KCM = h.loader.loadConsole()
    local D = KCM.DebugLog.instance
    -- The [Init] line the next enable writes.
    local function initLine()
        D:Clear()
        KCM.DebugLog.SetEnabled(true)
        local found = ""
        for _, l in ipairs(D.buffer) do
            if l:find("[Init] ", 1, true) then found = l end
        end
        KCM.DebugLog.SetEnabled(false)
        return found
    end
    local healthy = initLine()
    t.falsy(healthy:find("stood down", 1, true), "no stand-down clause on a live addon")

    KCM.OnEnabledChanged(false)
    local realStub = _G.LibStub
    _G.LibStub = setmetatable({}, {
        __index = realStub,
        __call = function(_, major, silent)
            if major == "LibDBIcon-1.0" then return nil end
            return realStub(major, silent)
        end,
    })
    local line = initLine()
    _G.LibStub = realStub
    KCM.OnEnabledChanged(true)
    t.truthy(line:find("stood down (holds: disabled)", 1, true), line)
    t.truthy(line:find("missing libraries: ", 1, true) and line:find("LibDBIcon-1.0", 1, true), line)
end)

-- PF-CM-01: a recompute asked for in combat names its reason; a repeating one
-- (every bag update in a fight) is change-gated like the [Calc] line it stands in for.
test("a recompute deferred in combat logs its reason, quiet on repeat, edges always", function(t)
    local KCM, mock = h.loader.loadConsole(), h.loader.mock
    local lines = record(KCM)
    mock.setCombat(true)
    KCM.Pipeline.Recompute("bag_update_delayed")
    KCM.Pipeline.Recompute("bag_update_delayed")
    KCM.Pipeline.Recompute("bag_update_delayed")
    KCM.Pipeline.Recompute("spec_changed")
    mock.setCombat(false)
    t.eq(count(lines, "[Calc] deferred to regen: reason=bag_update_delayed"), 1,
        "three bag updates, one line")
    t.eq(count(lines, "[Calc] deferred to regen: reason=spec_changed"), 1, "an edge reason always logs")
    t.eq(count(lines, "[Calc] reason="), 0, "no pass ran in combat")
    KCM:OnRegenEnabled("PLAYER_REGEN_ENABLED")
    t.truthy(find(lines, "[Calc] reason=regen_deferred:bag_update_delayed+spec_changed"),
        "the regen pass names what it ran for: " .. tostring(find(lines, "[Calc] reason=")))
end)

-- ---------------------------------------------------------------------------
-- The 2026-12-30 debug coverage list (docs/debug-coverage/2026-12-30/03_FIX_LIST.md)
-- ---------------------------------------------------------------------------

-- Call `fn` with string.format and table.concat counted, and answer the count.
local function textBuilt(fn)
    local n, realFormat, realConcat = 0, string.format, table.concat
    rawset(string, "format", function(...) n = n + 1; return realFormat(...) end)
    rawset(table, "concat", function(...) n = n + 1; return realConcat(...) end)
    local ok, err = pcall(fn)
    rawset(string, "format", realFormat)
    rawset(table, "concat", realConcat)
    if not ok then error(err, 0) end
    return n
end

-- DC-1. red under: KCM.Bus.StandUp joining the refused names before the sink reads the flag.
test("Bus: a stand-up with refused messages joins their names only while logging is on", function(t)
    local KCM = h.loader.loadFullAddon()
    local Bus = KCM.Bus
    -- The record's answer to a replay the client refused, stood in for: what is under test is the
    -- host's line about it.
    local realUp = KCM.busRecord.StandUp
    KCM.busRecord.StandUp = function() return 3, { "KCM_TEST_REFUSED", "KCM_TEST_TOO" } end
    local lines = record(KCM)
    KCM.State.debug = false
    t.eq(textBuilt(Bus.StandUp), 0, "logging off: no text is built")
    t.eq(#lines, 0, "and no line is written")
    KCM.State.debug = true
    Bus.StandUp()
    KCM.busRecord.StandUp = realUp
    t.eq(count(lines, "[Bus] rejected on stand-up: KCM_TEST_REFUSED, KCM_TEST_TOO"), 1,
        "logging on: one line names them")
end)

-- DC-2. red under: TraceCaught's callers joining the site text before its gate.
test("a caught settings error builds its site text only while logging is on", function(t)
    local KCM = h.loader.loadFullAddon()
    local H = KCM.Settings.Helpers
    local lines = record(KCM)
    KCM.State.debug = false
    t.eq(textBuilt(function() H.TraceCaught("boom", "onChange:%s", "scale") end), 0, "off: nothing is built")
    KCM.State.debug = true
    H.TraceCaught("boom", "onChange:%s", "scale")
    t.truthy(find(lines, "[Cmd] onChange:scale failed: boom"), "on: the line as it always read")
end)

-- The console as a player has it at login: logging off. Answers `turnOn()`, which switches logging on
-- and answers the lines the enable wrote.
local function loginConsole(KCM)
    local D = KCM.DebugLog.instance
    KCM.DebugLog.SetEnabled(false)
    D:Clear()
    return function()
        KCM.DebugLog.SetEnabled(true)
        local out = {}
        for i, l in ipairs(D.buffer) do out[i] = l end
        KCM.DebugLog.SetEnabled(false)
        return out
    end
end

-- DC-3. red under: reportMigrations writing through KCM.Debug, which a login never has on.
test("an upgrade at login lands in the log once logging is turned on", function(t)
    local KCM = h.loader.loadFullAddon()
    local turnOn = loginConsole(KCM)
    KCM.db.global.schemaVersion = 0
    KCM.db.profile.schemaVersion = 0
    KCM.db.profile.scale = 1.5
    KCM.Database.RunMigrations()
    local lines = turnOn()
    t.eq(count(lines, "[DB] migrated account"), 1, "the account's step")
    t.eq(count(lines, "[DB] migrated profile"), 1, "and the profile's")
end)

-- red under: reportMigrations reporting an unstamped profile that holds only the defaults.
test("a profile just made is stamped with no migration line", function(t)
    local KCM = h.loader.loadFullAddon()
    local lines = record(KCM)
    KCM.db:SetProfile("Fresh")
    KCM.Database.RunMigrations()
    t.truthy(KCM.db.profile.schemaVersion, "the new profile is stamped")
    t.eq(count(lines, "[DB] migrated"), 0, "and nothing says it was upgraded")
    KCM.db.global.schemaVersion = 0   -- before the switch, whose handler runs the migrations
    KCM.db:SetProfile("Fresh too")
    t.truthy(KCM.db.global.schemaVersion > 0, "the account is stamped")
    t.eq(count(lines, "[DB] migrated"), 0, "nor on a first install, whose account is new as well")
    KCM.db.profile.schemaVersion = nil
    KCM.db.profile.scale = 1.5
    KCM.Database.RunMigrations()
    t.eq(count(lines, "[DB] migrated profile"), 1, "an unstamped profile holding a choice is old")
end)

-- DC-4. red under: reportSweep's own gate, which dropped the login sweep's line.
test("the login sweep's line lands once logging is turned on, and an empty sweep holds none", function(t)
    local KCM = h.loader.loadFullAddon()
    local turnOn = loginConsole(KCM)
    KCM.Selector.SweepStaleDiscovered()
    t.eq(count(turnOn(), "[GC] swept"), 0, "nothing swept, nothing held")
    KCM.db.profile.categories.FOOD.discovered[950900] = 1
    KCM.Selector.SweepStaleDiscovered()
    t.eq(count(turnOn(), "[GC] swept 1 entries across 1 categories"), 1, "a sweep that removed one says so")
end)

-- DC-5. red under: no line for an item the pick passed over.
h.retailTest("an owned item the pick passed over is named with its reason, once", function(t)
    local KCM, mock = h.loader.loadConsole(), h.loader.mock
    mock.setPlayerLevel(80)
    ownFood(mock, 900001)
    mock.setItem(900002, { subType = "Food & Drink", tt = { healValue = 900, minLevel = 90 } })
    mock.setBag(900002, 1)
    ownFood(mock, 900003)
    local food = KCM.db.profile.categories.FOOD
    food.added[900001], food.added[900002] = true, true
    food.blocked[900003] = true
    local lines = record(KCM)
    KCM.Pipeline.Recompute("bag_update_delayed")
    KCM.Pipeline.Recompute("bag_update_delayed")
    t.eq(count(lines, "FOOD passed over: "), 1, "one line for two identical passes")
    local line = find(lines, "[Calc] FOOD passed over: ") or ""
    t.truthy(line:find("900002 (level 80 < 90)", 1, true), "the level: " .. line)
    t.truthy(line:find("900003 (blocked)", 1, true), "and the block: " .. line)
    t.falsy(line:find("900001", 1, true), "the pick itself is not passed over")
    food.blocked[900003] = nil
    KCM.Pipeline.Recompute("bag_update_delayed")
    t.eq(count(lines, "FOOD passed over: "), 2, "a change is a new line")
end)

-- red under: PassedOver asked on every pass, or a raise in it ending the pass early.
test("the passed-over lines cost nothing while logging is off, and never the pass", function(t)
    local KCM = h.loader.loadConsole()
    local asked, real = 0, KCM.Selector.PassedOver
    KCM.Selector.PassedOver = function(...) asked = asked + 1; return real(...) end
    KCM.Pipeline.Recompute("test")
    t.eq(asked, 0, "off: not asked")
    KCM.Selector.PassedOver = function() error("boom") end
    record(KCM)
    KCM.Pipeline.Recompute("test")
    KCM.Selector.PassedOver = real
end)

-- red under: commitMacro printing `item=nil` for a macro with no one item.
test("a combined macro's line names its picks, and a two-hand macro's both slots", function(t)
    local KCM, mock = h.loader.loadConsole(), h.loader.mock
    ownFood(mock, 900011)
    KCM.db.profile.categories.FOOD.added[900011] = true
    local lines = record(KCM)
    KCM.Pipeline.Recompute("test")
    local line = find(lines, "[Macro] KCM_HP_AIO ") or ""
    t.truthy(line:find("picks=", 1, true) and line:find("FOOD:900011", 1, true), "the combined macro: " .. line)
    t.falsy(line:find("item=", 1, true), "and no item=")
    t.truthy((find(lines, "[Macro] KCM_FOOD ") or ""):find("item=900011", 1, true), "a single macro keeps item=")
    KCM.MacroManager.SetWeaponEnchantMacro(KCM.Categories.Get("WPN_ENCH"), 7001, 7002)
    t.truthy(find(lines, " picks=16:7001 17:7002 "), "each hand: " .. table.concat(lines, " | "))
end)

-- DC-6. red under: no line when the bar's visibility decision moves.
test("the macro bar says whether it shows, and why, when that moves", function(t)
    local KCM = h.loader.loadFullAddon()
    local p = KCM.db.profile
    p.macroBar.locked, p.macroBar.enabled, p.macroBar.combatMode = true, true, "always"
    local lines = record(KCM)
    KCM.MacroBar.Update()
    KCM.MacroBar.Update()
    t.eq(count(lines, "[Bar] shown: always, "), 1, "one line for two applies: " .. table.concat(lines, " | "))
    p.visibility = "never"
    KCM.MacroBar.Update()
    t.eq(count(lines, "[Bar] hidden: visibility never"), 1, "hidden, and by what")
    p.visibility = "inCombat"
    KCM.MacroBar.Update()
    t.eq(count(lines, "[Bar] by combat: show in combat, "), 1, "a combat rule")
    p.visibility = "outOfCombat"
    KCM.MacroBar.Update()
    t.eq(count(lines, "[Bar] by combat: hide in combat, "), 1, "and the other")
    p.visibility, p.macroBar.locked = "never", false
    KCM.MacroBar.Update()
    t.eq(count(lines, "[Bar] by combat: hide in combat, unlocked, "), 1, "an unlocked bar shows out of combat")
    p.visibility, p.macroBar.enabled = "always", false
    KCM.MacroBar.Update()
    t.eq(count(lines, "[Bar] hidden: macroBar.enabled is off"), 1, "the bar's own switch")
end)

-- DC-7. red under: no OnProfileDeleted callback.
test("a deleted profile is one [Set] line, and nothing while logging is off", function(t)
    local KCM = h.loader.loadFullAddon()
    -- The kit's AceDB fake deletes without firing the event, so the callback the addon registers is
    -- caught here and called as AceDB-3.0 calls it: the event, the db, the deleted profile's name.
    local onDeleted
    local db = { RegisterCallback = function(_, event, fn)
        if event == "OnProfileDeleted" then onDeleted = fn end
    end }
    KCM.RegisterProfileCallbacks({ db = db })
    t.eq(type(onDeleted), "function", "the event is registered")
    local lines = record(KCM)
    onDeleted("OnProfileDeleted", db, "Alt")
    t.eq(count(lines, "[Set] deleted profile 'Alt'"), 1, "named")
    KCM.State.debug = false
    onDeleted("OnProfileDeleted", db, "Alt2")
    t.eq(count(lines, "deleted profile"), 1, "off: no line")
end)

-- DC-8. Every refusal the slash verbs decide themselves: the command, and what the log says of it.
local REFUSALS = {
    { "priority nosuch list", "priority nosuch: unknown category" },
    { "priority food frob", "priority food frob: unknown subcommand" },
    { "priority food add abc", "priority food add: not an item or spell id" },
    { "priority food remove", "priority food remove: not an item or spell id" },
    { "priority food up abc", "priority food up: not an item or spell id" },
    { "priority food up 999999", "priority food up 999999: at the edge, or not in the list" },
    { "priority hp_aio add 5", "priority hp_aio add: a composite category" },
    { "stat frob", "stat frob: unknown subcommand" },
    { "aio nosuch", "aio nosuch: unknown composite category" },
    { "aio hp_aio frob", "aio hp_aio frob: unknown subcommand" },
    { "aio hp_aio toggle", "aio hp_aio toggle: no sub-category given" },
    { "aio hp_aio toggle flask", "aio hp_aio toggle flask: not part of this macro" },
    { "bar frob", "bar frob: unknown subcommand" },
}

-- The stat verbs are each client's own.
local STAT_REFUSALS = {
    retail = {
        { "stat primary", "stat primary: not a primary stat" },
        { "stat secondary", "stat secondary: no list given" },
        { "stat secondary FOO", "stat secondary: unknown stat" },
    },
    forever = {
        { "stat order", "stat order: no list given" },
        { "stat order FOO", "stat order: unknown stat" },
    },
}

-- red under: a refusal said in chat alone, which is not in the log.
test("a refused priority, stat, aio or bar command is one [Cmd] refused line naming the guard", function(t)
    local function each(KCM, lines, rows)
        for _, row in ipairs(rows) do
            for i = #lines, 1, -1 do lines[i] = nil end
            KCM:OnSlashCommand(row[1])
            local got = "/cm " .. row[1] .. " -> " .. table.concat(lines, " | ")
            t.eq(count(lines, "[Cmd] refused "), 1, got)
            t.truthy(find(lines, "[Cmd] refused " .. row[2]), got)
        end
    end
    for client, rows in pairs(STAT_REFUSALS) do
        h.loader.withClient(client, function()
            local KCM = h.loader.loadFullAddon()
            h.loader.mock.setSpec(11, 1, 102, "Balance")
            each(KCM, record(KCM), rows)
        end)
    end
    local KCM = h.loader.loadFullAddon()
    local lines = record(KCM)
    each(KCM, lines, REFUSALS)
    for i = #lines, 1, -1 do lines[i] = nil end
    KCM:OnSlashCommand("priority food list")
    KCM:OnSlashCommand("aio hp_aio list")
    t.eq(count(lines, "refused"), 0, "an accepted command writes none")
    KCM.State.debug = false
    local before = #lines
    KCM:OnSlashCommand("bar frob")
    t.eq(#lines, before, "and logging off writes none")
end)

-- DC-12. red under: MaybeShowSkinPicker holding for combat with nothing in the log.
test("the first-run skin picker held by combat is one [Skin] line", function(t)
    local KCM, mock = h.loader.loadFullAddon(), h.loader.mock
    KCM.db.profile.skin.pickerSeen = false
    local lines = record(KCM)
    mock.setCombat(true)
    KCM.MaybeShowSkinPicker()
    KCM.MaybeShowSkinPicker()
    mock.setCombat(false)
    t.eq(count(lines, "[Skin] picker held: in combat"), 1, table.concat(lines, " | "))
end)

-- DC-13. red under: the lists' sink writing the library's "bound" line on every repaint.
test("a list's bound line is written when it changes; a drag's lines always are", function(t)
    local KCM = h.loader.loadFullAddon()
    local lines = record(KCM)
    local food, stats = KCM.Settings.ListDebug("FOOD"), KCM.Settings.ListDebug("stats")
    for _ = 1, 3 do food("bound %d rows, %d built, boundary=%s", 8, 8, "nil") end
    t.eq(count(lines, "[Prio] bound 8 rows"), 1, "three identical repaints, one line")
    stats("bound %d rows, %d built, boundary=%s", 8, 8, "nil")
    t.eq(count(lines, "[Prio] bound 8 rows"), 2, "each list has its own gate")
    food("bound %d rows, %d built, boundary=%s", 9, 9, "nil")
    t.eq(count(lines, "[Prio] bound 9 rows"), 1, "a change writes")
    food("drop %s", "x")
    food("drop %s", "x")
    t.eq(count(lines, "[Prio] drop x"), 2, "an act always writes")
end)

-- The slot list on Macro Bar > Buttons (docs/debug-coverage/2026-12-31/, DC-1). red under: its sink
-- writing the library's "bound" line on every repaint of the open page.
test("the open Buttons tab logs its list once, and again when a slot is hidden", function(t)
    local KCM = h.loader.loadFullAddon()
    local lines = record(KCM)
    local H = KCM.Settings.Helpers
    KCM.Settings.builders.macrobar({})
    local ctx = H.instance.__panelFor("macrobar")
    ctx.panel.IsShown = function() return true end
    ctx.activeTab = "Buttons"
    for _ = 1, 100 do H.RefreshAllPanels() end
    t.eq(count(lines, "[Bar] bound "), 1, "a hundred unchanged repaints, one line")
    KCM.db.profile.macroBar.shown = { DRINK = false }
    H.RefreshAllPanels()
    t.eq(count(lines, "[Bar] bound "), 2, "a hidden slot moves the boundary, so it writes")
    ctx.kcmReorder.say("drop %d -> %d (%d rows)", 1, 2, 16)
    ctx.kcmReorder.say("drop %d -> %d (%d rows)", 1, 2, 16)
    t.eq(count(lines, "[Bar] drop 1 -> 2"), 2, "a drag's line is an act and always lands")
    KCM.State.debug = false
    local before = #lines
    KCM.db.profile.macroBar.shown = {}
    H.RefreshAllPanels()
    t.eq(#lines, before, "and logging off writes none")
end)

-- The Macros page's timing line (docs/debug-coverage/2026-12-31-2/, DC-1). red under: a timer around
-- every render, so a tab that redraws whole on each pass (AIO Health, AIO Mana, Poison) wrote one a pass.
test("the Macros page is timed once a tab change, not once a redraw", function(t)
    local KCM = h.loader.loadFullAddon()
    local lines = record(KCM)
    local H = KCM.Settings.Helpers
    KCM.Settings.builders.macros({})
    local ctx = H.instance.__panelFor("macros")
    ctx.panel.IsShown = function() return true end
    KCM.Options.SetMacroTab("HP_AIO")
    for _ = 1, 100 do H.RefreshAllPanels() end
    t.eq(count(lines, "[TIMING] macros:"), 1, "a hundred redraws of one tab, one line")
    t.eq(count(lines, "[TIMING] macros:HP_AIO (first)"), 1, "and it is the page's first draw")
    KCM.Options.SetMacroTab("MP_AIO")
    H.RefreshAllPanels()
    H.RefreshAllPanels()
    t.eq(count(lines, "[TIMING] macros:MP_AIO"), 1, "a tab change writes one")
    KCM.Options.SetMacroTab("HP_AIO")
    H.RefreshAllPanels()
    t.eq(count(lines, "[TIMING] macros:HP_AIO"), 2, "and so does going back to a tab already seen")
    KCM.State.debug = false
    local before = #lines
    KCM.Options.SetMacroTab("MP_AIO")
    H.RefreshAllPanels()
    t.eq(#lines, before, "and logging off writes none")
end)

-- DC-14. red under: one change gate shared by every repeating reason.
test("bag updates and item-info events taking turns are one [Calc] line each", function(t)
    local KCM, mock = h.loader.loadConsole(), h.loader.mock
    KCM.Pipeline.Recompute("setup")
    local lines = record(KCM)
    for _ = 1, 100 do
        KCM.Pipeline.Recompute("bag_update_delayed")
        KCM.Pipeline.Recompute("item_info_received")
    end
    t.eq(count(lines, "[Calc] reason="), 2, "two lines for two hundred passes that wrote nothing")
    KCM.Pipeline.Recompute("spec_changed")
    KCM.Pipeline.Recompute("bag_update_delayed")
    t.eq(count(lines, "[Calc] reason=bag_update_delayed"), 2, "an edge re-arms each reason's line")
    mock.setCombat(true)
    for _ = 1, 10 do
        KCM.Pipeline.Recompute("bag_update_delayed")
        KCM.Pipeline.Recompute("item_info_received")
    end
    mock.setCombat(false)
    t.eq(count(lines, "[Calc] deferred to regen"), 2, "and the combat hold the same")
end)

-- DC-15: a color row's picker over timers the case runs itself. Answers the widget's drag callback,
-- `tick()`, which fires what is armed, and the armed handles.
local COLOR_PATH = "macroBar.barBackdropColor"
local function colorDrag(KCM)
    local armed, realNew = {}, _G.C_Timer.NewTimer
    _G.C_Timer.NewTimer = function(_, fn)
        local handle = { fn = fn }
        handle.Cancel = function(self) self.dead = true end
        armed[#armed + 1] = handle
        return handle
    end
    local AceGUI = LibStub("AceGUI-3.0")
    local cbs, realCreate = {}, AceGUI.Create
    AceGUI.Create = function(self, wtype, ...)
        local w = realCreate(self, wtype, ...)
        if wtype == "ColorPicker" then w.SetCallback = function(_, name, fn) cbs[name] = fn end end
        return w
    end
    local H = KCM.Settings.Helpers
    local ctx = { refreshers = {}, panel = CreateFrame("Frame") }
    H.instance.RenderField(ctx, H.FindSchema(COLOR_PATH), AceGUI:Create("SimpleGroup"), 1)
    AceGUI.Create = realCreate
    local d = { armed = function()
        local n = 0
        for _, handle in ipairs(armed) do if not handle.dead then n = n + 1 end end
        return n
    end }
    function d.drag(r) cbs.OnValueChanged(nil, nil, r, 0.5, 0.5, 1) end
    function d.tick()
        local now = armed
        armed = {}
        for _, handle in ipairs(now) do if not handle.dead then handle.fn() end end
    end
    function d.restore() _G.C_Timer.NewTimer = realNew end
    return d
end

-- red under: no scheduleTimer in settings/OptionsSetup.lua's descriptor.
test("a color drag saves at most once per 50 ms, and ends on the last color", function(t)
    local KCM = h.loader.loadFullAddon()
    local d = colorDrag(KCM)
    local lines = record(KCM)
    -- One second at sixty steps: the 50 ms timer comes due every third step.
    for i = 1, 60 do
        d.drag(i / 60)
        if i % 3 == 0 then d.tick() end
    end
    d.tick()
    d.restore()
    local writes = count(lines, "[Set] " .. COLOR_PATH)
    t.truthy(writes >= 1 and writes <= 21, "sixty steps, " .. writes .. " writes")
    t.eq(KCM.Settings.Helpers.Get(COLOR_PATH)[1], 1, "the last color is stored")
end)

-- red under: scheduleTimer with no cancel hook (the row's own flag then stays set, and no later drag
-- saves), or CancelTimers running a hook inside its walk.
test("a stand-down in the middle of a color drag stores it, and the next drag still saves", function(t)
    local KCM = h.loader.loadFullAddon()
    KCM:OnEnable()
    local d = colorDrag(KCM)
    d.drag(0.25)
    KCM.OnEnabledChanged(false)
    t.eq(KCM.Settings.Helpers.Get(COLOR_PATH)[1], 0.25, "the drag's last color is stored")
    t.eq(d.armed(), 0, "and no timer is left armed")
    KCM.OnEnabledChanged(true)
    d.drag(0.75)
    d.tick()
    d.restore()
    t.eq(KCM.Settings.Helpers.Get(COLOR_PATH)[1], 0.75, "the next drag saves")
end)
