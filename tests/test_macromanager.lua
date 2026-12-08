-- tests/test_macromanager.lua — pure body builders in MacroManager.lua:
--   M.BuildBody(catKey, itemID) and M.BuildCompositeBody(cat, pickFor).

local h = _G.KCM_TEST
local test = h.test

-- Shared HP_AIO composite picks: HS + HP_POT are in-combat refs, FOOD is the
-- out-of-combat ref.
local PICKS = { HS = 5512, HP_POT = 171267, FOOD = 113509 }
local function pickAll(ref) return PICKS[ref] end

test("MacroManager: BuildBody emits #showtooltip + /use item for an owned item pick", function(t)
    local KCM = h.loader.loadPure()
    local M   = KCM.MacroManager
    t.eq(M.BuildBody("FOOD", 12345), "#showtooltip\n/use item:12345",
        "item pick → #showtooltip + /use item:<id>")
    t.eq(M.BuildBody("HP_POT", 171267), "#showtooltip\n/use item:171267",
        "item pick uses the numeric id verbatim")
end)

test("MacroManager: BuildBody emits #showtooltip + /cast <Name> for a spell pick", function(t)
    local KCM  = h.loader.loadPure()
    local mock = h.loader.mock
    local M    = KCM.MacroManager
    mock.setSpell(1231411, { name = "Recuperate", known = true })
    local spellID = KCM.ID.AsSpell(1231411)   -- negative sentinel
    t.truthy(KCM.ID.IsSpell(spellID), "AsSpell yields a spell sentinel")
    t.eq(M.BuildBody("HP_POT", spellID), "#showtooltip\n/cast Recuperate",
        "spell pick → #showtooltip + /cast <Name>")
end)

h.retailTest("MacroManager: a targeted category's spell body carries the conditional", function(t)
    local KCM = h.loader.loadPure()
    local M   = KCM.MacroManager
    local mock = h.loader.mock
    mock.setSpell(20484, { name = "Rebirth", known = true })
    local body = M.BuildBody("BATTLE_REZ", KCM.ID.AsSpell(20484))
    t.eq(body, "#showtooltip Rebirth\n/cast [@mouseover,help][@target,help] Rebirth",
        "the spell form is targeted, and #showtooltip names the spell explicitly since " ..
        "[@mouseover,help][@target,help] is non-exhaustive")
end)

h.retailTest("MacroManager: a targeted category's item body carries the same conditional", function(t)
    local KCM = h.loader.loadPure()
    local M   = KCM.MacroManager
    local body = M.BuildBody("BATTLE_REZ", 248486)
    t.eq(body, "#showtooltip item:248486\n/use [@mouseover,help][@target,help] item:248486",
        "/use takes @unit conditionals too, and #showtooltip names the item explicitly")
end)

h.retailTest("MacroManager: turning mouseover off drops the conditional", function(t)
    local KCM = h.loader.loadPure()
    local M   = KCM.MacroManager
    KCM.db.profile.categories.BATTLE_REZ.mouseover = false
    t.eq(M.BuildBody("BATTLE_REZ", 248486), "#showtooltip\n/use item:248486",
        "the plain body comes back")
end)

test("MacroManager: an untargeted category is unaffected", function(t)
    local KCM = h.loader.loadPure()
    local M   = KCM.MacroManager
    t.eq(M.BuildBody("FOOD", 113509), "#showtooltip\n/use item:113509",
        "no conditional leaks into other categories")
end)

test("MacroManager: BuildBody with nil item falls back to category emptyText", function(t)
    local KCM = h.loader.loadPure()
    local M   = KCM.MacroManager
    t.eq(M.BuildBody("FOOD", nil), KCM.Categories.Get("FOOD").emptyText,
        "nil item → FOOD emptyText")
    t.eq(M.BuildBody("HP_AIO", nil), KCM.Categories.Get("HP_AIO").emptyText,
        "nil item → HP_AIO emptyText")
    -- Unknown catKey still yields a generic empty body (never nil).
    t.truthy(M.BuildBody("NOPE", nil), "unknown cat still produces an empty body")
end)

test("MacroManager: BuildCompositeBody HP_AIO happy path joins in- and out-of-combat picks", function(t)
    local KCM = h.loader.loadPure()
    local M   = KCM.MacroManager
    local aio = KCM.Categories.Get("HP_AIO")

    local body = M.BuildCompositeBody(aio, pickAll)
    t.truthy(body, "composite body built")
    t.truthy(body:find("^#showtooltip"), "composite body starts with #showtooltip")
    t.truthy(body:find("/castsequence [combat] reset=combat item:5512, item:171267", 1, true),
        "in-combat picks joined into one /castsequence line")
    t.truthy(body:find("/use [nocombat] item:113509", 1, true),
        "out-of-combat pick → /use [nocombat] line")
end)

test("MacroManager: BuildCompositeBody drops a disabled sub-category from the in-combat sequence", function(t)
    local KCM = h.loader.loadPure()
    local M   = KCM.MacroManager
    local aio = KCM.Categories.Get("HP_AIO")

    local cfg = KCM.db.profile.categories.HP_AIO
    cfg.enabled.HS = false
    local body2 = M.BuildCompositeBody(aio, pickAll)
    t.truthy(body2, "composite body built with HS disabled")
    t.falsy(body2:find("item:5512", 1, true), "disabled HS pick is dropped")
    t.truthy(body2:find("/castsequence [combat] reset=combat item:171267", 1, true),
        "sequence now only carries the enabled in-combat pick")
    t.truthy(body2:find("/use [nocombat] item:113509", 1, true),
        "out-of-combat pick still present after disabling an in-combat ref")
end)

test("MacroManager: BuildCompositeBody returns nil for no usable picks or invalid inputs", function(t)
    local KCM = h.loader.loadPure()
    local M   = KCM.MacroManager
    local aio = KCM.Categories.Get("HP_AIO")

    local emptyPick = function() return nil end
    t.eq(M.BuildCompositeBody(aio, emptyPick), nil,
        "no usable picks → BuildCompositeBody returns nil")
    t.eq(M.BuildCompositeBody(KCM.Categories.Get("FOOD"), pickAll), nil,
        "non-composite category → nil")
    t.eq(M.BuildCompositeBody(aio, nil), nil, "missing pickFor → nil")
end)

