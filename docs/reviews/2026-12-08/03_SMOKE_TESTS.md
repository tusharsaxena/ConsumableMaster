# 03 — Smoke tests (in-client)

Everything headless (lint, both gate profiles, `tests/perf.lua`, complexity, the seed contract) already ran in `01_FINDINGS.md`'s measurement block. Re-run it after the changes with one line:

```
lua5.1 tests/run.lua && KA0S_KIT_CLIENT=forever lua5.1 tests/run.lua && ~/.claude/dev-copilot/bin/ka0s-bounded luacheck . && python3 -m pytest -q tools/seeds && lua5.1 tests/perf.lua
```

This file is for what needs a login.

## Pre-flight

- Retail (Midnight, Interface 120105) and WoW Forever (16001) clients. On Retail: one **rogue** with at least two poisons learned, and one **non-rogue** (any class). On Forever: one rogue carrying at least one Instant Poison and one Deadly Poison rank.
- `/console scriptErrors 1`. Open the debug console with `/cm debug on` for the `[Event]`, `[Calc]` and `[Macro]` lines.
- A bag holding at least one consumable the addon does not manage (any classID-0 item outside the managed categories; note which one you used).
- Only ConsumableMaster loaded for the perf arms (do not compare across addon sets).

## C-01 — `UNIT_AURA` on a unit-filter frame, Retail rogues only

- **Setup:** Retail rogue, addon enabled, a 5-player party or a busy city (nameplates on).
- **Steps:**
  1. `/cm dump events`.
  2. Remove a poison (right-click the buff off), out of combat.
  3. Re-apply it with the `KCM_POISON` macro.
  4. Log onto the Retail non-rogue and run `/cm dump events`.
  5. `/cm disable`, then `/cm dump events`. Then `/cm enable`, then `/cm dump events`.
- **Expected:**
  - Step 1 lists `UNIT_AURA` as a unit-filtered registration for `player` only, and not in the AceEvent list.
  - Within one frame of step 2, `KCM_POISON`'s body changes to `/cast <that poison>`.
  - After step 3 it returns to the next missing poison or the idle line.
  - Step 4 shows no `UNIT_AURA` registration at all.
  - Step 5: the registration is absent while disabled and present again after enabling.
  - No Lua error at any step.
- **Pass / Fail:** Pass when all of the above hold.

## C-02 — Effectless consumables stop re-parsing

- **Setup:** Any character, the unmanaged consumable from pre-flight in the bags, `/cm debug on`.
- **Steps:**
  1. `/reload`.
  2. Wait 15 s.
  3. Loot or move any item to fire `BAG_UPDATE_DELAYED` five times.
  4. `/cm dump` the TooltipCache entry for that item. Use the existing dump target that prints a cache entry; if none prints `pending`, use `/run print(<ns>.TooltipCache ...)` through the diagnostics report (`/cm diagnostics`).
- **Expected:** after the 10 s window the item's entry is final (`noEffect`, not `pending`). Managed consumables (a potion, a food) still rank and their macros are unchanged. An augment rune looted fresh still ranks with its amount, not 0 (the guard's original case).
- **Pass / Fail:** Pass when the unmanaged item is final and no managed pick changed.

## C-03 — Perf record

- **Headless only** (`lua5.1 tests/perf.lua` exits 0 under both profiles). No in-client step beyond the performance spot-check below.

## C-04 — Re-vendor

- **Steps:** with LootHistory and TradeCraft **also** loaded:
  1. Run `/cm diagnostics`.
  2. Open each settings page (General, Macro Bar, Stat Priority, Macros, Profiles).
  3. Open the debug console and its copy window.
- **Expected:** The identity header lists the re-vendored release's majors. No Lua error. Each page renders.
- **Pass / Fail:** Pass on zero errors.

## C-05 — Comments and docs

- None in-client.

## Regression suite

- `/reload` cleanly on both clients. Login, then the first-time defaults populate on a fresh profile. `ADDON_LOADED` → `PLAYER_LOGIN` → `PLAYER_ENTERING_WORLD` with no errors.
- Enter and leave combat with the macro bar shown. Cooldown swipes start on a potion used mid-fight. Held macro writes flush on regen (`[Event] PLAYER_REGEN_ENABLED … flushed=N`).
- Profile switch, copy and reset through the Profiles page. Every `KCM_*` macro is rewritten for the incoming profile.
- `/cm disable` mid-combat, then leave combat: the bar teardown finishes on regen and `/cm dump events` is empty.
- Settings panel: open every page and toggle at least one option on each.

## Cross-addon (in-client half of the pass)

- With several roster addons loaded, type each roster addon's root and confirm it reaches its own addon (`/cm` and `/consumablemaster` open this one).
- Open Settings → AddOns and confirm each addon appears exactly once, and each of this addon's pages (General, Macro Bar, Stat Priority, Macros, Profiles) appears once.

## Taint spot-check (C-01 touches event plumbing near the secure macro bar)

- In combat, click each macro-bar slot and one flyout entry. There must be no `Interface action failed because of an AddOn` line.

## Performance spot-checks (F-001, F-002)

- **C-01:** run `/cm perf` with the standard two-arm protocol: clean arm first, the suspended arm second, windows opened on the same combat state, no `/reload` between arms. Do this in a raid or a nameplate-dense area as a Retail non-rogue, before and after the change. Read the **bucket figures**, not the frame-time delta. Record each capture as a frozen `docs/perf-analysis/<YYYYMMDD-HHMMSS>/` bundle through `/dev-copilot:wow-perf-analysis`. If no bucket covers `OnUnitAura`, fall back to the Blizzard CPU profiler (`/console scriptProfile 1` → `/reload` → `/run UpdateAddOnCPUUsage()`) and note its shared-frame attribution caveat.
- **C-02:** `/run collectgarbage("count")` before and after five bag updates with three unmanaged consumables in the bags, before and after the change.

## Sign-off

| ID | Tested? | Pass/Fail | Notes |
|---|---|---|---|
| C-01 | | | |
| C-02 | | | |
| C-03 | | | headless |
| C-04 | | | |
| C-05 | | | n/a in-client |
| Regression | | | |
| Cross-addon | | | |
| Taint | | | |
| Perf C-01 | | | |
| Perf C-02 | | | |
