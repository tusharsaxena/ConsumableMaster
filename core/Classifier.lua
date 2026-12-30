-- Classifier.lua — Per-category match predicates.
--
-- Given an itemID, decide which of this client's single-pick categories (if
-- any) it belongs to. Used by:
--   * Selector (M5) — auto-discover bag items and slot them into categories.
--   * SlashCommands (/cm dump / /cm rank) — debug introspection.
--
-- Every predicate reads from TooltipCache (parsed tooltip) plus the numeric
-- classID / subClassID from GetItemInfoInstant (Consumable=0; subclass
-- Potion=1, Flask/Phial=3, Food & Drink=5). Those numbers are
-- locale-independent, so the category gate works on every client; the item's
-- subType DISPLAY string is localized and is deliberately NOT matched (Ka0s
-- Standard localization-§4). Healthstones are identified by hard-coded itemIDs
-- because they share the Potion subclass with everything else.
--
-- NOTE: the remaining English dependency is TooltipCache's tooltip-TEXT
-- parsing (heal/mana/stat magnitudes, the "Augment Rune" marker, weapon-
-- application effect). That is the addon's tracked English-only deviation
-- (docs/scope.md); this classifier no longer contributes to it.

local _, NS = ...
local KCM = NS
KCM.Classifier = KCM.Classifier or {}
local C = KCM.Classifier

-- ---------------------------------------------------------------------------
-- Constants
-- ---------------------------------------------------------------------------