test("MacroManager: BuildCompositeBody with only in-combat picks adds the out-of-combat /run fallback", function(t)
    local KCM = h.loader.loadPure()
    local M   = KCM.MacroManager
    local aio = KCM.Categories.Get("HP_AIO")

    local inOnly = function(ref) return (ref ~= "FOOD") and PICKS[ref] or nil end
    local body3 = M.BuildCompositeBody(aio, inOnly)
    t.truthy(body3, "in-combat-only composite body built")
    t.truthy(body3:find("/castsequence [combat] reset=combat item:5512, item:171267", 1, true),
        "in-combat line present when only in-combat picks exist")
    t.falsy(body3:find("[nocombat]", 1, true), "no /use [nocombat] line when out-of-combat pick missing")
    t.truthy(body3:find("no AIO Health option out of combat", 1, true),
        "in-combat-only body carries the out-of-combat empty-state /run fallback")
end)

test("MacroManager: BuildCompositeBody with only out-of-combat pick adds the in-combat /run fallback", function(t)
    local KCM = h.loader.loadPure()
    local M   = KCM.MacroManager
    local aio = KCM.Categories.Get("HP_AIO")

    local outOnly = function(ref) return (ref == "FOOD") and PICKS[ref] or nil end
    local body4 = M.BuildCompositeBody(aio, outOnly)
    t.truthy(body4, "out-of-combat-only composite body built")
    t.falsy(body4:find("/castsequence", 1, true), "no /castsequence line when in-combat picks missing")
    t.truthy(body4:find("/use [nocombat] item:113509", 1, true),
        "out-of-combat line present when only out-of-combat pick exists")
    t.truthy(body4:find("no AIO Health option in combat", 1, true),
        "out-of-combat-only body carries the in-combat empty-state /run fallback")
end)

test("MacroManager: BuildCompositeBody uses a spell pick's localized name in the /castsequence", function(t)
    local KCM  = h.loader.loadPure()
    local mock = h.loader.mock
    local M    = KCM.MacroManager
    local aio  = KCM.Categories.Get("HP_AIO")
    mock.setSpell(1231411, { name = "Recuperate", known = true })

    local spellPick = function(ref)
        if ref == "HS" then return KCM.ID.AsSpell(1231411) end
        if ref == "HP_POT" then return 171267 end
        return nil
    end
    local body5 = M.BuildCompositeBody(aio, spellPick)
    t.truthy(body5:find("/castsequence [combat] reset=combat Recuperate, item:171267", 1, true),
        "spell pick contributes its localized name to the /castsequence line")
end)

-- Pins the exact assembled body, line for line. The out-of-combat lines are
-- appended straight into the one `lines` table the whole body is built in — a
-- helper that returned its own table and got copied in would still pass the
-- `find` assertions above while adding a per-build allocation and an O(n) copy,
-- and could silently reorder or drop the tail. Two out-of-combat refs, so the
-- order WITHIN that section is pinned too. What a test can see is the assembled
-- order and the tail, not the allocation itself — mutating the append order or
-- dropping a line fails here; a table copy that preserves order would not.
test("MacroManager: BuildCompositeBody assembles #showtooltip, the /castsequence and every /use line in order", function(t)
    local KCM = h.loader.loadPure()
    local M   = KCM.MacroManager
    local aio = KCM.Categories.Get("HP_AIO")

    local cfg = KCM.db.profile.categories.HP_AIO
    cfg.orderOutOfCombat = { "FOOD", "HP_POT" }

    t.eq(M.BuildCompositeBody(aio, pickAll),
        "#showtooltip\n" ..
        "/castsequence [combat] reset=combat item:5512, item:171267\n" ..
        "/use [nocombat] item:113509\n" ..
        "/use [nocombat] item:171267",
        "in-combat line first, then every out-of-combat line in configured order")
end)

test("MacroManager: buildWeaponEnchantBody emits per-slot lines for MH+OH / one / neither", function(t)
    local KCM = h.loader.loadPure()
    local M   = KCM.MacroManager
    t.eq(M._buildWeaponEnchantBody(111, 222),
        "#showtooltip\n/use item:111\n/use 16\n/use item:222\n/use 17", "both hands")
    t.eq(M._buildWeaponEnchantBody(111, nil),
        "#showtooltip\n/use item:111\n/use 16", "main hand only")
    t.eq(M._buildWeaponEnchantBody(nil, 222),
        "#showtooltip\n/use item:222\n/use 17", "off hand only")
    t.eq(M._buildWeaponEnchantBody(nil, nil), nil, "neither -> nil")
end)

test("MacroManager: BuildBody VANTUS uses the default single /use body", function(t)
    local KCM = h.loader.loadPure()
    local M   = KCM.MacroManager
    t.eq(M.BuildBody("VANTUS", 245880), "#showtooltip\n/use item:245880",
        "VANTUS item pick → default single /use item body")
end)

-- ---------------------------------------------------------------------------
-- SetMacro — the write path, its result codes, and the fingerprint cache
-- ---------------------------------------------------------------------------

local function ownFood(mock, id)
    mock.setItem(id, { name = "Test Food", subType = "Food & Drink", tt = { healValue = 500 } })
    mock.setBag(id, 1)
    return id
end

test("MacroManager.SetMacro creates the macro on the first write", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 940001)
    t.eq(KCM.MacroManager.SetMacro("KCM_FOOD", 940001, "FOOD"), "created", "first write creates")
    t.truthy(mock.macros["KCM_FOOD"], "the macro now exists in the client")
end)

test("MacroManager.SetMacro records the body and icon it wrote", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 940002)
    KCM.MacroManager.SetMacro("KCM_FOOD", 940002, "FOOD")
    local state = KCM.db.profile.macroState["KCM_FOOD"]
    t.eq(state.lastItemID, 940002, "the picked item is remembered")
    t.eq(state.lastCat, "FOOD", "along with the category that drove it")
    t.truthy(state.lastBody:find("940002", 1, true), "and the exact body written")
    t.truthy(state.lastIcon, "and the icon, so an icon-only change still triggers a rewrite")
end)

test("MacroManager.SetMacro reports 'unchanged' and makes no API call on a repeat", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 940003)
    KCM.MacroManager.SetMacro("KCM_FOOD", 940003, "FOOD")

    local edits = 0
    local realEdit = _G.EditMacro
    _G.EditMacro = function(...) edits = edits + 1; return realEdit(...) end
    local result = KCM.MacroManager.SetMacro("KCM_FOOD", 940003, "FOOD")
    _G.EditMacro = realEdit

    t.eq(result, "unchanged", "an identical body short-circuits")
    t.eq(edits, 0, "no protected API is touched for a no-op recompute")
