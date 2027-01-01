-- Database.lua — SavedVariables migration runner.
--
-- Invoked from Core:OnInitialize right after AceDB:New, and again from the
-- OnProfileChanged/Copied/Reset hooks in core/ConsumableMaster.lua. The runner
-- exists so schema changes have a single, ordered home rather than ad-hoc guards
-- scattered across modules (savedvariables-§1).
--
-- TWO STAMPS, one per scope, because a step belongs to whichever scope it writes.
-- `db.global.schemaVersion` is the account-wide marker savedvariables-§1 asks for
-- and gates anything that migrates account-wide storage. Its shipped default is
-- 0 (defaults/Profile.lua), the pre-migration floor and never a real version, so
-- AceDB's logout strip can never erase a stamp this runner wrote. Every step
-- below writes `db.profile`, so each is gated on `db.profile.schemaVersion` —
-- that profile's own record of how far it has been walked, which is not a
-- shipped default at all. See RunMigrations for why the account-wide gate alone
-- was wrong.
--
-- THE RUNNER OWNS BOTH STAMPS. No step writes `schemaVersion`; the runner
-- advances a stamp only on the line after the step call, so a step that raises
-- leaves the stamp at the last completed version and the next load retries it.
--
-- Version history:
--   1 — original shape.
--   2 — macro bar introduced. Sets it enabled + unlocked once (see below).
--   3 — the macro bar's label outline became a font-flags STRING.
--   4 — the macro bar's HUD style follows the skin, once (the skinning
--       rollout's O2: the border styles and the label face).
--   5 — the label's stored old default flag "OUTLINE" moves to From skin
--       ("@skin"), once (LibKa0s v1.82.0, ruling D-07, Addendum 01).
--   6 — the macro bar's colors, shadow and flags follow the skin, once
--       (FS-CM-FLIP, the owner's ruling of 2026-11-01).
--   7 — the retired Ka0s Friz Quadrata TT face moves to Ka0s Ubuntu (R3-FRIZ).
--   8 — WoW Forever: spec keys move from the pseudo spec id to the talent tree
--       (CM-51, issue #51). Retail moves nothing.

local _, NS = ...
local KCM = NS
KCM.Database = KCM.Database or {}
local D = KCM.Database

-- Latest schema version the code understands, published on the addon namespace
-- (savedvariables-§1: the migration target is NS.SCHEMA_VERSION). It is the `to`
-- of the last row of D.STEPS below, and tests/test_database.lua holds the two
-- together, so a new step moves both in the same change. D.CURRENT_SCHEMA is its
-- alias, kept for the readers that already name it.
KCM.SCHEMA_VERSION = 8
D.CURRENT_SCHEMA = KCM.SCHEMA_VERSION

-- v2 — introduce the macro bar to a profile written before it existed.
--
-- New installs need nothing here: AceDB injects `dbDefaults.profile.macroBar`
-- (enabled + unlocked) into a fresh profile. This step exists for the upgrade
-- path, where the profile predates the feature and may carry a partial
-- macroBar table from an earlier build of it — force the bar on and unlocked so
-- an upgrading user meets it exactly like a new one does.
--
-- Deliberately one-shot: the schemaVersion bump below means a later, deliberate
-- "off" or "locked" is never stomped on the next login. Exposed for tests.
function D.MigrateMacroBarV2(profile)
    if type(profile) ~= "table" then return false end
    profile.macroBar = profile.macroBar or {}
    profile.macroBar.enabled = true
    profile.macroBar.locked  = false
    return true
end

-- v3 — `macroBar.labelOutline` (a boolean) becomes `macroBar.labelFlags` (the
-- font-flags string every Ka0s font group declares, options-ui-§16).
--
-- A STORED VALUE CHANGED SHAPE, so it takes the full savedvariables treatment
-- rather than an edit to defaults/Profile.lua: a profile written before this
-- carries `labelOutline = true|false`, and a panel that meets a boolean where it
-- expects one of five strings loses the setting the player already made,
-- silently. `true` was the only outline the boolean could express, so it maps to
-- "OUTLINE" and `false` to "" (the stored value the "None" label names).
--
-- THE OLD KEY IS WHAT MARKS AN UNMIGRATED PROFILE, and getting that wrong is the
-- one way this step can look right and do the opposite. The guard used to read
-- `if bar.labelFlags == nil`, which cannot be true on a real client: AceDB's
-- copyDefaults rawsets every missing scalar from `dbDefaults` into the live
-- profile table before anything downstream of AceDB:New runs, and
-- defaults/Profile.lua ships `labelFlags = "OUTLINE"`. By the time RunMigrations
-- looks, `labelFlags` is always a string, so the conversion never fired and the
-- only line doing any work was the one that deleted `labelOutline` -- a player
-- who had unticked the outline lost that choice to the shipped default, which is
-- exactly the loss this step exists to prevent. It was invisible because every
-- case covering it set `labelFlags = nil` by hand first, a state AceDB does not
-- hand anyone.
--
-- So the guard tests `labelOutline`, the key a pre-v3 profile carries and no
-- other profile does. The two never coexist in a SavedVariables file -- the
-- boolean was retired in the same build that introduced the string -- so a
-- profile whose `labelFlags` is a deliberate choice has already been through
-- here, no longer carries the boolean, and is left alone.
--
-- The old key is REMOVED as it is converted. Left behind it is a second copy of a
-- setting that no longer has a control, and the next reader to guess which one
-- wins gets it wrong half the time.
function D.MigrateLabelFlagsV3(profile)
    local bar = type(profile) == "table" and profile.macroBar
    if type(bar) ~= "table" then return false end
    if bar.labelOutline ~= nil then
        bar.labelFlags = bar.labelOutline and "OUTLINE" or ""
        bar.labelOutline = nil
    end
    return true
end

-- v4 — the macro bar's HUD style follows the skin (skinning-§6; the owner's
-- ruling O2, the one-time reset R3; CM-03 of the 2026-10-29 skinning rollout).
--
-- Every player meets it once per profile: the bar's border style, the buttons'
-- border style (the skin's icon family, thickness included) and the label face
-- go back on the skin, through LibKa0s-Skin-1.0's `ResetToSkin`, which turns on
-- each key's `<key>FromSkin` companion and leaves the stored pick where it was,
-- so turning the companion off later brings the player's own pick straight
-- back. Only those three (the rollout's X4): no color, size, flag or shadow key
-- is listed, because ResetToSkin would write a sentinel into a number or enum
-- key and switch a bool one ON.
--
-- The companions default to TRUE (defaults/Profile.lua, X3), so on an AceDB
-- profile the step moves nothing a player can see; it is the record that the
-- reset ran, and the stamp is what keeps a later deliberate "off" from being
-- stomped on the next login. A raw profile holds only what differs from the
-- AceDB defaults, so a companion can be absent; without `opts.companions`
-- ResetToSkin would write the FROM_SKIN sentinel into the LSM key itself, which
-- no picker can show. `{ companions = true }` (Skin minor 8, LibKa0s v1.81.0)
-- sets every listed key's companion, stored or not, and leaves the pick alone.
-- Without the library the companions are set directly, which is what
-- ResetToSkin does.
D.HUD_SKIN_KEYS = { "barBorderStyle", "buttonBorderStyle", "labelFont" }

function D.MigrateHudSkinV4(profile)
    local bar = type(profile) == "table" and profile.macroBar
    if type(bar) ~= "table" then return false end
    local Skin = LibStub and LibStub("LibKa0s-Skin-1.0", true)
    if Skin and type(Skin.ResetToSkin) == "function" then
        Skin.ResetToSkin(bar, D.HUD_SKIN_KEYS, { companions = true })
    else
        for _, key in ipairs(D.HUD_SKIN_KEYS) do bar[key .. "FromSkin"] = true end
    end
    return true
end

-- v5 — the label's Font flags follow the skin's Font outline (LibKa0s v1.82.0,
-- ruling D-07; Addendum 01 of Ka0sAddonsCommonTasks
-- docs/2026-10-30-SKIN_FONTS_AND_FEEDBACK).
--
-- `labelFlags` gained a From skin value ("@skin", the Skin major's FROM_SKIN),
-- the new shipped default, which S.FontFlags resolves through the Skin tab's
-- Font outline. A profile still storing the PREVIOUS default, "OUTLINE", never
-- chose it in a way this file can tell from never touching it, so it moves to
-- From skin once; under the default Font outline ("All text" then, "HUD text
-- only" since LibKa0s v1.83.0) that draws the same outline it drew before. Any other stored flag ("", THICKOUTLINE,
-- MONOCHROME, "OUTLINE, MONOCHROME") is a pick the player made and stays. A
-- literal rather than ResetToSkin: the step is conditional, and ResetToSkin
-- would write the sentinel over a pick. The stamp keeps a later deliberate
-- "Outline" from being moved again.
D.FLAGS_FROM_SKIN = "@skin"
D.LABEL_FLAGS_OLD_DEFAULT = "OUTLINE"

function D.MigrateLabelFlagsV5(profile)
    local bar = type(profile) == "table" and profile.macroBar
    if type(bar) ~= "table" then return false end
    if bar.labelFlags == D.LABEL_FLAGS_OLD_DEFAULT then bar.labelFlags = D.FLAGS_FROM_SKIN end
    return true
end

-- v6 — the one step onto the skin (FS-CM-FLIP; the owner's rulings of 2026-11-01:
-- existing profiles follow the skin, not new profiles only; LibKa0s Options doc,
-- "Moving to this version").
--
-- Recorded per profile in `skin.fullSkinReset` through Skin.FollowOnce, which is
-- its only gate: it runs from every RunMigrations, so a restored profile that
-- arrives past the stamp with no record still moves, and a companion a player
-- turns off afterwards stays off. A reset profile runs it again against defaults,
-- which moves nothing a player sees. The record has no schema row, so no Defaults
-- can put it back.
--
-- It names companions and the From skin flags (the reader is on S.FontFlags),
-- never a stored color or pick, so turning a companion off brings the player's own
-- straight back; no size, class color, class toggle or `skin.ignore*` key is here.
-- Paths from the profile root, as FollowOnce takes them.
D.SKIN_FOLLOW_KEYS = {
    "macroBar.barBorderStyleFromSkin", "macroBar.buttonBorderStyleFromSkin",
    "macroBar.labelFontFromSkin",
    "macroBar.barBackdropColorFromSkin", "macroBar.barBorderColorFromSkin",
    "macroBar.buttonBackdropColorFromSkin", "macroBar.buttonBorderColorFromSkin",
    "macroBar.labelColorFromSkin", "macroBar.labelShadowFromSkin",
    "macroBar.flyoutBackdropColorFromSkin", "macroBar.flyoutShadeColorFromSkin",
    "macroBar.labelFlags",
}

--- The same write with the library absent: the record is the gate, a path through a missing
--- table is skipped, and the `skin` table is the one table this may create.
local function followByHand(profile)
    if type(profile.skin) == "table" and profile.skin.fullSkinReset == true then return false end
    local bar = profile.macroBar
    if type(bar) == "table" then
        for _, path in ipairs(D.SKIN_FOLLOW_KEYS) do
            local leaf = path:match("([^.]+)$")
            bar[leaf] = leaf:find("FromSkin$") and true or D.FLAGS_FROM_SKIN
        end
    end
    if type(profile.skin) ~= "table" then profile.skin = {} end
    profile.skin.fullSkinReset = true
    return true
end

--- Answers true when it moved the profile.
function D.FollowSkinV6(profile)
    if type(profile) ~= "table" then return false end
    local Skin = LibStub and LibStub("LibKa0s-Skin-1.0", true)
    if Skin and type(Skin.FollowOnce) == "function" then
        return Skin.FollowOnce(profile, D.SKIN_FOLLOW_KEYS)
    end
    return followByHand(profile)
end

-- v7 (R3-FRIZ) — LibKa0s v1.85.0 deleted Ka0s Friz Quadrata TT (R3-L7) and WoW
-- Default draws Ka0s Ubuntu in its place (R3-L6). Every stored string naming the
-- deleted face, at any depth of the profile (the label font, the skin's Font
-- override), moves to its successor. Blizzard's own "Friz Quadrata TT" is another
-- key and stays. Answers how many values moved.
D.RETIRED_FONTS = { ["Ka0s Friz Quadrata TT"] = "Ka0s Ubuntu" }

function D.RetireFontsV7(t)
    if type(t) ~= "table" then return 0 end
    local n = 0
    for k, v in pairs(t) do
        if type(v) == "table" then
            n = n + D.RetireFontsV7(v)
        elseif D.RETIRED_FONTS[v] then
            t[k], n = D.RETIRED_FONTS[v], n + 1
        end
    end
    return n
end

-- v8 (CM-51, issue #51) — WoW Forever keys a spec by its talent tree,
-- "<classID>_t<index>", where it keyed Forever's one pseudo spec per class,
-- "<classID>_<specID>" (ids 1482-1491). Two stores carry those keys: the stat
-- priority overrides (`statPriority`) and the spec-aware categories' buckets
-- (`categories.<KEY>.bySpec`, added / blocked / pins / discovered). Each old entry
-- is COPIED into every tree key of its class, t0 (General) and 1..3, so whichever
-- tree the character plays starts from the choices it already made; then the old
-- key is removed. A tree key that already holds an entry keeps it. Retail's keys are
-- real spec ids and move nothing, so the step is a no-op there (the stamp still moves).
-- `trees` is { [classID] = { names } } (KCM.SEED.STAT_TREES); answers how many old
-- keys moved.
local function deepCopy(v)
    if type(v) ~= "table" then return v end
    local out = {}
    for k, x in pairs(v) do out[k] = deepCopy(x) end
    return out
end

local function moveToTrees(map, trees)
    if type(map) ~= "table" then return 0 end
    local moved = {}
    for key in pairs(map) do
        local classID = type(key) == "string" and tonumber(key:match("^(%d+)_%d+$"))
        if classID and trees[classID] then moved[#moved + 1] = key end
    end
    table.sort(moved)
    for _, key in ipairs(moved) do
        local classID = tonumber(key:match("^(%d+)_"))
        for index = 0, #trees[classID] do
            local treeKey = classID .. "_t" .. index
            if map[treeKey] == nil then map[treeKey] = deepCopy(map[key]) end
        end
        map[key] = nil
    end
    return #moved
end

function D.MigrateTreeKeysV8(profile, trees)
    if type(profile) ~= "table" then return 0 end
    trees = trees or (KCM.SpecHelper and KCM.SpecHelper.STATS.treeKeyed
        and KCM.SEED and KCM.SEED.STAT_TREES)
    if type(trees) ~= "table" or next(trees) == nil then return 0 end
    local n = moveToTrees(profile.statPriority, trees)
    for _, root in pairs(type(profile.categories) == "table" and profile.categories or {}) do
        if type(root) == "table" then n = n + moveToTrees(root.bySpec, trees) end
    end
    return n
end

-- Run any pending migrations in order. Safe to call every login AND on every
-- profile switch; each step is guarded on the stored version for the scope it
-- writes, so it runs at most once per store.
--
-- WHY THE ACCOUNT-WIDE GATE ALONE WAS WRONG, since the shape below is the whole
-- point of it. Both steps write `db.profile`, and both used to be gated on
-- `g.schemaVersion`, which is account-wide. The moment ANY profile in the file
-- had been walked to the current version the account read as current, so every
-- other profile was skipped from then on, whatever build had written it. The
-- OnProfileChanged hook in core/ConsumableMaster.lua exists to catch exactly that
-- and could not: it re-ran a pass gated on a stamp that had already moved, so it
-- ran and did nothing. Gating per profile is what makes that hook do real work —
-- a profile switched to for the first time under this build is walked forward on
-- arrival, which is the only moment it can be.
--
-- THE ONE-TIME COST, stated because it is real and a player will meet it. No
-- profile carries a stamp until this build writes one, so the first pass over
-- each existing profile starts at v1 and meets the v2 step once — the bar comes
-- back on and unlocked, and a deliberate off has to be set again. That is the
-- price of never having recorded WHICH profile the old runner migrated; the
-- information is not in the file to recover, and seeding the profile stamp from
-- the account's would simply reinstate the defect for every profile at once. It
-- is paid once per profile, and the stamp written on the way out is what makes it
-- once. The v3 step costs nothing on a re-run: it converts only where the retired
-- `labelOutline` boolean is still there, and the conversion is what removes it, so
-- a second pass finds nothing left to do.
-- The PROFILE-scoped steps, walked in order on whichever profile is live.
-- Answers the version the profile arrived at, which is what the report below
-- needs and what nothing else can recover once the stamp has been written: a
-- profile that was already current is indistinguishable from one this pass
-- walked forward the moment `p.schemaVersion` is set.
--
-- Each step is gated on the stamp rather than on the one `from` the function
-- entered with, so a profile that is several versions behind meets every step
-- between where it is and where this build stands, in order.
--
-- A profile with no stamp is a pre-stamp v1 profile, hence `or 1` rather than
-- the account's 0 floor: that is the one-time cost documented above. The floor is
-- live, not dead: defaults/Profile.lua ships a `schemaVersion` default for
-- `global` only, so a profile the runner has never walked really does read nil.
--
-- THE INVARIANT: each stamp line sits AFTER its step call. A step that raises
-- never reaches its stamp, so the profile is left at the last completed version
-- and the error propagates out of RunMigrations before the account stamp moves.
--
-- These steps run on EVERY profile, not only the one live at the upgrade login:
-- the OnProfileChanged / Copied / Reset hooks in core/ConsumableMaster.lua call
-- RunMigrations on each profile as it arrives, and the per-profile stamp decides
-- what is left to do. They are never gated on the account stamp alone. That is
-- savedvariables-§1's second allowed shape for a profile-scoped step.
-- THE STEPS, as data, in the order they run. `to` is the version a gated step
-- stamps once its function returns; `fn` names the D function, looked up at CALL
-- time so a test that replaces D.MigrateHudSkinV4 reaches the runner. v6 is
-- `ungated`: its gate is its own per-profile record, not the stamp
-- (D.FollowSkinV6), so it runs on every pass and stamps nothing, exactly where the
-- inline block sat. A future PROFILE migration is one row at the foot, and
-- KCM.SCHEMA_VERSION moves to its `to`.
D.STEPS = {
    { to = 2, fn = "MigrateMacroBarV2" },
    { to = 3, fn = "MigrateLabelFlagsV3" },
    { to = 4, fn = "MigrateHudSkinV4" },
    { to = 5, fn = "MigrateLabelFlagsV5" },
    { to = 6, fn = "FollowSkinV6", ungated = true },
    { to = 7, fn = "RetireFontsV7" },
    { to = 8, fn = "MigrateTreeKeysV8" },
}

-- Does `stored` hold exactly what `shipped` does, table by table?
local function equalDeep(stored, shipped)
    if type(stored) ~= "table" or type(shipped) ~= "table" then return stored == shipped end
    for k, v in pairs(shipped) do
        if not equalDeep(stored[k], v) then return false end
    end
    for k in pairs(stored) do
        if shipped[k] == nil then return false end
    end
    return true
end

-- A profile just made (a first login, a new or a reset profile): no stamp, and nothing in it but
-- the shipped defaults. The steps still walk it, but nothing old was upgraded, so nothing is
-- reported. Asked only of a profile with no stamp, so once in a profile's life.
local function isNewProfile(p)
    return p.schemaVersion == nil and equalDeep(p, KCM.dbDefaults and KCM.dbDefaults.profile)
end

local function migrateProfile(p)
    p.schemaVersion = p.schemaVersion or 1
    local pFrom = p.schemaVersion

    for _, step in ipairs(D.STEPS) do
        if step.ungated then
            D[step.fn](p)
        elseif p.schemaVersion < step.to then
            D[step.fn](p)
            p.schemaVersion = step.to
        end
    end

    p.schemaVersion = KCM.SCHEMA_VERSION
    return pFrom
end

-- What the run did, said once and only when a version actually moved: a login
-- that migrates nothing says nothing, which is what keeps the console readable
-- on every subsequent load. The profile line names the profile, because the
-- whole defect this file was repaired for was not knowing WHICH profile a
-- migration had touched.
--
-- Through the at-enable queue: a login's upgrade runs while logging is always off, so its line waits
-- there and lands when logging is turned on. With logging on it is written at once.
local function reportMigrations(db, accountFrom, accountTo, profileFrom)
    if not KCM.DebugAtEnable then return end
    if accountFrom ~= accountTo then
        KCM.DebugAtEnable("DB", "migrated account schema v%s -> v%s", accountFrom, accountTo)
    end
    if profileFrom and profileFrom ~= KCM.SCHEMA_VERSION then
        local key = db.GetCurrentProfile and db:GetCurrentProfile() or "?"
        KCM.DebugAtEnable("DB", "migrated profile '%s' schema v%s -> v%s",
            key, profileFrom, KCM.SCHEMA_VERSION)
    end
end

function D.RunMigrations()
    local db = KCM.db
    if not (db and db.global) then return end
    local g = db.global
    g.schemaVersion = g.schemaVersion or 0
    local from = g.schemaVersion

    -- ACCOUNT-WIDE steps go here, gated on `g.schemaVersion`. There are none
    -- today; the marker stays so the next one written has an obvious home that
    -- is not the profile block below. Getting that wrong in either direction is
    -- the defect this file was repaired for.

    -- PROFILE-SCOPED steps. `p` is whichever profile is live right now — the one
    -- AceDB merged at login, or the one OnProfileChanged has just switched in.
    local p = db.profile
    local pFrom, isNew
    if type(p) == "table" then
        isNew = isNewProfile(p)
        pFrom = migrateProfile(p)
    end

    g.schemaVersion = KCM.SCHEMA_VERSION
    -- An account stamp of 0 beside a profile just made is a first install: nothing to report either.
    if isNew then
        pFrom = nil
        if from == 0 then from = g.schemaVersion end
    end
    reportMigrations(db, from, g.schemaVersion, pFrom)
end
