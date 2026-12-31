-- Namespace.lua — private addon namespace bootstrap.
--
-- WoW passes the same private table as the second vararg to every file in this
-- addon. This bootstrap is loaded first so the AceAddon promotion in
-- ConsumableMaster (Core) and every module can rely on the
-- `local addonName, NS = ...` header with no global `_G.KCM` (architecture-§1).
--
-- The per-file transition alias `local KCM = NS` keeps the addon's ~1000
-- internal `KCM.*` references untouched during the migration; `KCM` is simply a
-- local handle on `NS`.

local addonName, NS = ...
NS.name = addonName

-- The version string lives HERE, in the bootstrap, rather than in
-- core/ConsumableMaster.lua where it used to sit. core/PerfSetup.lua reads it
-- at LOAD time for the perf record's `version` field, and performance-§1 puts
-- PerfSetup ahead of every file that takes `local Perf = NS.Perf` as a
-- load-time upvalue -- which includes core/ConsumableMaster.lua. The version
-- therefore has to be set before either of them, and the bootstrap is the only
-- file that runs earlier. (AbsorbTracker carries `NS.version` in its own
-- core/Namespace.lua for exactly this reason.)
NS.VERSION = "2.2.0"

-- ---------------------------------------------------------------------------
-- One-shot timers a stand-down can cancel (slash-commands-§7)
-- ---------------------------------------------------------------------------
--
-- Every one-shot this addon arms goes through KCM.After, never a bare C_Timer.After. After hands
-- back no handle, so an armed callback survived a stand-down whatever its body checked, and the
-- standard counts that as a survivor (the skin-notice retry could write db.global.skinNotice while
-- stood down). NewTimer hands back a handle; the live ones are kept here, and the stand-down
-- (core/LifecycleSetup.lua) cancels every one through KCM.CancelTimers. Here, in the bootstrap,
-- because the latch may be absent (a build without libs/LibKa0s/) and every caller still needs it.
local liveTimers = {}

--- Arm `fn` to run once after `delay` seconds; answers the handle, or nil when the client has no
--- timer API. The handle leaves the live set when it fires or is canceled. `onCancel`, when given,
--- runs if a stand-down cancels the timer, so the caller can clear the "already armed" flag its
--- coalescing reads and arm again once the addon is back up.
function NS.After(delay, fn, onCancel)
    local timer = _G.C_Timer
    if type(timer) ~= "table" or type(timer.NewTimer) ~= "function" then return nil end
    local handle, fired
    handle = timer.NewTimer(delay, function()
        fired = true
        if handle then liveTimers[handle] = nil end
        fn()
    end)
    -- A timer that ran inline (a harness that ignores the delay) is already done: never record it.
    if handle and not fired then liveTimers[handle] = onCancel or true end
    return handle
end

--- Cancel every live KCM.After timer. Answers how many were canceled. The cancel hooks run after the
--- walk, because one may arm a timer of its own.
function NS.CancelTimers()
    local n = 0
    local hooks = {}
    for handle, onCancel in pairs(liveTimers) do
        if handle.Cancel then handle:Cancel() end
        liveTimers[handle] = nil
        n = n + 1
        if type(onCancel) == "function" then hooks[#hooks + 1] = onCancel end
    end
    for _, hook in ipairs(hooks) do hook() end
    return n
end