end)

-- The fingerprint caches this profile's last write, but KCM_* macros are
-- account-wide: another character's profile, or the player, can change the
-- live macro under it (CM-R-01).
test("MacroManager.SetMacro rewrites a macro another profile overwrote with its own body", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 950001)
    KCM.MacroManager.SetMacro("KCM_FOOD", 950001, "FOOD")
    mock.macros["KCM_FOOD"].body = "#showtooltip\n/use item:950002"  -- another character's pick
    -- red under: alreadyApplied trusting the fingerprint without the liveBody comparison
    t.eq(KCM.MacroManager.SetMacro("KCM_FOOD", 950001, "FOOD"), "edited", "the live body disagreed")
    t.eq(mock.macros["KCM_FOOD"].body, KCM.db.profile.macroState["KCM_FOOD"].lastBody,
        "the account macro holds this profile's body again")
    t.truthy(mock.macros["KCM_FOOD"].body:find("950001", 1, true), "this profile's pick")
end)

test("MacroManager.SetMacro recreates a KCM_ macro the player deleted", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 950003)
    KCM.MacroManager.SetMacro("KCM_FOOD", 950003, "FOOD")
    mock.macros["KCM_FOOD"] = nil
    -- red under: alreadyApplied trusting the fingerprint without the liveBody comparison
    t.eq(KCM.MacroManager.SetMacro("KCM_FOOD", 950003, "FOOD"), "created", "a missing macro is written")
    t.truthy(mock.macros["KCM_FOOD"].body:find("950003", 1, true), "with the pick")
end)

test("MacroManager.SetMacro queues the rewrite of an overwritten macro in combat", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 950004)
    KCM.MacroManager.SetMacro("KCM_FOOD", 950004, "FOOD")
    mock.macros["KCM_FOOD"].body = "#showtooltip\n/use item:950005"
    mock.setCombat(true)
    -- red under: alreadyApplied trusting the fingerprint without the liveBody comparison
    t.eq(KCM.MacroManager.SetMacro("KCM_FOOD", 950004, "FOOD"), "deferred", "no protected write in combat")
    mock.setCombat(false)
    t.eq(KCM.MacroManager.FlushPending(), 1, "the rewrite lands when combat ends")
    t.truthy(mock.macros["KCM_FOOD"].body:find("950004", 1, true), "with this profile's pick")
end)

test("MacroManager.SetMacro stays 'unchanged' when the live body matches, whatever the live icon", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 950006)
    KCM.MacroManager.SetMacro("KCM_FOOD", 950006, "FOOD")
    -- GetMacroInfo hands back a texture, not the stored icon key, so the icon is never compared.
    mock.macros["KCM_FOOD"].icon = 999999

    local edits = 0
    local realEdit = _G.EditMacro
    _G.EditMacro = function(...) edits = edits + 1; return realEdit(...) end
    local result = KCM.MacroManager.SetMacro("KCM_FOOD", 950006, "FOOD")
    _G.EditMacro = realEdit

    t.eq(result, "unchanged", "the live body still holds the fingerprint")
    t.eq(edits, 0, "no EditMacro")
end)

test("MacroManager.MarkAllStale forces one write of an identical body, then short-circuits again", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 940006)
    KCM.MacroManager.SetMacro("KCM_FOOD", 940006, "FOOD")

    local edits = 0
    local realEdit = _G.EditMacro
    _G.EditMacro = function(...) edits = edits + 1; return realEdit(...) end
    KCM.MacroManager.MarkAllStale()
    -- red under: a restriction lift leaving the fingerprint to short-circuit the rewrite, which is
    -- what left the action bar's #showtooltip icon blank after a mid-key reload until /reload
    local first = KCM.MacroManager.SetMacro("KCM_FOOD", 940006, "FOOD")
    local second = KCM.MacroManager.SetMacro("KCM_FOOD", 940006, "FOOD")
    _G.EditMacro = realEdit

    t.eq(first, "edited", "the identical body is written again")
    t.eq(second, "unchanged", "once only")
    t.eq(edits, 1, "exactly one EditMacro")
    t.eq(KCM.db.profile.macroState["KCM_FOOD"].lastItemID, 940006, "the fingerprint is kept, not wiped")
end)

test("MacroManager.MarkAllStale in combat defers the write and keeps the pick the bar draws", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 940007)
    KCM.MacroManager.SetMacro("KCM_FOOD", 940007, "FOOD")
    KCM.MacroManager.MarkAllStale()
    mock.setCombat(true)
    t.eq(KCM.MacroManager.SetMacro("KCM_FOOD", 940007, "FOOD"), "deferred", "queued, not written")
    t.eq(KCM.db.profile.macroState["KCM_FOOD"].lastItemID, 940007, "the macro bar still has its pick")
    mock.setCombat(false)
    t.eq(KCM.MacroManager.FlushPending(), 1, "the forced write lands when combat ends")
    t.eq(KCM.MacroManager.SetMacro("KCM_FOOD", 940007, "FOOD"), "unchanged", "and is not repeated")
end)

test("MacroManager.SetMacro edits in place when the pick changes", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 940004)
    ownFood(mock, 940005)
    KCM.MacroManager.SetMacro("KCM_FOOD", 940004, "FOOD")
    t.eq(KCM.MacroManager.SetMacro("KCM_FOOD", 940005, "FOOD"), "edited", "a new pick edits")
    t.truthy(mock.macros["KCM_FOOD"].body:find("940005", 1, true), "the body follows the new pick")
end)

test("MacroManager.SetMacro falls back to the empty body when nothing is picked", function(t)
    local KCM = h.loader.loadPure()
    KCM.MacroManager.SetMacro("KCM_FOOD", nil, "FOOD")
    local body = KCM.db.profile.macroState["KCM_FOOD"].lastBody
    t.eq(body, KCM.Categories.Get("FOOD").emptyText, "the category's empty-state stub is written")
end)

test("MacroManager.SetMacro resolves the category from the macro name if not told", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 940006)
    KCM.MacroManager.SetMacro("KCM_FOOD", 940006)
    t.eq(KCM.db.profile.macroState["KCM_FOOD"].lastCat, "FOOD",
        "the macroName -> category lookup keeps the empty-state fallback correct")
