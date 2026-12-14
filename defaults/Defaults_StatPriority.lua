-- defaults/Defaults_StatPriority.lua — Seed stat priority per class/spec.
--
-- Retail keys by "<classID>_<specID>" (see SpecHelper.MakeKey); WoW Forever keys
-- by talent tree, "<classID>_t<treeIndex>" (below). `specID` is the
-- Blizzard-global spec identifier returned by GetSpecializationInfo, NOT a
-- 1..N index — e.g. Shaman Restoration is spec id 264, not 3. Using the
-- global id keeps the key stable across UI reorderings and matches what
-- SpecHelper.GetCurrent() produces at runtime.
--
-- Two lists, one per client (clients-§5), in two SHAPES (core/SpecHelper.lua
-- SpecHelper.STATS):
--
-- Retail values:
--   primary    : "STR" | "AGI" | "INT"            -- dominant stat
--   secondary  : ordered list of secondary stats the spec favors
--                ("HASTE" | "CRIT" | "MASTERY" | "VERSATILITY")
--
-- WoW Forever values (issue #48):
--   ranked     : ONE ordered list over Forever's stats, no primary. Position 1
--                weighs the most; a stat left out is excluded and weighs nothing.
--                (STR AGI INT STA SPI AP SP FIRE_SP FROST_SP SHADOW_SP HEAL HIT
--                CRIT ARMOR HEALTH MANA MANA_REGEN)
--
-- WoW Forever keys by TALENT TREE, not by spec id (issue #51, CM-51). Forever has one
-- class-wide pseudo spec per class (ids 1482-1491, docs/forever-quirks.md), so the spec id
-- says nothing about the build: SpecHelper.GetCurrent reads the tree with the most points
-- spent (LibKa0s-Role-1.0's Groups(), display order) and keys "<classID>_t<treeIndex>",
-- e.g. "11_t2" for Feral. "<classID>_t0" is the class-wide order: a character with no
-- points spent, or two trees tied for the most, ranks by it, and so does a tree key with
-- no seed. The pseudo spec id is in no key, so a client answering an unexpected id for
-- a class (the Druid of #51) cannot miss a row. Tree indexes follow vanilla's tab order,
-- the order LibKa0s-Role-1.0's TALENT_GROUP_ROLE also assumes (measured on a Hunter only).
-- STAT_TREES names each tree, so the settings page can list every class's trees,
-- including a class the player has never logged into.
--
-- Every order is drafted from vanilla theorycraft norms for a leveling and dungeon
-- character, ranks at least eight stats so nothing starts all-excluded (#48's complaint),
-- and is the player's to override per tree on the Stat Priority page. Per tree:
--   t0 (class-wide): #48's leveling order per class, unchanged (its per-class rationale is
--            in issue #48 and this file's history).
--   Warrior  Arms/Fury STR, AP, then crit (Arms, Deep Wounds and Impale) or hit (Fury,
--            dual-wield's miss table) first; AGI; STA last. Protection: STA, ARMOR,
--            HEALTH for survival, then AGI (dodge), STR and HIT for threat.
--   Paladin  Holy: HEAL, INT, mp5 and Spirit, the mana bar; CRIT (Illumination).
--            Protection: STA, ARMOR, HEALTH, then SP (Holy Shield and Consecration
--            threat scale with spell damage), STR, INT. Retribution: STR, AP, CRIT, HIT.
--   Hunter   AGI, AP, HIT, CRIT for all three; Survival puts CRIT before HIT (Lightning
--            Reflexes and Killer Instinct), Marksmanship MANA ahead of STA. STR excluded.
--   Rogue    AGI, AP, CRIT, HIT for Assassination and Subtlety (Seal Fate, Opportunity);
--            Combat puts HIT second (dual-wield and the miss table). STR (1 AP) after.
--   Priest   Discipline and Holy: HEAL, INT/SPI, mp5 (Spirit Tap, Spiritual Guidance);
--            Shadow: SHADOW_SP, SP, HIT, INT, then CRIT (shadow spells barely crit).
--   Shaman   Elemental: SP, CRIT (Elemental Fury), HIT, INT, mp5. Enhancement: STR, AP,
--            CRIT, HIT, AGI. Restoration: HEAL, mp5, INT, MANA.
--   Mage     SP, then the school the tree casts (FIRE_SP for Fire, FROST_SP for Frost),
--            HIT, CRIT, INT; Arcane takes INT and mp5 higher (Arcane Meditation).
--   Warlock  SHADOW_SP, SP and STA (Life Tap) for Affliction and Demonology; Destruction
--            adds FIRE_SP and CRIT (Ruin). INT, SPI, mp5 after.
--   Druid    Balance: SP, CRIT (Vengeance), HIT, INT. Feral Combat: STR, AGI, AP,
--            CRIT, HIT, then STA, ARMOR, HEALTH for bear form. Restoration: HEAL, mp5,
--            SPI, INT.
--
-- Used by the Ranker to pick the best-fit stat food / flask / combat potion
-- when no user override is present.
--
-- Class IDs (Blizzard API): 1 Warrior, 2 Paladin, 3 Hunter, 4 Rogue, 5 Priest,
-- 6 Death Knight, 7 Shaman, 8 Mage, 9 Warlock, 10 Monk, 11 Druid, 12 Demon
-- Hunter, 13 Evoker.
--
-- ---------------------------------------------------------------------------
-- HOW TO REFRESH THIS TABLE
-- ---------------------------------------------------------------------------
-- Source: https://www.archon.gg/wow — per-spec Mythic+ overview pages.
-- URL pattern (replace <spec> and <class> with the slug, keep the rest):
--
--   https://www.archon.gg/wow/builds/<spec>/<class>/mythic-plus/overview/10/all-dungeons/this-week
--
-- Examples:
--   .../builds/blood/death-knight/mythic-plus/overview/10/all-dungeons/this-week
--   .../builds/restoration/shaman/mythic-plus/overview/10/all-dungeons/this-week
--   .../builds/beast-mastery/hunter/mythic-plus/overview/10/all-dungeons/this-week
--
-- Each page has a "Stat Priority" block near the top — primary stat, then an
-- ordered list of secondary stats (Crit / Haste / Mastery / Versatility).
-- Copy that order into the `secondary` array below. The `primary` field is
-- fixed per spec (armor class determines it) and almost never changes
-- between patches.
--
-- Spec slugs archon.gg uses (for copy-paste when refreshing):
--   Warrior       : arms, fury, protection
--   Paladin       : holy, protection, retribution
--   Hunter        : beast-mastery, marksmanship, survival
--   Rogue         : assassination, outlaw, subtlety
--   Priest        : discipline, holy, shadow
--   Death-Knight  : blood, frost, unholy                (class slug: death-knight)
--   Shaman        : elemental, enhancement, restoration
--   Mage          : arcane, fire, frost
--   Warlock       : affliction, demonology, destruction
--   Monk          : brewmaster, windwalker, mistweaver
--   Druid         : balance, feral, guardian, restoration
--   Demon-Hunter  : havoc, vengeance, devourer           (class slug: demon-hunter)
--   Evoker        : devastation, preservation, augmentation
--
-- Refresh cadence: once per major patch (0.1, 0.2, 1.0, ...) is enough —
-- archon.gg re-ranks weekly but the top-to-bottom order only shuffles
-- significantly around balance patches. When refreshing:
--   1. Walk the 40 specs above.
--   2. Paste the new ordering into the relevant row.
--   3. Update the "Last refreshed" line directly below.
--   4. Bump defaults/README.md's snapshot date to match.
--
-- Last refreshed: 2026-11-27 (issue #48) from the CurseForge addon "Stat Priority"
-- (https://www.curseforge.com/wow/addons/stat-priority, v4.0.3, 2026-08-13, game version
-- 12.1.0, ~210k downloads), whose data is Icy Veins' general per-spec priority
-- (StatPriority/StatPriority.lua). Owner ruling 2026-11-27: archon.gg answered HTTP 403
-- to every fetch, so this trusted, heavily downloaded addon stands in for now. It has no
-- raid / Mythic+ split; where it lists ties ("Crit = Vers") its written order is kept.
-- The archon.gg recipe above stays the method once its pages can be read again.
-- Forever's orders: drafted 2026-11-27 (issue #48) from vanilla norms, above.

local _, NS = ...
local KCM = NS
KCM.SEED = KCM.SEED or {}

KCM.SEED.STAT_PRIORITY = KCM.PerClient({
    retail = {
        -- Warrior
        ["1_71"] = { primary = "STR", secondary = { "CRIT", "HASTE", "MASTERY", "VERSATILITY" } },        -- Arms
        ["1_72"] = { primary = "STR", secondary = { "MASTERY", "HASTE", "VERSATILITY", "CRIT" } },        -- Fury
        ["1_73"] = { primary = "STR", secondary = { "HASTE", "CRIT", "VERSATILITY", "MASTERY" } },        -- Protection

        -- Paladin
        ["2_65"] = { primary = "INT", secondary = { "MASTERY", "HASTE", "CRIT", "VERSATILITY" } },        -- Holy
        ["2_66"] = { primary = "STR", secondary = { "HASTE", "VERSATILITY", "MASTERY", "CRIT" } },        -- Protection
        ["2_70"] = { primary = "STR", secondary = { "MASTERY", "HASTE", "CRIT", "VERSATILITY" } },        -- Retribution

        -- Hunter
        ["3_253"] = { primary = "AGI", secondary = { "MASTERY", "CRIT", "VERSATILITY", "HASTE" } },       -- Beast Mastery
        ["3_254"] = { primary = "AGI", secondary = { "CRIT", "MASTERY", "VERSATILITY", "HASTE" } },       -- Marksmanship
        ["3_255"] = { primary = "AGI", secondary = { "MASTERY", "CRIT", "HASTE", "VERSATILITY" } },       -- Survival

        -- Rogue
        ["4_259"] = { primary = "AGI", secondary = { "CRIT", "HASTE", "MASTERY", "VERSATILITY" } },       -- Assassination
        ["4_260"] = { primary = "AGI", secondary = { "CRIT", "HASTE", "VERSATILITY", "MASTERY" } },       -- Outlaw
        ["4_261"] = { primary = "AGI", secondary = { "HASTE", "MASTERY", "CRIT", "VERSATILITY" } },       -- Subtlety

        -- Priest
        ["5_256"] = { primary = "INT", secondary = { "HASTE", "MASTERY", "CRIT", "VERSATILITY" } },       -- Discipline
        ["5_257"] = { primary = "INT", secondary = { "CRIT", "MASTERY", "VERSATILITY", "HASTE" } },       -- Holy
        ["5_258"] = { primary = "INT", secondary = { "HASTE", "MASTERY", "CRIT", "VERSATILITY" } },       -- Shadow

        -- Death Knight
        ["6_250"] = { primary = "STR", secondary = { "HASTE", "CRIT", "MASTERY", "VERSATILITY" } },       -- Blood
        ["6_251"] = { primary = "STR", secondary = { "CRIT", "HASTE", "MASTERY", "VERSATILITY" } },       -- Frost
        ["6_252"] = { primary = "STR", secondary = { "CRIT", "MASTERY", "HASTE", "VERSATILITY" } },       -- Unholy

        -- Shaman
        ["7_262"] = { primary = "INT", secondary = { "MASTERY", "HASTE", "CRIT", "VERSATILITY" } },       -- Elemental
        ["7_263"] = { primary = "AGI", secondary = { "MASTERY", "HASTE", "CRIT", "VERSATILITY" } },       -- Enhancement
        ["7_264"] = { primary = "INT", secondary = { "CRIT", "VERSATILITY", "HASTE", "MASTERY" } },       -- Restoration

        -- Mage
        ["8_62"] = { primary = "INT", secondary = { "HASTE", "CRIT", "MASTERY", "VERSATILITY" } },        -- Arcane
        ["8_63"] = { primary = "INT", secondary = { "HASTE", "MASTERY", "VERSATILITY", "CRIT" } },        -- Fire
        ["8_64"] = { primary = "INT", secondary = { "MASTERY", "CRIT", "HASTE", "VERSATILITY" } },        -- Frost

        -- Warlock
        ["9_265"] = { primary = "INT", secondary = { "HASTE", "CRIT", "MASTERY", "VERSATILITY" } },       -- Affliction
        ["9_266"] = { primary = "INT", secondary = { "HASTE", "CRIT", "MASTERY", "VERSATILITY" } },       -- Demonology
        ["9_267"] = { primary = "INT", secondary = { "HASTE", "CRIT", "MASTERY", "VERSATILITY" } },       -- Destruction

        -- Monk
        ["10_268"] = { primary = "AGI", secondary = { "CRIT", "VERSATILITY", "MASTERY", "HASTE" } },      -- Brewmaster
        ["10_269"] = { primary = "AGI", secondary = { "HASTE", "CRIT", "MASTERY", "VERSATILITY" } },      -- Windwalker
        ["10_270"] = { primary = "INT", secondary = { "HASTE", "CRIT", "VERSATILITY", "MASTERY" } },      -- Mistweaver

        -- Druid
        ["11_102"] = { primary = "INT", secondary = { "CRIT", "MASTERY", "HASTE", "VERSATILITY" } },      -- Balance
        ["11_103"] = { primary = "AGI", secondary = { "MASTERY", "CRIT", "HASTE", "VERSATILITY" } },      -- Feral
        ["11_104"] = { primary = "AGI", secondary = { "HASTE", "VERSATILITY", "MASTERY", "CRIT" } },      -- Guardian
        ["11_105"] = { primary = "INT", secondary = { "HASTE", "MASTERY", "VERSATILITY", "CRIT" } },      -- Restoration

        -- Demon Hunter
        ["12_577"] = { primary = "AGI", secondary = { "CRIT", "MASTERY", "HASTE", "VERSATILITY" } },      -- Havoc
        ["12_581"] = { primary = "AGI", secondary = { "HASTE", "VERSATILITY", "CRIT", "MASTERY" } },      -- Vengeance
        ["12_1480"] = { primary = "INT", secondary = { "HASTE", "MASTERY", "CRIT", "VERSATILITY" } },     -- Devourer

        -- Evoker
        ["13_1467"] = { primary = "INT", secondary = { "CRIT", "HASTE", "MASTERY", "VERSATILITY" } },     -- Devastation
        ["13_1468"] = { primary = "INT", secondary = { "MASTERY", "CRIT", "HASTE", "VERSATILITY" } },     -- Preservation
        ["13_1473"] = { primary = "INT", secondary = { "MASTERY", "CRIT", "HASTE", "VERSATILITY" } },     -- Augmentation
    },
    -- One order per class and talent tree; the rationale per tree is in the header above.
    forever = {
        -- Warrior: Arms, Fury, Protection
        ["1_t0"] = { ranked = { "STR", "AP", "AGI", "HIT", "CRIT", "STA", "ARMOR", "HEALTH" } },
        ["1_t1"] = { ranked = { "STR", "AP", "CRIT", "HIT", "AGI", "STA", "HEALTH", "ARMOR" } },
        ["1_t2"] = { ranked = { "STR", "AP", "HIT", "CRIT", "AGI", "STA", "HEALTH", "ARMOR" } },
        ["1_t3"] = { ranked = { "STA", "ARMOR", "HEALTH", "AGI", "STR", "HIT", "AP", "CRIT" } },
        -- Paladin: Holy, Protection, Retribution
        ["2_t0"] = { ranked = { "STR", "AP", "CRIT", "HIT", "AGI", "INT", "HEAL", "SP", "MANA_REGEN",
                                "SPI", "MANA", "STA", "ARMOR", "HEALTH" } },
        ["2_t1"] = { ranked = { "HEAL", "INT", "MANA_REGEN", "SPI", "MANA", "CRIT", "SP", "STA",
                                "HEALTH", "ARMOR" } },
        ["2_t2"] = { ranked = { "STA", "ARMOR", "HEALTH", "SP", "STR", "INT", "HIT", "MANA_REGEN",
                                "MANA", "AGI", "CRIT" } },
        ["2_t3"] = { ranked = { "STR", "AP", "CRIT", "HIT", "AGI", "INT", "SP", "MANA_REGEN", "MANA",
                                "STA", "HEALTH", "ARMOR" } },
        -- Hunter: Beast Mastery, Marksmanship, Survival
        ["3_t0"] = { ranked = { "AGI", "AP", "HIT", "CRIT", "INT", "MANA_REGEN", "STA", "SPI", "MANA",
                                "ARMOR", "HEALTH" } },
        ["3_t1"] = { ranked = { "AGI", "AP", "HIT", "CRIT", "INT", "MANA_REGEN", "STA", "SPI", "MANA",
                                "HEALTH", "ARMOR" } },
        ["3_t2"] = { ranked = { "AGI", "AP", "HIT", "CRIT", "INT", "MANA_REGEN", "MANA", "STA", "SPI",
                                "HEALTH", "ARMOR" } },
        ["3_t3"] = { ranked = { "AGI", "AP", "CRIT", "HIT", "INT", "STA", "MANA_REGEN", "MANA", "SPI",
                                "HEALTH", "ARMOR" } },
        -- Rogue: Assassination, Combat, Subtlety
        ["4_t0"] = { ranked = { "AGI", "AP", "HIT", "CRIT", "STR", "STA", "ARMOR", "HEALTH" } },
        ["4_t1"] = { ranked = { "AGI", "AP", "CRIT", "HIT", "STR", "STA", "HEALTH", "ARMOR" } },
        ["4_t2"] = { ranked = { "AGI", "HIT", "AP", "CRIT", "STR", "STA", "HEALTH", "ARMOR" } },
        ["4_t3"] = { ranked = { "AGI", "AP", "CRIT", "HIT", "STR", "STA", "HEALTH", "ARMOR" } },
        -- Priest: Discipline, Holy, Shadow
        ["5_t0"] = { ranked = { "SP", "SHADOW_SP", "INT", "SPI", "HEAL", "MANA_REGEN", "MANA", "HIT",
                                "CRIT", "STA", "HEALTH", "ARMOR" } },
        ["5_t1"] = { ranked = { "HEAL", "INT", "SPI", "MANA_REGEN", "MANA", "SP", "CRIT", "STA",
                                "HEALTH", "ARMOR" } },
        ["5_t2"] = { ranked = { "HEAL", "SPI", "MANA_REGEN", "INT", "MANA", "CRIT", "STA", "HEALTH",
                                "ARMOR" } },
        ["5_t3"] = { ranked = { "SHADOW_SP", "SP", "HIT", "INT", "SPI", "MANA_REGEN", "MANA", "CRIT",
                                "STA", "HEALTH", "ARMOR" } },
        -- Shaman: Elemental, Enhancement, Restoration
        ["7_t0"] = { ranked = { "STR", "AP", "AGI", "CRIT", "HIT", "INT", "SP", "HEAL", "MANA_REGEN",
                                "SPI", "MANA", "STA", "ARMOR", "HEALTH" } },
        ["7_t1"] = { ranked = { "SP", "CRIT", "HIT", "INT", "MANA_REGEN", "MANA", "SPI", "STA", "HEALTH",
                                "ARMOR" } },
        ["7_t2"] = { ranked = { "STR", "AP", "CRIT", "HIT", "AGI", "INT", "MANA_REGEN", "MANA", "STA",
                                "HEALTH", "ARMOR" } },
        ["7_t3"] = { ranked = { "HEAL", "MANA_REGEN", "INT", "MANA", "CRIT", "SPI", "STA", "HEALTH",
                                "ARMOR" } },
        -- Mage: Arcane, Fire, Frost
        ["8_t0"] = { ranked = { "SP", "INT", "FROST_SP", "FIRE_SP", "HIT", "CRIT", "SPI", "MANA_REGEN",
                                "MANA", "STA", "HEALTH", "ARMOR" } },
        ["8_t1"] = { ranked = { "SP", "INT", "CRIT", "HIT", "MANA_REGEN", "SPI", "MANA", "FROST_SP",
                                "FIRE_SP", "STA", "HEALTH", "ARMOR" } },
        ["8_t2"] = { ranked = { "SP", "FIRE_SP", "HIT", "CRIT", "INT", "MANA_REGEN", "SPI", "MANA", "STA",
                                "HEALTH", "ARMOR" } },
        ["8_t3"] = { ranked = { "SP", "FROST_SP", "HIT", "CRIT", "INT", "MANA_REGEN", "SPI", "MANA",
                                "STA", "HEALTH", "ARMOR" } },
        -- Warlock: Affliction, Demonology, Destruction
        ["9_t0"] = { ranked = { "SP", "SHADOW_SP", "STA", "INT", "HIT", "CRIT", "FIRE_SP", "SPI",
                                "MANA_REGEN", "MANA", "HEALTH", "ARMOR" } },
        ["9_t1"] = { ranked = { "SHADOW_SP", "SP", "HIT", "STA", "INT", "SPI", "CRIT", "MANA_REGEN",
                                "MANA", "HEALTH", "ARMOR" } },
        ["9_t2"] = { ranked = { "SHADOW_SP", "SP", "STA", "HIT", "INT", "CRIT", "SPI", "MANA_REGEN",
                                "MANA", "HEALTH", "ARMOR" } },
        ["9_t3"] = { ranked = { "SHADOW_SP", "SP", "FIRE_SP", "HIT", "CRIT", "INT", "STA", "SPI",
                                "MANA_REGEN", "MANA", "HEALTH", "ARMOR" } },
        -- Druid: Balance, Feral Combat, Restoration
        ["11_t0"] = { ranked = { "STR", "AGI", "AP", "CRIT", "HIT", "INT", "SP", "HEAL", "MANA_REGEN",
                                 "SPI", "MANA", "STA", "ARMOR", "HEALTH" } },
        ["11_t1"] = { ranked = { "SP", "CRIT", "HIT", "INT", "SPI", "MANA_REGEN", "MANA", "STA",
                                 "HEALTH", "ARMOR" } },
        ["11_t2"] = { ranked = { "STR", "AGI", "AP", "CRIT", "HIT", "STA", "ARMOR", "HEALTH" } },
        ["11_t3"] = { ranked = { "HEAL", "MANA_REGEN", "SPI", "INT", "MANA", "CRIT", "STA", "HEALTH",
                                 "ARMOR" } },
    },
})

-- Forever's talent trees per class, in vanilla's tab order: index 1..3 is the "_t<index>" of
-- the keys above. Retail keys by spec id and names its specs from the client, so it has none.
-- Names, not a seed list: declared in one line so tools/seeds (docs/validate-seeds.md), which
-- reads every multi-line `KCM.SEED.X = KCM.PerClient({` block as a list to validate, skips it.
local FOREVER_TREES = {
    [1]  = { "Arms", "Fury", "Protection" },
    [2]  = { "Holy", "Protection", "Retribution" },
    [3]  = { "Beast Mastery", "Marksmanship", "Survival" },
    [4]  = { "Assassination", "Combat", "Subtlety" },
    [5]  = { "Discipline", "Holy", "Shadow" },
    [7]  = { "Elemental", "Enhancement", "Restoration" },
    [8]  = { "Arcane", "Fire", "Frost" },
    [9]  = { "Affliction", "Demonology", "Destruction" },
    [11] = { "Balance", "Feral Combat", "Restoration" },
}
KCM.SEED.STAT_TREES = KCM.PerClient({ retail = {}, forever = FOREVER_TREES })
