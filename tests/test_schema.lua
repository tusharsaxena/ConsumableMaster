-- tests/test_schema.lua — settings/Panel.lua schema + Helpers.ValidateSchema.
local h = _G.KCM_TEST
local test = h.test

test("schema: Settings.Helpers and Settings.Schema tables exist", function(t)
    local KCM = h.loader.loadWithSchema()
    local Helpers = KCM.Settings and KCM.Settings.Helpers
    t.truthy(Helpers, "KCM.Settings.Helpers exists")
    t.truthy(KCM.Settings.Schema, "KCM.Settings.Schema exists")
end)

test("schema: ValidateSchema reports zero errors and at least one row", function(t)
    local KCM = h.loader.loadWithSchema()
    local Helpers = KCM.Settings.Helpers
    t.eq(Helpers.ValidateSchema(), 0, "ValidateSchema reports zero errors")
    t.truthy(#KCM.Settings.Schema >= 1, "schema has >= 1 row")
end)

test("schema: 'enabled' row exists and is a bool", function(t)
    local KCM = h.loader.loadWithSchema()
    local Helpers = KCM.Settings.Helpers
    local enabledDef = Helpers.FindSchema("enabled")
    t.truthy(enabledDef, "FindSchema('enabled') is non-nil")
    t.eq(enabledDef.type, "bool", "'enabled' row type is bool")
end)

test("schema: every row is findable by path and has a valid type", function(t)
    local KCM = h.loader.loadWithSchema()
    local Helpers = KCM.Settings.Helpers
    -- `order` and `map` are the whole-value rows (architecture-§5): a list over a
    -- fixed member set, and a keyed map, each validated and normalized at one path.
    local validTypes = { bool = true, number = true, string = true, color = true,
                         order = true, map = true }
    for _, row in ipairs(KCM.Settings.Schema) do
        t.truthy(Helpers.FindSchema(row.path), "FindSchema('" .. tostring(row.path) .. "') non-nil")
        t.truthy(validTypes[row.type], "row '" .. tostring(row.path) .. "' type '" .. tostring(row.type) .. "' is valid")
    end
end)

test("schema: Get('enabled') mirrors db.profile.enabled", function(t)
    local KCM = h.loader.loadWithSchema()
    local Helpers = KCM.Settings.Helpers
    t.truthy(KCM.db and KCM.db.profile, "db.profile exists")
    t.eq(Helpers.Get("enabled"), KCM.db.profile.enabled, "Get('enabled') mirrors db.profile.enabled")
end)

test("schema: Set round-trips a bool setting through Helpers", function(t)
    local KCM = h.loader.loadWithSchema()
    local Helpers = KCM.Settings.Helpers
    local orig = Helpers.Get("enabled")
    t.truthy(Helpers.Set("enabled", false), "Set('enabled', false) returns true")
    t.eq(Helpers.Get("enabled"), false, "Get('enabled') == false after Set")
    t.eq(KCM.db.profile.enabled, false, "db.profile.enabled == false after Set")

    t.truthy(Helpers.Set("enabled", true), "Set('enabled', true) returns true")
    t.eq(Helpers.Get("enabled"), true, "Get('enabled') == true after Set")

    -- Restore.
    Helpers.Set("enabled", orig)
end)

test("schema: unknown paths resolve to nil/false", function(t)
    local KCM = h.loader.loadWithSchema()
    local Helpers = KCM.Settings.Helpers
    t.falsy(Helpers.FindSchema("no_such_path"), "FindSchema on unknown path is nil")
    t.eq(Helpers.Get("does.not.exist"), nil, "Get on unresolvable path is nil")
    t.falsy(Helpers.Set("does.not.exist", 1), "Set on unresolvable path returns false")
end)

test("schema: [Set] logs exactly one line at the write seam, gated by debug", function(t)
    local KCM = h.loader.loadWithSchema()
    local Helpers = KCM.Settings.Helpers

    -- [Set] logging at the write seam (debug-logging-§10)
    if not KCM.State then assert(loadfile("core/State.lua"))("ConsumableMaster", KCM) end
    assert(loadfile("core/DebugLogSetup.lua"))("ConsumableMaster", KCM)
    assert(loadfile("core/Debug.lua"))("ConsumableMaster", KCM)

    -- The console's own buffer, not a stub on KCM.DebugLog.AddLine: the gated
    -- sink hands off to the library instance, which appends through its own
    -- Add and never touches the addon's forwarder.
    local D = KCM.DebugLog.instance

    local origEnabled = Helpers.Get("enabled")
    KCM.State.debug = true
    D:Clear()
    Helpers.Set("enabled", false)
    local setLines = 0
    for _, line in ipairs(D.buffer) do
        if line:find("[Set] ", 1, true) then setLines = setLines + 1 end
    end
    t.eq(setLines, 1, "exactly one [Set] line per settings write (no re-echo)")
    t.truthy(D:FindLine("[Set] enabled = false"), "[Set] line shows path = value")

    -- gated off: no [Set] line when debug is disabled
    KCM.State.debug = false
    D:Clear()
    Helpers.Set("enabled", true)
    t.eq(D:BufferSize(), 0, "no [Set] line captured when debug is off")

    Helpers.Set("enabled", origEnabled)
end)

-- ---------------------------------------------------------------------------
-- Path resolution
-- ---------------------------------------------------------------------------

-- The walk itself is LibKa0s-Schema-1.0's (lib.Read / lib.Write), pinned in that
-- repo's suite. What is pinned here is the seam's answer for this addon's store:
-- the profile, reached through the descriptor's resolveRoot.

test("schema: Get reads a nested path out of db.profile, row or not", function(t)
    local KCM = h.loader.loadWithSchema()
    local H = KCM.Settings.Helpers
    t.eq(H.Get("enabled"), KCM.db.profile.enabled, "a top-level path resolves against db.profile")
    t.eq(H.Get("categories.FOOD.added"), KCM.db.profile.categories.FOOD.added,
        "an interior node no row declares is still readable")
end)

test("schema: Get answers nil through a non-table, for an empty path, or with no DB", function(t)
    local KCM = h.loader.loadWithSchema()
    local H = KCM.Settings.Helpers
    t.eq(H.Get("enabled.deeper"), nil, "a scalar cannot be indexed further")
    t.eq(H.Get(""), nil, "empty path")
    t.eq(H.Get(nil), nil, "nil path")
    local saved = KCM.db
    KCM.db = nil
    local v = H.Get("enabled")
    local ok = H.Set("enabled", false)
    KCM.db = saved
    t.eq(v, nil, "no DB means nothing to read")
    t.eq(ok, false, "and a write has nowhere to land")
    t.eq(KCM.db.profile.enabled, true, "so nothing moved")
end)

test("schema: Set can write a nested path, not just a top-level one", function(t)
    local KCM = h.loader.loadFullAddon()
    local Helpers = KCM.Settings.Helpers
    t.truthy(Helpers.Set("categories.HP_AIO.orderInCombat", { "HS", "HP_POT" }), "write accepted")
    t.eq(KCM.db.profile.categories.HP_AIO.orderInCombat[1], "HS", "and landed in the nested table")
end)

test("schema: Set refuses a path no row declares, even one under a real table", function(t)
    local KCM = h.loader.loadWithSchema()
    t.falsy(KCM.Settings.Helpers.Set("categories.FOOD.pins", {}), "not a row, so not writable here")
end)

-- ---------------------------------------------------------------------------
-- Row validation
-- ---------------------------------------------------------------------------

test("schema: every row declares a panel that exists in the tab order", function(t)
    local KCM = h.loader.loadWithSchema()
    local known = {}
    for _, name in ipairs(KCM.Settings.order) do known[name] = true end
    for _, row in ipairs(KCM.Settings.Schema) do
        t.truthy(known[row.panel],
            "row '" .. row.path .. "' targets panel '" .. tostring(row.panel) .. "', which is a real tab")
    end
end)

test("schema: every row carries a label and a tooltip for the panel to render", function(t)
    local KCM = h.loader.loadWithSchema()
    for _, row in ipairs(KCM.Settings.Schema) do
        t.truthy(row.label and row.label ~= "", "row '" .. row.path .. "' has a label")
        -- `tooltip`, or `desc` for a row the library composes with its own words (the Window
        -- tab's fade rows, O.FadeRows): the library's renderer reads `row.tooltip or row.desc`.
        local tip = row.tooltip or row.desc
        t.truthy(tip and tip ~= "", "row '" .. row.path .. "' has a tooltip")
    end
end)

test("schema: every row's default matches the seeded profile value", function(t)
    local KCM = h.loader.loadWithSchema()
    local defaults = KCM.dbDefaults.profile
    for _, row in ipairs(KCM.Settings.Schema) do
        if row.default ~= nil and not row.path:find(".", 1, true) then
            t.eq(row.default, defaults[row.path],
                "row '" .. row.path .. "' default is sourced from dbDefaults, never a second literal")
        end
    end
end)

test("schema: ValidateSchema counts a row with a bad panel, section, and type", function(t)
    local KCM = h.loader.loadWithSchema()
    local Helpers = KCM.Settings.Helpers
    local schema = KCM.Settings.Schema
    schema[#schema + 1] = { path = "bogus", panel = "nope", section = "nope", type = "nope" }
    local errors = Helpers.ValidateSchema()
    schema[#schema] = nil
    t.eq(errors, 3, "one error each for panel, section, and type")
end)

test("schema: ValidateSchema flags a row with no path", function(t)
    local KCM = h.loader.loadWithSchema()
    local Helpers = KCM.Settings.Helpers
    local schema = KCM.Settings.Schema
    schema[#schema + 1] = { panel = "general", section = "general", type = "bool" }
    local errors = Helpers.ValidateSchema()
    schema[#schema] = nil
    t.eq(errors, 1, "the missing path is reported")
end)

-- ---------------------------------------------------------------------------
-- Value validation + the SetAndRefresh mutation seam
-- ---------------------------------------------------------------------------

test("schema: ValidateSchemaValue enforces each declared type", function(t)
    local KCM = h.loader.loadWithSchema()
    local V = KCM.Settings.Helpers.ValidateSchemaValue
    t.eq(V({ type = "bool" }, true), true, "a boolean passes for bool")
    t.eq(V({ type = "bool" }, "true"), nil, "a string does not")
    t.eq(V({ type = "number" }, 5), 5, "a number passes for number")
    t.eq(V({ type = "number" }, "5"), nil, "a numeric string does not")
    t.eq(V({ type = "string" }, "x"), "x", "a string passes for string")
    t.eq(V({ type = "string" }, 1), nil, "a number does not")
    t.truthy(V({ type = "color" }, { 1, 1, 1, 1 }), "a table passes for color")
    t.eq(V({ type = "color" }, "#fff"), nil, "a string does not")
end)

test("schema: ValidateSchemaValue passes a row with no recognized type straight through",
    function(t)
        local KCM = h.loader.loadWithSchema()
        local V = KCM.Settings.Helpers.ValidateSchemaValue
        -- The fall-through, and it is load-bearing: a row that declares no type
        -- (or one the validator does not cover) is not rejected, it is accepted
        -- unchanged. Rejecting instead would make SetAndRefresh refuse the row.
        t.eq(V({}, "anything"), "anything", "an absent type accepts the value as-is")
        t.eq(V({ type = "keybind" }, 7), 7, "so does a type with no validator")
    end)

test("schema: ValidateSchemaValue clamps a number to its declared range", function(t)
    local KCM = h.loader.loadWithSchema()
    local V = KCM.Settings.Helpers.ValidateSchemaValue
    local def = { type = "number", min = 1, max = 10 }
    t.eq(V(def, 0), 1, "below the floor clamps up")
    t.eq(V(def, 99), 10, "above the ceiling clamps down")
    t.eq(V(def, 5), 5, "in range passes through untouched")
end)

test("schema: SetAndRefresh writes the value and runs the row's apply", function(t)
    local KCM = h.loader.loadWithSchema()
    local Helpers = KCM.Settings.Helpers
    local def = Helpers.FindSchema("enabled")
    local seen
    local realApply = def.apply
    def.apply = function(v) seen = v end
    local ok = Helpers.SetAndRefresh("enabled", false)
    def.apply = realApply

    t.eq(ok, true, "the write succeeded")
    t.eq(KCM.db.profile.enabled, false, "the value landed in the profile")
    t.eq(seen, false, "and the row's side effect ran with the coerced value")
    Helpers.Set("enabled", true)
end)

test("schema: SetAndRefresh refuses a value of the wrong type", function(t)
    local KCM  = h.loader.loadWithSchema()
    local mock = h.loader.mock
    local Helpers = KCM.Settings.Helpers
    mock.output = {}
    local ok = Helpers.SetAndRefresh("enabled", "yes please")
    t.eq(ok, false, "the write is rejected")
    t.eq(KCM.db.profile.enabled, true, "the setting is untouched")
    t.truthy(#mock.output > 0, "and the user is told why")
end)

test("schema: SetAndRefresh refuses an explicit nil rather than deleting the key", function(t)
    -- The guard used to read `if coerced == nil and value ~= nil`, so a nil
    -- value skipped the report — every validator rejects nil, so `coerced` was
    -- nil too — and fell through to Helpers.Set(path, nil), which does not
    -- write nil but DELETES the key out of db.profile. The row then read back
    -- absent rather than as its default, and the seam returned true for it.
    --
    -- red under: restoring the `and value ~= nil` clause — the write returns
    -- true, db.profile.enabled becomes nil, and nothing is printed.
    local KCM  = h.loader.loadWithSchema()
    local mock = h.loader.mock
    local Helpers = KCM.Settings.Helpers
    Helpers.Set("enabled", true)
    mock.output = {}
    local ok = Helpers.SetAndRefresh("enabled", nil)
    t.eq(ok, false, "the write is rejected")
    t.eq(KCM.db.profile.enabled, true, "and the key still exists with its value")
    t.truthy(#mock.output > 0, "and the user is told why")
end)

test("schema: SetAndRefresh refuses a path that is not in the schema", function(t)
    local KCM = h.loader.loadWithSchema()
    t.eq(KCM.Settings.Helpers.SetAndRefresh("not.a.setting", true), false,
        "only declared rows are writable through the mutation seam")
end)

test("schema: the published Schema:Set is the same seam as SetAndRefresh", function(t)
    local KCM = h.loader.loadWithSchema()
    t.eq(KCM.Schema:Set("enabled", false), true, "architecture-§5 setter writes")
    t.eq(KCM.db.profile.enabled, false, "through the same validate-write-refresh path")
    t.eq(KCM.Schema:Set("enabled", 12345), false, "and inherits the same validation")
    KCM.Settings.Helpers.Set("enabled", true)
end)

-- ---------------------------------------------------------------------------
-- Value formatting (shared by /cm list, /cm get and /cm set). Defined in
-- core/SlashCommands.lua, so these cases need the full addon loaded.
-- ---------------------------------------------------------------------------

test("schema: FormatSchemaValue renders nil as 'nil'", function(t)
    local KCM = h.loader.loadFullAddon()
    t.eq(KCM.FormatSchemaValue({ type = "bool" }, nil), "nil", "an unset value renders explicitly")
end)

test("schema: FormatSchemaValue renders a color as a four-component table", function(t)
    local KCM = h.loader.loadFullAddon()
    t.eq(KCM.FormatSchemaValue({ type = "color" }, { 1, 0, 0.5, 1 }), "{1.00, 0.00, 0.50, 1.00}",
        "colors print at fixed precision so /cm get and /cm list agree")
end)

test("schema: FormatSchemaValue renders booleans and strings readably", function(t)
    local KCM = h.loader.loadFullAddon()
    t.eq(KCM.FormatSchemaValue({ type = "bool" }, true), "true", "boolean")
    t.eq(KCM.FormatSchemaValue({ type = "string" }, "hello"), "hello", "string")
end)

-- ---------------------------------------------------------------------------
-- Panel refresh plumbing
-- ---------------------------------------------------------------------------

-- Built through Helpers.CreatePanel and Helpers.SetRenderer rather than
-- hand-assembled and pushed onto KCM.Settings._panels. The registry is
-- LibKa0s-Options-1.0's now, and only its own factory puts a ctx in it — but
-- the honest reason to go through the factory is that these cases are about
-- the refresh CONTRACT, and a fabricated ctx could satisfy it while a real one
-- did not.
--
-- Visibility is the one thing the mock cannot express: its stub answers
-- IsShown with the frame itself, which is truthy. Overriding that one method
-- on a real panel is what makes "hidden" reachable.
local seq = 0
local function page(KCM, shown)
    seq = seq + 1
    local H = KCM.Settings.Helpers
    local ctx = H.CreatePanel("KCMRefreshPanel" .. seq, "R" .. seq, { panelKey = "r" .. seq })
    ctx.panel.IsShown = function() return shown and true or false end
    return ctx, H
end

test("schema: RefreshAllPanels flags an off-screen page dirty instead of rebuilding it", function(t)
    local KCM = h.loader.loadWithSchema()
    local rebuilt = 0
    local ctx, H = page(KCM, false)
    H.SetRenderer(ctx, function() rebuilt = rebuilt + 1 end)

    H.RefreshAllPanels()
    t.eq(rebuilt, 0, "an off-screen page is not rebuilt in place")
    t.truthy(ctx._dirty, "it is flagged so its next OnShow rebuilds it")
end)

test("schema: RefreshAllPanels rebuilds the page that is on screen", function(t)
    local KCM = h.loader.loadWithSchema()
    local rebuilt = 0
    local ctx, H = page(KCM, true)
    H.SetRenderer(ctx, function() rebuilt = rebuilt + 1 end)

    H.RefreshAllPanels()
    t.eq(rebuilt, 1, "the visible page is re-rendered")
    t.eq(ctx._dirty, false, "and is no longer dirty")
end)

test("schema: a render failure is reported instead of breaking the refresh loop", function(t)
    local KCM  = h.loader.loadWithSchema()
    local mock = h.loader.mock
    local healthy = 0
    local bad  = page(KCM, true)
    local good, H = page(KCM, true)
    H.SetRenderer(bad,  function() error("boom") end)
    H.SetRenderer(good, function() healthy = healthy + 1 end)

    mock.output = {}
    H.RefreshAllPanels()
    t.eq(healthy, 1, "one broken page does not stop the others from refreshing")
    local text = table.concat(mock.output, "\n")
    t.truthy(text:find("failed to render", 1, true), "and the failure is reported: " .. text)
end)

test("schema: RefreshScalars re-syncs widgets in place without a rebuild", function(t)
    local KCM = h.loader.loadWithSchema()
    local rebuilt, synced = 0, 0
    local ctx, H = page(KCM, true)
    H.SetRenderer(ctx, function() rebuilt = rebuilt + 1 end)
    ctx.refreshers[#ctx.refreshers + 1] = function() synced = synced + 1 end

    H.RefreshScalars()
    t.eq(synced, 1, "each registered widget updater ran")
    t.eq(rebuilt, 0, "and the page was not torn down and rebuilt")
end)

test("schema: RefreshScalars flags a hidden page dirty rather than syncing it", function(t)
    local KCM = h.loader.loadWithSchema()
    local synced = 0
    local ctx, H = page(KCM, false)
    H.SetRenderer(ctx, function() end)
    ctx.refreshers[#ctx.refreshers + 1] = function() synced = synced + 1 end

    H.RefreshScalars()
    t.eq(synced, 0, "an off-screen page is not re-synced")
    t.truthy(ctx._dirty, "the page rebuilds when the user next visits it")
end)

-- ---------------------------------------------------------------------------
-- SetManyAndRefresh — several rows as one act (issue #36)
-- ---------------------------------------------------------------------------
--
-- A page reset writes every row of the page. Through SetAndRefresh one at a time
-- that is one apply and one refresh per row; this is the same seam -- validate,
-- store, react, refresh -- taken once for the whole batch (the library's SetMany).

local function fakeRows(KCM)
    local schema = KCM.Settings.Schema
    local fired = {}
    local shared = function(v) fired[#fired + 1] = "shared:" .. tostring(v) end
    local rows = {
        { path = "scale", apply = shared },
        { path = "alpha", apply = shared },
        { path = "enabled", apply = function(v) fired[#fired + 1] = "own:" .. tostring(v) end },
    }
    local saved = {}
    for i, r in ipairs(rows) do
        local live = KCM.Settings.Helpers.FindSchema(r.path)
        saved[i] = { live = live, apply = live.apply }
        live.apply = r.apply
    end
    return fired, function() for _, s in ipairs(saved) do s.live.apply = s.apply end end, schema
end

test("schema: SetManyAndRefresh writes every row, each distinct apply once, one refresh", function(t)
    local KCM = h.loader.loadWithSchema()
    local H = KCM.Settings.Helpers
    local fired, restore = fakeRows(KCM)
    local scalars = 0
    H.RefreshScalars = function() scalars = scalars + 1 end

    local ok = H.SetManyAndRefresh({
        { path = "scale", value = 9 },
        { path = "alpha", value = 0.5 },
        { path = "enabled", value = false },
    })
    restore()
    t.eq(ok, true, "the batch landed")
    t.eq(KCM.db.profile.scale, 2, "each value is validated -- the number clamped")
    t.eq(KCM.db.profile.alpha, 0.5, "and written")
    t.eq(KCM.db.profile.enabled, false, "every one of them")
    t.eqList(fired, { "shared:2", "own:false" }, "a shared reactor runs once, each other one once")
    t.eq(scalars, 1, "and the page is re-synced once")
end)

test("schema: SetManyAndRefresh refuses the whole batch when one value is invalid", function(t)
    local KCM  = h.loader.loadWithSchema()
    local mock = h.loader.mock
    local H = KCM.Settings.Helpers
    local fired, restore = fakeRows(KCM)
    mock.output = {}
    local ok = H.SetManyAndRefresh({
        { path = "scale", value = 1.5 },
        { path = "enabled", value = "yes please" },
    })
    local unknown = H.SetManyAndRefresh({ { path = "not.a.setting", value = 1 } })
    restore()
    t.eq(ok, false, "an invalid value fails the batch")
    t.eq(KCM.db.profile.scale, 1.0, "and nothing in it was written")
    t.eq(#fired, 0, "no reactor ran")
    t.truthy(#mock.output > 0, "the user is told why")
    t.eq(unknown, false, "a path that is not a row is refused too")
end)

test("schema: SetManyAndRefresh takes one caller reactor and a structural refresh for a page reset",
    function(t)
        local KCM = h.loader.loadWithSchema()
        local H = KCM.Settings.Helpers
        local fired, restore = fakeRows(KCM)
        local applied, scalars, structural = 0, 0, 0
        H.RefreshScalars   = function() scalars = scalars + 1 end
        H.RefreshAllPanels = function() structural = structural + 1 end
        local ok = KCM.Schema:SetMany({
            { path = "scale", value = 1.25 },
            { path = "enabled", value = false },
        }, { onChange = function() applied = applied + 1 end, structural = true })
        restore()
        t.eq(ok, true, "the published setter takes a batch too")
        t.eq(applied, 1, "the caller's one apply pass stands in for the rows' reactors")
        t.eq(#fired, 0, "so theirs do not also run")
        t.eq(structural, 1, "a structural batch rebuilds the page once")
        t.eq(scalars, 0, "instead of re-syncing it in place")
    end)

-- ---------------------------------------------------------------------------
-- #35 — the list-shaped state is whole-value rows (architecture-§5)
-- ---------------------------------------------------------------------------
--
-- Stat priority, a composite's two sections and its flags, the bar's slot order
-- and per-slot visibility were each written outside the helper with no row. They
-- are rows now: a whole-value `order` or `map` the helper validates, normalizes
-- and writes at one path, or, for mouseover, an ordinary bool.

local function ser(v)
    if type(v) ~= "table" then return tostring(v) end
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local parts = {}
    for _, k in ipairs(keys) do parts[#parts + 1] = tostring(k) .. "=" .. ser(v[k]) end
    return "{" .. table.concat(parts, ",") .. "}"
end

local VALUE_ROWS = {
    { "statPriority",                       "map",   "statpriority" },
    { "categories.HP_AIO.enabled",          "map",   "macros"       },
    { "categories.HP_AIO.orderInCombat",    "order", "macros"       },
    { "categories.HP_AIO.orderOutOfCombat", "order", "macros"       },
    { "categories.MP_AIO.enabled",          "map",   "macros"       },
    { "categories.MP_AIO.orderInCombat",    "order", "macros"       },
    { "categories.MP_AIO.orderOutOfCombat", "order", "macros"       },
    { "categories.BATTLE_REZ.mouseover",    "bool",  "macros"       },
    -- Retail's poison lists (issue #47; settings/CategoryPoison.lua declares the running model's).
    { "categories.POISON.lethal",           "order", "macros"       },
    { "categories.POISON.nonLethal",        "order", "macros"       },
    { "categories.POISON.enabled",          "map",   "macros"       },
    { "macroBar.order",                     "order", "macrobar"     },
    { "macroBar.shown",                     "map",   "macrobar"     },
}

local function defaultAt(KCM, path)
    local v = KCM.dbDefaults.profile
    for seg in path:gmatch("[^.]+") do v = v and v[seg] end
    return v
end

h.retailTest("schema: stat priority, the composite sections, slot order and visibility, and mouseover are rows",
    function(t)
        local KCM = h.loader.loadFullAddon()
        local H = KCM.Settings.Helpers
        t.eq(H.ValidateSchema(), 0, "every row validates")
        for _, want in ipairs(VALUE_ROWS) do
            local def = H.FindSchema(want[1])
            t.truthy(def, want[1] .. " is a row")
            t.eq(def and def.type, want[2], want[1] .. " is a " .. want[2] .. " row")
            t.eq(def and def.panel, want[3], want[1] .. " belongs to the " .. want[3] .. " page")
            t.eq(ser(def and def.default), ser(defaultAt(KCM, want[1])),
                want[1] .. "'s default is the shipped one")
        end
        t.eq(#KCM.Settings.Schema, 111,
            "the 68 rows there were, plus these ten, plus the Minimap button row, plus the Skin tab's eight, "
            .. "plus the macro bar's three HUD style companions, plus its eight color and shadow ones, "
            .. "plus Retail's three poison rows, plus the Empty macro icon (IC-CM), "
            .. "plus the Window tab's three fade rows (FF-2) and Tool window scale (LibKa0s#167), "
            .. "plus the stack count's size, anchor point and two offsets and the empty button opacity (settings review 2026-12-30, "
            .. "D-1 and D-2)")
    end)

test("schema: an order row normalizes to its member set and never stores the caller's table", function(t)
    local KCM = h.loader.loadFullAddon()
    local H = KCM.Settings.Helpers
    local V = H.ValidateSchemaValue
    local def = H.FindSchema("macroBar.order")
    local given = { "DRINK", "BOGUS", "DRINK", "FOOD" }
    local out = V(def, given)
    t.eq(out and out[1], "DRINK", "the first named key leads")
    t.eq(out and out[2], "FOOD", "unknown keys and repeats are dropped")
    t.eq(out and #out, #KCM.Categories.LIST, "and every missing member is appended")
    t.falsy(out == given, "the stored list is a copy")
    t.eq(V(def, "FOOD"), nil, "a string is not a list")
    t.eqList(V(H.FindSchema("categories.HP_AIO.orderInCombat"), { "HP_POT" }), { "HP_POT", "HS" },
        "a composite section is normalized over its own sub-categories")
end)

test("schema: a flag map keeps its members' booleans, drops strangers and refuses anything else",
    function(t)
        local KCM = h.loader.loadFullAddon()
        local H = KCM.Settings.Helpers
        local V = H.ValidateSchemaValue
        local enabled = H.FindSchema("categories.HP_AIO.enabled")
        t.eq(ser(V(enabled, { HS = false, DRINK = true })), "{HS=false}", "DRINK is MP_AIO's, not HP_AIO's")
        t.eq(V(enabled, { HS = "no" }), nil, "a flag must be a real boolean")
        t.eq(V(enabled, true), nil, "and the value a table")
        t.eq(ser(V(H.FindSchema("macroBar.shown"), { FOOD = false, NOPE = true })), "{FOOD=false}",
            "the bar's visibility map is keyed by category")
    end)

h.retailTest("schema: statPriority keeps well-formed overrides and repairs their lists", function(t)
    local KCM = h.loader.loadFullAddon()
    local H = KCM.Settings.Helpers
    local def = H.FindSchema("statPriority")
    local out = H.ValidateSchemaValue(def, {
        ["7_263"] = { primary = "AGI", secondary = { "CRIT", "CRIT", "NOPE", "HASTE" } },
        ["8_262"] = { secondary = { "CRIT" } },   -- no primary: SpecHelper's reader ignores it too
        ["bogus"] = { primary = "INT" },          -- not a spec key
    })
    t.eq(ser(out), ser({ ["7_263"] = { primary = "AGI", secondary = { "CRIT", "HASTE" } } }),
        "one override kept, its list deduplicated and stripped of unknown stats")
    t.eq(H.ValidateSchemaValue(def, "AGI"), nil, "a string is not a map")
end)

-- Each whole-value row's field is written through the helper and nowhere else.
-- Checked against the source, the way the registry's single writer is.
--
-- red under: any file writing one of these fields directly again.
test("schema: no runtime file writes a whole-value row's field around the helper", function(t)
    local root = _G.KCM_TEST_ROOT or "."
    local PATTERNS = {
        "statPriority%s*=[^=]", "statPriority%[[^%]]+%]%s*=[^=]",
        "%.orderInCombat%s*=[^=]", "%.orderOutOfCombat%s*=[^=]",
        "%.enabled%[[^%]]+%]%s*=[^=]", "%.mouseover%s*=[^=]",
        "%.shown%s*=[^=]", "%.shown%[[^%]]+%]%s*=[^=]",
        -- The bar's slot order by the names its old writers used; a bare `.order`
        -- would also catch KCM.Settings.order, the page-order table.
        "cfg%.order%s*=[^=]", "[^%w_]c%.order%s*=[^=]", "macroBar%.order%s*=[^=]",
        "cfg%[f%]%s*=[^=]",
    }
    -- The load pass seeds and repairs before any reader runs (savedvariables-§1).
    local ALLOWED = { ["core/Database.lua"] = true }
    local offenders = {}
    for _, rel in ipairs(h.loader.tocFiles()) do
        if not ALLOWED[rel] and rel:match("^[cms][a-z]*/.+%.lua$") then
            local f = io.open(root .. "/" .. rel, "r")
            if f then
                local n = 0
                for line in f:lines() do
                    n = n + 1
                    local code = line:gsub("%-%-.*$", "")
                    for _, p in ipairs(PATTERNS) do
                        if code:find(p) then offenders[#offenders + 1] = rel .. ":" .. n end
                    end
                end
                f:close()
            end
        end
    end
    t.eq(#offenders, 0, "direct writes around the helper: " .. table.concat(offenders, ", "))
end)

-- ---------------------------------------------------------------------------
-- Item 020 (settings layout) -- the stored side does not move
-- ---------------------------------------------------------------------------
--
-- The layout pass may move, regroup and relabel rows; it may not change a stored
-- path, a default, a range, an enum's stored values or the SET of settings. This
-- pin was written from the schema as it stood BEFORE the pass (2026-10-24, CM-LY),
-- one line per row: path | type | default | min | max | step | stored enum values.
-- A label, tooltip, group, subgroup or startsLine edit leaves every line alone;
-- anything else turns this red.
local function guardValue(v)
    if type(v) ~= "table" then return tostring(v) end
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local parts = {}
    for _, k in ipairs(keys) do parts[#parts + 1] = tostring(k) .. "=" .. guardValue(v[k]) end
    return "{" .. table.concat(parts, ",") .. "}"
end

local function guardLine(row)
    local values = {}
    if type(row.values) == "table" then
        for _, e in ipairs(row.values) do
            values[#values + 1] = tostring(type(e) == "table" and e.value or e)
        end
    end
    return table.concat({
        tostring(row.path), tostring(row.type), guardValue(row.default),
        tostring(row.min), tostring(row.max), tostring(row.step),
        table.concat(values, ","),
    }, " | ")
end

local STORED_GUARD = {
    "alpha | number | 1 | 0 | 1 | 0.05 | ",
    "categories.BATTLE_REZ.mouseover | bool | true | nil | nil | nil | ",
    "categories.HP_AIO.enabled | map | {FOOD=true,HP_POT=true,HS=true} | nil | nil | nil | ",
    "categories.HP_AIO.orderInCombat | order | {1=HS,2=HP_POT} | nil | nil | nil | ",
    "categories.HP_AIO.orderOutOfCombat | order | {1=FOOD} | nil | nil | nil | ",
    "categories.MP_AIO.enabled | map | {DRINK=true,MP_POT=true} | nil | nil | nil | ",
    "categories.MP_AIO.orderInCombat | order | {1=MP_POT} | nil | nil | nil | ",
    "categories.MP_AIO.orderOutOfCombat | order | {1=DRINK} | nil | nil | nil | ",
    -- Retail's poison rows (issue #47).
    "categories.POISON.enabled | map | {} | nil | nil | nil | ",
    "categories.POISON.lethal | order | {1=DEADLY,2=AMPLIFYING,3=INSTANT,4=WOUND} | nil | nil | nil | ",
    "categories.POISON.nonLethal | order | {1=ATROPHIC,2=NUMBING,3=CRIPPLING} | nil | nil | nil | ",
    -- The Macros page's Empty macro icon (IC-CM): a row added after the layout pass, Retail's pot.
    "emptyMacroIcon | number | 7704166 | nil | nil | nil | ",
    "enabled | bool | true | nil | nil | nil | ",
    -- The Window tab's three fade rows (FF-2, options-ui-§24): new paths, added after the
    -- layout pass, at the library's defaults and range.
    "general.fade | bool | true | nil | nil | nil | ",
    "general.fadeIn | number | 0.2 | 0 | 1 | 0.05 | ",
    "general.fadeOut | number | 0.2 | 0 | 1 | 0.05 | ",
    "general.toolScale | number | 1 | 0.5 | 2 | 0.05 | ",
    "global.minimap.shown | bool | true | nil | nil | nil | ",
    "macroBar.alpha | number | 1 | 0.1 | 1 | 0.05 | ",
    "macroBar.barBackdrop | bool | true | nil | nil | nil | ",
    "macroBar.barBackdropColor | color | {1=0,2=0,3=0,4=0.5} | nil | nil | nil | ",
    "macroBar.barBorder | bool | true | nil | nil | nil | ",
    "macroBar.barBorderColor | color | {1=0.25,2=0.25,3=0.25,4=1} | nil | nil | nil | ",
    "macroBar.barBorderSize | number | 4 | 1 | 16 | 1 | ",
    "macroBar.barBorderStyle | string | None | nil | nil | nil | ",
    "macroBar.barBorderStyleFromSkin | bool | true | nil | nil | nil | ",
    "macroBar.buttonBackdrop | bool | true | nil | nil | nil | ",
    "macroBar.buttonBackdropColor | color | {1=0,2=0,3=0,4=0.6} | nil | nil | nil | ",
    "macroBar.buttonBorder | bool | true | nil | nil | nil | ",
    -- SF1-CM moved this default on purpose, white to the skin's dark icon edge (owner ruling).
    "macroBar.buttonBorderColor | color | {1=0,2=0,3=0,4=1} | nil | nil | nil | ",
    "macroBar.buttonBorderOffset | number | 2 | 0 | 16 | 1 | ",
    "macroBar.buttonBorderSize | number | 4 | 1 | 16 | 1 | ",
    "macroBar.buttonBorderStyle | string | Blizzard Tooltip | nil | nil | nil | ",
    "macroBar.buttonBorderStyleFromSkin | bool | true | nil | nil | nil | ",
    "macroBar.buttonLabel | bool | true | nil | nil | nil | ",
    "macroBar.buttonSize | number | 36 | 16 | 64 | 1 | ",
    "macroBar.combatMode | string | ALWAYS | nil | nil | nil | ALWAYS,HIDE_IN_COMBAT,ONLY_IN_COMBAT",
    -- The stack count's size and place (settings review 2026-12-30, D-1), on today's corner.
    "macroBar.countOffsetX | number | -2 | -20 | 20 | 1 | ",
    "macroBar.countOffsetY | number | 2 | -20 | 20 | 1 | ",
    "macroBar.countPoint | string | BOTTOM_RIGHT | nil | nil | nil | TOP_LEFT,TOP_CENTER,TOP_RIGHT,LEFT,CENTER,RIGHT,BOTTOM_LEFT,BOTTOM_CENTER,BOTTOM_RIGHT",
    "macroBar.countSize | number | 0 | 0 | 32 | 1 | ",
    -- The opacity of a button with nothing to use (the same review, D-2).
    "macroBar.emptyAlpha | number | 1 | 0.1 | 1 | 0.05 | ",
    "macroBar.enabled | bool | true | nil | nil | nil | ",
    "macroBar.fadeAlpha | number | 0.15 | 0 | 1 | 0.05 | ",
    "macroBar.fadeUnlessHover | bool | false | nil | nil | nil | ",
    "macroBar.flyout | bool | true | nil | nil | nil | ",
    "macroBar.flyoutArrowScale | number | 100 | 25 | 250 | 5 | ",
    "macroBar.flyoutAutoClose | number | 1 | 0 | 30 | 0.5 | ",
    "macroBar.flyoutBackdrop | bool | true | nil | nil | nil | ",
    "macroBar.flyoutBackdropColor | color | {1=0,2=0,3=0,4=0.85} | nil | nil | nil | ",
    "macroBar.flyoutGap | number | 4 | 0 | 20 | 1 | ",
    "macroBar.flyoutIndicatorScale | number | 33 | 5 | 50 | 1 | ",
    "macroBar.flyoutInvert | bool | false | nil | nil | nil | ",
    "macroBar.flyoutMax | number | 12 | 1 | 16 | 1 | ",
    "macroBar.flyoutPadding | number | 3 | 0 | 16 | 1 | ",
    "macroBar.flyoutPoint | string | TOP | nil | nil | nil | TOP,BOTTOM,LEFT,RIGHT",
    "macroBar.flyoutScale | number | 100 | 40 | 150 | 5 | ",
    "macroBar.flyoutShadeColor | color | {1=0,2=0,3=0,4=0.8} | nil | nil | nil | ",
    "macroBar.flyoutSpacing | number | 2 | 0 | 16 | 1 | ",
    "macroBar.growthH | string | RIGHT | nil | nil | nil | RIGHT,LEFT",
    "macroBar.growthV | string | DOWN | nil | nil | nil | DOWN,UP",
    -- min 8 since IR-R-ConsumableMaster: the slider shows the library's 0.08 icon crop floor (R11).
    "macroBar.iconZoom | number | 8 | 8 | 40 | 1 | ",
    "macroBar.labelColor | color | {1=1,2=0.82,3=0,4=1} | nil | nil | nil | ",
    -- From skin since LibKa0s v1.82.0 (compose minor 14, D-07).
    "macroBar.labelFlags | string | @skin | nil | nil | nil | ",
    "macroBar.labelFont | string | Ka0s Prototype | nil | nil | nil | ",
    "macroBar.labelFontFromSkin | bool | true | nil | nil | nil | ",
    "macroBar.labelOffsetX | number | 0 | -20 | 20 | 1 | ",
    "macroBar.labelOffsetY | number | 3 | -20 | 20 | 1 | ",
    "macroBar.labelPlacement | string | OUTSIDE | nil | nil | nil | INSIDE,OUTSIDE",
    "macroBar.labelPoint | string | BOTTOM_CENTER | nil | nil | nil | TOP_LEFT,TOP_CENTER,TOP_RIGHT,LEFT,CENTER,RIGHT,BOTTOM_LEFT,BOTTOM_CENTER,BOTTOM_RIGHT",
    "macroBar.labelScale | number | 25 | 10 | 50 | 1 | ",
    "macroBar.labelShadow | bool | false | nil | nil | nil | ",
    "macroBar.labelText | string | SHORT | nil | nil | nil | AUTO,FULL,SHORT",
    "macroBar.locked | bool | false | nil | nil | nil | ",
    "macroBar.order | order | {1=FOOD,10=STAT_FOOD,11=WPN_ENCH,12=POISON,13=AUG_RUNE,14=VANTUS,15=BLOODLUST,16=BATTLE_REZ,2=DRINK,3=HP_POT,4=MP_POT,5=HS,6=HP_AIO,7=MP_AIO,8=FLASK,9=CMBT_POT} | nil | nil | nil | ",
    "macroBar.orientation | string | HORIZONTAL | nil | nil | nil | HORIZONTAL,VERTICAL",
    "macroBar.padding | number | 4 | 0 | 24 | 1 | ",
    "macroBar.perRow | number | 16 | 1 | 16 | 1 | ",
    "macroBar.scale | number | 1 | 0.5 | 2 | 0.05 | ",
    "macroBar.showCount | bool | true | nil | nil | nil | ",
    "macroBar.showGCD | bool | false | nil | nil | nil | ",
    "macroBar.shown | map | {} | nil | nil | nil | ",
    "macroBar.spacing | number | 4 | 0 | 24 | 1 | ",
    "macroBar.tooltips | bool | true | nil | nil | nil | ",
    -- The color and shadow companions (FS-CM-FLIP, causes D2, D4 and D6), each on by default.
    "macroBar.barBackdropColorFromSkin | bool | true | nil | nil | nil | ",
    "macroBar.barBorderColorFromSkin | bool | true | nil | nil | nil | ",
    "macroBar.buttonBackdropColorFromSkin | bool | true | nil | nil | nil | ",
    "macroBar.buttonBorderColorFromSkin | bool | true | nil | nil | nil | ",
    "macroBar.labelColorFromSkin | bool | true | nil | nil | nil | ",
    "macroBar.labelShadowFromSkin | bool | true | nil | nil | nil | ",
    "macroBar.flyoutBackdropColorFromSkin | bool | true | nil | nil | nil | ",
    "macroBar.flyoutShadeColorFromSkin | bool | true | nil | nil | nil | ",
    "macroBar.useClassColorBarBackdrop | bool | false | nil | nil | nil | ",
    "macroBar.useClassColorBarBorder | bool | false | nil | nil | nil | ",
    "macroBar.useClassColorButtonBackdrop | bool | false | nil | nil | nil | ",
    "macroBar.useClassColorButtonBorder | bool | false | nil | nil | nil | ",
    "macroBar.useClassColorFlyoutBackdrop | bool | false | nil | nil | nil | ",
    "macroBar.useClassColorFlyoutShade | bool | false | nil | nil | nil | ",
    "macroBar.useClassColorLabel | bool | false | nil | nil | nil | ",
    "scale | number | 1 | 0.5 | 2 | 0.05 | ",
    -- The Skin tab's eight rows (skinning-§2/skinning-§3; CM-01 of the 2026-10-29 skinning rollout, and
    -- skin.outline at the LibKa0s v1.82.0 re-vendor, D-06, its default "hud" at v1.83.0).
    "skin.font | string |  | nil | nil | nil | ",
    "skin.ignoreFonts | bool | false | nil | nil | nil | ",
    "skin.ignorePanel | bool | true | nil | nil | nil | ",
    "skin.outline | string | hud | nil | nil | nil | all,hud,off",
    "skin.pickerSeen | bool | false | nil | nil | nil | ",
    "skin.skin | string | ka0s | nil | nil | nil | ka0s,obsidian,azeroth,glass,contrast,ember,wow,midnight,forever",
    "skin.source | string | ka0s | nil | nil | nil | ka0s,eui",
    "skin.texture | string |  | nil | nil | nil | ",
    "statPriority | map | {} | nil | nil | nil | ",
    "state.debugConsole | bool | false | nil | nil | nil | ",
    "visibility | string | always | nil | nil | nil | ",
}

h.retailTest("schema: the layout pass moved no stored path, default, range or enum value", function(t)
    local KCM = h.loader.loadFullAddon()
    local got = {}
    for _, row in ipairs(KCM.Settings.Schema) do got[#got + 1] = guardLine(row) end
    table.sort(got)
    local want = {}
    for _, l in ipairs(STORED_GUARD) do want[#want + 1] = l end
    table.sort(want)
    t.eqList(got, want, "every stored row as it stood before the layout pass")
end)