end)

test("MacroManager.SetMacro rejects an empty macro name", function(t)
    local KCM = h.loader.loadPure()
    t.eq(KCM.MacroManager.SetMacro("", 940007, "FOOD"), "error", "empty name is an error")
    t.eq(KCM.MacroManager.SetMacro(nil, 940007, "FOOD"), "error", "nil name is an error")
end)

test("MacroManager.SetMacro refuses to write before the DB is ready", function(t)
    local KCM = h.loader.loadPure()
    local saved = KCM.db
    KCM.db = nil
    local result = KCM.MacroManager.SetMacro("KCM_FOOD", 940008, "FOOD")
    KCM.db = saved
    t.eq(result, "error", "no macro is written against a missing profile")
end)

test("MacroManager.SetMacro errors out when the account macro quota is full", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 940009)
    local saved = _G.GetNumMacros
    _G.GetNumMacros = function() return 120 end
    local result = KCM.MacroManager.SetMacro("KCM_FOOD", 940009, "FOOD")
    _G.GetNumMacros = saved
    t.eq(result, "error", "creating past Blizzard's 120-macro cap fails cleanly")
    t.eq(KCM.db.profile.macroState["KCM_FOOD"], nil, "and leaves no state claiming it succeeded")
end)

test("MacroManager.SetMacro surfaces a rejected edit as an error", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 940010)
    ownFood(mock, 940011)
    KCM.MacroManager.SetMacro("KCM_FOOD", 940010, "FOOD")
    local saved = _G.EditMacro
    _G.EditMacro = function() return 0 end          -- client rejected the body
    local result = KCM.MacroManager.SetMacro("KCM_FOOD", 940011, "FOOD")
    _G.EditMacro = saved
    t.eq(result, "error", "a zero index from EditMacro is a failure, not a success")
    t.truthy(KCM.db.profile.macroState["KCM_FOOD"].lastBody:find("940010", 1, true),
        "the stored fingerprint still describes what is actually in the client")
end)

-- ---------------------------------------------------------------------------
-- Combat deferral and the flush queue
-- ---------------------------------------------------------------------------

test("MacroManager.SetMacro defers instead of writing while in combat", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 941001)
    mock.setCombat(true)
    local result = KCM.MacroManager.SetMacro("KCM_FOOD", 941001, "FOOD")
    t.eq(result, "deferred", "the write is queued, never attempted")
    t.eq(mock.macros["KCM_FOOD"], nil, "no protected API ran during combat")
end)

test("MacroManager.FlushPending applies a deferred write once combat ends", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 941002)
    mock.setCombat(true)
    KCM.MacroManager.SetMacro("KCM_FOOD", 941002, "FOOD")
    mock.setCombat(false)

    t.eq(KCM.MacroManager.FlushPending(), 1, "one queued write applied")
    t.truthy(mock.macros["KCM_FOOD"].body:find("941002", 1, true), "with the body queued in combat")
    t.eq(KCM.MacroManager.FlushPending(), 0, "and the queue is now empty")
end)

test("MacroManager.FlushPending refuses to run while still in combat", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 941003)
    mock.setCombat(true)
    KCM.MacroManager.SetMacro("KCM_FOOD", 941003, "FOOD")
    t.eq(KCM.MacroManager.FlushPending(), 0, "a mistimed flush cannot taint")
    t.eq(mock.macros["KCM_FOOD"], nil, "the queue is left intact for the real regen event")
end)

test("MacroManager.FlushPending gives up on a macro after three failed writes", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 941004)
    mock.setCombat(true)
    KCM.MacroManager.SetMacro("KCM_FOOD", 941004, "FOOD")
    mock.setCombat(false)

    -- Every write fails: CreateMacro produces no index.
    local savedCreate = _G.CreateMacro
    _G.CreateMacro = function() end
    mock.output = {}
    local applied = 0
    for _ = 1, 3 do applied = applied + KCM.MacroManager.FlushPending() end
    _G.CreateMacro = savedCreate

    t.eq(applied, 0, "nothing was ever written")
    local gaveUp = false
    for _, line in ipairs(mock.output) do
        if line:find("gave up on KCM_FOOD", 1, true) then gaveUp = true end
    end
    t.truthy(gaveUp, "the user is told once, rather than retrying forever every combat cycle")
    t.eq(KCM.MacroManager.FlushPending(), 0, "and the entry is dropped from the queue")
end)

test("MacroManager.FlushPending re-queues a write if combat resumes mid-flush", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 941005)
    mock.setCombat(true)
    KCM.MacroManager.SetMacro("KCM_FOOD", 941005, "FOOD")

    -- Out of combat for the flush guard, back in combat by the time the write
    -- is attempted — the shape of a flush racing the next pull.
    local calls = 0
    local saved = _G.InCombatLockdown
    _G.InCombatLockdown = function()
        calls = calls + 1
        return calls > 1
    end
    local applied = KCM.MacroManager.FlushPending()
    _G.InCombatLockdown = saved

    t.eq(applied, 0, "nothing counted as applied")
    mock.setCombat(false)
    t.eq(KCM.MacroManager.FlushPending(), 1, "the entry survived and flushes on the next regen")
end)

test("MacroManager: a queued write that already matches the live macro is dropped", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 941006)
    ownFood(mock, 941007)
    KCM.MacroManager.SetMacro("KCM_FOOD", 941006, "FOOD")   -- on disk out of combat

    mock.setCombat(true)
    t.eq(KCM.MacroManager.SetMacro("KCM_FOOD", 941007, "FOOD"), "deferred",
        "a different pick queues behind combat")
    -- Back to the pick already on disk: the stored fingerprint matches but the
    -- QUEUED body doesn't, so the queue is rewritten rather than short-circuited.
    t.eq(KCM.MacroManager.SetMacro("KCM_FOOD", 941006, "FOOD"), "deferred",
        "the stale queued body is replaced")
    -- Now fingerprint and queue agree: the queued EditMacro would be redundant.
    t.eq(KCM.MacroManager.SetMacro("KCM_FOOD", 941006, "FOOD"), "unchanged",
        "a queued write matching the live body is a no-op")

    mock.setCombat(false)
    t.eq(KCM.MacroManager.FlushPending(), 0, "and it was dropped from the queue, not replayed")
end)

