-- defaults/Defaults_Vantus.lua — Seed list for KCM_VANTUS.
--
-- Universal per-raid Versatility rune (Inscription, weekly). The current
-- rune of each raid tier, in both crafting qualities: VANTUS matches on the
-- whitelist alone, so the bags never supply the other one (owner ruling
-- 2026-12-31). Extend as new tiers ship. Confirm new itemIDs in-game via
-- `/cm dump item <id>` and add them to VANTUS_IDS in core/Classifier.lua too.
-- Source: Wowhead, 2026-07. Last refresh: 2026-12-30 against Retail 12.1.7.71586 on wago.tools
-- (tools/seeds/seeds.py, docs/seed-research/2026-12-30-retail/).

local _, NS = ...
local KCM = NS
KCM.SEED = KCM.SEED or {}

KCM.SEED.VANTUS = KCM.PerClient({
    retail = {
        245880,  -- Vantus Rune: Radiant
        245879,  -- Vantus Rune: Radiant; added from the 2026-12-30 wago.tools validation (12.1.7.71586); Evidence: AH
        272194,  -- Vantus Rune: Tides; added from the 2026-12-30 wago.tools validation (12.1.7.71586); Evidence: AH
        272195,  -- Vantus Rune: Tides; added from the 2026-12-30 wago.tools validation (12.1.7.71586); Evidence: AH
    },
    -- Empty by decision: step 2, owner ruling 2026-11-08. The category is absent on WoW Forever
    -- (defaults/Categories.lua, clients-§4), so nothing reads this list there.
    forever = {},
})
