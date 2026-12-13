-- test_database.lua — SavedVariables migration runner (KCM.Database).

local h = _G.KCM_TEST
local test = h.test

test("Database.CURRENT_SCHEMA is the version the code understands", function(t)
    local KCM = h.loader.loadPure()
    t.eq(KCM.Database.CURRENT_SCHEMA, 8, "current schema is v8")
end)
-- savedvariables-§1: the migration target is the namespace's SCHEMA_VERSION, and it is the
-- highest step's target, not a number kept beside the steps (CM-11). D.CURRENT_SCHEMA stays
-- as an alias for the readers that name it.
-- red under: a step added to D.STEPS without moving KCM.SCHEMA_VERSION, or the reverse.
test("Database: KCM.SCHEMA_VERSION is published, and it is the highest step's target", function(t)
    local KCM = h.loader.loadPure()
    t.eq(KCM.SCHEMA_VERSION, 8, "the namespace publishes v8")
    t.eq(KCM.Database.CURRENT_SCHEMA, KCM.SCHEMA_VERSION, "CURRENT_SCHEMA is its alias")
    local steps = KCM.Database.STEPS
    t.eq(type(steps), "table", "the profile steps are a table")
    local top, last = 0, 0
    for i, step in ipairs(steps) do
        t.truthy(type(KCM.Database[step.fn]) == "function", "step " .. i .. " names a D function")
        t.truthy(step.to > last, "step " .. i .. " targets past the one before it")
        last = step.to
        if step.to > top then top = step.to end
    end
    t.eq(top, KCM.SCHEMA_VERSION, "the highest step targets SCHEMA_VERSION")
end)

