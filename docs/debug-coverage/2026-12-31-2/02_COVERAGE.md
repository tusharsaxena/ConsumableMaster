# Consumable Master: debug coverage, coverage and counts (2026-12-31, second check)

## Each flow against the output

| Flow | Trace | Report | Not covered |
|---|---|---|---|
| F1 upgrade | `[DB]` | State (the two versions) | |
| F2 sweep at login | `[GC]` | Cat (what is left) | |
| F3 launcher | `[Init]`, `[Launcher]` | State | |
| F4 scan | `[Scan]` | Bags, Tip | |
| F5 pick | `[Calc] passed over` | Cat (`skipped=`, score) | |
| F6 write | `[Macro]`, `[Calc]` | Macro, Cat (`picks now`) | |
| F7 refused write | `[Macro]` | Macro | |
| F8 combat | `[Calc]`, `[Macro]`, `[Event]` | Macro | |
| F9 raise | `[Macro]` | none | |
| F10 spec, weapon | `[Event]` | Spec, Wpn | |
| F11 poison | `[Macro]` | Cat | |
| F12 bar shown | `[Bar]` | Bar (`visibility result`) | |
| F13 slots | `[Bar]`, `[Set]` | Bar | |
| F14 list edits | `[Prio]` | Cat | |
| F15, F16 refusals | `[Cmd]` | none | |
| F17 settings | `[Set]`, `[Cmd]` | Set | |
| F18, F19 profiles | `[Profile]`, `[Set]` | State | |
| F20 off and on | `[Lifecycle]`, `[State]`, `[Bus]` | State | |
| F21 settings window | `[Cfg]`, `[Prio]`, `[TIMING]`, `[Cmd]` | TIMING | one timing line per repaint on three Macros tabs (DC-1, noise) |
| F22 skin picker | `[Skin]`, `[TIMING]` | TIMING | |
| F23 probe | own report | none | |
| F24 empty buttons | none | Set (the opacity) | on purpose |
| F25 page reset | `[Set]`, `[Prio]`, `[Cmd]` | Cat, Set | |

## Bug reports tried

GitHub has four bugs on record, all closed and all developer matters, and the CurseForge journal has no comment on this
addon. These five are the ones the addon's own flows make likely.

| Report | From the log and the report today |
|---|---|
| "It picked the wrong food" | Yes. `[Calc] FOOD passed over: 900002 (level 80 < 90)`, and the report's row ends `skipped=level 80 < 90`. A lower score shows in the row's own `score`. |
| "My macro is empty and I have food" | Yes. The same line, beside `[Macro] KCM_FOOD edited item=nil`. A tooltip that has not loaded is in the report's `Tip` section. |
| "The macro bar is gone" | Yes. `[Bar] hidden: visibility never`, and `visibility result:` in the report. |
| "The macro did not change after the fight" | Yes. Held, queued and flushed work is logged, with any refusal by the client. |
| "My settings, or a profile, are gone after the update" | Yes. The upgrade and the login sweep land when logging is turned on in that session, and a deletion made with logging on has its line. Logging lasts one session, so one from an earlier session cannot be seen. |

## The counts

Made headless, with the suite's fakes, by the script below. They are not counts from the game. It is the earlier script of
today with the steps 4m to 4o added: every other Macros tab, the General page and the Profiles page. Before is 00c193f, the
commit this run started from; after is ffa5d75. The before figures come from the earlier bundle, whose code for these lines was the same.

| | Retail before | Retail after | WoW Forever before | WoW Forever after |
|---|---|---|---|---|
| Lines in a normal session (steps 1 to 3) | 267 | 267 | 266 | 266 |
| Lines in the steady state, the twelve paths measured before | 101 | 1 | 101 | 1 |
| Lines in the steady state, all paths | not measured | 301 | not measured | 301 |
| Lines in the report, running and stood down | 260 | 274 | 271 | 285 |
| Lines written with logging off | 0 | 0 | 0 | 0 |

The report's section code did not change. It is longer here because the script now opens every Macros tab, and its `TIMING` section
lists each tab opened. The report's limit is 1200 lines.

One steady line is the first item-info pass, as intended. The other 300 are DC-1: 100 each for the Poison, AIO Health and AIO Mana
tabs, all `[TIMING]`. Every other tab and page is quiet.

