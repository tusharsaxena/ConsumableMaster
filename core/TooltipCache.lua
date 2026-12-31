-- TooltipCache.lua — Lazy tooltip parsing + session-scoped cache.
--
-- Retail Midnight uses C_TooltipInfo.GetItemByID(itemID) to fetch structured
-- tooltip data without showing a real tooltip frame. We parse each line's
-- leftText with Lua patterns and also fetch static fields (minLevel, name)
-- from GetItemInfo.
--
-- Entry fields (all optional unless noted):
--   -- Healing / Mana (flat)
--   healValue, healValueAvg        -- HP pots, flat-value food
--   manaValue, manaValueAvg        -- MP pots, flat-value drink
--   -- Healing / Mana (Midnight %-based food & drink)
--   healPct, manaPct               -- % of max per tick (e.g. 7 for "7%")
--   isPctPerSecond                 -- true if "every second" appears alongside pct
--   pctOverDurationSec             -- duration of the % regen (distinct from buff)
--   -- Heal / mana over time (flat HOT pots: "Restores N health over X sec")
--   healOverSec, manaOverSec       -- duration of the flat HOT effect in seconds
--   -- Stat buffs
--   statBuffs = { {stat="MASTERY", amount=935}, ... }
--   hasStatBuff                    -- true if any statBuffs captured
--   -- Metadata
--   buffDurationSec                -- Well-Fed / flask / stat-buff duration
--   isConjured, isFeast, isWeaponEnhance  -- classifier flags
--   isAugmentRune                  -- true if tooltip carries the "Augment Rune" marker
--   weaponAffinity                 -- "bladed" | "blunt" | "any" (weapon enhance only)
--   -- Vanilla wording (WoW Forever's items; each new field is read by a
--   -- Forever-only category or path, and Retail's fields above are unchanged)
--   absorbValue, absorbSchool      -- "Absorbs 1950 to 3250 fire damage." -> 2600, "fire"
--   effectValue                    -- largest "Increases <x> by N" amount on any line
--                                     (a no-stat scroll's or elixir's value)
--   weaponWordAffinity             -- "bladed" | "blunt" from a line that names a
--                                     weapon without Retail's "your ... weapon"
--                                     ("Increase sharp weapon damage by 2")
--   isVanillaWeaponEnhance         -- a Forever stone, weightstone or oil Use: line
--                                     (never a poison); read by WPN_ENCH on Forever only
--   weaponEnhanceValue             -- its "by N" (stones) or "by up to N" (oils)
--   isVanillaPoison                -- a Forever rogue poison's Use: line ("Coats a weapon
--                                     with poison ..."); read by POISON on Forever only
--   poisonChance                   -- its "Each strike has a N% chance" N
--   A bandage's "Heals N damage over X sec." is a flat heal: healValue and
--   healOverSec, like a heal-over-time potion's.
--   minLevel                       -- required player level (0 if none)
--   maxLevel                       -- maximum player level the item/effect works at,
--                                     parsed from tooltip text; nil when uncapped
--   itemName                       -- plain name for friendly dumps
--   pending = true                 -- tooltip data not loaded yet; retry later
--   effectless = true              -- a consumable whose delivered body parsed no effect, finalized
--                                     after BODY_TRIES moments rather than held pending forever
--
-- When C_TooltipInfo returns nothing yet, the entry is cached with
-- `pending = true`, which is the whole record of pendingness — a later Get()
-- sees it and re-fetches. core/ConsumableMaster.lua registers
-- GET_ITEM_INFO_RECEIVED (`:OnItemInfoReceived`) to call Invalidate(itemID)
-- and request a recompute.

local _, NS = ...
local KCM = NS
KCM.TooltipCache = KCM.TooltipCache or {}
local TC = KCM.TooltipCache

-- ---------------------------------------------------------------------------
-- Patterns (English-only per project scope)
-- ---------------------------------------------------------------------------

local PATTERNS = {
    -- Flat heal / mana (legacy / classic)
    healRange = "Restores ([%d,]+) to ([%d,]+) health",
    healFlat  = "Restores ([%d,]+) health",
    manaRange = "Restores ([%d,]+) to ([%d,]+) mana",
    manaFlat  = "Restores ([%d,]+) mana",
    -- Combined flat food-and-drink, e.g. "Restores 35,000 health and 30,000
    -- mana over 20 sec" (Chalcocite Lava Cake). The mana clause is introduced
    -- by "and", not "Restores", so `manaFlat`'s "Restores"-anchored pattern
    -- misses it. The health side is still captured by `healFlat`'s prefix
    -- match; this pattern recovers the mana side so the item classifies as
    -- both Food and Drink.
    manaCombinedFlat = "health and ([%d,]+) mana",
    -- A vanilla bandage: "Heals 1104 damage over 8 sec." The heal is flat.
    healDamage = "Heals ([%d,]+) damage",

    -- A vanilla protection potion: "Absorbs 1950 to 3250 fire damage. Lasts
    -- 1 hr." One magic school, named between the amount and "damage"; the
    -- school is checked against ABSORB_SCHOOLS so "Absorbs 500 damage" (no
    -- school) is not one.
    absorbRange = "Absorbs ([%d,]+) to ([%d,]+) (%a+) damage",
    absorbFlat  = "Absorbs ([%d,]+) (%a+) damage",

    -- An effect's size in vanilla wording, for an item whose stat (armor,
    -- maximum health, spell damage) is not one of STAT_TOKENS: "Increases
    -- armor by 60 for 30 min.", "Increases spell damage by up to 20".
    increaseUpTo = "[Ii]ncreases?%s.-by up to ([%d,]+)",
    increaseBy   = "[Ii]ncreases?%s.-by ([%d,]+)",

    -- Midnight %-based food/drink. Test combined first because
    -- "...of your maximum health and mana" contains "...of your maximum health"
    -- as a prefix.
    pctCombined = "Restores%s+([%d%.]+)%%%s+of your maximum health and mana",
    pctHealth   = "Restores%s+([%d%.]+)%%%s+of your maximum health",
    pctMana     = "Restores%s+([%d%.]+)%%%s+of your maximum mana",

    -- Flags
    conjuredExact = "^Conjured Item$",
    feastSubstr   = "Feast",
    perSecond     = "every second",
    cooldownSub   = "Cooldown",     -- skip duration parse on cooldown lines

    -- Maximum-level caps. Two real phrasings: the self-restriction ("Cannot be
    -- used by players higher than level 90." — Emergency Soul Link) and the
    -- drums' affect cap ("Does not affect allies above level 50."). Both
    -- reduce to a bare number after a "higher than level" / "above level"
    -- lead-in, so match that much and stay indifferent to the rest of the
    -- sentence.
    maxLevelHigher = "higher than level (%d+)",
    maxLevelAbove  = "above level (%d+)",


    -- Duration tokens (lenient — match "N unit" anywhere in the line so that
    -- phrasings like "for 30 sec", "over 20 sec", "for the next 1 hour",
    -- "for 1 hrs", and "lasts 30 min" all work). `durHr` handles the "hr" /
    -- "hrs" abbreviation Midnight uses; `durHour` still handles the full
    -- word "hour" / "hours" from legacy tooltips. Prefix matching means
    -- "min" / "mins" / "minutes" and "sec" / "secs" / "seconds" all resolve.
    durHour = "([%d,]+)%s+hour",
    durHr   = "([%d,]+)%s+hr",
    durMin  = "([%d,]+)%s+min",
    durSec  = "([%d,]+)%s+sec",
}

-- Stat names in tooltip text → canonical tag used by Ranker + StatPriority.
-- Longest token first to avoid any sub-token shadowing.
local STAT_TOKENS = {
    { token = "Critical Strike", tag = "CRIT"        },
    { token = "Attack Power",    tag = "AP"          },
    { token = "Spell Power",     tag = "SP"          },
    { token = "Primary Stat",    tag = "PRIMARY"     },
    { token = "Versatility",     tag = "VERSATILITY" },
    { token = "Intellect",       tag = "INT"         },
    { token = "Strength",        tag = "STR"         },
    { token = "Mastery",         tag = "MASTERY"     },
    { token = "Agility",         tag = "AGI"         },
    { token = "Haste",           tag = "HASTE"       },
}

-- The schools a protection potion absorbs. Physical is not one: vanilla's
-- physical "protection" is Greater Stoneshield's armor, which absorbs nothing.
local ABSORB_SCHOOLS = {
    fire = true, frost = true, nature = true, shadow = true, arcane = true, holy = true,
}

local function toNumberCommas(s)
    if not s then return nil end
    return tonumber((s:gsub(",", "")))
end

-- Whether a line carries one of the negation words that both confirmed
-- max-level-cap phrasings use ("Cannot be used by...", "Does not affect...").
-- Required alongside maxLevelHigher/maxLevelAbove — see the comment on those
-- patterns for why a bare "above level N" / "higher than level N" substring
-- is not enough on its own.
local function hasNegation(line)
    return line:find("[Cc]annot ", 1, false) ~= nil
        or line:find("[Dd]oes not ", 1, false) ~= nil
        or line:find("[Cc]an't ", 1, false) ~= nil
        or line:find("[Dd]oesn't ", 1, false) ~= nil
end

-- WoW tooltips can include two things that break naive pattern matching:
--   1. Non-breaking space (U+00A0, bytes 0xC2 0xA0) between number and unit.
--      Lua's %s class does NOT match NBSP, so we normalize it to a space.
--   2. Grammar-number escape "|4<singular>:<plural>;" which the client
--      normally substitutes based on the preceding count — but
--      C_TooltipInfo returns the RAW template. E.g. "for 1 |4hour:hrs;"
--      needs to become "for 1 hrs" so our duration patterns ("[%d,]+%s+hr"
--      etc.) match. We always pick the plural side; both singular and
--      plural forms share the same prefix our patterns care about
--      (hr/min/sec).
local function normalizeTooltipText(s)
    s = s:gsub("\194\160", " ")
    s = s:gsub("|4([^:]-):([^;]-);", "%2")
    return s
end

-- ---------------------------------------------------------------------------
-- Cache state
-- ---------------------------------------------------------------------------

-- A pending entry is recorded in `cache` itself, with `pending = true`, so a
-- re-`Get()` re-fetches it. There is no separate pending set to keep in step.
local cache = {}

-- How many distinct moments a consumable whose tooltip body has arrived (more than the name line)
-- may still parse no effect before Get() finalizes it as effectless instead of pending.
local BODY_TRIES = 3
TC.BODY_TRIES = BODY_TRIES

function TC.Invalidate(itemID)
    cache[itemID] = nil
end

function TC.InvalidateAll()
    cache = {}
end

-- ---------------------------------------------------------------------------
-- Line-level parsers
-- ---------------------------------------------------------------------------

-- Words that, right after a number, make it a duration (parseStatBuffs).
local DURATION_WORD = { min = true, mins = true, minute = true, minutes = true, sec = true, secs = true,
    second = true, seconds = true, hr = true, hrs = true, hour = true, hours = true, day = true, days = true }

local function parseRetailStatBuffs(line, result)
    local seen = {}  -- dedupe per-line per-stat
    for _, entry in ipairs(STAT_TOKENS) do
        if not seen[entry.tag] then
            local tok = entry.token
            local forward = tok .. "[^%d]+([%d,]+)%s*(%a*)" -- "Mastery ... 935"
            local reverse = "([%d,]+)%s+" .. tok           -- "935 Mastery"
            local amt, unit = line:match(forward)
            -- A forward match that lands on a duration is the buff's length, not its amount:
            -- Forever's "gain 10 Attack Power for 15 min" read 15 (CM-F9). The reverse form answers.
            if amt and DURATION_WORD[(unit or ""):lower()] then amt = nil end
            amt = amt or line:match(reverse)
            if amt then
                local n = toNumberCommas(amt)
                if n and n > 0 then
                    table.insert(result.statBuffs, { stat = entry.tag, amount = n })
                    result.hasStatBuff = true
                    seen[entry.tag] = true
                end
            end
        end
    end

    -- Wildcard: "<amount> of your highest secondary stat". The stat is
    -- resolved at score time from the active spec's secondary priority, so
    -- we record a synthetic TOP_SECONDARY entry rather than a concrete
    -- stat tag. Ranker.statWeight knows how to weight it.
    local wild = line:match("([%d,]+)%s+of your highest secondary stat")
    if wild then
        local n = toNumberCommas(wild)
        if n and n > 0 then
            table.insert(result.statBuffs, { stat = "TOP_SECONDARY", amount = n })
            result.hasStatBuff = true
        end
    end
end

-- ---------------------------------------------------------------------------
-- WoW Forever's stat buffs, in vanilla wording (issue #48)
-- ---------------------------------------------------------------------------
--
-- A SECOND parser, picked once by client below, so Retail's (parseRetailStatBuffs)
-- is untouched. It reads the tags of Forever's stat set (core/SpecHelper.lua
-- SpecHelper.STATS) off the LOWERCASED line, because vanilla capitalizes the same
-- stat both ways ("Increases Spell Damage by 7", "increase spell damage by up to
-- 15"). Wordings, verbatim from Forever's own tooltips (ConsumableMasterProbeDB,
-- 498 items, 2026-11-27):
--   "Increases Strength by 4 for 1 hrs"        "Increases the target's Stamina by 4"
--   "Drink to increase your Spirit by 10"      "gain 6 Attack Power for 15 min"
--   "Increases spell damage by up to 20"       "Increases spell fire damage by up to 10"
--   "increase healing done by spells and effects by up to 10"  "gain 2 Healing Power"
--   "Increases Spell Healing by 13"            "Increases armor by 150"
--   "Increases the player's maximum health by 27"  "regenerate 3 mana every 5 sec"
--   "gain 6 Stamina and Spirit for 15 min"     "increasing your chance to hit with spells by 0.5%"
--   "Increases your Intellect by 4 and decreases your Stamina by 5" (a penalty: -5)
-- Longest token first within a tag; one buff per tag per line.
local VANILLA_STAT_TOKENS = {
    { token = "fire%-spell%-damage",           tag = "FIRE_SP"   },
    { token = "frost%-spell%-damage",          tag = "FROST_SP"  },
    { token = "shadow%-spell%-damage",         tag = "SHADOW_SP" },
    { token = "damage done by magical spells", tag = "SP"        },
    { token = "spell damage",                  tag = "SP"        },
    { token = "spell power",                   tag = "SP"        },
    { token = "healing power",                 tag = "HEAL"      },
    { token = "spell healing",                 tag = "HEAL"      },
    { token = "healing done",                  tag = "HEAL"      },
    -- A wizard oil's "spell damage and healing by up to 8" is both.
    { token = "damage and healing",            tag = "HEAL"      },
    { token = "attack power",                  tag = "AP"        },
    { token = "critical strike",               tag = "CRIT"      },
    { token = "chance to hit",                 tag = "HIT"       },
    { token = "maximum health",                tag = "HEALTH"    },
    { token = "maximum mana",                  tag = "MANA"      },
    { token = "strength",                      tag = "STR"       },
    { token = "agility",                       tag = "AGI"       },
    { token = "intellect",                     tag = "INT"       },
    { token = "stamina",                       tag = "STA"       },
    { token = "spirit",                        tag = "SPI"       },
    { token = "armor",                         tag = "ARMOR"     },
}