test("MacroManager: a re-queued write keeps its retry count for the combat window", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 941008)
    ownFood(mock, 941009)
    mock.setCombat(true)
    KCM.MacroManager.SetMacro("KCM_FOOD", 941008, "FOOD")

    -- Every write fails, so each flush burns one attempt of the three.
    local savedCreate = _G.CreateMacro
    _G.CreateMacro = function() end
    mock.setCombat(false)
    KCM.MacroManager.FlushPending()                        -- attempts = 1

    -- Combat resumes and the pick changes: the entry is re-queued with a new
    -- body but must carry attempts=1 forward, so two more failures give up.
    mock.setCombat(true)
    KCM.MacroManager.SetMacro("KCM_FOOD", 941009, "FOOD")
    mock.setCombat(false)
    mock.output = {}
    KCM.MacroManager.FlushPending()                        -- attempts = 2
    KCM.MacroManager.FlushPending()                        -- attempts = 3 → give up
    _G.CreateMacro = savedCreate

    local gaveUp = false
    for _, line in ipairs(mock.output) do
        if line:find("gave up on KCM_FOOD", 1, true) then gaveUp = true end
    end
    t.truthy(gaveUp, "the retry counter survived the re-queue instead of restarting")
end)

-- REPLAY, NOT REBUILD (ConsumableMaster-R-01). A per-hand weapon-enchant body is
-- two /use item + /use <slot> pairs, not a single-item body, so the flush must
-- write the body that was queued rather than asking SetMacro to rebuild one
-- from the stored icon item. Before the fix a deferred KCM_WPN_ENCH came back
-- out of combat as "#showtooltip\n/use item:<mh>", with both slot lines gone.
--
-- red under: FlushPending routing non-composites through M.SetMacro
test("MacroManager.FlushPending replays a per-hand weapon-enchant body", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    local cat = KCM.Categories.Get("WPN_ENCH")
    mock.setItem(944001, { subType = "Other", tt = { isWeaponEnhance = true, weaponAffinity = "any" } })
    mock.setItem(944002, { subType = "Other", tt = { isWeaponEnhance = true, weaponAffinity = "any" } })
    mock.setBag(944001, 1)
    mock.setBag(944002, 1)

    mock.setCombat(true)
    t.eq(KCM.MacroManager.SetWeaponEnchantMacro(cat, 944001, 944002), "deferred",
        "the per-hand write queues behind combat")
    mock.setCombat(false)
    t.eq(KCM.MacroManager.FlushPending(), 1, "one queued write applied")

    local body = mock.macros["KCM_WPN_ENCH"] and mock.macros["KCM_WPN_ENCH"].body or ""
    t.truthy(body:find("/use item:944001", 1, true), "the main-hand item survived the flush")
    t.truthy(body:find("/use 16", 1, true), "and so did the main-hand slot line")
    t.truthy(body:find("/use item:944002", 1, true), "the off-hand item survived the flush")
    t.truthy(body:find("/use 17", 1, true), "and so did the off-hand slot line")
end)

-- The reachable path the finding named: /cm rewritemacros is allowed in
-- combat, so every macro it recomputes is deferred and replayed on regen.
--
-- red under: FlushPending routing non-composites through M.SetMacro
test("MacroManager: /cm rewritemacros in combat keeps the WPN_ENCH body", function(t)
    local KCM, mock = h.loader.loadFullAddon(), h.loader.mock
    -- A sword in the main hand takes the whetstone, a mace in the off hand the
    -- weightstone, so the two hands pick two different items. The full addon
    -- runs the real tooltip parser, so the affinity comes from tooltip text.
    mock.setItem(944011, { name = "Test Whetstone",   subType = "Other" })
    mock.setItem(944012, { name = "Test Weightstone", subType = "Other" })
    local tooltips = {
        [944011] = "Use: Sharpen your bladed weapon, increasing Attack Power by 10 for 1 hour.",
        [944012] = "Use: Weight your blunt weapon, increasing Attack Power by 15 for 1 hour.",
    }
    local savedTooltip = _G.C_TooltipInfo.GetItemByID
    _G.C_TooltipInfo.GetItemByID = function(id)
        if not tooltips[id] then return nil end
        return { lines = { { leftText = "Item " .. id }, { leftText = tooltips[id] } } }
    end
    KCM.Selector.AddItem("WPN_ENCH", 944011)
    KCM.Selector.AddItem("WPN_ENCH", 944012)
    mock.setBag(944011, 1)
    mock.setBag(944012, 1)
    mock.setItem(944100, { subType = "One-Handed Swords", classID = 2, subClassID = 7 })
    mock.setItem(944101, { subType = "One-Handed Maces",  classID = 2, subClassID = 4 })
    mock.setEquipped(16, 944100)
    mock.setEquipped(17, 944101)

    mock.setCombat(true)
    KCM:OnSlashCommand("rewritemacros")
    t.eq(mock.macros["KCM_WPN_ENCH"], nil, "nothing was written during combat")
    mock.setCombat(false)
    KCM:OnRegenEnabled()
    _G.C_TooltipInfo.GetItemByID = savedTooltip

    local body = mock.macros["KCM_WPN_ENCH"] and mock.macros["KCM_WPN_ENCH"].body or ""
    t.truthy(body:find("/use item:944011", 1, true), "the main-hand whetstone survived the regen flush")
    t.truthy(body:find("/use 16", 1, true), "and so did the main-hand slot line")
    t.truthy(body:find("/use item:944012", 1, true), "the off-hand weightstone survived the regen flush")
    t.truthy(body:find("/use 17", 1, true), "and so did the off-hand slot line")
end)

-- ---------------------------------------------------------------------------
-- InvalidateState
-- ---------------------------------------------------------------------------

test("MacroManager.InvalidateState forces the next pass to rewrite every body", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 942001)
    KCM.MacroManager.SetMacro("KCM_FOOD", 942001, "FOOD")
    t.eq(KCM.MacroManager.SetMacro("KCM_FOOD", 942001, "FOOD"), "unchanged", "cached first")

    KCM.MacroManager.InvalidateState()
    t.eq(next(KCM.db.profile.macroState), nil, "the fingerprint cache is emptied")
    t.eq(KCM.MacroManager.SetMacro("KCM_FOOD", 942001, "FOOD"), "edited",
        "so the same pick is written to the client again (/cm rewritemacros)")
end)