With logging off, no text was formatted for a debug line in this session. The off count sees `string.format`, `table.concat`
and `tostring` called from the addon's own files; the entries it prints are chat answers, page text and working keys. The timer's
label is one of those keys: the report lists it, logging on or off. The count does not see text joined with two dots, or a branch
the session did not reach, so the lines were read as well.

Limits of the fakes. A named frame is not published, so the report says `frame: built=no` for a bar that was built. The
settings window cannot open, so `[Cfg] opened` is missing. The database fake deletes a profile without its event, so step 3k
has no line; `tests/test_debugcoverage.lua` calls the registered handler instead. The clock stands still, so a timing line reads
0.0 ms. A talent change on either client was not played.

```text
== logging on, retail
    0  1a login, an older store migrated (logging is always off here)
    5  1b debug on
    4  1c a loading screen
    4  2a a food looted, picked
    3  2b a food too high for the character looted, not picked
    4  2c the only usable food eaten: empty macro, one unusable food left
    3  2d an item added by hand
    3  2e moved up
    3  2f blocked by hand
    2  2g blocked again (refused)
    2  2h add with a bad id (refused)
    2  2i unknown category (refused)
    3  2j category reset
    4  2k food back
    2  2l weapon swapped, no oil
    4  2m a composite step toggled
    2  2n unknown composite step (refused)
    2  2o stat reset with nothing to reset (refused)
    3  2p spec change
    2  2q macro bar on
    2  2r bar unlocked
    2  2s bar locked
    3  2t visibility never (bar hidden)
    3  2u visibility always
    1  2v two slots swapped
    0  2w combat entered
    3  2x loot in combat (deferred)
    2  2y bar off in combat (held)
    1  2z reorder in combat (refused)
    6  2aa combat left
    3  2ab bar on again
   19  2ac a restriction lifted
    5  2ad a category that raises
   19  2ae every macro write refused by the client
   19  2af resync
    3  2ag gc
    1  3a settings opened
    0  3b page general shown
    0  3b page macrobar shown
    1  3b page statpriority shown
    4  3b page macros shown
    2  3b page profiles shown
    3  3b macros tab changed
    2  3c a setting changed
    2  3d a color changed
    2  3e a setting reset
    2  3f a bad value (refused)
    2  3g unknown verb
   21  3h profile switched
   21  3i profile copied
   21  3j profile switched back
    0  3k profile deleted
   21  3l global reset
    6  3m bar on, then stand-down
    2  3n a verb while disabled (refused)
    6  3o stand-up
    0  4a 100 bag updates, nothing changed
    1  4b 100 item-info events for a bag item
    0  4i 100 alternating bag / item-info passes, nothing changed
    0  4c 100 cooldown events
    0  4d 100 bar refreshes
    0  4e 100 bar updates
    0  4f 100 aura events
    0  4j 100 bag updates, nothing changed, the Macros page open
    0  4k 100 bag updates, nothing changed, Macro Bar > Buttons open
    0  4l 100 bag updates, nothing changed, the Stat Priority page open
    0  4m 100 bag updates, nothing changed, Macros > DRINK open
    0  4m 100 bag updates, nothing changed, Macros > HP_POT open
    0  4m 100 bag updates, nothing changed, Macros > MP_POT open
    0  4m 100 bag updates, nothing changed, Macros > HS open
    0  4m 100 bag updates, nothing changed, Macros > VANTUS open
    0  4m 100 bag updates, nothing changed, Macros > FLASK open
    0  4m 100 bag updates, nothing changed, Macros > CMBT_POT open
    0  4m 100 bag updates, nothing changed, Macros > STAT_FOOD open
    0  4m 100 bag updates, nothing changed, Macros > WPN_ENCH open
  100  4m 100 bag updates, nothing changed, Macros > POISON open
    0  4m 100 bag updates, nothing changed, Macros > AUG_RUNE open
    0  4m 100 bag updates, nothing changed, Macros > BLOODLUST open
    0  4m 100 bag updates, nothing changed, Macros > BATTLE_REZ open
  100  4m 100 bag updates, nothing changed, Macros > HP_AIO open
  100  4m 100 bag updates, nothing changed, Macros > MP_AIO open
    0  4n 100 bag updates, nothing changed, the General page open
    0  4o 100 bag updates, nothing changed, the Profiles page open
    0  4g 100 bag updates in one fight
    0  4h 100 bar refreshes in one fight
normal session: 267   steady state: 301
```

On WoW Forever the counts are the same, except that "moved up" writes one line less, because the added food is already first
there, and that step 4m has its own tabs: Bandage, Elixir, Protection Potion and Scroll are quiet too.