-- Mana every five seconds reads amount-first only ("regenerate 6 mana every 5 sec",
-- an oil's "restores 5 mana to the caster every 5 seconds", "12 mana per 5 sec").
local MANA_REGEN_FORMS = {
    "(%d[%d,%.]*) mana every", "(%d[%d,%.]*) mana to the caster every", "(%d[%d,%.]*) mana per 5",
}

-- One school's spell damage, rewritten to a single word before the tokens run, so
-- the school-agnostic "spell damage" token cannot also read it: "spell fire
-- damage" and "fire spell damage" and "damage done by Fire spells" all become
-- "fire-spell-damage". A protection potion's "3250 fire damage" names no spell and
-- is left alone. Holy, nature and arcane are rewritten too, but no token reads
-- them: an Elixir of Holy or Nature Power must not pass as school-agnostic SP and
-- outrank the school a caster actually uses (C4 review, 2026-11-27).
local SPELL_SCHOOLS = { "fire", "frost", "shadow", "holy", "nature", "arcane" }

local function vanillaLine(line)
    local low = line:lower():gsub("spell (%a+) damage", "%1 spell damage")
    for _, school in ipairs(SPELL_SCHOOLS) do
        low = low:gsub(school .. " spell damage", school .. "-spell-damage")
                 :gsub("damage done by " .. school .. " spells", school .. "-spell-damage")
    end
    return low
end

-- A vanilla number may be a fraction ("by 0.5%") or carry a trailing period.
local function toNumberLoose(s)
    if not s then return nil end
    return tonumber((s:gsub(",", "")))
end

-- One token's amount on a lowercased line: a "decreases ... <stat> by N" penalty
-- first (negative), then the forward "<stat> ... by N" form, then the reverse
-- "N <stat>", then the paired "gain 6 Stamina and Spirit" form that names the
-- amount once for two stats. The forward form needs its " by ": without it a camp
-- item's "gain 71 Armor and 2 increase to all stats" read 2 armor.
local function vanillaAmount(low, tok)
    local dec = low:match("decreases?[^%d]-" .. tok .. "[^%d]-(%d[%d,%.]*)")
    if dec then
        local n = toNumberLoose(dec)
        return n and -n
    end
    local amt, unit = low:match(tok .. "[^%d]- by [^%d]-(%d[%d,%.]*)%s*(%a*)")
    if amt and DURATION_WORD[unit or ""] then amt = nil end
    amt = amt or low:match("(%d[%d,%.]*)%s+" .. tok) or low:match("(%d[%d,%.]*)%s+%a+ and " .. tok)
    return toNumberLoose(amt)
end

local function addBuff(result, stat, n)
    table.insert(result.statBuffs, { stat = stat, amount = n })
    result.hasStatBuff = true
end

local function parseVanillaStatBuffs(line, result)
    local low = vanillaLine(line)
    local seen = {}
    for _, entry in ipairs(VANILLA_STAT_TOKENS) do
        if not seen[entry.tag] and low:find(entry.token) then
            local n = vanillaAmount(low, entry.token)
            if n and n ~= 0 then
                addBuff(result, entry.tag, n)
                seen[entry.tag] = true
            end
        end
    end
    for _, form in ipairs(MANA_REGEN_FORMS) do
        local n = toNumberLoose(low:match(form))
        if n and n > 0 then return addBuff(result, "MANA_REGEN", n) end
    end
end

-- The stat parser this client reads, picked ONCE (clients-§5, KCM.PerClient):
-- Retail's tokens and wildcard, exactly as before, or Forever's vanilla wording.
local parseStatBuffs = KCM.PerClient({
    retail  = parseRetailStatBuffs,
    forever = parseVanillaStatBuffs,
})

-- Strip any balanced-parentheses block that mentions "cooldown" (any case).
-- Flask / potion tooltips commonly render buff duration and cooldown on a
-- single line, e.g.
--   "Increase your Critical Strike by 1515 for 1 hour. (3 Sec Cooldown)"
-- If we don't remove the paren block, we either skip the whole line (losing
-- "1 hour") or mis-parse "3 sec" as the buff duration.
local function stripCooldownNotes(line)
    return (line:gsub("%b()", function(group)
        if group:lower():find("cooldown", 1, true) then return "" end
        return group
    end))