test("MacroManager.InvalidateState drops queued combat writes", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 942002)
    mock.setCombat(true)
    KCM.MacroManager.SetMacro("KCM_FOOD", 942002, "FOOD")
    KCM.MacroManager.InvalidateState()
    mock.setCombat(false)
    t.eq(KCM.MacroManager.FlushPending(), 0,
        "queued entries reference stale expectations, so they are discarded")
end)

-- debug-logging-§8, read with v2.44.0's debug-logging-§10: clearing learned data
-- is a data mutation, so the forced rebuild says what it forgot. It is the one
-- write to macroState a player can trigger (/cm rewritemacros, Force rewrite
-- macros), and before this it cleared the cache without a trace.
--
-- red under: InvalidateState emitting no [Macro] line with debug on, or one with
-- debug off.
test("MacroManager.InvalidateState traces what it cleared, and only with debug on", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 942003)
    KCM.MacroManager.SetMacro("KCM_FOOD", 942003, "FOOD")

    -- loadPure does not load core/Debug.lua, so the sink is stood up here.
    local lines = {}
    KCM.Debug = function(tag, fmt, ...)
        lines[#lines + 1] = { tag = tag, text = fmt:format(...) }
    end
    KCM.State = KCM.State or {}
    KCM.State.debug = false
    KCM.MacroManager.InvalidateState()
    t.eq(#lines, 0, "debug off: no line")

    KCM.MacroManager.SetMacro("KCM_FOOD", 942003, "FOOD")
    mock.setCombat(true)
    KCM.MacroManager.SetMacro("KCM_FOOD", 942004, "FOOD")
    mock.setCombat(false)
    KCM.State.debug = true
    KCM.MacroManager.InvalidateState()
    KCM.State.debug = false
    t.eq(#lines, 1, "debug on: exactly one line")
    t.eq(lines[1] and lines[1].tag, "Macro", "under the macro write path's tag")
    t.eq(lines[1] and lines[1].text,
        "forced rewrite: cleared 1 macro fingerprint(s) and 1 queued write(s)",
        "naming how much learned state it dropped")
end)

-- ---------------------------------------------------------------------------
-- Oversized bodies
-- ---------------------------------------------------------------------------

test("MacroManager falls back to the empty body when a body exceeds 255 bytes", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 943001)
    local realBuild = KCM.MacroManager.BuildBody
    KCM.MacroManager.BuildBody = function() return string.rep("x", 300) end
    mock.output = {}
    KCM.MacroManager.SetMacro("KCM_FOOD", 943001, "FOOD")
    KCM.MacroManager.BuildBody = realBuild

    t.eq(KCM.db.profile.macroState["KCM_FOOD"].lastBody, KCM.Categories.Get("FOOD").emptyText,
        "a truncated body would corrupt the macro, so the empty stub is written instead")
    t.ne(KCM.db.profile.macroState["KCM_FOOD"].lastIcon, 134400,
        "and the stored icon drops the dynamic-icon sentinel, since the body has no #showtooltip")
end)

test("MacroManager warns about an oversized body only once per category", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 943002)
    local realBuild = KCM.MacroManager.BuildBody
    KCM.MacroManager.BuildBody = function() return string.rep("x", 300) end
    mock.output = {}
    KCM.MacroManager.SetMacro("KCM_FOOD", 943002, "FOOD")
    KCM.MacroManager.SetMacro("KCM_FOOD", 943002, "FOOD")
    KCM.MacroManager.BuildBody = realBuild

    local warnings = 0
    for _, line in ipairs(mock.output) do
        if line:find("exceeds 255 bytes", 1, true) then warnings = warnings + 1 end
    end
    t.eq(warnings, 1, "one chat line per category per session, not one per recompute")
end)

-- The write path's debug gate must be a PREDICATE, never a logging wrapper:
-- Lua evaluates call arguments before the callee runs, so `dbg(fmt, tostring(x))`
-- pays for tostring(x) with debug OFF. The probe key counts its own __tostring
-- calls, which is exactly the allocation the standard's zero-alloc rule forbids
-- on a gated diagnostic.
test("MacroManager: the debug gate is a predicate — diagnostic arguments are not evaluated with debug off", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 943010)
    local realBuild = KCM.MacroManager.BuildBody
    KCM.MacroManager.BuildBody = function() return string.rep("x", 300) end

    local stringified = 0
    local probeKey = setmetatable({}, {
        __tostring = function() stringified = stringified + 1 return "PROBE" end,
    })

    KCM.State = KCM.State or {}
    KCM.State.debug = false
    KCM.MacroManager.SetMacro("KCM_PROBE", 943010, probeKey)
    t.eq(stringified, 0, "debug off → the oversize diagnostic's tostring(catKey) never runs")

    -- loadPure does not load core/Debug.lua, so the sink has to be stood up
    -- before the gate is allowed to open. The oversize line is change-gated
    -- through the console's KCM.DebugChanged (CM-17), so that is its sink.
    local sunk = 0
    KCM.Debug = function() end   -- the landed write's own [Macro] line
    KCM.DebugChanged = function(_, _, fmt)
        if tostring(fmt):find("exceeds", 1, true) then sunk = sunk + 1 end
    end
    KCM.State.debug = true
    KCM.MacroManager.SetMacro("KCM_PROBE2", 943010, probeKey)
    t.eq(sunk, 1, "debug on → the oversize diagnostic reaches the sink")
    KCM.MacroManager.BuildBody = realBuild
    KCM.State.debug = false
    t.truthy(stringified > 0, "debug on → the same diagnostic does run")
end)

-- ---------------------------------------------------------------------------
-- Weapon enchant macro
-- ---------------------------------------------------------------------------

test("MacroManager.SetWeaponEnchantMacro writes the empty stub when neither hand has a pick", function(t)
    local KCM = h.loader.loadPure()
    local cat = KCM.Categories.Get("WPN_ENCH")
    KCM.MacroManager.SetWeaponEnchantMacro(cat, nil, nil)
    t.eq(KCM.db.profile.macroState["KCM_WPN_ENCH"].lastBody, cat.emptyText,
        "an unenhanceable weapon set still leaves a valid macro on the bar")
end)