The script, run from the addon's root with `ka0s-bounded lua5.1 <file> [verbose]`:

```lua
-- One normal session of Consumable Master with debug logging on, then off (fakes throughout).
-- Run from the addon's root: ka0s-bounded lua5.1 <this file> [verbose]; KA0S_KIT_CLIENT=forever for WoW Forever.
-- It loads tests/run.lua up to its suite list, so the loader, the mocks and the file lists are the addon's own.
local VERBOSE = arg and arg[1] == "verbose"
local realPrint, real = print, { format = string.format, concat = table.concat, tostring = tostring }
local src = {}
for l in io.lines("tests/run.lua") do if l:find("^local SUITES = {") then break end; src[#src + 1] = l end
arg = { [0] = "./tests/run.lua" }
assert(loadstring(real.concat(src, "\n"), "@tests/run.lua"))()
local h = _G.KCM_TEST; local L, M = h.loader, h.mock
local built                                   -- "file:line" -> calls, while counting
local function hook(tbl, name)
  local fn = tbl[name]
  tbl[name] = function(...)
    if built then
      local i = debug.getinfo(2, "Sl"); local s = i and i.source or ""
      if s:find("/core/") or s:find("/modules/") or s:find("/settings/") then
        local k = s:gsub("^@%.?/?", "") .. ":" .. i.currentline; built[k] = (built[k] or 0) + 1
      end
    end
    return fn(...)
  end
end
local forever = L.CLIENT_SKIN == "forever"

local function session(on)
  local KCM = L.loadFullAddon()
  local B, D = M.base, KCM.DebugLog.instance
  local buf, steps, last = D.buffer, {}, 0
  local function step(name) steps[#steps + 1] = { name = name, n = #buf - last, from = last + 1, to = #buf }; last = #buf end
  local function fire() for _ = 1, 4 do if B.__fireTimers then B.__fireTimers() end end end
  local function slash(s) KCM:OnSlashCommand(s); fire() end
  local function try(name, fn) local ok, e = pcall(fn); fire(); if not ok then name = name .. "  [NOT PLAYED: " .. real.tostring(e):sub(1, 90) .. "]" end; step(name) end
  local function food(id, n, minLevel) M.setItem(id, { subType = "Food & Drink", tt = { healValue = 500, isFood = true, minLevel = minLevel } }); M.setBag(id, n) end
  local function bag() KCM:OnBagUpdateDelayed(); fire() end
  local H = KCM.Settings.Helpers
  -- The client's tooltip text is not in the mock; the addon's own tests answer from the fake item the same way.
  KCM.TooltipCache.Get = function(id)
    local it = M.items and M.items[id]
    if not it or not it.tt then return { pending = true } end
    local o = { itemName = "item" .. id }; for k, v in pairs(it.tt) do o[k] = v end; return o
  end
  built = (not on) and {} or nil
  KCM.db.profile.skin.pickerSeen = true
  -- An older profile: login's migration has work.
  KCM.db.global.schemaVersion, KCM.db.profile.schemaVersion = 7, 7; KCM.Database.RunMigrations()
  KCM:OnEnable(); KCM:OnPlayerEnteringWorld("PLAYER_ENTERING_WORLD", true, false); fire(); step("1a login, an older store migrated (logging is always off here)")
  if on then slash("debug on") end; step("1b debug on")
  KCM:OnPlayerEnteringWorld("PLAYER_ENTERING_WORLD", false, false); fire(); step("1c a loading screen")
  food(900001, 5); bag(); step("2a a food looted, picked")
  food(900002, 5, 90); bag(); step("2b a food too high for the character looted, not picked")
  M.bags[900001] = nil; M.bagSlots = { { itemID = 900002, stackCount = 5 } }; bag(); step("2c the only usable food eaten: empty macro, one unusable food left")
  slash("priority food add 900001"); step("2d an item added by hand")
  slash("priority food up 900001"); step("2e moved up")
  slash("priority food remove 900001"); step("2f blocked by hand")
  slash("priority food remove 900001"); step("2g blocked again (refused)")
  slash("priority food add abc"); step("2h add with a bad id (refused)")
  slash("priority nosuch list"); step("2i unknown category (refused)")
  slash("priority food reset"); step("2j category reset")
  food(900001, 3); bag(); step("2k food back")
  M.setEquipped(16, 700016); M.setItem(700016, { subType = "One-Handed Swords" }); KCM:OnEquipmentChanged("PLAYER_EQUIPMENT_CHANGED", 16); fire(); step("2l weapon swapped, no oil")
  slash("aio hp_aio toggle hp_pot"); step("2m a composite step toggled")
  slash("aio hp_aio toggle nosuch"); step("2n unknown composite step (refused)")
  slash("stat reset"); step("2o stat reset with nothing to reset (refused)")
  KCM:OnSpecChanged("PLAYER_SPECIALIZATION_CHANGED", "player"); fire(); step("2p spec change")
  slash("bar on"); step("2q macro bar on"); slash("bar unlock"); step("2r bar unlocked"); slash("bar lock"); step("2s bar locked")
  slash("set visibility never"); step("2t visibility never (bar hidden)"); slash("set visibility always"); step("2u visibility always")
  try("2v two slots swapped", function() KCM.MacroBar.SwapSlots("FOOD", "DRINK") end)
  M.setCombat(true); step("2w combat entered")
  M.setBag(900003, 1); M.setItem(900003, { subType = "Food & Drink", tt = { healValue = 900 } }); bag(); step("2x loot in combat (deferred)")
  slash("bar off"); step("2y bar off in combat (held)")
  KCM.MacroBar.SwapSlots("FOOD", "DRINK"); step("2z reorder in combat (refused)")
  M.setCombat(false); KCM:OnRegenEnabled("PLAYER_REGEN_ENABLED"); fire(); step("2aa combat left")
  slash("bar on"); step("2ab bar on again")
  KCM:OnRestrictionChanged("ADDON_RESTRICTION_STATE_CHANGED", 1, 0); fire(); step("2ac a restriction lifted")
  local rank = KCM.Selector.PickBestForCategory
  KCM.Selector.PickBestForCategory = function(k, ...) if k == "DRINK" then error("boom", 0) end return rank(k, ...) end
  slash("resync"); step("2ad a category that raises"); KCM.Selector.PickBestForCategory = rank
  local cm = _G.CreateMacro; local em = _G.EditMacro
  _G.EditMacro = function() return nil end; slash("rewritemacros"); step("2ae every macro write refused by the client"); _G.EditMacro = em; _G.CreateMacro = cm
  slash("resync"); step("2af resync"); slash("gc"); step("2ag gc")
  try("3a settings opened", function() slash("config") end)
  for _, p in ipairs({ "general", "macrobar", "statpriority", "macros", "profiles" }) do
    try("3b page " .. p .. " shown", function()
      local UI = H.instance
      if not UI.__panelFor(p) and KCM.Settings.builders[p] then KCM.Settings.builders[p]({}) end
      local ctx = assert(UI.__panelFor(p), "no such page"); ctx.panel.IsShown = function() return true end
      if p == "macros" then KCM.Options.SetMacroTab("FOOD") end
      H.RefreshAllPanels()
    end)
  end
  try("3b macros tab changed", function() KCM.Options.SetMacroTab("FLASK"); H.RefreshAllPanels() end)
  slash("set macroBar.scale 1.2"); step("3c a setting changed")
  slash("set macroBar.barBackdropColor 1 0 0 1"); step("3d a color changed")
  slash("reset macroBar.scale"); step("3e a setting reset"); slash("set macroBar.scale abc"); step("3f a bad value (refused)")
  slash("nosuchverb"); step("3g unknown verb")
  try("3h profile switched", function() KCM.db:SetProfile("Alt") end)
  try("3i profile copied", function() KCM.db:CopyProfile("Default") end)
  try("3j profile switched back", function() KCM.db:SetProfile("Default") end)
  try("3k profile deleted", function() KCM.db:DeleteProfile("Alt") end)
  try("3l global reset", function() KCM.ResetAllToDefaults("t") end)
  KCM.db.profile.skin.pickerSeen = true
  slash("bar on"); slash("disable"); step("3m bar on, then stand-down"); slash("resync"); step("3n a verb while disabled (refused)")
  slash("enable"); step("3o stand-up")
  local normal = #buf
  local function only(p)
    for _, k in ipairs({ "general", "macrobar", "statpriority", "macros", "profiles" }) do
      local ctx = H.instance.__panelFor(k); if ctx then ctx.panel.IsShown = function() return k == p end end
    end
  end
  only(nil)
  bag(); M.setCombat(true); bag(); M.setCombat(false); KCM.Pipeline.DropDeferred(); bag(); last = #buf
  local function hundred(name, fn) for _ = 1, 100 do fn() end; fire(); step(name) end
  hundred("4a 100 bag updates, nothing changed", bag)
  hundred("4b 100 item-info events for a bag item", function() KCM:OnItemInfoReceived("GET_ITEM_INFO_RECEIVED", 900003, true); fire() end)
  hundred("4i 100 alternating bag / item-info passes, nothing changed", function() bag(); KCM.Pipeline.RequestRecompute("item_info_received"); fire() end)
  hundred("4c 100 cooldown events", function() KCM:OnCooldownUpdate() end)
  hundred("4d 100 bar refreshes", function() KCM.MacroBar.Refresh() end)
  hundred("4e 100 bar updates", function() KCM.MacroBar.Update() end)
  hundred("4f 100 aura events", function() KCM:OnUnitAura("UNIT_AURA", "player") end)
  only("macros"); bag(); last = #buf
  hundred("4j 100 bag updates, nothing changed, the Macros page open", bag); only(nil)
  -- Added 2026-12-31: the two other pages with a list, and a color drag.
  H.instance.__panelFor("macrobar").activeTab = "Buttons"; only("macrobar"); bag(); last = #buf
  hundred("4k 100 bag updates, nothing changed, Macro Bar > Buttons open", bag); only("statpriority"); bag(); last = #buf
  hundred("4l 100 bag updates, nothing changed, the Stat Priority page open", bag); only(nil)
  -- Added 2026-12-31, second check: every Macros tab but FOOD (4j), and the pages with no list.
  for _, cat in ipairs(KCM.Categories.LIST) do
    if cat.key ~= "FOOD" and KCM.Options.SetMacroTab(cat.key) then
      only("macros"); bag(); fire(); bag(); last = #buf
      hundred("4m 100 bag updates, nothing changed, Macros > " .. cat.key .. " open", bag)
    end
  end
  only("general"); bag(); last = #buf
  hundred("4n 100 bag updates, nothing changed, the General page open", bag)
  only("profiles"); bag(); last = #buf
  hundred("4o 100 bag updates, nothing changed, the Profiles page open", bag); only(nil); bag(); last = #buf
  M.setCombat(true); bag(); KCM.MacroBar.Refresh(); last = #buf
  hundred("4g 100 bag updates in one fight", bag); hundred("4h 100 bar refreshes in one fight", function() KCM.MacroBar.Refresh() end)
  M.setCombat(false)
  local eager = built; built = nil
  return KCM, steps, buf, normal, eager
end

hook(string, "format"); hook(table, "concat"); hook(_G, "tostring")
local KCM, steps, buf, normal = session(true)
realPrint("== logging on, " .. (forever and "forever" or "retail"))
local steady = 0
for _, s in ipairs(steps) do
  realPrint(real.format("%5d  %s", s.n, s.name))
  if s.name:sub(1, 1) == "4" then steady = steady + s.n end
  if VERBOSE then for i = s.from, math.min(s.to, s.from + 11) do realPrint("         " .. buf[i]:sub(1, 260)) end end
end
realPrint("normal session: " .. normal .. "   steady state: " .. steady)
for _, down in ipairs({ false, true }) do
  if down then KCM:OnSlashCommand("disable") end
  local r, per, order = KCM.DebugLog.instance:BuildDiagnostics(), {}, {}
  for _, l in ipairs(r.lines) do local t = l[1]; if not per[t] then per[t] = 0; order[#order + 1] = t end; per[t] = per[t] + 1 end
  local out = {}
  for _, t in ipairs(order) do out[#out + 1] = t .. " " .. per[t] end
  realPrint("== report" .. (down and ", stood down" or "") .. ": " .. #r.lines .. " lines of 1200: " .. real.concat(out, ", "))
  if VERBOSE and not down then for _, l in ipairs(r.lines) do realPrint("   [" .. l[1] .. "] " .. l[2]) end end
end
local _, _, off, _, eager = session(false)
realPrint("== logging off: console lines " .. #off)
local keys = {}
for k in pairs(eager) do keys[#keys + 1] = k end
table.sort(keys)
for _, k in ipairs(keys) do
  local file, line = k:match("^(.-):(%d+)$"); local n, text = 0, ""
  local f = io.open(file)
  if f then for l in f:lines() do n = n + 1; if n == tonumber(line) then text = l end end f:close() end
  realPrint(real.format("%6d  %s  %s", eager[k], k, (text:gsub("^%s+", ""))))
end
```
