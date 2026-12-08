-- Ranker.lua — Per-category scoring functions.
--
-- All scorers are pure: same (itemID, ctx) → same score, no side effects.
-- Higher = better. Selector (M5) uses SortCandidates to order the
-- effective list; Options UI (M6) shows the same ordering.
--
-- The stat-aware categories (STAT_FOOD / CMBT_POT / FLASK / WPN_ENCH) need a
-- specPriority in ctx: { primary = "AGI"|"STR"|"INT", secondary = {..} }.
-- Non-spec categories ignore ctx entirely.
--
-- Score layering (common to flat-heal / flat-mana categories):
--   conjured bonus (1e6)  -- makes any conjured item beat any crafted one
--   parsed heal / mana    -- raw effect size
--   percent heal * 1e4    -- Midnight %-based food dominates flat tiers
--   ilvl                  -- tiebreak
--   quality * 100         -- epic > rare > uncommon tiebreak
--
-- Healthstones use a hard-coded preference table because the two IDs in
-- the defaults list are strictly ranked (modern > legacy), not tied to
-- any stat or ilvl signal the parser exposes.

local _, NS = ...
local KCM = NS
KCM.Ranker = KCM.Ranker or {}
local R = KCM.Ranker

-- ---------------------------------------------------------------------------
-- Constants
-- ---------------------------------------------------------------------------

-- Healthstones rank per client (clients-§5, issue #46). Retail: a preference table, modern over
-- legacy, ilvl breaking ties. WoW Forever has no preference: 5512 is vanilla's MINOR rank there, so
-- Retail's table would put Minor above Major. Forever's ranks climb in ilvl (10, 22, 34, 46, 58), so
-- ilvl alone orders them. (Their tooltip reads "Instantly restores N life.", which no heal pattern
-- reads, so the heal is no signal; an Improved variant ties its base rank.)
local HEALTHSTONE_PREFERENCE = KCM.PerClient({
    retail  = {
        [224464] = 1000,  -- Modern auto-leveling
        [5512]   = 100,   -- Legacy fallback
    },
    forever = {},
})

local CONJURED_BONUS = 1e6
local PCT_WEIGHT     = 1e4  -- makes %-based food outrank flat-value food
local QUALITY_WEIGHT = 100

-- An item with no stated cap affects everyone, so it outranks every capped one.
local UNCAPPED_LEVEL = 9999

-- BLOODLUST's discriminating signal (affect-cap) is a bare level number
-- (50/60/70/80), while ilvl on a real drum spans ~70->600 — without a
-- weight, ilvl swamps the very term the scorer exists to compare. Every
-- other scorer lifts its primary signal above its tiebreakers the same way
-- (CONJURED_BONUS, PCT_WEIGHT, AUG_STAT_WEIGHT); BLOODLUST was the one
-- scorer that didn't.
local CAP_WEIGHT = 1e4

-- Augment runes rank by primary-stat amount first; a reusable rune breaks
-- ties (bonus > max quality contribution of 5*QUALITY_WEIGHT = 500) but is
-- always overridden by a strictly larger amount (amount weight >> bonus).
local AUG_STAT_WEIGHT = 1e4
local REUSABLE_BONUS  = 1e3

-- HP_POT / MP_POT: immediate restores always beat heal-over-time (HOT),
-- unless the HOT's raw amount exceeds the best immediate pot in the same
-- candidate set by more than HOT_OVER_IMMEDIATE_PCT. The bonus is large
-- enough to dominate any plausible raw-value difference (amounts cap at
-- ~1e6, bonus is 1e8) so within "immediate-tier" the raw amount still
-- breaks ties naturally. The comparison is against the best-immediate
-- amount among the current candidates, not against max HP, so it stays
-- independent of player level/gear. User pins still win over the Ranker
-- score, so this can be manually overridden per category.
local IMMEDIATE_POT_BONUS       = 1e8
local HOT_OVER_IMMEDIATE_PCT    = 20

-- Stat-priority weighting. Primary gets a flat floor so any primary-stat
-- consumable beats any secondary-stat one regardless of magnitude; within
-- secondary, earlier position = higher weight.
local PRIMARY_WEIGHT = 1000

-- WoW Forever's ranked priority (`{ ranked = {...} }`, core/SpecHelper.lua
-- SpecHelper.STATS): the stat at position k of N weighs RANK_BASE^(N - k), and
-- the score is that weight times the amount (issue #48, owner ruling 2026-11-27).
-- The base is above any amount a vanilla consumable grants (the largest are
-- 2,000 armor and 2,000 mana, the smallest a 0.5% hit), so ONE position outweighs
-- any amount: the player's order is the lever, and within one stat the bigger
-- amount wins. No conversion between stats is attempted (out of scope). A double
-- keeps about four positions of distinction in one sum, and near the top of a long
-- list the score is past SPELL_SCORE and past where an ilvl still adds to it, so
-- SortCandidates sorts spells first and breaks a tie on ilvl + quality itself.
local RANK_BASE = 1e4

-- WoW Forever's ELIXIR and SCROLL: an item whose stat the spec weighs (any
-- positive stat-priority score) earns this floor, so it outranks every item
-- whose stat the spec does not weigh, or that has no stat token at all (a
-- Scroll of Protection's armor, an Elixir of Fortitude's health). Those rank
-- below, by their parsed value (tt.effectValue). Far above any vanilla value
-- (a few hundred) so the two tiers never cross.
local STAT_TIER_BONUS = 1e6