-- END TO END, AT THE LEVEL THE BUG WAS REPORTED. The selector test pins the
-- pick; this pins what the player actually sees on the action bar, because the
-- symptom was never "the pick is wrong" -- /cm dump pick happily reported the
-- oil as picked, since it asks PickBestForCategory, which no per-hand category
-- ever uses. It was the macro that came out empty.
test("MacroManager: a hunter with a bow and an oil gets a real body, not the stub", function(t)
    local KCM  = h.loader.loadPure()
    local mock = h.loader.mock
    local cat  = KCM.Categories.Get("WPN_ENCH")

    mock.setItem(945001, { subType = "Other", tt = { isWeaponEnhance = true, weaponAffinity = "any", statBuffs = { { stat = "CRIT", amount = 13 } } } })
    KCM.Selector.AddItem("WPN_ENCH", 945001)
    mock.setBag(945001, 1)
    mock.setItem(945100, { subType = "Bows", classID = 2, subClassID = 2 })
    mock.setEquipped(16, 945100)
    mock.setEquipped(17, nil)

    local mh = KCM.Selector.PickBestForSlot("WPN_ENCH", 16, nil)
    local oh = KCM.Selector.PickBestForSlot("WPN_ENCH", 17, nil)
    KCM.MacroManager.SetWeaponEnchantMacro(cat, mh, oh)

    t.truthy(KCM.db.profile.macroState["KCM_WPN_ENCH"].lastBody ~= cat.emptyText,
        "a bow and an any-affinity oil must not produce the empty-state stub")
end)

test("MacroManager.SetWeaponEnchantMacro takes its icon from the main hand", function(t)
    local KCM = h.loader.loadPure()
    KCM.MacroManager.SetWeaponEnchantMacro(KCM.Categories.Get("WPN_ENCH"), 944001, 944002)
    t.eq(KCM.db.profile.macroState["KCM_WPN_ENCH"].lastItemID, 944001,
        "the main-hand stone is what the action bar shows")
end)

test("MacroManager.SetWeaponEnchantMacro guards a missing category or DB", function(t)
    local KCM = h.loader.loadPure()
    t.eq(KCM.MacroManager.SetWeaponEnchantMacro(nil, 1, 2), "error", "no category is an error")
    local saved = KCM.db
    KCM.db = nil
    local result = KCM.MacroManager.SetWeaponEnchantMacro(KCM.Categories.Get("WPN_ENCH"), 1, 2)
    KCM.db = saved
    t.eq(result, "error", "no DB is an error")
end)

-- ---------------------------------------------------------------------------
-- SetCompositeMacro's write tail (F-006)
-- ---------------------------------------------------------------------------
-- SetCompositeMacro used to re-implement commitMacro's five-step ladder inline,
-- and the two copies had drifted in three places. These pin the three, so the
-- unified path cannot quietly regrow a second opinion:
--   * the icon is a sentinel chosen by whether the body is active, not iconFor;
--   * a composite stores no lastItemID, because no single item is behind it;
--   * a deferred composite carries `cat`, which is what routes the queued write
--     back through SetCompositeMacro instead of SetMacro on flush -- the
--     mechanism behind F-001.

