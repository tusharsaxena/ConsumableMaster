-- test_spectrees.lua -- WoW Forever's talent-tree specs (issue #51, CM-51): the tree with
-- the most points spent picks the stat order, a tie or no points falls back to the class-wide
-- t0 order, the Druid is keyed and listed like every other class, old pseudo-spec keys migrate
-- into the tree keys, and a talent event re-resolves only when the tree moved.
--
-- Every case names its client and runs as that client under BOTH kit profiles
-- (h.loader.withClient), as test_forever.lua's do (clients-§6).

local h = _G.KCM_TEST
local test = h.test

local function asForever(fn) return function(t) h.loader.withClient("forever", function() fn(t) end) end end
local function asRetail(fn) return function(t) h.loader.withClient("retail", function() fn(t) end) end end

local function group(index, spent) return { index = index, id = 100 + index, name = "g" .. index, spent = spent } end

-- Stub LibKa0s-Role-1.0's Groups() for the namespace just built (each build installs a fresh
-- LibStub, so nothing leaks into the next case).
local function stubGroups(rows)
    local Role = _G.LibStub and _G.LibStub("LibKa0s-Role-1.0", true)
    assert(Role, "LibKa0s-Role-1.0 is loaded")
    Role.Groups = function() return rows end
    return Role
end

local function asDruid(mock) mock.setSpec(11, 1, 1484, "Druid") end

-- ---------------------------------------------------------------------------
-- Tree selection
-- ---------------------------------------------------------------------------

test("Trees: the tree with the most points leads; a tie and zero points answer t0", asForever(function(t)
    local S = h.loader.loadPure().SpecHelper
    t.eq(S.LeadingTree({ group(1, 5), group(2, 31), group(3, 15) }), 2, "most points: the second tree")
    t.eq(S.LeadingTree({ group(1, 20), group(2, 20), group(3, 11) }), 0, "two trees tied for the most: t0")
    t.eq(S.LeadingTree({ group(1, 20), group(2, 20), group(3, 21) }), 3, "a tie below the leader does not matter")
    t.eq(S.LeadingTree({ group(1, 0), group(2, 0), group(3, 0) }), 0, "no points anywhere: t0")
    t.eq(S.LeadingTree({}), 0, "no groups: t0")
    t.eq(S.LeadingTree(nil), 0, "no answer at all: t0")
end))

test("Trees: a Druid with most points in Feral Combat keys 11_t2 and ranks as Feral", asForever(function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    asDruid(mock)
    stubGroups({ group(1, 0), group(2, 31), group(3, 5) })
    local classID, index, key, name = KCM.SpecHelper.GetCurrent()
    t.eq(classID, 11, "the Druid's class")
    t.eq(index, 2, "the second tree")
    t.eq(key, "11_t2", "keyed by tree, never by the pseudo spec id 1484")
    t.eq(name, "Feral Combat", "named from the seed")
    t.eqList(KCM.SpecHelper.GetStatPriority(key).ranked, KCM.SEED.STAT_PRIORITY["11_t2"].ranked,
        "the Feral order, not the one-stat fallback")
    t.eq(KCM.SpecHelper.GetStatPriority(key).ranked[1], "STR", "a Feral Druid leads with Strength")
end))

test("Trees: the pseudo spec id is in no key, whatever the client answers", asForever(function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    mock.setSpec(11, 1, 1483, "Druid")   -- #51's lead: the one id no class uses
    stubGroups({ group(1, 0), group(2, 0), group(3, 21) })
    local _, _, key = KCM.SpecHelper.GetCurrent()
    t.eq(key, "11_t3", "Restoration, from the talents alone")
    t.eq(KCM.SpecHelper.GetStatPriority(key).ranked[1], "HEAL", "and a healer's order")
end))

