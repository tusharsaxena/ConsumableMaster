-- tests/test_events.lua — the client-event layer in core/ConsumableMaster.lua.
--
-- Every handler is a thin router: it must do its own small piece of work and
-- then hand off through Pipeline.RequestRecompute / the bus, never touch a
-- protected macro API itself. These cases pin the routing — which event causes
-- a recompute, which deliberately does NOT (the GET_ITEM_INFO_RECEIVED burst
-- guard), what reason each pass carries, and the OnEnable registration table.

local h = _G.KCM_TEST
local test = h.test

-- Load the pure layer and replace the pipeline's terminal entry point with a
-- recorder, so a handler's routing is observable without running a real
-- recompute. Returns KCM, the mock, and the list of recompute reasons seen.
local function loadRouted()
    local KCM  = h.loader.loadPure()
    local mock = h.loader.mock
    local reasons = {}
    KCM.Pipeline.RequestRecompute = function(reason) reasons[#reasons + 1] = reason end
    return KCM, mock, reasons
end

-- Own a classifiable bag item that no seed ships, so discovery has work to do.
local function ownFood(mock, id)
    mock.setItem(id, { subType = "Food & Drink", tt = { healValue = 500 } })
    mock.setBag(id, 1)
end

-- ---------------------------------------------------------------------------
-- Registration
-- ---------------------------------------------------------------------------

test("OnEnable registers every client event the addon reacts to", function(t)
    local KCM = h.loader.loadPure()
    local registered = {}
    KCM.RegisterEvent = function(_, event, handler) registered[event] = handler end
    KCM:OnEnable()

    local expected = {
        PLAYER_ENTERING_WORLD         = "OnPlayerEnteringWorld",
        BAG_UPDATE_DELAYED            = "OnBagUpdateDelayed",
        PLAYER_SPECIALIZATION_CHANGED = "OnSpecChanged",
        PLAYER_REGEN_ENABLED          = "OnRegenEnabled",
        PLAYER_REGEN_DISABLED         = "OnRegenDisabled",
        GET_ITEM_INFO_RECEIVED        = "OnItemInfoReceived",
        LEARNED_SPELL_IN_SKILL_LINE   = "OnLearnedSpell",
        PLAYER_EQUIPMENT_CHANGED      = "OnEquipmentChanged",
        ADDON_RESTRICTION_STATE_CHANGED = "OnRestrictionChanged",
    }
    for event, handler in pairs(expected) do
        t.eq(registered[event], handler, event .. " is wired to " .. handler)
    end
end)

test("OnEnable registers no event without a matching handler method", function(t)
    local KCM = h.loader.loadPure()
    local registered = {}
    KCM.RegisterEvent = function(_, event, handler) registered[event] = handler end
    KCM:OnEnable()
    for event, handler in pairs(registered) do
        t.eq(type(KCM[handler]), "function",
            event .. " names a real method (a typo here fails silently in game)")
    end
end)

-- ---------------------------------------------------------------------------
-- One retired name costs only itself (events-frames-taint-§1)
-- ---------------------------------------------------------------------------
--
-- red under: bare self:RegisterEvent in OnEnable. The client raises on an
-- unknown name, and a bare call raises out of OnEnable at the sixth line, so the
-- three events after it never register and the addon is deaf to its cooldowns.

local RETIRED = "LEARNED_SPELL_IN_SKILL_LINE"

-- The event names registered on KCM, as a set, off the kit's registration record.
local function registeredOn(mock, target)
    local set = {}
    for _, r in ipairs(mock.base.__registrations()) do
        if r.kind == "event" and r.target == target then set[r.event] = true end
    end
    return set
end

-- Load, retire one name, optionally take C_EventUtils away (an older client),
-- and enable. Answers KCM, the mock and whether OnEnable raised.
local function enableWithRetired(dropEventUtils, degraded)
    local KCM  = degraded and h.loader.loadPureDegraded() or h.loader.loadPure()
    local mock = h.loader.mock
    mock.base.__badEvents = { [RETIRED] = true }
    if dropEventUtils then _G.C_EventUtils = nil end
    local ok, err = pcall(KCM.OnEnable, KCM)
    return KCM, mock, ok, err
end

local function assertOthersBound(t, KCM, mock, ok, err, label)
    t.truthy(ok, label .. ": OnEnable raised nothing (" .. tostring(err) .. ")")
    local bound = registeredOn(mock, KCM)
    for _, pair in ipairs(KCM.ClientEvents()) do
        if pair[1] ~= RETIRED then
            t.truthy(bound[pair[1]], label .. ": " .. pair[1] .. " is still registered")
        end
    end
    t.eqList(KCM.RejectedEvents or {}, { RETIRED }, label .. ": the retired name is recorded once")
end

test("a retired event name leaves every other one bound", function(t)
    local KCM, mock, ok, err = enableWithRetired(false)
    t.eq(#(KCM.EVENTS or {}), 19, "KCM.EVENTS holds the nineteen pairs")
    t.eq(#KCM.ClientEvents(), KCM.SEED_CLIENT == "retail" and 16 or 18,
        "Retail registers sixteen; WoW Forever swaps the Retail-only talent event for its three tree events")
    assertOthersBound(t, KCM, mock, ok, err, "IsEventValid present")
    t.falsy(registeredOn(mock, KCM)[RETIRED], "the retired name is not registered")
end)

test("a retired event name leaves every other one bound on a client with no C_EventUtils", function(t)
    local KCM, mock, ok, err = enableWithRetired(true)
    assertOthersBound(t, KCM, mock, ok, err, "C_EventUtils nil")
end)

test("IsEventValid answering false rejects without calling RegisterEvent", function(t)
    local KCM  = h.loader.loadPure()
    local mock = h.loader.mock
    mock.base.__badEvents = { [RETIRED] = true }
    local asked = {}
    local real = KCM.RegisterEvent
    KCM.RegisterEvent = function(self, event, ...)
        asked[event] = true
        return real(self, event, ...)
    end
    pcall(KCM.OnEnable, KCM)
    t.falsy(asked[RETIRED], "RegisterEvent is never called for the refused name")
    t.truthy(asked.BAG_UPDATE_COOLDOWN, "and the last name in the list still is")
    t.eqList(KCM.RejectedEvents or {}, { RETIRED }, "the refusal is recorded")
end)

test("a stand-down and stand-up does not record a rejected name twice", function(t)
    local KCM, mock = enableWithRetired(false)
    KCM:UnregisterAllEvents()
    pcall(KCM.OnEnable, KCM)
    t.eqList(KCM.RejectedEvents or {}, { RETIRED }, "still one entry after the second OnEnable")
    t.truthy(registeredOn(mock, KCM).BAG_UPDATE_COOLDOWN, "and the rest came back")
end)

test("the degraded Core stub's SafeRegisterEvent records a raising name", function(t)
    local KCM = h.loader.loadPureDegraded()
    t.eq(type(KCM.SafeRegisterEvent), "function", "the stub publishes SafeRegisterEvent")
    if type(KCM.SafeRegisterEvent) ~= "function" then return end
    local rejected = {}
    local target = { RegisterEvent = function(_, event) error("unknown event " .. event) end }
    t.eq(KCM.SafeRegisterEvent(target, "NOPE", nil, rejected), false, "a raise answers false")
    KCM.SafeRegisterEvent(target, "NOPE", nil, rejected)
    t.eqList(rejected, { "NOPE" }, "appended once, not per call")
    local fine = { RegisterEvent = function() end }
    t.eq(KCM.SafeRegisterEvent(fine, "OK", nil, rejected), true, "a clean call answers true")

    -- And OnEnable on the degraded load: the pcall rung alone keeps the block up.
    local K2, mock, ok, err = enableWithRetired(true, true)
    assertOthersBound(t, K2, mock, ok, err, "degraded")
end)

test("/cm dump events lists every event and names the rejected one", function(t)
    local KCM  = h.loader.loadFullAddon()
    local mock = h.loader.mock
    mock.base.__badEvents = { [RETIRED] = true }
    pcall(KCM.OnEnable, KCM)
    -- A report (the owner's ruling of 2026-11-08): the body is in the console.
    local D = KCM.DebugLog.instance
    local from = #D.buffer
    KCM:OnSlashCommand("dump events")
    local lines = {}
    for i = from + 1, #D.buffer do lines[#lines + 1] = D.buffer[i] end
    local text = table.concat(lines, "\n")
    for _, pair in ipairs(KCM.ClientEvents()) do
        t.truthy(text:find(pair[1], 1, true), pair[1] .. " is listed")
    end
    t.truthy(text:find(RETIRED .. "  rejected", 1, true), "the retired name reads rejected")
    t.truthy(text:find("BAG_UPDATE_COOLDOWN  registered", 1, true), "a live one reads registered")
end)

-- The rogue's UNIT_AURA unit-filter row: absent when not wanted, else registered / not
-- registered by whether the filter frame is live, and off while the addon stands down.
-- red under: the aura row dropped, or its state read without the stand-down or the live check.
test("/cm dump events adds the UNIT_AURA@player row only when wanted, with its own state", function(t)
    local KCM = h.loader.loadFullAddon()
    pcall(KCM.OnEnable, KCM)
    local D = KCM.DebugLog.instance
    local function dump()
        local from = #D.buffer
        KCM:OnSlashCommand("dump events")
        local lines = {}
        for i = from + 1, #D.buffer do lines[#lines + 1] = D.buffer[i] end
        return table.concat(lines, "\n")
    end
    local wanted, live, down = false, false, false
    KCM.AuraFilterWanted = function() return wanted end
    KCM.AuraFilterLive = function() return live end
    KCM.IsStoodDown = function() return down end
    t.falsy(dump():find("UNIT_AURA@player", 1, true), "not wanted: no aura row")
    wanted = true
    t.truthy(dump():find("UNIT_AURA@player  not registered  -> OnUnitAura (unit filter)", 1, true),
        "wanted but not live: not registered")
    live = true
    t.truthy(dump():find("UNIT_AURA@player  registered  -> OnUnitAura (unit filter)", 1, true),
        "wanted and live: registered")
    down = true
    local text = dump()
    t.truthy(text:find("UNIT_AURA@player  off (addon disabled)", 1, true), "stood down: off")
    t.truthy(text:find("BAG_UPDATE_COOLDOWN  off (addon disabled)", 1, true),
        "and the client events read off with it")
end)

-- ---------------------------------------------------------------------------
-- Login / bag / spec
-- ---------------------------------------------------------------------------

test("PLAYER_ENTERING_WORLD discovers, sweeps, then recomputes in that order", function(t)
    local KCM, mock, reasons = loadRouted()
    -- The handler calls the file-local discovery pass directly, so observe it
    -- at its own seam: the discovery pass is what marks an item discovered.
    local order = {}
    local realMark = KCM.Selector.MarkDiscovered
    KCM.Selector.MarkDiscovered = function(...)
        if order[#order] ~= "discover" then order[#order + 1] = "discover" end
        return realMark(...)
    end
    KCM.Selector.SweepStaleDiscovered = function() order[#order + 1] = "sweep" end
    KCM.Pipeline.RequestRecompute = function(r) order[#order + 1] = "recompute"; reasons[#reasons + 1] = r end

    ownFood(mock, 910001)
    KCM:OnPlayerEnteringWorld()

    t.eqList(order, { "discover", "sweep", "recompute" },
        "the sweep sees freshly-bumped timestamps and the recompute sees the cleaned set")
    t.eqList(reasons, { "player_entering_world" }, "one pass, tagged with the login reason")
end)

test("PLAYER_ENTERING_WORLD picks up a bag item that no seed ships", function(t)
    local KCM, mock = loadRouted()
    ownFood(mock, 910002)
    KCM:OnPlayerEnteringWorld()
    local found = false
    for _, id in ipairs(KCM.Selector.GetEffectivePriority("FOOD")) do
        if id == 910002 then found = true end
    end
    t.truthy(found, "the login discovery pass added it to the FOOD candidates")
end)

test("BAG_UPDATE_DELAYED rediscovers and recomputes with the bag reason", function(t)
    local KCM, mock, reasons = loadRouted()
    ownFood(mock, 910003)
    KCM:OnBagUpdateDelayed()
    t.eqList(reasons, { "bag_update_delayed" }, "one recompute request, tagged as a bag update")
    local found = false
    for _, id in ipairs(KCM.Selector.GetEffectivePriority("FOOD")) do
        if id == 910003 then found = true end
    end
    t.truthy(found, "the newly-looted item is discovered on the same pass")
end)

test("PLAYER_SPECIALIZATION_CHANGED recomputes and tells the panel to retrack", function(t)
    local KCM, _, reasons = loadRouted()
    local specChanges = 0
    local target = KCM.NewBusTarget()
    target:RegisterMessage(KCM.MSG.SPEC_CHANGED, function() specChanges = specChanges + 1 end)

    KCM:OnSpecChanged()

    t.eqList(reasons, { "spec_changed" }, "picks are re-evaluated against the new spec")
    t.eq(specChanges, 1,
        "the Stat Priority page retracks via its own SPEC_CHANGED receiver (architecture-§4)")
end)

-- PLAYER_SPECIALIZATION_CHANGED carries a unit and fires for group members too;
-- only the player's own respec changes a pick.
--
-- red under: OnSpecChanged(event) with no unit filter (party1 recomputes and
-- sends SPEC_CHANGED like the player's own respec).
test("PLAYER_SPECIALIZATION_CHANGED ignores a groupmate's respec", function(t)
    local KCM, _, reasons = loadRouted()
    local specChanges = 0
    local target = KCM.NewBusTarget()
    target:RegisterMessage(KCM.MSG.SPEC_CHANGED, function() specChanges = specChanges + 1 end)

    KCM:OnSpecChanged("PLAYER_SPECIALIZATION_CHANGED", "party1")
    t.eqList(reasons, {}, "a groupmate's respec costs no recompute")
    t.eq(specChanges, 0, "and does not retrack the Stat Priority page")

    KCM:OnSpecChanged("PLAYER_SPECIALIZATION_CHANGED", "player")
    t.eqList(reasons, { "spec_changed" }, "the player's own respec recomputes once")
    t.eq(specChanges, 1, "and sends one SPEC_CHANGED")

    KCM:OnSpecChanged("PLAYER_SPECIALIZATION_CHANGED", nil)
    t.eqList(reasons, { "spec_changed", "spec_changed" }, "a nil unit passes the filter")
    t.eq(specChanges, 2, "and sends its SPEC_CHANGED too")
end)

test("LEARNED_SPELL_IN_SKILL_LINE recomputes so a late-known spell can be picked", function(t)
    local KCM, _, reasons = loadRouted()
    KCM:OnLearnedSpell()
    t.eqList(reasons, { "learned_spell" }, "closes the window where the spell book had not hydrated")
end)

-- ---------------------------------------------------------------------------
-- Equipment
-- ---------------------------------------------------------------------------

test("PLAYER_EQUIPMENT_CHANGED recomputes for a main-hand or off-hand swap", function(t)
    local KCM, _, reasons = loadRouted()
    KCM:OnEquipmentChanged("PLAYER_EQUIPMENT_CHANGED", 16)
    KCM:OnEquipmentChanged("PLAYER_EQUIPMENT_CHANGED", 17)
    t.eqList(reasons, { "equip", "equip" }, "both weapon slots drive the per-hand enchant pick")
end)

test("PLAYER_EQUIPMENT_CHANGED ignores every non-weapon slot", function(t)
    local KCM, _, reasons = loadRouted()
    for _, slot in ipairs({ 1, 5, 15, 18, nil }) do
        KCM:OnEquipmentChanged("PLAYER_EQUIPMENT_CHANGED", slot)
    end
    t.eq(#reasons, 0, "swapping a helm cannot change a weapon enchant, so nothing runs")
end)

-- ---------------------------------------------------------------------------
-- Combat regen
-- ---------------------------------------------------------------------------

test("PLAYER_REGEN_ENABLED flushes the macro writes deferred during combat", function(t)
    local KCM = h.loader.loadPure()
    local flushes = 0
    KCM.MacroManager.FlushPending = function() flushes = flushes + 1; return 2 end
    KCM:OnRegenEnabled()
    t.eq(flushes, 1, "the queue is drained exactly once on leaving combat")
end)

test("a non-combat restriction lifting marks every macro stale and recomputes", function(t)
    local KCM, _, reasons = loadRouted()
    local marks = 0
    KCM.MacroManager.MarkAllStale = function() marks = marks + 1 end
    -- The client passes Enum.AddOnRestrictionState, a NUMBER: 0 inactive, 1 active, 2 activating
    -- (owner's in-game log, 2026-09-29: `type=2 active=0` at the key's end).
    KCM:OnRestrictionChanged("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
    t.eq(marks, 0, "a restriction starting rewrites nothing")
    KCM:OnRestrictionChanged("ADDON_RESTRICTION_STATE_CHANGED", 2, 2)
    t.eq(marks, 0, "nor one about to start")
    KCM:OnRestrictionChanged("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
    t.eq(marks, 0, "combat ending is PLAYER_REGEN_ENABLED's, not this handler's")
    -- red under: `if active then return`, where the lifted state 0 is truthy in Lua
    KCM:OnRestrictionChanged("ADDON_RESTRICTION_STATE_CHANGED", 2, 0)
    t.eq(marks, 1, "the key's restriction lifting marks the macros stale")
    t.eq(reasons[#reasons], "restriction_lifted", "and asks for one recompute")
end)

test("PLAYER_REGEN_ENABLED is safe before the macro layer has loaded", function(t)
    local KCM = h.loader.loadPure()
    local saved = KCM.MacroManager
    KCM.MacroManager = nil
    KCM:OnRegenEnabled()
    KCM.MacroManager = saved
    t.truthy(true, "an early regen event does not raise")
end)

-- ---------------------------------------------------------------------------
-- GET_ITEM_INFO_RECEIVED — the burst guard
-- ---------------------------------------------------------------------------

test("GET_ITEM_INFO_RECEIVED ignores a failed or id-less delivery", function(t)
    local KCM, _, reasons = loadRouted()
    KCM:OnItemInfoReceived("GET_ITEM_INFO_RECEIVED", 910010, false)
    KCM:OnItemInfoReceived("GET_ITEM_INFO_RECEIVED", nil, true)
    t.eq(#reasons, 0, "nothing is recomputed off data that never arrived")
end)

test("GET_ITEM_INFO_RECEIVED for a bag item invalidates its cached tooltip", function(t)
    local KCM, mock, _ = loadRouted()
    local invalidated = {}
    KCM.TooltipCache.Invalidate = function(id) invalidated[#invalidated + 1] = id end
    ownFood(mock, 910011)
    KCM:OnItemInfoReceived("GET_ITEM_INFO_RECEIVED", 910011, true)
    t.eqList(invalidated, { 910011 }, "the stale parse is dropped so the new data is read")
end)

test("GET_ITEM_INFO_RECEIVED for a bag item discovers it and recomputes", function(t)
    local KCM, mock, reasons = loadRouted()
    ownFood(mock, 910012)
    KCM:OnItemInfoReceived("GET_ITEM_INFO_RECEIVED", 910012, true)
    t.eqList(reasons, { "item_info_received" }, "a bag item can change a pick, so the pipeline runs")
    local found = false
    for _, id in ipairs(KCM.Selector.GetEffectivePriority("FOOD")) do
        if id == 910012 then found = true end
    end
    t.truthy(found, "the retry path classifies an item whose tooltip only just loaded")
end)

test("GET_ITEM_INFO_RECEIVED for a non-bag item refreshes the panel but never recomputes", function(t)
    local KCM, mock, reasons = loadRouted()
    local refreshes = 0
    local target = KCM.NewBusTarget()
    target:RegisterMessage(KCM.MSG.PANEL_REFRESH, function() refreshes = refreshes + 1 end)

    -- A priority-list row the player does NOT own — the shape of the ~150-item
    -- burst fired the first time the options panel opens.
    mock.setItem(910013, { subType = "Food & Drink", tt = { healValue = 500 } })
    KCM:OnItemInfoReceived("GET_ITEM_INFO_RECEIVED", 910013, true)

    t.eq(#reasons, 0, "macros only pick from bags, so a non-bag item cannot change one")
    t.eq(refreshes, 1, "the row still gets a debounced refresh to swap in the real name")
end)

test("GET_ITEM_INFO_RECEIVED never discovers an item the player does not own", function(t)
    local KCM, mock = loadRouted()
    mock.setItem(910014, { subType = "Food & Drink", tt = { healValue = 500 } })
    KCM:OnItemInfoReceived("GET_ITEM_INFO_RECEIVED", 910014, true)
    for _, id in ipairs(KCM.Selector.GetEffectivePriority("FOOD")) do
        t.ne(id, 910014, "an unowned item stays out of the discovered set")
    end
end)

-- ---------------------------------------------------------------------------
-- Recompute request plumbing
-- ---------------------------------------------------------------------------

test("RequestRecompute keeps the latest reason across a coalesced burst", function(t)
    local KCM = h.loader.loadPure()
    local scheduled = {}
    _G.C_Timer.After = function(_, fn) scheduled[#scheduled + 1] = fn end
    local seen
    KCM.Pipeline.Recompute = function(reason) seen = reason end

    KCM.Pipeline.RequestRecompute("bag_update_delayed")
    KCM.Pipeline.RequestRecompute("equip")
    scheduled[1]()
    t.eq(seen, "equip", "the burst reports the most recent trigger, not the first")
end)

test("RequestRecompute falls back to a placeholder reason when given none", function(t)
    local KCM = h.loader.loadPure()
    local scheduled = {}
    _G.C_Timer.After = function(_, fn) scheduled[#scheduled + 1] = fn end
    local seen
    KCM.Pipeline.Recompute = function(reason) seen = reason end

    KCM.Pipeline.RequestRecompute()
    scheduled[1]()
    t.eq(seen, "unknown", "debug lines always carry a reason field")
end)

test("RequestRecompute re-arms after its frame callback has fired", function(t)
    local KCM = h.loader.loadPure()
    local scheduled = {}
    _G.C_Timer.After = function(_, fn) scheduled[#scheduled + 1] = fn end
    local runs = 0
    KCM.Pipeline.Recompute = function() runs = runs + 1 end

    KCM.Pipeline.RequestRecompute("first")
    scheduled[1]()
    KCM.Pipeline.RequestRecompute("second")
    t.eq(#scheduled, 2, "a later event schedules a fresh frame callback")
    scheduled[2]()
    t.eq(runs, 2, "and runs the pipeline again")
end)

test("RequestRecompute's frame callback is inert if the request was already served", function(t)
    local KCM = h.loader.loadPure()
    local scheduled = {}
    _G.C_Timer.After = function(_, fn) scheduled[#scheduled + 1] = fn end
    local runs = 0
    KCM.Pipeline.Recompute = function() runs = runs + 1 end

    KCM.Pipeline.RequestRecompute("once")
    scheduled[1]()
    scheduled[1]()      -- a stale duplicate callback
    t.eq(runs, 1, "the pending flag stops a second run on the same request")
end)

-- ---------------------------------------------------------------------------
-- The [Event] trace (owner, 2026-09-29)
-- ---------------------------------------------------------------------------

-- Capture every KCM.Debug line under `tag`, formatted the way the sink formats
-- it (each argument stringified first). A pure load has no sink, so install one.
local function traceOf(KCM, tag)
    local lines = {}
    KCM.Debug = setmetatable({ IsOn = function() return true end }, { __call = function(_, t, fmt, ...)
        if t ~= tag then return end
        local n = select("#", ...)
        local args = { ... }
        for i = 1, n do args[i] = tostring(args[i]) end
        local count = #lines
        lines[count + 1] = fmt:format(unpack(args, 1, n))
    end })
    return lines
end

local function anyLine(lines, needle)
    for _, l in ipairs(lines) do
        if l:find(needle, 1, true) then return l end
    end
    return nil
end

test("the state-changing events each leave one [Event] line while logging is on", function(t)
    local KCM = loadRouted()
    KCM.State = KCM.State or {}
    KCM.State.debug = true
    KCM.MacroManager.MarkAllStale = function() end
    local lines = traceOf(KCM, "Event")
    KCM:OnRestrictionChanged("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
    KCM:OnRestrictionChanged("ADDON_RESTRICTION_STATE_CHANGED", 4, 0)
    KCM:OnPlayerEnteringWorld("PLAYER_ENTERING_WORLD", false, true)
    KCM:OnRegenEnabled("PLAYER_REGEN_ENABLED")
    KCM:OnSpecChanged("PLAYER_SPECIALIZATION_CHANGED")
    KCM:OnEquipmentChanged("PLAYER_EQUIPMENT_CHANGED", 16)
    -- red under: a handler with no trace line
    t.truthy(anyLine(lines, "type=1 active=1 rewrite=no"),
        "a restriction starting is traced, and says it rewrote nothing")
    t.truthy(anyLine(lines, "type=4 active=0 rewrite=yes"),
        "a restriction lifting is traced, and says it marked the macros")
    t.truthy(anyLine(lines, "login=false reload=true"), "world entry")
    t.truthy(anyLine(lines, "flushed="), "combat end, with the flush count")
    t.truthy(anyLine(lines, "PLAYER_SPECIALIZATION_CHANGED"), "spec change")
    t.truthy(anyLine(lines, "slot=16"), "a weapon swap")
end)

test("a non-weapon equipment change and a quiet session leave no [Event] line", function(t)
    local KCM = loadRouted()
    KCM.State = KCM.State or {}
    KCM.State.debug = true
    local lines = traceOf(KCM, "Event")
    KCM:OnEquipmentChanged("PLAYER_EQUIPMENT_CHANGED", 1)
    t.eq(#lines, 0, "only slots 16 and 17 change a pick")
    KCM.State.debug = false
    KCM:OnSpecChanged("PLAYER_SPECIALIZATION_CHANGED")
    KCM:OnRestrictionChanged("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
    t.eq(#lines, 0, "nothing is written while logging is off")
end)

-- ---------------------------------------------------------------------------
-- Nothing stacked on the world-entry or regen frame (performance-§13, the 2026-12-19 perf run)
-- ---------------------------------------------------------------------------

-- The client's timers wait for a later frame; the harness's run before the call returns. These
-- cases queue them, so "in the event's frame" and "a frame later" can be told apart.
local function queueFrames()
    local queue, real = {}, _G.C_Timer.NewTimer
    _G.C_Timer.NewTimer = function(_, fn)
        local handle = { Cancel = function(self) self.dead = true end }
        queue[#queue + 1] = { handle = handle, fn = fn }
        return handle
    end
    return function()                      -- run one frame; nil restores the harness's timers
        local now = queue
        queue = {}
        for _, e in ipairs(now) do if not e.handle.dead then e.fn() end end
        return #now
    end, function() _G.C_Timer.NewTimer = real end
end

-- red under: the bag scan and the macro bar build in PLAYER_ENTERING_WORLD's own frame, which every
-- loading screen stacks every addon's work in.
test("PLAYER_ENTERING_WORLD scans the bags and builds the bar a frame later, not in its own frame", function(t)
    local KCM = loadRouted()
    local scans, builds = 0, 0
    KCM.Selector.SweepStaleDiscovered = function() scans = scans + 1 end
    KCM.MacroBar = KCM.MacroBar or {}
    local realUpdate = KCM.MacroBar.Update
    KCM.MacroBar.Update = function() builds = builds + 1 end
    local frame, restore = queueFrames()
    KCM:OnPlayerEnteringWorld("PLAYER_ENTERING_WORLD", true, false)
    t.eq(scans, 0, "no bag sweep in the event's frame")
    t.eq(builds, 0, "no bar build in the event's frame")
    frame()
    restore()
    KCM.MacroBar.Update = realUpdate
    t.eq(scans, 1, "the sweep ran a frame later")
    t.eq(builds, 1, "and so did the bar")
end)

-- red under: the held macro writes and the held bar update replayed in PLAYER_REGEN_ENABLED's frame.
test("PLAYER_REGEN_ENABLED replays the fight's held work a frame later", function(t)
    local KCM = h.loader.loadPure()
    local flushes = 0
    KCM.MacroManager.FlushPending = function() flushes = flushes + 1; return 0 end
    local frame, restore = queueFrames()
    KCM:OnRegenEnabled("PLAYER_REGEN_ENABLED")
    t.eq(flushes, 0, "nothing flushed in the regen frame")
    frame()
    restore()
    t.eq(flushes, 1, "the held writes flushed a frame later")
end)