-- Mirrors modules/MacroManager.lua. Named here rather than exported: the values
-- are a client contract (134400 is WoW's "?" fileID, which makes the bar follow
-- #showtooltip), so a test that hard-codes them fails if the contract moves.
-- The empty icon is per client (core/Compat.lua): Retail's cooking pot, Forever's note.
local FOREVER = dofile("tests/_kit/mock_client.lua").current() == "forever"
local DEFAULT_ICON, DYNAMIC_ICON = FOREVER and 134328 or 7704166, 134400

local function compositeWith(KCM, picks)
    KCM.Selector.PickBestForCategory = function(refKey) return picks[refKey] end
    return KCM.Categories.Get("HP_AIO")
end

test("MacroManager.SetCompositeMacro stores the dynamic icon and no item id", function(t)
    local KCM = h.loader.loadPure()
    local aio = compositeWith(KCM, { HS = 5512, HP_POT = 171267, FOOD = 113509 })
    t.eq(KCM.MacroManager.SetCompositeMacro(aio), "created", "first write creates")
    local st = KCM.db.profile.macroState[aio.macroName]
    t.eq(st.lastIcon, DYNAMIC_ICON,
        "an active composite body has #showtooltip, so the bar follows the live step")
    t.eq(st.lastItemID, nil, "no single item is behind a composite")
end)

test("MacroManager.SetCompositeMacro falls back to the default icon with no picks", function(t)
    local KCM = h.loader.loadPure()
    local aio = compositeWith(KCM, {})
    KCM.MacroManager.SetCompositeMacro(aio)
    t.eq(KCM.db.profile.macroState[aio.macroName].lastIcon, DEFAULT_ICON,
        "an empty-state body has no #showtooltip, so the pot renders directly")
end)

test("MacroManager.SetCompositeMacro coalesces an unchanged rewrite", function(t)
    local KCM = h.loader.loadPure()
    local aio = compositeWith(KCM, { HS = 5512, HP_POT = 171267, FOOD = 113509 })
    KCM.MacroManager.SetCompositeMacro(aio)
    t.eq(KCM.MacroManager.SetCompositeMacro(aio), "unchanged",
        "same body and icon → no second EditMacro")
end)

test("MacroManager.SetCompositeMacro defers in combat and replays as a composite", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    local aio = compositeWith(KCM, { HS = 5512, HP_POT = 171267, FOOD = 113509 })

    mock.setCombat(true)
    t.eq(KCM.MacroManager.SetCompositeMacro(aio), "deferred", "no secure write in combat")
    t.eq(KCM.db.profile.macroState[aio.macroName], nil,
        "and nothing stored claims it was written")

    mock.setCombat(false)
    t.eq(KCM.MacroManager.FlushPending(), 1, "the queued entry replays out of combat")
    t.eq(KCM.db.profile.macroState[aio.macroName].lastIcon, DYNAMIC_ICON,
        "and it replayed through SetCompositeMacro — a SetMacro replay would have " ..
        "resolved the icon from an itemID the entry does not carry")
end)

test("MacroManager.SetCompositeMacro guards a non-composite category and a missing DB", function(t)
    local KCM = h.loader.loadPure()
    t.eq(KCM.MacroManager.SetCompositeMacro(KCM.Categories.Get("FOOD")), "error",
        "a single category is not a composite")
    t.eq(KCM.MacroManager.SetCompositeMacro(nil), "error", "no category is an error")
    local aio = compositeWith(KCM, { HS = 5512 })
    local saved = KCM.db
    KCM.db = nil
    local result = KCM.MacroManager.SetCompositeMacro(aio)
    KCM.db = saved
    t.eq(result, "error", "no DB is an error")
end)

-- The architecture-§5 named-state claim docs/schema.md makes -- MacroManager owns
-- the macro fingerprint cache, and commitMacro and InvalidateState are its only
-- writers -- checked against the source rather than trusted. A write the naming
-- leaves out is a MUST failure, so a new writer in another file must fail here
-- until it is named. MacroDisplay reads the cache and writes nothing.
--
-- red under: any file but modules/MacroManager.lua assigning `macroState` or one
-- of its entries.
test("Named state: modules/MacroManager.lua is the only runtime writer of macroState", function(t)
    local root = _G.KCM_TEST_ROOT or "."
    local offenders = {}
    for _, rel in ipairs(h.loader.tocFiles()) do
        if rel ~= "modules/MacroManager.lua" and rel:match("^[cms][a-z]*/.+%.lua$") then
            local f = io.open(root .. "/" .. rel, "r")
            if f then
                local n = 0
                for line in f:lines() do
                    n = n + 1
                    local code = line:gsub("%-%-.*$", "")
                    local s = code:find("[^=~<>]=%f[^=]")
                    if s and code:sub(1, s):find("macroState%f[^%w_]") then
                        offenders[#offenders + 1] = rel .. ":" .. n
                    end
                end
                f:close()
            end
        end
    end
    t.eq(#offenders, 0, "macroState written outside MacroManager: " .. table.concat(offenders, ", "))
end)

-- ---------------------------------------------------------------------------
-- Read-only accessors for the diagnostics report (DX-CM)
-- ---------------------------------------------------------------------------
-- The queue, the oversize gate and the give-up record are file-local, so the
-- report reads them through these copies and can never mutate the write path.

test("MacroManager.PendingSnapshot copies the combat queue, sorted by macro name", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    t.eq(#KCM.MacroManager.PendingSnapshot(), 0, "an empty queue reads as an empty list")
    ownFood(mock, 944001)
    ownFood(mock, 944002)
    mock.setCombat(true)
    KCM.MacroManager.SetMacro("KCM_HP_POT", 944002, "HP_POT")
    KCM.MacroManager.SetMacro("KCM_FOOD", 944001, "FOOD")

    local snap = KCM.MacroManager.PendingSnapshot()
    t.eq(#snap, 2, "one row per queued macro")
    t.eq(snap[1].name, "KCM_FOOD", "rows sorted by macro name")
    t.eq(snap[2].name, "KCM_HP_POT", "rows sorted by macro name")
    t.eq(snap[1].catKey, "FOOD", "the row names the category")
    t.eq(snap[1].itemID, 944001, "and the icon item the queued body carries")
    t.eq(snap[1].attempts, 0, "no failed flush yet")
    t.eq(snap[1].composite, false, "a single-category write is not a composite")
    t.eq(snap[1].bytes, string.len("#showtooltip\n/use item:944001"), "the queued body's size, not the body")
    t.eq(snap[1].body, nil, "the body itself stays out of the snapshot")

    snap[1].attempts = 99
    snap[3] = { name = "KCM_FAKE" }
    mock.setCombat(false)
    t.eq(KCM.MacroManager.FlushPending(), 2, "editing the copy changed nothing in the real queue")
    t.eq(#KCM.MacroManager.PendingSnapshot(), 0, "and the drained queue reads empty")
end)

test("MacroManager.WriteTracking reports oversized categories and given-up macros", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    local track = KCM.MacroManager.WriteTracking()
    t.eq(#track.oversized, 0, "nothing oversized at load")
    t.eq(#track.gaveUp, 0, "nothing given up at load")

    ownFood(mock, 944010)
    local realBuild = KCM.MacroManager.BuildBody
    KCM.MacroManager.BuildBody = function() return string.rep("x", 300) end
    KCM.MacroManager.SetMacro("KCM_FOOD", 944010, "FOOD")
    KCM.MacroManager.BuildBody = realBuild

    ownFood(mock, 944011)
    mock.setCombat(true)
    KCM.MacroManager.SetMacro("KCM_HP_POT", 944011, "HP_POT")
    mock.setCombat(false)
    local savedCreate = _G.CreateMacro
    _G.CreateMacro = function() end
    for _ = 1, 3 do KCM.MacroManager.FlushPending() end
    _G.CreateMacro = savedCreate

    track = KCM.MacroManager.WriteTracking()
    t.eq(#track.oversized, 1, "one oversized category")
    t.eq(track.oversized[1], "FOOD", "named by its category key")
    t.eq(#track.gaveUp, 1, "one macro given up on")
    t.eq(track.gaveUp[1].name, "KCM_HP_POT", "named by its macro")
    t.eq(track.gaveUp[1].attempts, 3, "with the attempts it took")

    track.oversized[1] = "MUTATED"
    t.eq(KCM.MacroManager.WriteTracking().oversized[1], "FOOD", "the lists are copies")

    KCM.MacroManager.InvalidateState()
    track = KCM.MacroManager.WriteTracking()
    t.eq(#track.oversized, 0, "a forced rewrite forgets the oversize gate")
    t.eq(#track.gaveUp, 0, "and the give-up record")
end)

test("MacroManager: a landed write leaves one [Macro] line naming what it wrote; an unchanged pass none", function(t)
    local KCM, mock = h.loader.loadPure(), h.loader.mock
    ownFood(mock, 940008)
    KCM.State = KCM.State or {}
    KCM.State.debug = true
    local lines = {}
    KCM.Debug = setmetatable({ IsOn = function() return true end }, { __call = function(_, tag, fmt, ...)
        if tag ~= "Macro" then return end
        local n = select("#", ...)
        local args = { ... }
        for i = 1, n do args[i] = tostring(args[i]) end
        local count = #lines
        lines[count + 1] = fmt:format(unpack(args, 1, n))
    end })
    KCM.MacroManager.SetMacro("KCM_FOOD", 940008, "FOOD")
    -- red under: commitMacro writing silently
    t.eq(#lines, 1, "one line for the write")
    t.truthy(lines[1] and lines[1]:find("KCM_FOOD created item=940008 icon=134400", 1, true), lines[1])
    KCM.MacroManager.SetMacro("KCM_FOOD", 940008, "FOOD")
    t.eq(#lines, 1, "an unchanged pass writes nothing and says nothing")
end)