-- WPN_ENCH on WoW Forever: a stone's "by N" or an oil's "by up to N"
-- (tt.weaponEnhanceValue, set only by Forever's Use: wording) times this
-- weight, so a stronger stone outranks a weaker one whatever their ilvl and
-- quality (together a few hundred). A Retail tooltip never sets the field, so
-- the term is 0 there and Retail's scores do not move.
local ENHANCE_VALUE_WEIGHT = 1e3

-- POISON on WoW Forever: a rank's required level (tt.minLevel) times this weight,
-- so Instant Poison II (level 28) outranks Instant Poison (20) whatever the two
-- items' ilvl and quality. The family a hand takes is the player's choice
-- (modules/Poison.lua); this orders the ranks inside it. Retail's poisons are
-- spells and rank on SPELL_SCORE like every other spell.
local POISON_LEVEL_WEIGHT = 1e3

-- ---------------------------------------------------------------------------
-- Item-info helpers
-- ---------------------------------------------------------------------------

-- `scoreCache.fields[id]` memoizes a single KCM.Compat.GetItemInfo +
-- TooltipCache.Get result across every scorer call that touches the same
-- itemID within one Pipeline.Recompute pass, or one out-of-combat
-- MacroBar.Refresh (shared across every slot's flyout). Callers that pass
-- `scoreCache = nil` get the original uncached path — keeps /cm dump, Explain,
-- and panel renders behavior-identical.
--
-- Returns quality, ilvl, tt: the only item fields a scorer reads. The localized
-- item sub-type display string is deliberately not fetched (localization-§4).
local function itemFields(itemID, scoreCache)
    if scoreCache and scoreCache.fields and scoreCache.fields[itemID] then
        local f = scoreCache.fields[itemID]
        return f.quality, f.ilvl, f.tt
    end
    local _, _, quality, ilvl = KCM.Compat.GetItemInfo(itemID)
    quality = quality or 0
    ilvl    = ilvl or 0
    local tt = (KCM.TooltipCache and KCM.TooltipCache.Get(itemID)) or {}
    if scoreCache and scoreCache.fields then
        scoreCache.fields[itemID] = { quality = quality, ilvl = ilvl, tt = tt }
    end
    return quality, ilvl, tt
end

-- Weight of a single stat given the active spec's priority.
--   primary         → PRIMARY_WEIGHT
--   secondary[k]    → 100 * (N - k + 1)   -- so position 1 weighs most
--   TOP_SECONDARY   → weight of secondary[1] (wildcard from tooltips like
--                     "N of your highest secondary stat")
--   unranked        → 0
-- Tooltip stat tokens that stand in for whichever primary stat a spec uses:
-- attack power reads as STR or AGI, spell power as INT. A module-level constant
-- because statWeight runs once per stat per candidate inside the ranking loop.
local PRIMARY_ALIAS = {
    AP = { STR = true, AGI = true },
    SP = { INT = true },
}

-- Weight of a stat that isn't the primary one: 100 * (N - k + 1) for the k-th
-- secondary, secondary[1]'s weight for the TOP_SECONDARY wildcard, 0 otherwise.
local function secondaryWeight(stat, sec)
    if not sec then return 0 end
    local n = #sec
    if stat == "TOP_SECONDARY" then
        return n > 0 and 100 * n or 0
    end
    for idx, name in ipairs(sec) do
        if name == stat then
            return 100 * (n - idx + 1)
        end
    end
    return 0
end

-- Weight of a stat in a ranked (Forever) priority: RANK_BASE^(N - k) for the
-- k-th of N, 0 for a stat the list leaves out.
local function rankedWeight(stat, ranked)
    local n = #ranked
    for idx, name in ipairs(ranked) do
        if name == stat then return RANK_BASE ^ (n - idx) end
    end
    return 0
end

local function statWeight(stat, specPriority)
    if not stat or not specPriority then return 0 end
    -- Only a Forever priority carries `ranked`; a Retail one never does, so
    -- everything below is Retail's weighting, untouched.
    if specPriority.ranked then return rankedWeight(stat, specPriority.ranked) end
    local p = specPriority.primary
    local alias = PRIMARY_ALIAS[stat]
    if alias then return alias[p] and PRIMARY_WEIGHT or 0 end
    if stat == p then return PRIMARY_WEIGHT end
    return secondaryWeight(stat, specPriority.secondary)
end

-- Raw restored amount for an HP/MP pot tooltip. `kind` is "HP" or "MP".
-- Percent-based entries are not included because they'd require max-HP
-- normalization that we're deliberately avoiding; in practice retail HP /
-- MP pots are flat-value, and any pct entries end up in the base score via
-- other signals (pct contributes nothing here, so they stay penalized).
local function potAmount(tt, kind)
    if not tt then return 0 end
    if kind == "HP" then
        return (tt.healValueAvg or 0) + (tt.healValue or 0)
    end
    return (tt.manaValueAvg or 0) + (tt.manaValue or 0)
end

-- Whether a pot restores its resource immediately (no over-time duration).
local function potIsImmediate(tt, kind)
    if not tt then return true end
    if kind == "HP" then
        if tt.healOverSec then return false end
        if tt.healPct and tt.pctOverDurationSec then return false end
    else
        if tt.manaOverSec then return false end
        if tt.manaPct and tt.pctOverDurationSec then return false end
    end
    return true
end

-- Primary-stat amount an augment rune grants. Modern runes report a single
-- "Primary Stat" line (stat="PRIMARY"); Dragonflight-era runes report the
-- STR/AGI/INT triplet, all equal, so the max is the per-stat value. 0 when
-- the tooltip has not hydrated.
local function augAmount(tt)
    local best = 0
    for _, sb in ipairs(tt and tt.statBuffs or {}) do
        if sb.stat == "PRIMARY" or sb.stat == "STR" or sb.stat == "AGI" or sb.stat == "INT" then
            if (sb.amount or 0) > best then best = sb.amount end
        end
    end
    return best
end

-- Largest raw amount among immediate pots in the candidate set. Used by
-- HP_POT / MP_POT scorers to gate the immediate bonus on HOT entries: a HOT
-- only earns the bonus when its amount exceeds this value by more than
-- HOT_OVER_IMMEDIATE_PCT. When there are no immediate pots in the set the
-- return is 0, which makes every HOT qualify (nothing to lose against).
local function bestImmediateAmount(kind, itemIDs, scoreCache)
    local best = 0
    for _, id in ipairs(itemIDs or {}) do
        if not (KCM.ID and KCM.ID.IsSpell(id)) then
            local tt
            if scoreCache and scoreCache.fields and scoreCache.fields[id] then
                tt = scoreCache.fields[id].tt
            else
                tt = KCM.TooltipCache and KCM.TooltipCache.Get(id) or nil
            end
            if tt and potIsImmediate(tt, kind) then
                local amt = potAmount(tt, kind)
                if amt > best then best = amt end
            end
        end
    end
    return best
end

-- Decide whether an HP/MP pot qualifies for the immediate bonus. Immediate
-- pots always qualify. HOT pots qualify only when their raw amount exceeds
-- the best immediate pot in the same set by more than HOT_OVER_IMMEDIATE_PCT
-- (20% by default). `ctx.bestImmediateAmount` is populated by SortCandidates
-- before this runs; callers that invoke Score directly should populate it
-- themselves via R.BuildContext for consistent display.
local function qualifiesForImmediateBonus(tt, kind, ctx)
    if not tt then return false end
    if potIsImmediate(tt, kind) then return true end
    local bestImmediate = (ctx and ctx.bestImmediateAmount) or 0
    if bestImmediate <= 0 then return true end
    local threshold = bestImmediate * (1 + HOT_OVER_IMMEDIATE_PCT / 100)
    return potAmount(tt, kind) > threshold
end

-- Shared scoring for stat-aware categories. Sum of (weight × amount)
-- across every stat buff found in the tooltip. If the item confers
-- multiple stats (rare), each one contributes separately.
local function scoreByStatPriority(tt, specPriority)
    if not tt or not tt.statBuffs then return 0 end
    local total = 0
    for _, sb in ipairs(tt.statBuffs) do
        total = total + statWeight(sb.stat, specPriority) * (sb.amount or 1)
    end
    return total
end

-- ELIXIR / SCROLL (WoW Forever): the stat-priority score, lifted above the
-- no-stat tier by STAT_TIER_BONUS; otherwise the effect's value. Returns the
-- score's two parts for the explainer: (statScore, tierBonus, value).
local function buffItemParts(tt, specPriority)
    local stat = scoreByStatPriority(tt, specPriority)
    if stat > 0 then return stat, STAT_TIER_BONUS, 0 end
    return 0, 0, (tt and tt.effectValue) or 0
end

-- STAT_FOOD / FLASK / CMBT_POT under a ranked (Forever) priority: the stat score
-- plus STAT_TIER_BONUS when it is positive, so an item whose stat the player
-- ranks -- however low -- outranks every item whose stat they do not, and item
-- level only orders what the priority cannot tell apart (issue #48). A Retail
-- priority has no `ranked`, so this is the bare stat score there, unchanged.
local function rankedStatParts(tt, specPriority)
    local stat = scoreByStatPriority(tt, specPriority)
    local tier = (specPriority and specPriority.ranked and stat > 0) and STAT_TIER_BONUS or 0
    return stat, tier
end

-- WPN_ENCH's stat term. A ranked (Forever) priority weighs nothing here: #48's
-- ruling moved Stat Food, Elixir, Scroll and Flask onto the player's order, not
-- weapon enhancements, and the vanilla parser reads a wizard oil's "spell damage
-- and healing" as SP and HEAL -- weighted, every oil would bury every sharpening
-- stone for a class whose order names SP at all. So Forever's stones and oils keep
-- ranking by their own value (ENHANCE_VALUE_WEIGHT), as before #48. Retail's term
-- is the stat score, unchanged.
local function weaponStatScore(tt, specPriority)
    if specPriority and specPriority.ranked then return 0 end
    return scoreByStatPriority(tt, specPriority)
end

-- ---------------------------------------------------------------------------
-- Per-category scorers
-- ---------------------------------------------------------------------------

local scorers = {
    FOOD = function(itemID, ctx, scoreCache)
        local quality, ilvl, tt = itemFields(itemID, scoreCache)
        return (tt.healValue or 0)
             + (tt.healValueAvg or 0)
             + (tt.healPct or 0) * PCT_WEIGHT
             + (tt.isConjured and CONJURED_BONUS or 0)
             + ilvl
             + quality * QUALITY_WEIGHT
    end,
    DRINK = function(itemID, ctx, scoreCache)
        local quality, ilvl, tt = itemFields(itemID, scoreCache)
        return (tt.manaValue or 0)
             + (tt.manaValueAvg or 0)
             + (tt.manaPct or 0) * PCT_WEIGHT
             + (tt.isConjured and CONJURED_BONUS or 0)
             + ilvl
             + quality * QUALITY_WEIGHT
    end,
    HP_POT = function(itemID, ctx, scoreCache)
        local quality, ilvl, tt = itemFields(itemID, scoreCache)
        local bonus = qualifiesForImmediateBonus(tt, "HP", ctx) and IMMEDIATE_POT_BONUS or 0
        return (tt.healValueAvg or 0)
             + (tt.healValue or 0)
             + bonus
             + ilvl
             + quality * QUALITY_WEIGHT
    end,
    MP_POT = function(itemID, ctx, scoreCache)
        local quality, ilvl, tt = itemFields(itemID, scoreCache)
        local bonus = qualifiesForImmediateBonus(tt, "MP", ctx) and IMMEDIATE_POT_BONUS or 0
        return (tt.manaValueAvg or 0)
             + (tt.manaValue or 0)
             + bonus
             + ilvl
             + quality * QUALITY_WEIGHT
    end,
    HS = function(itemID, ctx, scoreCache)
        local _, ilvl = itemFields(itemID, scoreCache)
        return (HEALTHSTONE_PREFERENCE[itemID] or 0) + ilvl
    end,
    STAT_FOOD = function(itemID, ctx, scoreCache)
        local quality, ilvl, tt = itemFields(itemID, scoreCache)
        local stat, tier = rankedStatParts(tt, ctx and ctx.specPriority)
        return stat + tier
             + ilvl
             + quality * QUALITY_WEIGHT
    end,
    CMBT_POT = function(itemID, ctx, scoreCache)
        local quality, ilvl, tt = itemFields(itemID, scoreCache)
        local stat, tier = rankedStatParts(tt, ctx and ctx.specPriority)
        return stat + tier
             + ilvl
             + quality * QUALITY_WEIGHT
    end,
    FLASK = function(itemID, ctx, scoreCache)
        local quality, ilvl, tt = itemFields(itemID, scoreCache)
        local stat, tier = rankedStatParts(tt, ctx and ctx.specPriority)
        return stat + tier
             + ilvl
             + quality * QUALITY_WEIGHT
    end,
    WPN_ENCH = function(itemID, ctx, scoreCache)
        local quality, ilvl, tt = itemFields(itemID, scoreCache)
        return weaponStatScore(tt, ctx and ctx.specPriority)
             + (tt.weaponEnhanceValue or 0) * ENHANCE_VALUE_WEIGHT
             + ilvl
             + quality * QUALITY_WEIGHT
    end,
    VANTUS = function(itemID, ctx, scoreCache)
        local quality, ilvl = itemFields(itemID, scoreCache)
        return ilvl + quality * QUALITY_WEIGHT
    end,
    -- WoW Forever only (defaults/Categories.lua). ELIXIR and SCROLL rank like
    -- FLASK, by the spec's stat priority, with the no-stat tier below by value.
    ELIXIR = function(itemID, ctx, scoreCache)
        local quality, ilvl, tt = itemFields(itemID, scoreCache)
        local stat, tier, value = buffItemParts(tt, ctx and ctx.specPriority)
        return stat + tier + value + ilvl + quality * QUALITY_WEIGHT
    end,
    SCROLL = function(itemID, ctx, scoreCache)
        local quality, ilvl, tt = itemFields(itemID, scoreCache)
        local stat, tier, value = buffItemParts(tt, ctx and ctx.specPriority)
        return stat + tier + value + ilvl + quality * QUALITY_WEIGHT
    end,
    -- BANDAGE: the heal, flat or over time (a bandage's "Heals N damage").
    BANDAGE = function(itemID, ctx, scoreCache)
        local quality, ilvl, tt = itemFields(itemID, scoreCache)
        return (tt.healValue or 0) + (tt.healValueAvg or 0)
             + ilvl
             + quality * QUALITY_WEIGHT
    end,
    -- PROT_POT: the absorb amount (a range's average). Schools are not weighed:
    -- which school a fight needs is the player's call, made with a pin.
    PROT_POT = function(itemID, ctx, scoreCache)
        local quality, ilvl, tt = itemFields(itemID, scoreCache)
        return (tt.absorbValue or 0)
             + ilvl
             + quality * QUALITY_WEIGHT
    end,
    POISON = function(itemID, ctx, scoreCache)
        local quality, ilvl, tt = itemFields(itemID, scoreCache)
        return (tt.minLevel or 0) * POISON_LEVEL_WEIGHT
             + ilvl
             + quality * QUALITY_WEIGHT
    end,
    AUG_RUNE = function(itemID, ctx, scoreCache)
        local quality, ilvl, tt = itemFields(itemID, scoreCache)
        local reusable = KCM.Classifier and KCM.Classifier.IsReusableAugRune(itemID)
        return augAmount(tt) * AUG_STAT_WEIGHT
             + (reusable and REUSABLE_BONUS or 0)
             + ilvl
             + quality * QUALITY_WEIGHT
    end,
    -- Spells already outrank every item via SPELL_SCORE, so this only orders
    -- the drums against each other. A higher affect-cap means a more current
    -- drum; an uncapped item sorts above all of them.
    BLOODLUST = function(itemID, ctx, scoreCache)
        local quality, ilvl, tt = itemFields(itemID, scoreCache)
        return (tt.maxLevel or UNCAPPED_LEVEL) * CAP_WEIGHT
             + ilvl
             + quality * QUALITY_WEIGHT
    end,
    -- One seeded item today, so there is nothing to discriminate; ilvl and
    -- quality keep a future second item ordered sensibly.
    BATTLE_REZ = function(itemID, ctx, scoreCache)
        local quality, ilvl = itemFields(itemID, scoreCache)
        return ilvl + quality * QUALITY_WEIGHT
    end,
}

-- ---------------------------------------------------------------------------
-- Public API
-- ---------------------------------------------------------------------------

-- Spell entries (negative sentinel) outrank every item by default. Pins win
-- over score, so a user who reorders a spell down in the priority list still
-- sees their ordering respected — the huge score only controls the
-- unpinned Ranker baseline.
local SPELL_SCORE = 1e9

function R.Score(catKey, itemID, ctx, scoreCache)
    if not catKey or not itemID then return 0 end
    if KCM.ID and KCM.ID.IsSpell(itemID) then return SPELL_SCORE end
    if scoreCache then
        local catCache = scoreCache[catKey]
        if catCache and catCache[itemID] ~= nil then
            return catCache[itemID]
        end
    end
    local fn = scorers[catKey]
    if not fn then return 0 end
    local score = fn(itemID, ctx, scoreCache) or 0
    if scoreCache then
        scoreCache[catKey] = scoreCache[catKey] or {}
        scoreCache[catKey][itemID] = score
    end
    return score
end

-- Build a Ranker ctx for a given candidate set, augmenting `existing` if
-- provided. For HP_POT / MP_POT the scorer's immediate-bonus gate depends
-- on knowing the best-immediate amount in the set; other categories use
-- ctx for specPriority and this helper leaves those fields untouched.
-- Callers that invoke R.Score per item (e.g. the /cm dump pick debug view)
-- should route through here so displayed scores match what SortCandidates
-- produced.
function R.BuildContext(catKey, itemIDs, existing, scoreCache)
    local ctx = existing or {}
    if catKey == "HP_POT" or catKey == "MP_POT" then
        local kind = (catKey == "HP_POT") and "HP" or "MP"
        -- Memoize on the per-pass scoreCache so per-row Explain calls don't
        -- redo the walk during a panel render. SortCandidates and Explain
        -- both flow through here for the same catKey + itemIDs in a single
        -- recompute, and the result is identical across the calls.
        if scoreCache then
            scoreCache.bestImmediate = scoreCache.bestImmediate or {}
            local cached = scoreCache.bestImmediate[catKey]
            if cached == nil then
                cached = bestImmediateAmount(kind, itemIDs, scoreCache)
                scoreCache.bestImmediate[catKey] = cached
            end
            ctx.bestImmediateAmount = cached
        else
            ctx.bestImmediateAmount = bestImmediateAmount(kind, itemIDs, scoreCache)
        end
    end
    return ctx
end

-- Returns two values:
--   1. a fresh sorted array of itemIDs (highest score first); callers may keep it
--   2. only when `wantRows` is true, a parallel array of { id, score, base, spell }
--      rows for a debug view; nil otherwise. No production caller asks for rows.
-- A ranked (WoW Forever) score can reach RANK_BASE^16 x amount, so two guarantees the
-- magnitudes alone gave Retail need saying out loud there (issue #48 review):
--   * a spell sorts above every item. SPELL_SCORE (1e9) is below a ranked score
--     a few places up the list, so the sentinel alone no longer keeps it on top.
--   * item level and quality still break a tie. Past ~1e16 a double cannot add an
--     ilvl to the stat score, so two items with the same buffs score the same; the
--     sort carries ilvl + quality (`base`) to order them. Rounding is monotonic, so
--     this only orders what the sum already tied and never inverts it.
-- A Retail priority has no `ranked`: `base` is 0 and every item scores below the
-- sentinel, so the order there is exactly score, then id, as before.
--
-- The sort works over an index permutation into module-level scratch ARRAYS, reused across
-- calls, instead of one row table per candidate (ConsumableMaster#50: ~57 KB of garbage per
-- recompute). Arrays indexed by input position, never maps keyed by id: overwriting an array
-- slot inside its size allocates nothing in 5.1, while a map meeting new keys rehashes.
-- NOT REENTRANT: nothing R.Score, itemFields or KCM.ID.IsSpell reaches may call
-- SortCandidates. A scorer that ever needs to sort must stop and give this its own scratch.
local sId, sScore, sBase, sSpell, sOrder = {}, {}, {}, {}, {}

-- The same four keys, in the same order, as the old per-row comparator.
local function orderBefore(i, j)
    local si, sj = sSpell[i], sSpell[j]
    if si ~= sj then return si end
    local a, b = sScore[i], sScore[j]
    if a ~= b then return a > b end
    a, b = sBase[i], sBase[j]
    if a ~= b then return a > b end
    return sId[i] < sId[j]
end

function R.SortCandidates(catKey, itemIDs, ctx, scoreCache, wantRows)
    ctx = R.BuildContext(catKey, itemIDs, ctx, scoreCache)
    local ranked = ctx and ctx.specPriority and ctx.specPriority.ranked ~= nil
    local isSpell = KCM.ID and KCM.ID.IsSpell
    local n = 0
    for _, id in ipairs(itemIDs or {}) do
        n = n + 1
        local spell = isSpell and isSpell(id) or false
        local base = 0
        if ranked and not spell then
            local quality, ilvl = itemFields(id, scoreCache)
            base = ilvl + quality * QUALITY_WEIGHT
        end
        sId[n], sScore[n], sBase[n], sSpell[n], sOrder[n] =
            id, R.Score(catKey, id, ctx, scoreCache), base, spell, n
    end
    for i = n + 1, #sOrder do sOrder[i] = nil end   -- a shorter call leaves no stale tail to sort
    table.sort(sOrder, orderBefore)
    local ids, rows = {}, (wantRows and {} or nil)
    for k = 1, n do
        local i = sOrder[k]
        ids[k] = sId[i]
        if rows then rows[k] = { id = sId[i], score = sScore[i], base = sBase[i], spell = sSpell[i] } end
    end
    return ids, rows
end

-- Per-item score breakdown for the priority list's "score" tooltip. Returns
-- { score, summary, signals = { {label, value, note?}, ... } } so Options
-- can render a readable explanation without duplicating scorer logic. The
-- individual signals mirror the additive terms inside each scorer; the
-- summary is a short plain-English description of the scoring rule.
--
-- Categories that differ significantly (HP/MP pots with the immediate
-- bonus, healthstones with the preference table, stat-priority categories)
-- get custom breakdowns. Spell entries short-circuit to SPELL_SCORE — the
-- sentinel that keeps them on top unless the user pins otherwise.
--
-- One explainer per category family, in EXPLAINERS below. Each appends its own
-- signals to `result` and returns (score, summary); R.Explain pushes the shared
-- ilvl/quality signals afterwards, so signal order stays "category terms, then
-- base terms" exactly as it was when this was one ladder. Adding a category is a
-- table entry, not another branch.
--
-- `f` carries the facts every explainer shares: catKey, itemID, ilvl, tt (the
-- parsed tooltip), qualityScore and the caller's ctx.

local EXPLAINERS = {}

local function registerExplainer(keys, fn)
    for _, k in ipairs(keys) do EXPLAINERS[k] = fn end
end

-- FOOD and DRINK score identically off different tooltip fields, so the difference is data.
local RESTORE_FIELDS = {
    FOOD  = { avg = "healValueAvg", flat = "healValue", pct = "healPct", label = "heal value" },
    DRINK = { avg = "manaValueAvg", flat = "manaValue", pct = "manaPct", label = "mana value" },
}

local function explainRestore(result, f)
    local tt = f.tt
    local F  = RESTORE_FIELDS[f.catKey]
    local flat = (tt[F.avg] or 0) + (tt[F.flat] or 0)
    local pct  = tt[F.pct] or 0
    local pctContribution = pct * PCT_WEIGHT
    local conjured = tt.isConjured and CONJURED_BONUS or 0
    if flat > 0 then
        table.insert(result.signals, { label = F.label, value = flat })
    end
    if pct > 0 then
        table.insert(result.signals, {
            label = ("pct x%d"):format(PCT_WEIGHT),
            value = pctContribution,
            note  = ("%g%% of max"):format(pct),
        })
    end
    if conjured > 0 then
        table.insert(result.signals, { label = "conjured bonus", value = conjured })
    end
    return flat + pctContribution + conjured + f.ilvl + f.qualityScore,
           "Flat + %-based restore, conjured outranks crafted, ilvl + quality break ties."
end
registerExplainer({ "FOOD", "DRINK" }, explainRestore)

local function explainPotion(result, f)
    local tt         = f.tt
    local kind       = (f.catKey == "HP_POT") and "HP" or "MP"
    local amount     = potAmount(tt, kind)
    local immediate  = potIsImmediate(tt, kind)
    local qualifies  = qualifiesForImmediateBonus(tt, kind, f.ctx)
    local bonus      = qualifies and IMMEDIATE_POT_BONUS or 0
    if amount > 0 then
        table.insert(result.signals, {
            label = (kind == "HP") and "heal value" or "mana value",
            value = amount,
            note  = immediate and "immediate" or "over time",
        })
    end
    table.insert(result.signals, {
        label = "immediate bonus",
        value = bonus,
        note  = immediate and "immediate"
            or (qualifies
                and ("HOT > %d%% of best immediate"):format(HOT_OVER_IMMEDIATE_PCT)
                or  ("HOT <= %d%% of best immediate"):format(HOT_OVER_IMMEDIATE_PCT)),
    })
    return amount + bonus + f.ilvl + f.qualityScore,
           ("Immediate wins unless a HOT pot's amount beats the best immediate by more than %d%%."):format(HOT_OVER_IMMEDIATE_PCT)
end
registerExplainer({ "HP_POT", "MP_POT" }, explainPotion)

local function explainHealthstone(result, f)
    local pref = HEALTHSTONE_PREFERENCE[f.itemID] or 0
    table.insert(result.signals, { label = "preference rank", value = pref })
    -- No quality term: the preference table already encodes the ordering quality would.
    return pref + f.ilvl,
           "Hard-coded preference table (modern > legacy) + ilvl tiebreak."
end
registerExplainer({ "HS" }, explainHealthstone)

local function explainVantus(_, f)
    return f.ilvl + f.qualityScore,
           "Current-tier rune preferred (ilvl + quality)."
end
registerExplainer({ "VANTUS" }, explainVantus)

local function explainAugRune(result, f)
    local amount   = augAmount(f.tt)
    local reusable = KCM.Classifier and KCM.Classifier.IsReusableAugRune(f.itemID)
    table.insert(result.signals, { label = "primary stat", value = amount * AUG_STAT_WEIGHT, note = ("amount %d"):format(amount) })
    table.insert(result.signals, { label = "reusable bonus", value = reusable and REUSABLE_BONUS or 0, note = reusable and "not consumed on use" or "consumable" })
    return amount * AUG_STAT_WEIGHT + (reusable and REUSABLE_BONUS or 0) + f.ilvl + f.qualityScore,
           "Highest primary-stat amount wins; reusable runes break ties."
end
registerExplainer({ "AUG_RUNE" }, explainAugRune)

local function explainBloodlust(result, f)
    local cap = f.tt.maxLevel
    local capContribution = (cap or UNCAPPED_LEVEL) * CAP_WEIGHT
    table.insert(result.signals, {
        label = ("affects up to level x%d"):format(CAP_WEIGHT),
        value = capContribution,
        note  = cap and ("cap %d"):format(cap) or "no cap",
    })
    return capContribution + f.ilvl + f.qualityScore,
           "Higher affect-cap wins; an uncapped drum outranks every capped one."
end
registerExplainer({ "BLOODLUST" }, explainBloodlust)

local function explainBattleRez(_, f)
    return f.ilvl + f.qualityScore,
           "Only one seeded item today; ilvl + quality keep a future second item ordered."
end
registerExplainer({ "BATTLE_REZ" }, explainBattleRez)

-- The note on one stat buff's signal. A ranked (Forever) weight is a power of
-- RANK_BASE and an amount can be a fraction ("0.5%" hit), so neither fits %d --
-- which on a 32-bit `long` would overflow -- and they print with %g; Retail's note
-- reads exactly as it always did.
local function buffNote(amount, w, ranked)
    if ranked then return ("amount %g x weight %g"):format(amount or 0, w) end
    return ("amount %d x weight %d"):format(amount or 0, w)
end

local function explainStatBuffs(result, f)
    local specPriority = f.ctx and f.ctx.specPriority
    local ranked       = specPriority and specPriority.ranked ~= nil
    local statTotal    = 0
    for _, sb in ipairs(f.tt.statBuffs or {}) do
        local w       = statWeight(sb.stat, specPriority)
        local contrib = w * (sb.amount or 1)
        -- `~= 0`, not `> 0`: a Forever buff can be a PENALTY ("decreases your
        -- Stamina by 5"), and the explanation must add up to the score. Retail never
        -- parses a negative amount, so there the two tests agree.
        if contrib ~= 0 then
            table.insert(result.signals, {
                label = ("%s buff"):format(sb.stat),
                value = contrib,
                note  = buffNote(sb.amount, w, ranked),
            })
            statTotal = statTotal + contrib
        end
    end
    if #result.signals == 0 then
        table.insert(result.signals, {
            label = "stat buffs",
            value = 0,
            note  = specPriority and "no buffs match spec priority" or "spec priority unresolved",
        })
    end
    return statTotal + f.ilvl + f.qualityScore,
           "Primary-stat buffs outweigh any secondary; secondary ranks by priority position."
end

-- STAT_FOOD / CMBT_POT / FLASK: the stat buffs, and under a ranked (Forever)
-- priority the tier a ranked stat earns (rankedStatParts). The score is summed in
-- the scorer's own order, so the two agree to the last bit at any magnitude.
local function explainStatCategory(result, f)
    local score, summary = explainStatBuffs(result, f)
    local specPriority = f.ctx and f.ctx.specPriority
    if not (specPriority and specPriority.ranked) then return score, summary end
    local stat, tier = rankedStatParts(f.tt, specPriority)
    if tier > 0 then
        table.insert(result.signals, { label = "stat tier", value = tier, note = "a stat you rank" })
    end
    return stat + tier + f.ilvl + f.qualityScore,
           "Your stat order decides: one place up outweighs any amount; ilvl + quality break ties."
end
registerExplainer({ "STAT_FOOD", "CMBT_POT", "FLASK" }, explainStatCategory)

-- WPN_ENCH: the stat buffs (none under a ranked priority, weaponStatScore), plus
-- Forever's stone or oil value when the tooltip carries one. Without it (every
-- Retail tooltip) this is explainStatBuffs exactly.
local function explainWeaponEnhance(result, f)
    local score, summary
    if f.ctx and f.ctx.specPriority and f.ctx.specPriority.ranked then
        -- weaponStatScore: a ranked priority weighs no stat here.
        score, summary = f.ilvl + f.qualityScore, "Ranks by the stone's or oil's value; ilvl + quality break ties."
    else
        score, summary = explainStatBuffs(result, f)
    end
    local value = f.tt.weaponEnhanceValue or 0
    if value > 0 then
        local contrib = value * ENHANCE_VALUE_WEIGHT
        table.insert(result.signals, {
            label = "enhance value", value = contrib,
            note  = ("by %d x weight %d"):format(value, ENHANCE_VALUE_WEIGHT),
        })
        score = score + contrib
        summary = "A stronger stone or oil ranks first; stat buffs, ilvl + quality add to it."
    end
    return score, summary
end
registerExplainer({ "WPN_ENCH" }, explainWeaponEnhance)

-- WoW Forever's ELIXIR and SCROLL: the stat buffs and the tier floor, or the
-- no-stat value.
local function explainBuffItem(result, f)
    local stat, tier, value = buffItemParts(f.tt, f.ctx and f.ctx.specPriority)
    if stat > 0 then
        explainStatBuffs(result, f)
        table.insert(result.signals, { label = "stat tier", value = tier, note = "a stat the spec weighs" })
    else
        table.insert(result.signals, { label = "effect value", value = value, note = "no stat the spec weighs" })
    end
    return stat + tier + value + f.ilvl + f.qualityScore,
           "A stat the spec weighs ranks first, by priority; the rest rank by their value."
end
registerExplainer({ "ELIXIR", "SCROLL" }, explainBuffItem)

local function explainBandage(result, f)
    local heal = (f.tt.healValue or 0) + (f.tt.healValueAvg or 0)
    table.insert(result.signals, {
        label = "heal value", value = heal,
        note  = f.tt.healOverSec and ("over %d sec"):format(f.tt.healOverSec) or nil,
    })
    return heal + f.ilvl + f.qualityScore, "The biggest heal wins; ilvl + quality break ties."
end
registerExplainer({ "BANDAGE" }, explainBandage)

local function explainProtPot(result, f)
    local amount = f.tt.absorbValue or 0
    table.insert(result.signals, { label = "absorb", value = amount, note = f.tt.absorbSchool })
    return amount + f.ilvl + f.qualityScore, "The biggest absorb wins; ilvl + quality break ties."
end
registerExplainer({ "PROT_POT" }, explainProtPot)

local function explainPoison(result, f)
    local level = f.tt.minLevel or 0
    local contrib = level * POISON_LEVEL_WEIGHT
    table.insert(result.signals, {
        label = "required level", value = contrib,
        note  = ("level %d x weight %d"):format(level, POISON_LEVEL_WEIGHT),
    })
    return contrib + f.ilvl + f.qualityScore,
           "The highest rank (by required level) wins; the hand's family is chosen above the list."
end
registerExplainer({ "POISON" }, explainPoison)

-- The ilvl / quality terms every category shares, appended after the category's own signals.
local function pushBaseSignals(result, f)
    if f.ilvl and f.ilvl > 0 then
        table.insert(result.signals, { label = "ilvl", value = f.ilvl })
    end
    if f.qualityScore > 0 then
        table.insert(result.signals, { label = "quality x100", value = f.qualityScore })
    end
end

function R.Explain(catKey, itemID, ctx)
    local result = { score = 0, summary = "", signals = {} }
    if not catKey or not itemID then return result end

    if KCM.ID and KCM.ID.IsSpell(itemID) then
        result.score   = SPELL_SCORE
        result.summary = "Spell entries rank above every item by default."
        table.insert(result.signals, { label = "spell bonus", value = SPELL_SCORE })
        return result
    end

    -- Read before the dispatch, as the ladder did: itemFields warms the tooltip cache, and an
    -- unrecognized category must not change whether that happens.
    local quality, ilvl, tt = itemFields(itemID)

    local explain = EXPLAINERS[catKey]
    if not explain then return result end

    local f = {
        catKey = catKey, itemID = itemID, ctx = ctx,
        ilvl = ilvl, tt = tt, qualityScore = quality * QUALITY_WEIGHT,
    }

    local score, summary = explain(result, f)
    pushBaseSignals(result, f)
    result.score, result.summary = score, summary
    return result
end

-- Expose helpers for tests / debug code that wants per-signal insight.
R._scorers                    = scorers
R._statWeight                 = statWeight
R._rankedWeight               = rankedWeight
R.RANK_BASE                   = RANK_BASE
R._scoreByStatPriority        = scoreByStatPriority
R._qualifiesForImmediateBonus = qualifiesForImmediateBonus
R._augAmount                  = augAmount