test("Trees: zero points and a tie rank by the class-wide t0 order", asForever(function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    asDruid(mock)
    stubGroups({ group(1, 0), group(2, 0), group(3, 0) })
    local _, index, key, name = KCM.SpecHelper.GetCurrent()
    t.eq(index, 0, "no points: t0")
    t.eq(key, "11_t0", "the class-wide key")
    t.eq(name, "General", "named General")
    KCM.SpecHelper.InvalidateTree()
    stubGroups({ group(1, 14), group(2, 14), group(3, 3) })
    t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t0", "a tie: t0 too")
end))

test("Trees: a reading is kept until a talent event, and never cached from combat", asForever(function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    asDruid(mock)
    stubGroups({ group(1, 31), group(2, 0), group(3, 0) })
    t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t1", "Balance")
    stubGroups({ group(1, 0), group(2, 31), group(3, 0) })
    t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t1", "kept until a talent event clears it")
    KCM.SpecHelper.InvalidateTree()
    mock.setCombat(true)
    t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t2", "re-read after the event")
    stubGroups({ group(1, 0), group(2, 0), group(3, 31) })
    t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t3", "a reading taken in combat is not kept")
    mock.setCombat(false)
end))

test("Trees: an empty Groups() answer (talents not in yet) is t0 and is not kept", asForever(function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    asDruid(mock)
    stubGroups({})
    t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t0", "t0 while the talent data is missing")
    stubGroups({ group(1, 0), group(2, 31), group(3, 0) })
    t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t2", "and the next read tries again")
end))

test("Retail: GetCurrent still keys by the client's spec id", asRetail(function(t)
    local KCM = h.loader.loadPure()
    t.eq(select(3, KCM.SpecHelper.GetCurrent()), "7_263", "Retail is unchanged")
    t.falsy(KCM.SpecHelper.IsSpecKey("7_t1"), "a tree key is no Retail spec key")
    t.truthy(KCM.SpecHelper.IsSpecKey("7_263"), "the spec id key is")
end))

-- ---------------------------------------------------------------------------
-- The class list and the settings page's spec rows
-- ---------------------------------------------------------------------------