-- red under: a step gated on anything but its own stamp, or the loop skipping one.
test("Database: a profile stamped 0 runs every profile step, in order, once", function(t)
    local KCM = h.loader.loadPure()
    local D = KCM.Database
    local ran, saved = {}, {}
    for _, step in ipairs(D.STEPS) do
        local name = step.fn
        saved[name] = D[name]
        D[name] = function() ran[#ran + 1] = name end
    end
    KCM.db = { global = { schemaVersion = 0 }, profile = { schemaVersion = 0 } }
    D.RunMigrations()
    local want = {}
    for _, step in ipairs(D.STEPS) do want[#want + 1] = step.fn end
    for name, fn in pairs(saved) do D[name] = fn end
    t.eqList(ran, want, "every step ran, in table order")
    t.eq(KCM.db.profile.schemaVersion, KCM.SCHEMA_VERSION, "and the profile is stamped current")
end)

test("Database.RunMigrations stamps a fresh account at the current schema", function(t)
    local KCM = h.loader.loadPure()
    KCM.db.global = {}                     -- fresh account: no schemaVersion yet
    KCM.Database.RunMigrations()
    t.eq(KCM.db.global.schemaVersion, KCM.Database.CURRENT_SCHEMA, "stamped to current schema")
end)

test("Database.RunMigrations is idempotent across repeated logins", function(t)
    local KCM = h.loader.loadPure()
    KCM.db.global = { schemaVersion = KCM.Database.CURRENT_SCHEMA }
    KCM.Database.RunMigrations()
    KCM.Database.RunMigrations()
    t.eq(KCM.db.global.schemaVersion, KCM.Database.CURRENT_SCHEMA,
        "still current after repeated runs")
end)

test("Database.RunMigrations is a safe no-op when the DB has no global scope", function(t)
    local KCM = h.loader.loadPure()
    KCM.db = { profile = {} }              -- no .global — must not error
    KCM.Database.RunMigrations()
    t.eq(KCM.db.global, nil, "no global fabricated, no crash")
end)

test("Database.RunMigrations seeds a missing schemaVersion instead of leaving it nil", function(t)
    local KCM = h.loader.loadPure()
    KCM.db.global.schemaVersion = nil
    KCM.Database.RunMigrations()
    t.eq(KCM.db.global.schemaVersion, KCM.Database.CURRENT_SCHEMA,
        "an account that predates the field is stamped, not left unversioned")
end)

test("Database.RunMigrations upgrades an older stored version to current", function(t)
    local KCM = h.loader.loadPure()
    KCM.db.global.schemaVersion = 0
    KCM.Database.RunMigrations()
    t.eq(KCM.db.global.schemaVersion, KCM.Database.CURRENT_SCHEMA, "stamped forward to current")
end)

test("Database.RunMigrations leaves unrelated global keys untouched", function(t)
    local KCM = h.loader.loadPure()
    KCM.db.global.somethingElse = "keep me"
    KCM.Database.RunMigrations()
    t.eq(KCM.db.global.somethingElse, "keep me", "migration only owns schemaVersion")
end)

-- WAS NAMED "never writes into the profile scope", which is not true and never
-- was: RunMigrations calls MigrateMacroBarV2(db.profile) and
-- MigrateLabelFlagsV3(db.profile), so the profile scope is precisely where a
-- migration writes. What the case measures is narrower and still worth pinning --
-- an unrelated stored setting survives a pass -- so it is named that, and the
-- assertion about the STAMP, which was a second subject wearing the same name,
-- is its own case below.
test("Database.RunMigrations leaves unrelated profile settings untouched", function(t)
    local KCM = h.loader.loadPure()
    KCM.db.profile.enabled = false
    KCM.Database.RunMigrations()
    t.eq(KCM.db.profile.enabled, false, "profile settings are not reset by a migration pass")
end)

-- The stamps on their own. There are two, one per scope, and the second is the
-- change this case was written expecting: savedvariables-§1 requires the
-- account-wide `schemaVersion` and says nothing forbidding a profile carrying a
-- version of its own, so the wording this case used to carry -- "never per
-- profile (savedvariables-§1)" -- read a prohibition into the standard and in
-- doing so pinned the defect the second-profile cases below measure. A profile
-- version appearing here is the profile-scoped gate arriving, not a regression.
--
-- red under: dropping either `... = D.CURRENT_SCHEMA` line at the foot of
-- RunMigrations. The two are independent; one stamp standing in for the other is
-- the shape the whole cluster exists to remove.
test("Database.RunMigrations stamps the schema in both scopes", function(t)
    local KCM = h.loader.loadPure()
    KCM.Database.RunMigrations()
    t.eq(KCM.db.global.schemaVersion, KCM.Database.CURRENT_SCHEMA,
        "the account-wide stamp the standard asks for lives in the global scope")
    t.eq(KCM.db.profile.schemaVersion, KCM.Database.CURRENT_SCHEMA,
        "and the profile carries its own, which is what gates the steps that write it")
end)

-- ---------------------------------------------------------------------------
-- Who owns the stamp (savedvariables-§1, as ruled at v2.65.0)
-- ---------------------------------------------------------------------------
--
-- The shipped default is 0, never a real version. AceDB's removeDefaults strips
-- a stored value equal to its default at logout, so a default equal to a version
-- the runner writes can erase that stamp; and AceDB backfills a declared default
-- onto a legacy account that stored none, so a default of a real version makes an
-- account from before the runner read as already walked. 0 has neither problem.
--
-- red under: `schemaVersion = 1` in defaults/Profile.lua -- "expected 0, got 1".
test("Database: defaults declare global.schemaVersion = 0", function(t)
    local KCM = h.loader.loadPure()
    t.eq(KCM.dbDefaults.global.schemaVersion, 0,
        "the pre-migration floor, not a version any step reaches")
end)

-- The runner advances a stamp only past a step that RETURNED. A raising step
-- leaves the profile stamp at the last completed version, so the next load
-- retries it, and the account stamp -- written only after the whole walk -- does
-- not move at all.
--
-- red under: stamping `p.schemaVersion = 3` ahead of the v3 step call, or moving
-- the account stamp above the profile walk.
test("Database: a raising profile step leaves the profile stamp at the last completed version and the account stamp unmoved", function(t)
    local KCM = h.loader.loadPure()
    local D = KCM.Database
    KCM.db.global = { schemaVersion = 1 }
    KCM.db.profile.schemaVersion = 1
    local real = D.MigrateLabelFlagsV3
    D.MigrateLabelFlagsV3 = function() error("v3 step failed") end
    local ok = pcall(D.RunMigrations)
    D.MigrateLabelFlagsV3 = real
    t.falsy(ok, "the raising step's error propagates out of the runner")
    t.eq(KCM.db.profile.schemaVersion, 2, "the v2 step returned, so the stamp sits at 2")
    t.eq(KCM.db.global.schemaVersion, 1, "the account stamp is unmoved")
end)

-- Returns the path of the first difference between two values, or nil.
local function firstDifference(a, b, path)
    path = path or "profile"
    if type(a) ~= "table" or type(b) ~= "table" then
        if a ~= b then return path end
        return nil
    end
    for k, v in pairs(a) do
        local d = firstDifference(v, b[k], path .. "." .. tostring(k))
        if d then return d end
    end
    for k in pairs(b) do
        if a[k] == nil then return path .. "." .. tostring(k) end
    end
    return nil
end

-- savedvariables-§1: every step is idempotent against a fresh default profile.
-- A profile created after the stamp advanced passes through every step, twice,
-- and comes out exactly as it went in.
--
-- red under: a v2 step that seeds anything the defaults do not already say, or a
-- v3 step that rewrites `labelFlags` with no retired boolean present.
test("Database: every step is idempotent against a fresh default profile", function(t)
    local KCM = h.loader.loadPure()
    local D = KCM.Database
    local function copy(v)
        if type(v) ~= "table" then return v end
        local out = {}
        for k, x in pairs(v) do out[k] = copy(x) end
        return out
    end
    local fresh = copy(KCM.dbDefaults.profile)
    for _ = 1, 2 do
        D.MigrateMacroBarV2(fresh)
        D.MigrateLabelFlagsV3(fresh)
    end
    t.eq(firstDifference(fresh, KCM.dbDefaults.profile), nil,
        "two passes of every step leave a fresh default profile unchanged")
end)

test("Database.RunMigrations is a safe no-op before the DB exists", function(t)
    local KCM = h.loader.loadPure()
    local saved = KCM.db
    KCM.db = nil
    KCM.Database.RunMigrations()
    t.truthy(true, "calling before AceDB:New does not raise")
    KCM.db = saved
end)

-- ---------------------------------------------------------------------------
-- v2 — macro bar introduction
-- ---------------------------------------------------------------------------

test("Database v2: a profile that predates the macro bar gets it on and unlocked", function(t)
    local KCM = h.loader.loadPure()
    -- Model the real upgrade shape: SavedVariables from a build with no macro
    -- bar at all, so the profile has no macroBar table.
    KCM.db.profile.macroBar = nil
    -- Both scopes, because both are old in the shape this models: an account
    -- that has never been walked, and a profile that predates the stamp
    -- entirely. The profile-scoped stamp is what gates the step.
    KCM.db.global = { schemaVersion = 1 }
    KCM.db.profile.schemaVersion = nil
    KCM.Database.RunMigrations()
    t.eq(KCM.db.profile.macroBar.enabled, true, "bar enabled")
    t.eq(KCM.db.profile.macroBar.locked, false, "bar unlocked so the drag handle shows")
    t.eq(KCM.db.global.schemaVersion, KCM.Database.CURRENT_SCHEMA,
        "stamped past the v2 step and on to the current version")
end)

test("Database v2: an off/locked bar from an earlier build of the feature is turned on", function(t)
    local KCM = h.loader.loadPure()
    KCM.db.profile.macroBar.enabled = false
    KCM.db.profile.macroBar.locked  = true
    KCM.db.global = { schemaVersion = 1 }
    KCM.db.profile.schemaVersion = nil
    KCM.Database.RunMigrations()
    t.eq(KCM.db.profile.macroBar.enabled, true, "forced on once")
    t.eq(KCM.db.profile.macroBar.locked, false, "forced unlocked once")
end)

test("Database v2: the step is one-shot — a later opt-out survives the next login", function(t)
    local KCM = h.loader.loadPure()
    KCM.db.global = { schemaVersion = 1 }
    KCM.db.profile.schemaVersion = nil
    KCM.Database.RunMigrations()          -- upgrade happens
    KCM.db.profile.macroBar.enabled = false   -- user then turns it off
    KCM.db.profile.macroBar.locked  = true
    KCM.Database.RunMigrations()          -- next login
    t.eq(KCM.db.profile.macroBar.enabled, false, "opt-out respected")
    t.eq(KCM.db.profile.macroBar.locked, true, "lock respected")
end)

test("Database v2: the migration leaves every other bar setting alone", function(t)
    local KCM = h.loader.loadPure()
    KCM.db.profile.macroBar.buttonSize = 52
    KCM.db.profile.macroBar.order = { "FOOD" }
    KCM.db.global = { schemaVersion = 1 }
    KCM.db.profile.schemaVersion = nil
    KCM.Database.RunMigrations()
    t.eq(KCM.db.profile.macroBar.buttonSize, 52, "geometry untouched")
    t.eqList(KCM.db.profile.macroBar.order, { "FOOD" }, "saved order untouched")
end)

test("Database v2: MigrateMacroBarV2 tolerates a nil profile", function(t)
    local KCM = h.loader.loadPure()
    t.falsy(KCM.Database.MigrateMacroBarV2(nil), "returns false rather than erroring")
end)

-- ---------------------------------------------------------------------------
-- v3 — the label outline boolean becomes a font-flags string
-- ---------------------------------------------------------------------------
--
-- A STORED VALUE CHANGED SHAPE (options-ui-§16's font block), so it takes a
-- migration rather than an edit to defaults/Profile.lua. Without the step the
-- panel meets a boolean where it expects one of five strings and the player
-- silently loses a setting they had already made.
--
-- red under: dropping the `if p.schemaVersion < 3` arm from RunMigrations, or
-- mapping `false` to "OUTLINE" (which is the shape the whole conversion exists
-- to get right).
--
-- THE SETUP IS THE SUBJECT HERE, so read it before the assertions. These cases
-- used to open with `labelFlags = nil`, and that hand-made state is why the step
-- could be inert for a year without a single case noticing: AceDB fills every
-- missing scalar from `dbDefaults` into the live profile table before any of this
-- addon's code sees it, so `labelFlags` is the shipped "OUTLINE" on a real
-- pre-v3 profile, not nil. What actually distinguishes such a profile is the
-- retired `labelOutline` boolean still sitting next to it. Nothing below clears
-- `labelFlags`; the fixture is left exactly as AceDB would hand it over.

-- Since v5 (LibKa0s v1.82.0, D-07) the shipped default is From skin ("@skin"), and the runner
-- walks a v2 profile through v5 too, which moves v3's "OUTLINE" (the old default) to From skin.
test("Database v3: an outlined label from an older profile reads back as outlined (From skin)", function(t)
    local KCM = h.loader.loadPure()
    t.eq(KCM.db.profile.macroBar.labelFlags, "@skin",
        "AceDB has already merged the shipped default in -- this is the real starting state")
    KCM.db.profile.macroBar.labelOutline = true
    KCM.db.global = { schemaVersion = 2 }
    KCM.db.profile.schemaVersion = 2
    KCM.Database.RunMigrations()
    t.eq(KCM.db.profile.macroBar.labelFlags, "@skin",
        "true becomes the OUTLINE flag (v3), the old default, which v5 moves to From skin")
    t.eq(KCM.db.profile.macroBar.labelOutline, nil,
        "and the boolean is removed rather than left as a second copy")
    -- "@skin" is also the shipped default, so the assertion above is satisfied
    -- by a step that does nothing. The mapping itself is stated once, directly,
    -- against a starting value the default cannot supply.
    local bar = { labelFlags = "", labelOutline = true }
    KCM.Database.MigrateLabelFlagsV3({ macroBar = bar })
    t.eq(bar.labelFlags, "OUTLINE", "the conversion writes the flag, it does not merely leave it")
end)

-- THE CASE THE DEFECT WAS HIDING BEHIND. A player who unticked the outline stored
-- `labelOutline = false`; AceDB then merges "OUTLINE" into `labelFlags` beside it,
-- and a step that converts only when `labelFlags` is nil deletes the boolean,
-- keeps the default, and hands that player an outline they had turned off.
--
-- red under: the `if bar.labelFlags == nil` guard this step shipped with --
-- "expected , got OUTLINE".
test("Database v3: an un-outlined label from an older profile reads back as no flags", function(t)
    local KCM = h.loader.loadPure()
    t.eq(KCM.db.profile.macroBar.labelFlags, "@skin",
        "the shipped default is in place, as it is on any real profile")
    KCM.db.profile.macroBar.labelOutline = false
    KCM.db.global = { schemaVersion = 2 }
    KCM.db.profile.schemaVersion = 2
    KCM.Database.RunMigrations()
    t.eq(KCM.db.profile.macroBar.labelFlags, "",
        "false becomes the empty string, which is the stored value 'None' names")
    t.eq(KCM.db.profile.macroBar.labelOutline, nil, "and the boolean is retired")
end)

-- A profile that has already been through the step carries no `labelOutline`, and
-- the step must not touch its flags. This is stated against the step itself rather
-- than through RunMigrations, because through the runner the version gate would
-- answer instead and the case would measure the gate a second time.
test("Database v3: a profile with no retired boolean keeps the flags it chose", function(t)
    local KCM = h.loader.loadPure()
    local bar = { labelFlags = "THICKOUTLINE" }
    t.truthy(KCM.Database.MigrateLabelFlagsV3({ macroBar = bar }), "the step runs")
    t.eq(bar.labelFlags, "THICKOUTLINE",
        "the deliberate choice survives; the step is a conversion, not a reset")
end)

-- Idempotence, now that the guard reads the key the conversion removes.
test("Database v3: a second pass over a converted profile changes nothing", function(t)
    local KCM = h.loader.loadPure()
    local bar = { labelFlags = "OUTLINE", labelOutline = false }
    KCM.Database.MigrateLabelFlagsV3({ macroBar = bar })
    t.eq(bar.labelFlags, "", "converted on the first pass")
    KCM.Database.MigrateLabelFlagsV3({ macroBar = bar })
    t.eq(bar.labelFlags, "", "and the second pass has nothing left to convert")
end)

test("Database v3: MigrateLabelFlagsV3 tolerates a nil profile and a bar-less one", function(t)
    local KCM = h.loader.loadPure()
    t.falsy(KCM.Database.MigrateLabelFlagsV3(nil), "nil profile returns false")
    t.falsy(KCM.Database.MigrateLabelFlagsV3({}), "a profile with no macroBar returns false")
end)

-- ---------------------------------------------------------------------------
-- A second profile
-- ---------------------------------------------------------------------------
--
-- Every case above runs against the profile that was live at login, and the gate
-- in front of all of them is db.global.schemaVersion -- account-wide. Once ANY
-- profile has been migrated the account reads as current, so every other profile
-- in the SavedVariables file is skipped from then on, whatever build wrote it.
--
-- core/ConsumableMaster.lua's OnProfileChanged hook re-runs the pass on a switch
-- for exactly this reason, and says so in its own docstring: "the migrations
-- never ran on an incoming profile a copy could have authored at an older schema
-- version". The pass it re-runs is gated on a stamp that has not moved, so it
-- runs and does nothing.
--
-- Two cases, deliberately split. The first pins the wiring, so that what the
-- second measures is a gate defect and not a callback that never fired.

test("Database: switching profile re-runs the migration pass", function(t)
    local KCM = h.loader.loadPure()
    local runs, real = 0, KCM.Database.RunMigrations
    KCM.Database.RunMigrations = function() runs = runs + 1; return real() end
    KCM.db:SetProfile("Alt")
    KCM.Database.RunMigrations = real
    t.eq(runs, 1, "OnProfileChanged re-runs RunMigrations against the incoming profile")
    t.eq(KCM.db:GetCurrentProfile(), "Alt", "and the switch itself took effect")
end)

-- red under: today's core/Database.lua, whose two steps are both gated on the
-- account-wide db.global.schemaVersion. Seed a profile from a build that predates
-- v3 and switch to it after the account has already been stamped, and neither
-- step runs -- the retired `labelOutline` boolean survives on a profile the panel
-- will read as if it had been converted.
--
-- DECLARED SKIP, and the reason it is one rather than a red case or a softened
-- one. It was written, run and WATCHED FAILING against this tree --
-- "expected nil, got false", exit 1 -- and it passes against a RunMigrations
-- whose profile-writing steps gate on a profile-scoped stamp. That fix is a
-- separate change with an in-client check of its own, and the repository does not
-- commit red. A declared skip is the honest third state for that gap: the case
-- exists, its reason is disclosed in docs/test-cases.md, it is never counted as a
-- pass, and the alternative -- weakening the assertion until today's behavior
-- satisfies it -- is the exact shape this whole cluster exists to remove. Delete
-- the reason string to arm it.
test("Database: a second profile written before v3 is migrated when it is switched to", function(t)
    local KCM = h.loader.loadPure()
    KCM.Database.RunMigrations()          -- first login stamps the account at v3
    -- Sitting in SavedVariables, never opened this session, so AceDB has not
    -- merged the defaults into it. This is the raw shape the file holds.
    -- The record seeded true: this case is about v3, and v6 follows the skin past it.
    KCM.db.profiles.Alt = { macroBar = { labelOutline = false }, skin = { fullSkinReset = true } }
    KCM.db:SetProfile("Alt")
    t.eq(KCM.db.profile.macroBar.labelOutline, nil,
        "the v3 step ran against the incoming profile and retired the boolean")
    -- The boolean going away proves the step RAN. That it CONVERTED is a separate
    -- claim, and the one the old guard failed: SetProfile merges the defaults into
    -- the incoming profile first, exactly as AceDB does, so `labelFlags` arrives
    -- as "OUTLINE" and a step gated on its absence would retire the boolean and
    -- keep the default.
    t.eq(KCM.db.profile.macroBar.labelFlags, "",
        "and converted it -- the switched-to player's un-outlined label stays un-outlined")
end)

-- THE ONE-TIME COST OF THE PROFILE-SCOPED GATE, pinned so that it stays one-time.
--
-- No profile in an existing SavedVariables file carries a stamp, because nothing
-- wrote one until this build; so the first pass over each profile starts at v1 and
-- meets the v2 step, and a deliberate off comes back on once. That is disclosed in
-- core/Database.lua and it is the price of the old runner never having recorded
-- which profile it migrated. What must NOT happen is the cost repeating on every
-- switch, which is what a gate that reads a profile stamp but never writes one
-- would do -- the same defect turned inside out, and far louder than the one it
-- replaced.
--
-- red under: removing the `p.schemaVersion` writes from RunMigrations while
-- keeping the gate that reads them.
test("Database v2: a second profile pays the one-shot cost once, not on every switch", function(t)
    local KCM = h.loader.loadPure()
    KCM.db.profiles.Alt = { macroBar = { enabled = false, locked = true } }
    KCM.db:SetProfile("Alt")                     -- first arrival under this build
    t.eq(KCM.db.profile.macroBar.enabled, true, "the v2 step runs once on arrival")
    KCM.db.profile.macroBar.enabled = false      -- and the player sets it back
    KCM.db.profile.macroBar.locked  = true
    KCM.db:SetProfile("Default")
    KCM.db:SetProfile("Alt")
    t.eq(KCM.db.profile.macroBar.enabled, false, "the opt-out survives the next switch")
    t.eq(KCM.db.profile.macroBar.locked, true, "and so does the lock")
end)

-- R3-FRIZ: LibKa0s v1.85.0 deleted Ka0s Friz Quadrata TT (R3-L7); v7 moves a stored pick of it to
-- Ka0s Ubuntu on each profile as it arrives. red under: no v7 step, one that reads only the top
-- level, or one that rewrites Blizzard's own "Friz Quadrata TT".
test("Database.RunMigrations v7 moves a stored Ka0s Friz Quadrata TT to Ka0s Ubuntu, Blizzard's Friz kept", function(t)
    local KCM = h.loader.loadPure()
    KCM.db.global = { schemaVersion = 6 }
    KCM.db.profile = { schemaVersion = 6, skin = { fullSkinReset = true, font = "Ka0s Friz Quadrata TT" },
        macroBar = { labelFont = "Ka0s Friz Quadrata TT", other = "Friz Quadrata TT" } }
    KCM.Database.RunMigrations()
    local p = KCM.db.profile
    t.eq(p.macroBar.labelFont, "Ka0s Ubuntu", "the label font moves")
    t.eq(p.skin.font, "Ka0s Ubuntu", "the skin override moves")
    t.eq(p.macroBar.other, "Friz Quadrata TT", "Blizzard's own Friz stays")
    t.eq(p.schemaVersion, KCM.SCHEMA_VERSION, "the profile is stamped current")
    t.eq(KCM.Database.RetireFontsV7(p), 0, "a second pass moves nothing")
end)