end

-- Duration units in precedence order: hour/hr beats min beats sec, so a line
-- carrying several ("1 hour ... 3 sec") reports the largest unit's value. Only
-- the seconds form takes part in the "over N sec" routing below.
local DUR_UNITS = {
    { pat = PATTERNS.durHour, mult = 3600 },
    { pat = PATTERNS.durHr,   mult = 3600 },
    { pat = PATTERNS.durMin,  mult = 60   },
    { pat = PATTERNS.durSec,  mult = 1, isSec = true },
}

-- First unit that matches wins, in DUR_UNITS order.
local function matchDuration(cleaned)
    for _, unit in ipairs(DUR_UNITS) do
        local cap = cleaned:match(unit.pat)
        if cap then return toNumberCommas(cap) * unit.mult, unit.isSec end
    end
end

-- Prefer the longest duration seen (flasks: 1 hour vs unrelated "30 sec"
-- elsewhere). The comparison reads the accumulating result, so it holds across
-- every line of one tooltip, not just within a line.
local function noteLongestBuff(result, n)
    if not result.buffDurationSec or n > result.buffDurationSec then
        result.buffDurationSec = n
    end
end

-- "over N sec" always indicates channel / regen duration, not a buff. Keep it
-- out of buffDurationSec; record as pctOverDurationSec for %-based regen and as
-- healOverSec / manaOverSec for flat-value HOT pots ("Restores 265,420 health
-- over 20 sec") so the Ranker can distinguish immediate-heal vs heal-over-time
-- pots. The three tests are independent: one line can set several.
local function noteOverDuration(result, n)
    if result.healPct or result.manaPct then
        result.pctOverDurationSec = n
    end
    if result.healValue or result.healValueAvg then
        result.healOverSec = n
    end
    if result.manaValue or result.manaValueAvg then
        result.manaOverSec = n
    end
end

local function parseDuration(line, result)
    local cleaned = stripCooldownNotes(line)
    -- Any remaining bare "cooldown" (no parens) means this is a standalone
    -- cooldown line — skip it.
    if cleaned:lower():find("cooldown", 1, true) then return end

    local n, isSec = matchDuration(cleaned)
    if not n then return end
    if isSec and cleaned:find("over ", 1, true) then
        return noteOverDuration(result, n)
    end
    noteLongestBuff(result, n)
end

local function parsePctHealth(line, result)
    if line:find(PATTERNS.perSecond, 1, true) then result.isPctPerSecond = true end

    local combined = line:match(PATTERNS.pctCombined)
    if combined then
        local n = tonumber(combined)
        if n then
            result.healPct = n
            result.manaPct = n
        end
        return true
    end

    local h = line:match(PATTERNS.pctHealth)
    if h then
        local n = tonumber(h)
        if n then result.healPct = n end
    end
    local m = line:match(PATTERNS.pctMana)
    if m then
        local n = tonumber(m)
        if n then result.manaPct = n end
    end
    return (h ~= nil) or (m ~= nil)
end

local function parseFlatHeal(line, result)
    local lo, hi = line:match(PATTERNS.healRange)
    if lo then
        local a, b = toNumberCommas(lo), toNumberCommas(hi)
        if a and b then result.healValueAvg = (a + b) / 2 end
        return
    end
    local v = line:match(PATTERNS.healFlat) or line:match(PATTERNS.healDamage)
    if v then result.healValue = toNumberCommas(v) end
end

-- A protection potion's absorb: the range's average, or the flat amount, and
-- the one school it covers, lowercased. A line whose word before "damage" is
-- not a school records nothing.
local function parseAbsorb(line, result)
    local lo, hi, school = line:match(PATTERNS.absorbRange)
    local amount
    if lo then
        local a, b = toNumberCommas(lo), toNumberCommas(hi)
        if a and b then amount = (a + b) / 2 end
    else
        local v
        v, school = line:match(PATTERNS.absorbFlat)
        amount = toNumberCommas(v)
    end
    school = school and school:lower()
    if amount and amount > 0 and ABSORB_SCHOOLS[school] then
        result.absorbValue, result.absorbSchool = amount, school
    end
end

-- The largest "Increases <x> by N" amount across the tooltip.
local function parseEffectValue(line, result)
    local v = toNumberCommas(line:match(PATTERNS.increaseUpTo) or line:match(PATTERNS.increaseBy))
    if v and v > 0 and v > (result.effectValue or 0) then result.effectValue = v end
end

local function parseFlatMana(line, result)
    local lo, hi = line:match(PATTERNS.manaRange)
    if lo then
        local a, b = toNumberCommas(lo), toNumberCommas(hi)
        if a and b then result.manaValueAvg = (a + b) / 2 end
        return
    end
    local v = line:match(PATTERNS.manaCombinedFlat) or line:match(PATTERNS.manaFlat)
    if v then result.manaValue = toNumberCommas(v) end
end

-- Standalone per-line item flags.
--
-- Augment runes carry an "Augment Rune" category tag. In-game it renders as a
-- sentence at the END of the Use line, e.g.
--   "Use: Increases Strength by 25 for 1 hrs.  Augment Rune."
-- and on some items as its own line. Match either the whole line or the marker
-- sentence at end-of-line (preceded by the period that closes the Use
-- sentence). The leading period keeps the item's NAME line — "Ethereal Augment
-- Rune" — from tripping it.
local function parseFlags(txt, result)
    if txt:match(PATTERNS.conjuredExact) then result.isConjured = true end
    if txt:find(PATTERNS.feastSubstr, 1, true) then result.isFeast = true end
    -- "you will become well fed and gain ...": a Well Fed food whatever its buff. Forever's Stat Food
    -- path reads it (core/Classifier.lua FOOD_RULES), so a well-fed food whose buff is no stat token
    -- (Fishing Skill, Stamina, Spirit) is still Stat Food there (CM-F12).
    if txt:lower():find("become well fed", 1, true) then result.isWellFed = true end
    if txt:match("^Augment Rune%.?%s*$")
        or txt:match("%.%s*Augment Rune%.?%s*$") then
        result.isAugmentRune = true
    end
end

-- Only accept a captured cap when the same line also carries a negation word
-- (see hasNegation's comment) — a floor phrased as "...above level N" without
-- one is not a cap.
local function parseMaxLevel(txt, result)
    local cap = txt:match(PATTERNS.maxLevelHigher) or txt:match(PATTERNS.maxLevelAbove)
    if cap and hasNegation(txt) then result.maxLevel = tonumber(cap) end
end

-- Temporary weapon enhancement application. Oils "Coat", whetstones
-- "Sharpen", weightstones "Weight" — the common thread is "your
-- <weapon>" with an optional weapon adjective ("bladed"/"blunt"/
-- "two-handed"). Captured on lowercased text (letters/space/hyphen
-- only, so a comma or clause break stops the run and prevents
-- over-matching) so the adjective itself can be inspected for
-- affinity ("bladed" -> whetstone, "blunt" -> weightstone,
-- anything else -> "any", e.g. plain oils). "any" is first-wins across lines;
-- bladed / blunt always overwrite.
local function parseWeaponEnhance(txt, result)
    local wmid = txt:lower():match("your ([%a%s%-]-)weapon")
    if not wmid then return end
    result.isWeaponEnhance = true
    if wmid:find("bladed", 1, true) then result.weaponAffinity = "bladed"
    elseif wmid:find("blunt", 1, true) then result.weaponAffinity = "blunt"
    elseif not result.weaponAffinity then result.weaponAffinity = "any" end
end

-- Vanilla's weapon wording names the weapon without Retail's "your ... weapon"
-- ("Increase sharp weapon damage by 2 for 30 minutes", "Increase the damage of
-- a blunt weapon by 8"). Read only the affinity, into its own field, so a
-- Retail tooltip's weaponAffinity and isWeaponEnhance never move: "sharp" or
-- "bladed" reads bladed and "blunt" blunt; anything else records nothing,
-- which every reader takes as "any". Whether the item IS a weapon enchant is
-- the Classifier's call, from the consumable subclass (WoW Forever's 15) or the
-- Use: wording (parseVanillaWeaponEnhance, below).
local function parseWeaponWords(txt, result)
    if result.weaponWordAffinity then return end
    local low = txt:lower()
    if not low:find("weapon", 1, true) or low:match("your ([%a%s%-]-)weapon") then return end
    if low:find("sharp", 1, true) or low:find("bladed", 1, true) then
        result.weaponWordAffinity = "bladed"
    elseif low:find("blunt", 1, true) then
        result.weaponWordAffinity = "blunt"
    end
end

-- WoW Forever's stones and oils are consumable subclass 8 ("Other"), like every
-- other odd item, so their Use: line is what makes them weapon enchants. Three
-- wordings, verbatim from the owner's dump (build 70862), read on the
-- lowercased line; each sets isVanillaWeaponEnhance, the Forever-path flag the
-- Classifier reads on Forever alone, and weaponEnhanceValue, the size the
-- Ranker weighs:
--   "Use: Increase sharp weapon damage by 2 for 30 minutes."          stone, by N
--   "Use: Increase the damage of a blunt weapon by 2 for 30 minutes." weightstone, by N
--   "Use: While applied to target weapon it increases spell damage and healing by
--   up to 8. ..." / "When applied to a melee weapon it gives a 15% chance ..."
--                                                                     oil, up to N (a proc oil has none)
-- A poison ("Coats a weapon with poison ...") is left out on purpose: it is a
-- rogue's, and not a WPN_ENCH candidate (lead's hold, 2026-11-08). Retail's
-- isWeaponEnhance and weaponAffinity are never touched.
local VANILLA_WEAPON = {
    { pat = "sharp weapon damage by ([%d,]+)" },
    { pat = "damage of a blunt weapon by ([%d,]+)" },
    { pat = "applied to [%a%s]-weapon", upTo = "by up to ([%d,]+)" },
}