-- Consumable subclasses. GetItemInfoInstant returns a locale-independent
-- numeric classID / subClassID alongside the item's subType DISPLAY string.
-- The display string is localized ("Potions" → "Tränke"/"Pociones"/…), so
-- matching it against English literals only works on an enUS client (Ka0s
-- Standard localization-§4 / anti-pattern #37). We key on the numbers instead.
-- classID 0 = Consumable; subclass 1 = Potion, 3 = Flask/Phial, 5 = Food & Drink.
local CLASS_CONSUMABLE = 0
local SC_ELIXIR    = 2
local SC_FLASK     = 3
local SC_SCROLL    = 4
local SC_FOODDRINK = 5
local SC_BANDAGE   = 7

-- The subclasses that read as a POTION, and the ones that are a weapon enchant
-- by subclass alone: two lists, picked once by client (clients-§5,
-- KCM.PerClient). WoW Forever keeps Retail's numbers and adds Draught 13,
-- matched like a Potion, and ItemenhancementTemporary 15; there a temporary
-- Item Enhancement (15) is a weapon enchant even though vanilla's wording
-- ("Increase sharp weapon damage by 2") has no "your ... weapon" for the
-- tooltip flag to read (Ketho/BlizzardInterfaceResources `forever` 1.60.1,
-- Resources/LuaEnum.lua; owner ruling 2026-11-08). Retail's lists are exactly
-- what it matched before the port: Potion alone, and no subclass shortcut.
local POTION_SUBCLASSES = KCM.PerClient({
    retail  = { [1] = true },
    forever = { [1] = true, [13] = true },
})
local WEAPON_ENHANCE_SUBCLASSES = KCM.PerClient({
    retail  = {},
    -- 15, the temporary enhancements, only: Forever reports 6 as "Permanent" (the Light Armor Kit,
    -- 2304, in the owner's dump of 2026-11-08), so 6 is never a weapon enchant (CM-F9).
    forever = { [15] = true },
})

-- WPN_ENCH's two Forever rules, picked once by client like the lists above.
-- `vanillaWording`: the stones, weightstones and oils Forever actually ships
-- are subclass 8 ("Other"), so tt.isVanillaWeaponEnhance (TooltipCache's read
-- of their Use: line, poisons left out) makes them weapon enchants. `never`:
-- subclass 6 is Forever's "Permanent" enhancement, so a Steel Weapon Chain
-- (6041, "Attaches a chain to your weapon") is no weapon enchant even though
-- Retail's "your ... weapon" flag reads it as one. Retail's table is empty, so
-- its WPN_ENCH reads the tooltip flag alone, exactly as before.
local WEAPON_ENHANCE_RULES = KCM.PerClient({
    retail  = {},
    forever = { vanillaWording = true, never = { [6] = true } },
})

-- Food's Forever rule, picked once by client: `wellFedIsStat` makes any Well Fed food or drink
-- (tt.isWellFed, "become well fed") Stat Food and keeps it out of FOOD and DRINK, whatever its buff.
-- Forever gives basic cooked food a Well Fed buff, often one no stat token reads (Bristle Whisker
-- Catfish 4593's "8 Fishing Skill", the owner's 2026-11-08 report; Stamina, Spirit). Retail's table
-- is empty, so its food classifies exactly as before (CM-F12).
local FOOD_RULES = KCM.PerClient({
    retail  = {},
    forever = { wellFedIsStat = true },
})

-- POISON's rule, picked once by client: `vanillaWording` admits a subclass-8 item whose Use: line
-- coats a weapon with poison (tt.isVanillaPoison), WoW Forever's rogue poisons (issue #47). Retail's
-- table is empty: its poisons are class spells (defaults/Defaults_Poison.lua), so its matcher admits
-- nothing and the bag scan files no item there.
local SC_OTHER = 8
local POISON_RULES = KCM.PerClient({
    retail  = {},
    forever = { vanillaWording = true },
})

local function wellFedStat(tt)
    return FOOD_RULES.wellFedIsStat == true and tt and tt.isWellFed == true
end

-- The matchers that classify on the subclass alone and skip the tooltip gate
-- (see C.Match): FLASK on both clients, and WoW Forever's ELIXIR, SCROLL and
-- BANDAGE, each one subclass with nothing else to tell apart.
local SUBCLASS_ONLY = { FLASK = true, ELIXIR = true, SCROLL = true, BANDAGE = true }

-- Healthstones look like potions subtype-wise but are always warlock-only.
-- Kept as a whitelist rather than a rule so classification stays O(1).
-- One list per client (clients-§5, issue #46): Retail's modern stone is no
-- Forever item, and Forever's vanilla ranks (Minor to Major, each with its two
-- Improved Healthstone variants) are no Retail stone. HS matches on this
-- whitelist alone, so Forever's list carries every rank, not only the seeded
-- top tier per band. tools/seeds/seeds.py writes Forever's block with the seed.
local HEALTHSTONE_IDS = KCM.PerClient({
    retail = {
        [5512]   = true,  -- Classic healthstone (legacy fallback)
        [224464] = true,  -- Modern healthstone (auto-scales with warlock level)
    },
    forever = {
        [5509] = true,  -- Healthstone; added from the 2026-11-27 wago.tools validation (1.60.1.71139); Evidence: DB2 (crafted)
        [5510] = true,  -- Greater Healthstone; added from the 2026-11-27 wago.tools validation (1.60.1.71139); Evidence: DB2 (crafted)
        [5511] = true,  -- Lesser Healthstone; added from the 2026-11-27 wago.tools validation (1.60.1.71139); Evidence: DB2 (crafted)
        [5512] = true,  -- Minor Healthstone; added from the 2026-11-27 wago.tools validation (1.60.1.71139); Evidence: DB2 (crafted)
        [9421] = true,  -- Major Healthstone; added from the 2026-11-27 wago.tools validation (1.60.1.71139); Evidence: DB2 (crafted)
        [19004] = true,  -- Minor Healthstone; added from the 2026-11-27 wago.tools validation (1.60.1.71139); Evidence: DB2 (crafted)
        [19005] = true,  -- Minor Healthstone; added from the 2026-11-27 wago.tools validation (1.60.1.71139); Evidence: DB2 (crafted)
        [19006] = true,  -- Lesser Healthstone; added from the 2026-11-27 wago.tools validation (1.60.1.71139); Evidence: DB2 (crafted)
        [19007] = true,  -- Lesser Healthstone; added from the 2026-11-27 wago.tools validation (1.60.1.71139); Evidence: DB2 (crafted)
        [19008] = true,  -- Healthstone; added from the 2026-11-27 wago.tools validation (1.60.1.71139); Evidence: DB2 (crafted)
        [19009] = true,  -- Healthstone; added from the 2026-11-27 wago.tools validation (1.60.1.71139); Evidence: DB2 (crafted)
        [19010] = true,  -- Greater Healthstone; added from the 2026-11-27 wago.tools validation (1.60.1.71139); Evidence: DB2 (crafted)
        [19011] = true,  -- Greater Healthstone; added from the 2026-11-27 wago.tools validation (1.60.1.71139); Evidence: DB2 (crafted)
        [19012] = true,  -- Major Healthstone; added from the 2026-11-27 wago.tools validation (1.60.1.71139); Evidence: DB2 (crafted)
        [19013] = true,  -- Major Healthstone; added from the 2026-11-27 wago.tools validation (1.60.1.71139); Evidence: DB2 (crafted)
    },
})

-- Vantus runes share a generic subType, so match by itemID like healthstones.
-- Each raid tier's universal rune, in both crafting qualities; keep in sync with Defaults_Vantus.lua.
local VANTUS_IDS = {
    [245880] = true,  -- Vantus Rune: Radiant
    [245879] = true,  -- Vantus Rune: Radiant; added from the 2026-12-30 wago.tools validation (12.1.7.71586); Evidence: AH
    [272194] = true,  -- Vantus Rune: Tides; added from the 2026-12-30 wago.tools validation (12.1.7.71586); Evidence: AH
    [272195] = true,  -- Vantus Rune: Tides; added from the 2026-12-30 wago.tools validation (12.1.7.71586); Evidence: AH
}

-- Augment runes carry an "Augment Rune" tooltip marker (tt.isAugmentRune),
-- so match by tooltip like weapon enhancements — this auto-discovers future
-- runes. Reusable ("permanent") runes are NOT tooltip-distinguishable, so
-- they're an explicit set, mirroring VANTUS_IDS. Keep in sync with
-- Defaults_AugRune.lua.
local REUSABLE_AUG_IDS = {
    [243191] = true,  -- Ethereal Augment Rune        (TWW 11.2)
    [211495] = true,  -- Dreambound Augment Rune      (DF 10.2)
    [190384] = true,  -- Eternal Augment Rune         (SL 9.2)
    [174906] = true,  -- Lightning-Forged Augment Rune (BfA 8.3)
    [153023] = true,  -- Lightforged Augment Rune     (Legion 7.3)
}

-- Combat potions have a short buff (≤60s). Flasks/elixirs run for minutes
-- to hours. This threshold separates "use-in-fight" from "pre-buff".
local CMBT_POT_MAX_DURATION = 60

-- ---------------------------------------------------------------------------
-- Tooltip helpers
-- ---------------------------------------------------------------------------

local function hasHeal(tt)
    return (tt.healValue and tt.healValue > 0)
        or (tt.healValueAvg and tt.healValueAvg > 0)
        or (tt.healPct and tt.healPct > 0)
end

local function hasMana(tt)
    return (tt.manaValue and tt.manaValue > 0)
        or (tt.manaValueAvg and tt.manaValueAvg > 0)
        or (tt.manaPct and tt.manaPct > 0)
end

-- ---------------------------------------------------------------------------
-- Matchers — keyed by category key (uppercase, matches Categories.LIST).
-- Signature: (itemID, tt, sub) -> boolean, where `sub` is the item's
-- consumable subClassID (or nil if the item isn't a Consumable).
-- ---------------------------------------------------------------------------

local matchers = {
    FOOD = function(_, tt, sub)
        return sub == SC_FOODDRINK and hasHeal(tt) and not tt.hasStatBuff and not wellFedStat(tt)
    end,
    DRINK = function(_, tt, sub)
        return sub == SC_FOODDRINK and hasMana(tt) and not tt.hasStatBuff and not wellFedStat(tt)
    end,
    STAT_FOOD = function(_, tt, sub)
        return sub == SC_FOODDRINK and (tt.hasStatBuff or wellFedStat(tt)) and not tt.isFeast
    end,
    HP_POT = function(_, tt, sub)
        return POTION_SUBCLASSES[sub] == true and hasHeal(tt) and not tt.hasStatBuff
    end,
    MP_POT = function(_, tt, sub)
        return POTION_SUBCLASSES[sub] == true and hasMana(tt) and not tt.hasStatBuff
    end,
    HS = function(itemID)
        return HEALTHSTONE_IDS[itemID] == true
    end,
    -- Combat potion = Potion subtype + short buff + not healing/mana. We
    -- deliberately do NOT require `hasStatBuff`: Midnight potions like
    -- "Potion of Recklessness" describe their effect as "increases damage
    -- dealt" rather than a stat rating, so the tooltip stat parser finds
    -- nothing. Any short-duration Potion that doesn't restore HP/mana is a
    -- combat potion by elimination. A protection potion (an absorb against one
    -- school, PROT_POT) is never one, whatever its duration.
    CMBT_POT = function(_, tt, sub)
        return POTION_SUBCLASSES[sub] == true
           and not hasHeal(tt)
           and not hasMana(tt)
           and not tt.absorbSchool
           and (tt.buffDurationSec or 0) > 0
           and tt.buffDurationSec <= CMBT_POT_MAX_DURATION
    end,
    -- WoW Forever only (defaults/Categories.lua): a potion or draught that
    -- absorbs one magic school's damage ("Absorbs 1950 to 3250 fire damage.").
    PROT_POT = function(_, tt, sub)
        return POTION_SUBCLASSES[sub] == true
           and tt.absorbSchool ~= nil
           and (tt.absorbValue or 0) > 0
    end,
    -- WoW Forever only: one subclass each, no tooltip needed (SUBCLASS_ONLY).
    ELIXIR = function(_, _, sub)
        return sub == SC_ELIXIR
    end,
    SCROLL = function(_, _, sub)
        return sub == SC_SCROLL
    end,
    BANDAGE = function(_, _, sub)
        return sub == SC_BANDAGE
    end,
    FLASK = function(_, _, sub)
        return sub == SC_FLASK
    end,
    -- Weapon enhancements (oils, whetstones, weightstones) all report subclass
    -- 8 (classID 0 / "Other"), a catch-all too broad to key on. They
    -- are identified by the tooltip's weapon-application effect — "Coat your
    -- weapon", "Sharpens your bladed weapon", "Weights your … weapon" — captured
    -- as tt.isWeaponEnhance by TooltipCache. Covers stat and proc effects.
    --
    -- On WoW Forever an Item Enhancement subclass is a weapon enchant on its own
    -- (WEAPON_ENHANCE_SUBCLASSES); Retail's list is empty, so there only the
    -- tooltip flag decides, as before. Forever also reads its own wording flag
    -- and never admits a permanent enhancement (WEAPON_ENHANCE_RULES).
    WPN_ENCH = function(_, tt, sub)
        local rules = WEAPON_ENHANCE_RULES
        if rules.never and rules.never[sub] then return false end
        return (tt and tt.isWeaponEnhance == true)
            or (rules.vanillaWording == true and tt and tt.isVanillaWeaponEnhance == true)
            or WEAPON_ENHANCE_SUBCLASSES[sub] == true
    end,
    -- WoW Forever's rogue poisons (POISON_RULES above); never on Retail.
    POISON = function(_, tt, sub)
        return POISON_RULES.vanillaWording == true and sub == SC_OTHER
            and tt and tt.isVanillaPoison == true
    end,
    AUG_RUNE = function(_, tt)
        return tt and tt.isAugmentRune == true
    end,
    VANTUS = function(itemID)
        return VANTUS_IDS[itemID] == true
    end,
}

-- ---------------------------------------------------------------------------
-- Public API
-- ---------------------------------------------------------------------------

-- HS matches by itemID alone — returns true even before tooltip data loads.
-- Useful because the auto-discovery pass wants to pick up healthstones the
-- moment they land in bags.
local function isHealthstone(itemID)
    return HEALTHSTONE_IDS[itemID] == true
end

-- The item's numeric classID / subClassID, or nil when the client cannot
-- resolve them yet.
--
-- GetItemInfoInstant is synchronous and reads the client's item DB without a
-- server round-trip. GetItemInfo would work too (classID/subClassID are its
-- 12th/13th returns), but can briefly return nil for items whose full metadata
-- hasn't arrived — and discovery runs on PLAYER_ENTERING_WORLD, when that race
-- is live. We key on the numbers, not the localized subType display string
-- (localization-§4).
local function classOf(itemID)
    if C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(itemID)
        return classID, subClassID
    end
    local _, _, _, _, _, _, _, _, _, _, _, classID, subClassID = KCM.Compat.GetItemInfo(itemID)
    return classID, subClassID
end

-- Tri-state: true, false, or nil when the item's class is not resolvable yet.
--
-- The nil case is load-bearing for callers that DELETE state on a negative —
-- Selector's discovered sweep runs during the same load race classOf documents,
-- and treating "don't know" as "not a consumable" would collect good entries.
-- Ask `IsConsumable(id) == false` for a definite negative, never `not …`.
function C.IsConsumable(itemID)
    if not itemID then return nil end
    local classID = classOf(itemID)
    if not classID then return nil end
    return classID == CLASS_CONSUMABLE
end

function C.Match(catKey, itemID)
    if not catKey or not itemID then return false end
    local fn = matchers[catKey]
    if not fn then return false end

    if catKey == "HS" then
        return isHealthstone(itemID)
    end
    if catKey == "VANTUS" then
        return VANTUS_IDS[itemID] == true
    end

    local classID, subClassID = classOf(itemID)
    if not classID then return false end

    -- Only a Consumable can belong to a managed category — oils, whetstones,
    -- runes, potions, food and drums all live under classID 0.
    --
    -- This gate is what keeps a CRAFTING RECIPE out. A recipe's tooltip embeds
    -- the crafted item's full text, so "Formula: Smuggler's Enchanted Edge"
    -- (classID 9) carries the oil's "Coat your weapon" line and TooltipCache
    -- flags it isWeaponEnhance. The two tooltip-only matchers (WPN_ENCH,
    -- AUG_RUNE) read no subclass, so without this they admitted the recipe and
    -- auto-discovery filed it under Weapon Enchant — where it outranked the
    -- real oils, being the one thing actually in the player's bags.
    --
    -- Keyed on the numeric classID, never on the localized "Formula:" /
    -- "Recipe:" name prefix or the "Crafting Reagent" line: those are display
    -- strings and matching them would put this file back inside the addon's
    -- English-only deviation (localization-§4), which its header records it
    -- having left. The class gate also covers every other item that embeds
    -- another item's tooltip, not just recipes.
    if classID ~= CLASS_CONSUMABLE then return false end

    -- subClassID is only meaningful within its classID (Armor subclass 6 is a
    -- Shield; Weapon subclass 6 is a Polearm). Past the gate above the item is
    -- always a Consumable, so the matchers' `sub` is always in that namespace.
    local sub = subClassID

    -- FLASK classification reads the subclass only, so skip the tooltip gate.
    -- On /reload, C_TooltipInfo.GetItemByID can return empty lines for
    -- seconds even after GetItemInfoInstant already resolves the class, and
    -- GET_ITEM_INFO_RECEIVED does not fire for items the client already
    -- had cached — so the bulk PEW / BAG_UPDATE_DELAYED passes would both
    -- skip the item and never retry. Classifying on the subclass alone makes
    -- FLASK discovery deterministic on the first bag scan. WPN_ENCH can't use
    -- this shortcut — its subclass 8 ("Other") is uninformative — so it flows
    -- to the tooltip-gated path below and hydrates through the same retry seam.
    -- WoW Forever's ELIXIR, SCROLL and BANDAGE take the same shortcut, for the
    -- same reason (SUBCLASS_ONLY).
    if SUBCLASS_ONLY[catKey] then
        return fn(itemID, nil, sub) == true
    end

    local tt = KCM.TooltipCache and KCM.TooltipCache.Get(itemID)
    if not tt or tt.pending then return false end

    return fn(itemID, tt, sub) == true
end

-- A definite answer to "does `catKey` admit `itemID`?": true or false only once the client has
-- resolved the item's class and, for a tooltip-read category, its tooltip has loaded (a TooltipCache
-- entry that is not pending). nil while either is still in flight, and for a category with no
-- matcher (seed-only ones), so a caller sweeping stored entries never drops one mid-load (CM-F13).
function C.MatchDefinite(catKey, itemID)
    if not (catKey and itemID and matchers[catKey]) then return nil end
    local classID = classOf(itemID)
    if not classID then return nil end
    if classID == CLASS_CONSUMABLE and catKey ~= "HS" and catKey ~= "VANTUS" and not SUBCLASS_ONLY[catKey] then
        local tt = KCM.TooltipCache and KCM.TooltipCache.Get(itemID)
        if not tt or tt.pending then return nil end
    end
    return C.Match(catKey, itemID) == true
end

function C.MatchAny(itemID)
    local hits = {}
    if not itemID or not KCM.Categories or not KCM.Categories.LIST then
        return hits
    end
    -- Composite categories (HP_AIO, MP_AIO) compose other categories' picks
    -- and don't have matchers; skipping them avoids a wasted C.Match per
    -- bag item per discovery pass.
    for _, cat in ipairs(KCM.Categories.LIST) do
        if not cat.composite and C.Match(cat.key, itemID) then
            table.insert(hits, cat.key)
        end
    end
    return hits
end

-- Reusable augment runes are not consumed on use. The Ranker uses this to
-- break score ties toward the reusable rune. Explicit set — no tooltip signal.
function C.IsReusableAugRune(itemID)
    return REUSABLE_AUG_IDS[itemID] == true
end