test("Trees: AllSpecs lists every Forever class's trees, the Druid included", asForever(function(t)
    local KCM = h.loader.loadPure()
    local saved = _G.C_SpecializationInfo
    _G.C_SpecializationInfo = { GetAllClassIDs = function() return { 1, 2, 3, 4, 5, 7, 8, 9, 11 } end }
    local savedNum = _G.GetNumClasses
    _G.GetNumClasses = function() return 9 end   -- Forever's count: 1..9 never reaches the Druid (11)
    local all = KCM.SpecHelper.AllSpecs()
    _G.C_SpecializationInfo, _G.GetNumClasses = saved, savedNum
    t.eq(#all, 36, "nine classes, four rows each (t0 and three trees)")
    local keys = {}
    for _, row in ipairs(all) do keys[row.specKey] = row.specName end
    t.eq(keys["11_t0"], "General", "the Druid's class-wide row")
    t.eq(keys["11_t1"], "Balance", "Balance")
    t.eq(keys["11_t2"], "Feral Combat", "Feral Combat")
    t.eq(keys["11_t3"], "Restoration", "Restoration")
    for key in pairs(keys) do
        t.truthy(KCM.SEED.STAT_PRIORITY[key], key .. " has a seeded order")
    end
end))

test("Compat.ClassIDs: Forever's GetAllClassIDs, else 1..GetNumClasses", function(t)
    h.loader.withClient("forever", function()
        local KCM = h.loader.loadPure()
        local saved = _G.C_SpecializationInfo
        _G.C_SpecializationInfo = { GetAllClassIDs = function() return { 1, 11 } end }
        t.eqList(KCM.Compat.ClassIDs(), { 1, 11 }, "Forever lists the client's ids")
        _G.C_SpecializationInfo = {}
        t.eq(#KCM.Compat.ClassIDs(), _G.GetNumClasses(), "a Forever client without the member counts")
        _G.C_SpecializationInfo = saved
    end)
    h.loader.withClient("retail", function()
        local KCM = h.loader.loadPure()
        local saved = _G.C_SpecializationInfo
        _G.C_SpecializationInfo = { GetAllClassIDs = function() return { 11 } end }
        t.eq(#KCM.Compat.ClassIDs(), _G.GetNumClasses(), "Retail counts 1..GetNumClasses")
        _G.C_SpecializationInfo = saved
    end)
end)

-- ---------------------------------------------------------------------------
-- `/cm stat` keys and labels
-- ---------------------------------------------------------------------------

test("Trees: /cm stat takes a tree key and CLASS:TREE", asForever(function(t)
    local KCM, mock = h.loader.loadFullAddon(), h.loader.mock
    local function say(line)
        mock.output = {}
        KCM:OnSlashCommand(line)
        return table.concat(mock.output, "\n")
    end
    say("stat order sp,crit 11_t1")
    t.eqList(KCM.db.profile.statPriority["11_t1"].ranked, { "SP", "CRIT" }, "the tree key is canonical")
    say("stat order heal,int DRUID:RESTORATION")
    t.eqList(KCM.db.profile.statPriority["11_t3"].ranked, { "HEAL", "INT" }, "CLASS:TREE resolves to the tree")
    say("stat order agi,str DRUID:GENERAL")
    t.eqList(KCM.db.profile.statPriority["11_t0"].ranked, { "AGI", "STR" }, "GENERAL is the class-wide t0")
    t.truthy(say("stat list 11_t2"):find("Feral Combat", 1, true), "the list names the tree")
end))

-- ---------------------------------------------------------------------------
-- The v8 migration
-- ---------------------------------------------------------------------------

test("Migration v8: a pseudo-spec override is copied into every tree of its class", asForever(function(t)
    local KCM = h.loader.loadPure()
    local p = {
        statPriority = {
            ["11_1484"] = { ranked = { "INT", "SP" } },
            ["11_t2"]   = { ranked = { "AGI" } },         -- already a tree key: kept
            ["3_1485"]  = { ranked = { "AGI", "AP" } },
        },
        categories = {
            FOOD = { bySpec = { ["11_1484"] = { added = { 123 }, pins = { [1] = 123 } } } },
        },
    }
    local n = KCM.Database.MigrateTreeKeysV8(p)
    t.eq(n, 3, "three old keys moved")
    for index = 0, 3 do
        local key = "3_t" .. index
        t.eqList(p.statPriority[key].ranked, { "AGI", "AP" }, key .. " starts from the old override")
    end
    t.eqList(p.statPriority["11_t1"].ranked, { "INT", "SP" }, "the Druid's Balance takes the old order")
    t.eqList(p.statPriority["11_t2"].ranked, { "AGI" }, "a tree key that already held an entry keeps it")
    t.eq(p.statPriority["11_1484"], nil, "the old key is removed")
    t.eq(p.statPriority["3_1485"], nil, "every old key is removed")
    local bucket = p.categories.FOOD.bySpec
    t.eqList(bucket["11_t3"].added, { 123 }, "a category bucket moves too")
    t.falsy(bucket["11_t3"] == bucket["11_t1"], "each tree gets its own copy")
    t.eq(bucket["11_1484"], nil, "and the old bucket is removed")
    t.eq(KCM.Database.MigrateTreeKeysV8(p), 0, "a second pass moves nothing")
end))

test("Migration v8: Retail moves nothing", asRetail(function(t)
    local KCM = h.loader.loadPure()
    local p = { statPriority = { ["7_263"] = { primary = "AGI", secondary = {} } } }
    t.eq(KCM.Database.MigrateTreeKeysV8(p), 0, "no trees on Retail")
    t.truthy(p.statPriority["7_263"], "the Retail key stays")
end))

test("Migration v8: RunMigrations runs it once on a v7 profile", asForever(function(t)
    local KCM = h.loader.loadPure()
    KCM.db.profile.schemaVersion = 7
    KCM.db.profile.statPriority = { ["4_1488"] = { ranked = { "AGI" } } }
    KCM.Database.RunMigrations()
    t.eqList(KCM.db.profile.statPriority["4_t2"].ranked, { "AGI" }, "the Combat tree took the rogue's order")
    t.eq(KCM.db.profile.statPriority["4_1488"], nil, "the old key is gone")
    t.eq(KCM.db.profile.schemaVersion, KCM.SCHEMA_VERSION, "stamped current")
end))

-- ---------------------------------------------------------------------------
-- Talent events
-- ---------------------------------------------------------------------------

test("Trees: a talent event re-resolves, and only a moved tree runs the spec-change path",
    asForever(function(t)
        local KCM, mock = h.loader.loadPure(), h.loader.mock
        asDruid(mock)
        local reasons, specChanges = {}, 0
        KCM.Pipeline.RequestRecompute = function(reason) reasons[#reasons + 1] = reason end
        KCM.NewBusTarget():RegisterMessage(KCM.MSG.SPEC_CHANGED, function() specChanges = specChanges + 1 end)
        stubGroups({ group(1, 10), group(2, 0), group(3, 0) })
        t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t1", "Balance first")

        stubGroups({ group(1, 11), group(2, 0), group(3, 0) })
        KCM:OnTalentTreeChanged("CHARACTER_POINTS_CHANGED")
        t.eqList(reasons, {}, "a point in the leading tree costs no recompute")
        t.eq(specChanges, 0, "and sends no SPEC_CHANGED")

        stubGroups({ group(1, 0), group(2, 0), group(3, 31) })
        KCM:OnTalentTreeChanged("PLAYER_TALENT_UPDATE")
        t.eqList(reasons, { "spec_changed" }, "a respec into Restoration recomputes once")
        t.eq(specChanges, 1, "and retracks the Stat Priority page")
        t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t3", "the new tree is kept")
    end))

test("Trees: a talent event in combat reads nothing, keeps the last tree, and replays at regen",
    asForever(function(t)
        local KCM, mock = h.loader.loadPure(), h.loader.mock
        asDruid(mock)
        local specChanges = 0
        KCM.Pipeline.RequestRecompute = function() end
        KCM.NewBusTarget():RegisterMessage(KCM.MSG.SPEC_CHANGED, function() specChanges = specChanges + 1 end)
        stubGroups({ group(1, 10), group(2, 0), group(3, 0) })
        t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t1", "Balance before the fight")

        local Role = stubGroups({ group(1, 0), group(2, 31), group(3, 0) })
        local reads = 0
        local groups = Role.Groups
        Role.Groups = function() reads = reads + 1; return groups() end
        mock.setCombat(true)
        KCM:OnTalentTreeChanged("CHARACTER_POINTS_CHANGED")
        t.eq(reads, 0, "no talent read in combat")
        t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t1", "the last good tree stands for the fight")
        t.eq(specChanges, 0, "and nothing moves mid-fight")

        mock.setCombat(false)
        KCM:OnRegenEnabled("PLAYER_REGEN_ENABLED")
        t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t2", "regen replays the held event")
        t.eq(specChanges, 1, "and runs the spec-change path once")
        KCM:OnRegenEnabled("PLAYER_REGEN_ENABLED")
        t.eq(specChanges, 1, "a second regen replays nothing")
    end))

test("Trees: Forever registers its three talent events on the tree handler", function(t)
    for _, client in ipairs({ "forever", "retail" }) do
        h.loader.withClient(client, function()
            local KCM = h.loader.loadPure()
            local seen = {}
            for _, pair in ipairs(KCM.ClientEvents()) do
                if pair[2] == "OnTalentTreeChanged" then seen[pair[1]] = true end
            end
            local want = client == "forever"
            for _, event in ipairs({ "TRAIT_CONFIG_UPDATED", "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED" }) do
                t.eq(seen[event] == true, want, client .. ": " .. event)
            end
        end)
    end
end)

-- ---------------------------------------------------------------------------
-- The Stat Priority banner across a tree move (docs/test-sim/2026-12-14 TS-2)
-- ---------------------------------------------------------------------------
--
-- The banner is where another tree is previewed (the unlocked bar draws only the tree you
-- play), so its retrack is the preview's behavior: settings/OptionsShim.lua's SPEC_CHANGED
-- handler moves O._viewedSpec to GetCurrent()'s TREE key while Follow is ticked, and leaves it
-- alone while it is not.

-- red under: the shim's SPEC_CHANGED handler unregistered or reading a spec id instead of the
-- key, OnSpecChanged not sending SPEC_CHANGED on a tree move, or (the unticked half) a handler
-- that ignores _viewedSpecAuto.
test("Trees: a tree move retracks a following banner to the new tree key, and an unticked banner keeps its tree",
    asForever(function(t)
        local KCM, mock = h.loader.loadFullAddon(), h.loader.mock
        asDruid(mock)
        KCM.Pipeline.RequestRecompute = function() end
        local O = KCM.Options
        stubGroups({ group(1, 31), group(2, 0), group(3, 0) })
        t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t1", "Balance first")
        O._viewedSpec, O._viewedSpecAuto = "11_t1", true

        stubGroups({ group(1, 0), group(2, 0), group(3, 31) })
        KCM:OnTalentTreeChanged("PLAYER_TALENT_UPDATE")
        t.eq(O._viewedSpec, "11_t3", "Follow ticked: the banner moves to Restoration's tree key")
        t.truthy(O._viewedSpecAuto, "and keeps following")

        O._viewedSpec, O._viewedSpecAuto = "11_t2", false
        stubGroups({ group(1, 31), group(2, 0), group(3, 0) })
        KCM:OnTalentTreeChanged("PLAYER_TALENT_UPDATE")
        t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t1", "the character now plays Balance")
        t.eq(O._viewedSpec, "11_t2", "Follow unticked: the banner keeps the Feral Combat tree it shows")
        t.falsy(O._viewedSpecAuto, "and stays unticked")
    end))

-- ---------------------------------------------------------------------------
-- A tree's order reaches the picks and the Macros tabs (docs/test-sim/2026-12-14 TS-3)
-- ---------------------------------------------------------------------------

-- tests/test_statpriority.lua's item fixtures: a consumable whose tooltip parse is given.
local function item(mock, id, sub, tt, ilvl)
    mock.setItem(id, { classID = 0, subClassID = sub, tt = tt or {}, ilvl = ilvl })
end
local function buff(stat, amount) return { stat = stat, amount = amount } end
local function stats(...) return { statBuffs = { ... }, hasStatBuff = true } end

-- Two Stat Foods, one for each Druid tree the case contrasts. The pure layer reads the parsed
-- `tt` the mock holds; the full addon's real TooltipCache parses the tooltip lines, which are real
-- Forever text (tests/test_statpriority.lua's parser fixtures).
local STR_FOOD, HEAL_FOOD = 9601, 9602
local FOOD_LINES = {
    [STR_FOOD]  = "Use: Increases Strength by 4 for 1 |4hour:hrs;.",
    [HEAL_FOOD] = "Use: Drink to increase healing done by spells and effects by up to 20. Lasts 30 min.",
}
local function twoFoods(mock)
    item(mock, STR_FOOD, 5, stats(buff("STR", 4)), 45)
    item(mock, HEAL_FOOD, 5, stats(buff("HEAL", 20)), 45)
    _G.C_TooltipInfo.GetItemByID = function(id)
        local line = FOOD_LINES[id]
        return line and { lines = { { leftText = "Some Food" }, { leftText = line } } } or nil
    end
end

-- The two fixture foods in the order `list` holds them (the seeded foods are left out).
local function foodsIn(list)
    local out = {}
    for _, id in ipairs(list or {}) do
        if id == STR_FOOD or id == HEAL_FOOD then out[#out + 1] = id end
    end
    return out
end

-- red under: getRankedPriority ignoring the tree key (the pseudo spec key, or the class-wide t0
-- order for every tree: t0 puts Strength ahead of healing, so Restoration would lead with it).
test("Trees: Stat Food ranks by the tree, Feral Combat and Restoration order the same foods differently",
    asForever(function(t)
        local KCM, mock = h.loader.loadPure(), h.loader.mock
        twoFoods(mock)
        local R, SH = KCM.Ranker, KCM.SpecHelper
        t.eqList(R.SortCandidates("STAT_FOOD", { HEAL_FOOD, STR_FOOD },
                { specPriority = SH.GetStatPriority("11_t2") }),
            { STR_FOOD, HEAL_FOOD }, "Feral Combat (11_t2): the Strength food first")
        t.eqList(R.SortCandidates("STAT_FOOD", { STR_FOOD, HEAL_FOOD },
                { specPriority = SH.GetStatPriority("11_t3") }),
            { HEAL_FOOD, STR_FOOD }, "Restoration (11_t3): the healing food first")
    end))

-- The Macros page on the Stat Food tab, with every ranked list the page asks the Selector for
-- recorded as { specKey, list }.
local function statFoodTab(KCM)
    local seen = {}
    local real = KCM.Selector.GetEffectivePriority
    KCM.Selector.GetEffectivePriority = function(catKey, specKey, ...)
        local list = real(catKey, specKey, ...)
        if catKey == "STAT_FOOD" then seen[#seen + 1] = { specKey = specKey, list = list } end
        return list
    end
    local UI = KCM.Settings.Helpers.instance
    KCM.Settings.builders.macros({})
    local ctx = UI.__panelFor("macros")
    ctx.panel.IsShown = function() return true end
    KCM.Options.SetMacroTab("STAT_FOOD")
    KCM.Settings.Helpers.RefreshAllPanels()
    KCM.Selector.GetEffectivePriority = real
    return seen[#seen]
end

-- The character plays Feral Combat, so a page that ranked by GetCurrent() would lead with the
-- Strength food whichever tree the banner shows.
-- red under: the page reading GetCurrent() instead of the viewed tree, or IsSpecKey rejecting a
-- tree key on the page's path (no key, so the no-active-spec state and no list).
test("Trees: a spec-aware Macros tab viewing a Forever tree ranks by that tree", asForever(function(t)
    local KCM, mock = h.loader.loadFullAddon(), h.loader.mock
    asDruid(mock)
    stubGroups({ group(1, 0), group(2, 31), group(3, 0) })
    t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t2", "the character plays Feral Combat")
    twoFoods(mock)
    for _, key in ipairs({ "11_t2", "11_t3" }) do
        KCM.Selector.AddItem("STAT_FOOD", STR_FOOD, key)
        KCM.Selector.AddItem("STAT_FOOD", HEAL_FOOD, key)
    end
    local O = KCM.Options

    O._viewedSpec, O._viewedSpecAuto = "11_t3", false
    local shown = statFoodTab(KCM)
    t.eq(shown and shown.specKey, "11_t3", "the tab asks for the viewed tree")
    t.eqList(foodsIn(shown and shown.list), { HEAL_FOOD, STR_FOOD }, "Restoration viewed: the healing food leads")

    O._viewedSpec = "11_t2"
    shown = statFoodTab(KCM)
    t.eq(shown and shown.specKey, "11_t2", "and the other tree when that is viewed")
    t.eqList(foodsIn(shown and shown.list), { STR_FOOD, HEAL_FOOD }, "Feral Combat viewed: the Strength food leads")
end))

-- ---------------------------------------------------------------------------
-- The in-combat read with nothing kept, under secrets (docs/test-sim/2026-12-14 TS-4)
-- ---------------------------------------------------------------------------
--
-- A login straight into a fight, or talents not in yet before it, leaves no reading kept, and
-- currentTree (core/SpecHelper.lua) then reads Groups() in combat. Whether Forever's talent reads
-- answer secrets there is unmeasured (forever-quirks-§3), so the case hands it the kit's secret
-- wrappers for `spent`. What Lua 5.1 cannot model here, stated: `tonumber` on a wrapper answers
-- nil, which the client may not; and `issecretvalue` is installed on _G only, because the addon's
-- chunks read a per-load environment this suite cannot reach, so Kit.installSecretType has no env
-- to take (and on _G it would answer "string" to the kit's own asserts). Side finding S-1 of the
-- bundle keeps the code question open.

-- red under: a comparison or arithmetic on group.spent before tonumber (the kit's mixed-comparison
-- trap raises), or a reading cached in combat (the out-of-combat read would answer t0 again).
test("Trees: in combat with nothing kept, secret talent points never reach a comparison and nothing is kept",
    asForever(function(t)
        local KCM, mock = h.loader.loadPure(), h.loader.mock
        asDruid(mock)
        local restore = h.installSecretValue()
        stubGroups({ group(1, h.secret(0)), group(2, h.secret(31)), group(3, h.secret(5)) })
        mock.setCombat(true)
        local ok, key = pcall(function() return select(3, KCM.SpecHelper.GetCurrent()) end)
        mock.setCombat(false)
        restore()
        t.truthy(ok, "no trap on the secret points: " .. tostring(key))
        t.eq(key, "11_t0", "secret points rank by the class-wide order")
        stubGroups({ group(1, 0), group(2, 31), group(3, 0) })
        t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t2", "out of combat the real tree is read: nothing was kept")
    end))

-- ---------------------------------------------------------------------------
-- Two talent events in one fight (docs/test-sim/2026-12-14 TS-5)
-- ---------------------------------------------------------------------------

-- red under: a replay per held event (a queue: two replays, two reads), a held event cleared by
-- the second, or a talent read in combat.
test("Trees: two talent events in one fight replay once at regen, and the tree read is the latest",
    asForever(function(t)
        local KCM, mock = h.loader.loadPure(), h.loader.mock
        asDruid(mock)
        local specChanges = 0
        KCM.Pipeline.RequestRecompute = function() end
        KCM.NewBusTarget():RegisterMessage(KCM.MSG.SPEC_CHANGED, function() specChanges = specChanges + 1 end)
        stubGroups({ group(1, 10), group(2, 0), group(3, 0) })
        t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t1", "Balance before the fight")

        local rows = { group(1, 0), group(2, 31), group(3, 0) }
        local Role = stubGroups(rows)
        local reads = 0
        Role.Groups = function() reads = reads + 1; return rows end
        mock.setCombat(true)
        KCM:OnTalentTreeChanged("CHARACTER_POINTS_CHANGED")
        rows = { group(1, 0), group(2, 0), group(3, 31) }
        KCM:OnTalentTreeChanged("PLAYER_TALENT_UPDATE")
        t.eq(reads, 0, "two events in the fight, no talent read")
        t.eq(specChanges, 0, "and nothing moves mid-fight")

        local replayed = {}
        local handler = KCM.OnTalentTreeChanged
        KCM.OnTalentTreeChanged = function(self, event)
            replayed[#replayed + 1] = event
            return handler(self, event)
        end
        mock.setCombat(false)
        KCM:OnRegenEnabled("PLAYER_REGEN_ENABLED")
        KCM.OnTalentTreeChanged = handler
        t.eqList(replayed, { "PLAYER_TALENT_UPDATE" }, "one replay, of the latest event")
        t.eq(reads, 1, "one talent read at regen")
        t.eq(specChanges, 1, "one SPEC_CHANGED")
        t.eq(select(3, KCM.SpecHelper.GetCurrent()), "11_t3", "keyed to the latest rows: Restoration")
    end))