local function parseVanillaWeaponEnhance(txt, result)
    local low = txt:lower()
    if low:sub(1, 4) ~= "use:" or low:find("poison", 1, true) then return end
    for _, form in ipairs(VANILLA_WEAPON) do
        local cap = low:match(form.pat)
        if cap then
            result.isVanillaWeaponEnhance = true
            if form.upTo then cap = low:match(form.upTo) end
            local v = toNumberCommas(cap)
            if v and v > (result.weaponEnhanceValue or 0) then result.weaponEnhanceValue = v end
            return
        end
    end
end

-- WoW Forever's rogue poisons, the items commit 1e1e019 keeps out of WPN_ENCH (above):
-- consumable subclass 8, worded verbatim (the owner's capture, build 70862)
--   "Use: Coats a weapon with poison that lasts for 30 minutes.
--    Each strike has a 20% chance of poisoning the enemy ..."
-- in ONE tooltip line, the two sentences joined by a line break. Sets isVanillaPoison, the
-- Forever-path flag POISON's matcher reads on Forever alone (core/Classifier.lua), and
-- poisonChance. Retail ships no poison item, and none of its fields move.
local function parseVanillaPoison(txt, result)
    local low = txt:lower()
    if low:sub(1, 4) ~= "use:" or not low:find("coats a weapon with poison", 1, true) then return end
    result.isVanillaPoison = true
    local chance = low:match("(%d+)%% chance")
    if chance then result.poisonChance = tonumber(chance) end
end

local function parseLines(lines)
    local result = { statBuffs = {} }
    for _, line in ipairs(lines) do
        local txt = normalizeTooltipText(line.leftText or "")
        if txt ~= "" then
            local pctHit = parsePctHealth(txt, result)
            if not pctHit then
                -- Only try flat-value patterns if this line didn't express a
                -- percentage form. A combined-pct line contains the word
                -- "health" / "mana" without a preceding flat number anyway,
                -- so this check is belt-and-braces.
                parseFlatHeal(txt, result)
                parseFlatMana(txt, result)
            end

            parseFlags(txt, result)
            parseMaxLevel(txt, result)
            parseWeaponEnhance(txt, result)
            parseWeaponWords(txt, result)
            parseVanillaWeaponEnhance(txt, result)
            parseVanillaPoison(txt, result)
            parseAbsorb(txt, result)
            parseEffectValue(txt, result)
            parseDuration(txt, result)
            parseStatBuffs(txt, result)
        end
    end
    return result
end

-- A heal or a mana restore, flat, averaged or %-based: one half of the effect
-- test below, apart so that test stays under the complexity cap.
local function hasRestore(p)
    return p.healValue ~= nil or p.healValueAvg ~= nil or p.healPct ~= nil
        or p.manaValue ~= nil or p.manaValueAvg ~= nil or p.manaPct ~= nil
end

-- Whether a parsed tooltip carries any recognizable consumable effect. Used
-- to tell a fully-loaded tooltip from one still missing its "Use:" line.
local function hasParsedEffect(p)
    return p.hasStatBuff == true
        or hasRestore(p)
        or (p.buffDurationSec or 0) > 0
        or p.isWeaponEnhance == true
        or p.isVanillaPoison == true
        or p.absorbValue ~= nil
        or p.isAugmentRune == true
        or p.isConjured == true
        or p.isFeast == true
        -- maxLevel is a RESTRICTION, not an effect, and it's here deliberately.
        -- Emergency Soul Link (248486) states its heal as "restoring them to
        -- life with 35% health and 10% mana" -- wording that matches none of
        -- the PATTERNS effect forms (pctHealth/pctCombined both require the
        -- literal "Restores ... of your maximum health"; manaCombinedFlat
        -- dies on the "%" before "mana"). Without this clause that item never
        -- satisfies hasParsedEffect and stays pending forever, since
        -- GET_ITEM_INFO_RECEIVED does not re-fire once basic info is cached.
        -- Known cost: a consumable whose cap line arrives BEFORE its Use:
        -- line would cache as final and strand at score 0 -- low-probability
        -- in practice, since C_TooltipInfo.GetItemByID returns the whole
        -- body at once; the partial case seen in practice is a name-only
        -- tooltip (see the guard below), not a body missing just one line.
        -- Cleaner long-term fix: teach PATTERNS the "restoring them to life
        -- with N% health and N% mana" form, at which point this clause could
        -- go. Not done now -- that phrasing is from a screenshot, not a
        -- captured live dump, BATTLE_REZ's scorer doesn't need this item's
        -- parse (ilvl + quality only), and adding a speculative pattern is
        -- exactly what Fix 4 (see git log) just finished arguing against.
        or p.maxLevel ~= nil
end

-- Consumables (classID 0) are the only items expected to carry a "Use:"
-- effect, so only they get held pending on an effectless parse. GetItemInfoInstant
-- is synchronous (client-side) and has existed since Legion; if it is somehow
-- unavailable, assume consumable so a real consumable is never stranded.
local function isConsumableItem(itemID)
    if C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(itemID)
        return classID == 0
    end
    return true
end

-- ---------------------------------------------------------------------------
-- Public Get(itemID)
-- ---------------------------------------------------------------------------

-- A pending stub, cached under itemID and answered. `unsupported` marks a client
-- without C_TooltipInfo.GetItemByID. Two literal constructors, never one with an
-- `unsupported = unsupported` field: a constructor presizes its hash part by the
-- fields it names, nil or not, and this stub is built on the recompute's hot path
-- (the 147300-byte retail ceiling in tests/perf.lua caught the larger shape).
local function pendingStub(itemID, unsupported)
    local stub
    if unsupported then
        stub = { pending = true, unsupported = true, statBuffs = {} }
    else
        stub = { pending = true, statBuffs = {} }
    end
    cache[itemID] = stub
    return stub
end

-- The item's tooltip lines, or nil and the pending stub to answer when the client
-- cannot read tooltips or has delivered none yet.
local function fetchLines(itemID)
    if not C_TooltipInfo or not C_TooltipInfo.GetItemByID then
        return nil, pendingStub(itemID, true)
    end
    local data = C_TooltipInfo.GetItemByID(itemID)
    if not data or not data.lines or #data.lines == 0 then
        return nil, pendingStub(itemID)
    end
    return data
end

-- The bounded hold on an effectless consumable parse (review F-002; the reasoning
-- is at its call in TC.Get). Answers the pending stub to return while the hold
-- lasts, or nil once BODY_TRIES distinct moments have delivered the same body.
local function holdEffectless(itemID, hit, nLines)
    local stub = { pending = true, statBuffs = {} }
    if nLines > 1 then
        stub.bodyTries = ((hit and hit.bodyTries) or 0) + 1
        stub.triedAt = GetTime()
    end
    if (stub.bodyTries or 0) < BODY_TRIES then
        cache[itemID] = stub
        return stub
    end
    return nil
end

function TC.Get(itemID)
    if not itemID then return nil end
    local hit = cache[itemID]
    if hit and not hit.pending then return hit end
    -- A delivered-but-effectless body was already fetched this moment: no new fetch, no new try.
    if hit and hit.bodyTries and hit.triedAt == GetTime() then return hit end

    local data, noLines = fetchLines(itemID)
    if not data then return noLines end

    -- Static item-info fields. We use name + minLevel. If GetItemInfo
    -- returns nil, the item's basic data hasn't loaded yet — and in
    -- practice C_TooltipInfo may also be returning only a partial tooltip
    -- (just the name line, without the Use: effect). Treat that whole
    -- state as pending; on the next call we'll re-fetch and usually get
    -- the full text. Otherwise the Ranker scores the item as if it had
    -- no stat buff / heal value / duration.
    local name, _, _, _, minLevel = KCM.Compat.GetItemInfo(itemID)
    if not name then return pendingStub(itemID) end

    local parsed = parseLines(data.lines)

    -- Partial-tooltip guard. The item's basic info (name) can resolve before
    -- C_TooltipInfo delivers the "Use:" effect line — so a name-only tooltip
    -- parses no effect. Caching that as final would strand the item at score 0
    -- forever: GET_ITEM_INFO_RECEIVED does not re-fire for an item whose basic
    -- info was already cached, so nothing would ever refresh it. For a
    -- Consumable with no parsed effect, stay pending so a later Get() re-parses
    -- once the body arrives. (This was the augment-rune mis-ranking: every rune
    -- read as amount 0, leaving only the reusable bonus to sort them.)
    --
    -- The hold is BOUNDED once the body is there. A tooltip carrying more than its name line is a
    -- delivered body; one that still parses no effect is an effectless consumable (or a wording
    -- PATTERNS does not know), and holding it pending forever re-fetched and re-parsed it on every
    -- Get, about nine times per discovery pass (review F-002). Such a stub is re-fetched at most
    -- once per moment (GetTime(), so once per frame in the client) and finalized as an effectless
    -- parse after BODY_TRIES distinct moments. A name-only tooltip stays pending, unbounded, as
    -- above. GET_ITEM_INFO_RECEIVED's Invalidate starts the count again.
    if not hasParsedEffect(parsed) and isConsumableItem(itemID) then
        local held = holdEffectless(itemID, hit, #data.lines)
        if held then return held end
        parsed.effectless = true
    end

    parsed.itemName = name
    parsed.minLevel = minLevel or 0

    cache[itemID] = parsed
    return parsed
end

-- ---------------------------------------------------------------------------
-- Usability vs player level
-- ---------------------------------------------------------------------------

-- The level verdict on a loaded entry: nil when the player may use it, else why not.
local function levelReason(entry)
    local have = UnitLevel("player") or 0
    local need = entry.minLevel or 0
    if have < need then
        return ("level %d < %d"):format(have, need)
    end
    -- Upper bound. Old drums keep working as items but stop affecting anyone
    -- past their expansion's cap, so on a max-level character they are dead
    -- weight the picker must not choose.
    local cap = entry.maxLevel
    if cap and have > cap then
        return ("level %d > %d"):format(have, cap)
    end
    return nil
end

function TC.IsUsableByPlayer(itemID)
    local entry = TC.Get(itemID)
    if not entry or entry.pending then return false, "pending" end
    local why = levelReason(entry)
    return why == nil, why
end

--- Why the player's level rules this item out, or nil: usable, or its tooltip is not loaded yet.
--- For the debug log and the diagnostics report, which only name a reason and pick nothing.
function TC.LevelReason(itemID)
    local entry = TC.Get(itemID)
    if not entry or entry.pending then return nil end
    return levelReason(entry)
end

-- ---------------------------------------------------------------------------
-- Snapshot — read-only counts for the diagnostics report (debug-logging-§14)
-- ---------------------------------------------------------------------------
-- Reads the cache and nothing else: it never calls Get(), so taking a snapshot
-- fetches no tooltip and cannot change the state it describes.

function TC.Snapshot()
    local total, pending, unsupported, ids = 0, 0, 0, {}
    for itemID, entry in pairs(cache) do
        total = total + 1
        if entry.pending then
            pending = pending + 1
            ids[#ids + 1] = itemID
        end
        if entry.unsupported then unsupported = unsupported + 1 end
    end
    table.sort(ids)
    return { total = total, pending = pending, unsupported = unsupported, pendingIds = ids }
end
