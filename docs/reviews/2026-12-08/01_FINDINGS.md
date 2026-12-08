# 01 — Findings

**Verdict: minor issues.** Lint and the gate suite are green under both clients. Nothing is Critical or High. Three Medium findings: two runtime performance problems in code that shipped in the last cycle, and an offline perf runner that has been red for three weeks. That last one will block the next release tag.

**Resolved scope:** `all`. The whole repository at `6bc3058` (branch `feat/2026-12-08-collection-sweep`, clean tree), plus the cross-addon pass over the 21 roster repos. Vendored code (`libs/`, `tests/_kit/`) was read as upstream code only.

**Profile:** `profile=wow`, `kind=addon`, Clients `retail+forever` (`roster_clients.py ConsumableMaster`). **Standard:** v2.127.0 (2026-12-07), read from the sibling checkout `../WowAddonStandards` at `969d90b`. That checkout was clean, and its `HEAD` matched `origin/master` according to `git ls-remote`.

## Measurement run (Step 0b, every suite re-run today, 2026-12-08, from scratch, output to a scratch path)

| Suite | Result | Command (from the repo root) |
|---|---|---|
| luacheck | **pass**: 0 warnings / 0 errors in 168 files | `ka0s-bounded luacheck .` |
| Headless suite, Retail profile | **pass**: 1627 passed, 0 failed, 1 skipped, 1628 total | `ka0s-bounded lua5.1 tests/run.lua` |
| Headless suite, Forever profile | **pass**: 1627 passed, 0 failed, 1 skipped, 1628 total | `KA0S_KIT_CLIENT=forever ka0s-bounded lua5.1 tests/run.lua` |
| Fresh `--list` inventory | **matches** committed `docs/test-cases.md` byte for byte after CR-strip; Total 1627, Skipped 1. Both profiles list identically | `ka0s-bounded lua5.1 tests/run.lua --list` (and under `KA0S_KIT_CLIENT=forever`) |
| Seed contract | **pass**: 34 passed | `timeout 300 python3 -m pytest -q tools/seeds -p no:cacheprovider` |
| Offline perf runner, Retail | **FAIL**: 2 assertions. recompute 275885.1 B/iter against the 252000 ceiling; dormant cooldown pass 6400.0 against the 6144 ceiling. Re-run solo with identical figures | `ka0s-bounded lua5.1 tests/perf.lua` |
| Offline perf runner, Forever | **FAIL**: same 2 assertions. recompute 483068.9 B/iter; dormant 6400.0 | `KA0S_KIT_CLIENT=forever ka0s-bounded lua5.1 tests/perf.lua` |
| Automated-tests perf suite | **fail** (`perf fail — 5 scenarios`, verdict amber), the exact state the release gate reads | `ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite perf --no-bundle` |
| Complexity (sighted, kit rev 68) | **pass**: 0 warnings, 37721 NLOC / 4471 funcs, avg CCN 2.5, max CCN 15. No blind or crashed files reported | `ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` |
| `make test` | not applicable (no root `Makefile`) | — |
| Vendor sync | **clean**. `tests/test_vendor_sync.lua`'s 3 cases pass under both profiles. A manual `diff -rq` of `libs/LibKa0s` and `tests/_kit` against `git -C ../LibKa0s archive v1.124.1` differs only in the declared icon prune and the undeclared (so pruned) `media/sounds/callout` | `diff -rq libs/LibKa0s <archive>/LibKa0s`; `diff -rq tests/_kit <archive>/testkit` |
| Cross-addon class 1, slash tokens | **clean**. 40 roots across 21 addons, no collisions, no raw `SLASH_*` in loaded source. This addon's roots: `cm`, `consumablemaster` | the two loops in the overlay, TOC-load-list scope |
| Cross-addon class 2, vendored minors | **split (2 lines)**. 19 addons carry the v1.124.1 minors. LootHistory (v1.128.0) and TradeCraft (v1.127.0) carry `Feed:5 ForeverDB:5 Recipes:1` → **F-004** | the class-2 loop |
| Cross-addon class 3, payload bytes | reference AbsorbTracker, 202 files. Beyond the per-addon icon/sound prunes, only LootHistory and TradeCraft differ (`DebugLogDiagnostics.lua`, `WidgetsHeader.lua`, the Feed files, `ForeverDB.lua`, `LibKa0s.xml`, plus the new `Recipes*.lua`, `GatherNodes.lua`). The per-file minors are bumped (`DIAG_MINOR` 15→16, `HEADER_MINOR` 3→4), so this is a newer release, not an in-place edit → **F-004** | `diff -rq AbsorbTracker/libs/LibKa0s <addon>/libs/LibKa0s` |
| Cross-addon class 4, `## Interface:` | **clean**. Retail slot `120105` and Forever slot `16001` are each a single value across the collection. This addon carries `120105, 16001`, correct for `retail+forever` | the class-4 loop |
| Library baseline at `v1.124.1` | 29 majors (`tests/majors.lua`); kit revision 68; 6390 payload files at the tag (205 here after the icon prune) | the baseline table's commands |

**Committed artifacts that disagree with today's run:**

- `docs/performance.md:138` reads "a recompute pass allocates no more than **252000 bytes/iter** (measured 247385.5, pinned". `:160` reads "`recompute` pass allocates **247385.5 bytes** under the mock". Today's measurement is 275885.1, and the dormant arm is 6400.0 against the documented 6000.0. The write-up is stale (F-003).
- `docs/automated-tests/RESULTS.md`'s newest row is `20261104-042111` at `4c3280a`, with 1403/1/1404 and perf `pass`. The runner itself reports that row 126 commits behind HEAD. Today: 1627/1/1628, perf **fail**. Stale between releases, as expected. It is cited as dated, not filed.
- `docs/test-cases.md` and the README `[Tests]` badge (`Tests-1627%2F1627_passing`) **agree** with the fresh run.

**Headless repro run for this review** (in a `git archive` copy under the scratch path, nothing written to the repo). A suite against the real `core/TooltipCache.lua` and the full addon load, with one classID-0 item whose tooltip is `"Use: Summons a friendly critter to follow you."`: **10 `TooltipCache.Get` calls → 10 `C_TooltipInfo.GetItemByID` fetches, still `pending`**. **One `RunAutoDiscovery` pass → 9 `TooltipCache.Get` calls** for that one bag item (Retail profile, 16 categories). This is the evidence for F-002.

**Convention sweep (so nothing is flagged that this addon does not use):** printer `KCM.Say` (LibKa0s Core); slash dispatcher and schema CLI through LibKa0s Slash; single write seam LibKa0s-Schema (`KCM.Schema:Set`), with a degradation stub at `settings/SchemaStub.lua`; event list `KCM.EVENTS` registered through `KCM.SafeRegisterEvent`; latch `KCM.Lifecycle` with holds `disabled` and `perf`; the perf harness with `tests/perf.lua` and `docs/perf-analysis/`; vendored LibKa0s v1.124.1 with 16 majors consumed. A census of direct `db.profile.<x> =` writes over the authored non-test Lua found only `macroState`, which is MacroManager's own write-only fingerprint. A census of lint suppressions over authored Lua (`git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)' | xargs grep -n 'luacheck:'`) found one inline `ignore 542` (`core/SlashCommands.lua:574`), plus the named per-file `212/<var>` stanzas. No sprawl.

## Medium

### F-001 — Retail registers `UNIT_AURA` with no unit filter for every class, so the handler runs for every unit's aura change all session `[perf]` `[events]`

- **Where:** `core/ConsumableMaster.lua:991` (`{ "UNIT_AURA", "OnUnitAura", { "retail" } },`), registered through AceEvent by `KCM:OnEnable` (`:1026-1027`). The handler is at `:940-941` (`function KCM:OnUnitAura(event, unit)` / `if unit ~= "player" then return end`).
- **Problem:** The registration goes through the shared AceEvent frame, which cannot filter by unit. So the client dispatches every `UNIT_AURA` to this addon: party, raid, target, focus, every nameplate. That happens in and out of combat and for every class, even though the event is only there for the Retail **rogue** poison macro (issue #47). For the player, out of combat, each event also runs a full `P.NextCast()`. That evaluation walks both stored poison orders, scans `SEED.POISON_FAMILY` with `pairs` for each token (`modules/Poison.lua:144-149`), calls `Selector.IsAvailable` for each, allocates the `out` table (`:174-183`) and makes a `pcall`ed aura read per wanted poison (`:187-197`). A non-rogue walks the token list and answers `"none"` every time.
- **Impact:** This is a per-event dispatch into Lua plus a string compare, multiplied by the raid and nameplate aura firehose. It is exactly the cost `events-frames-taint-§1`'s unit-filter carve-out was written to remove ("takes `UNIT_AURA` for every unit the client knows about — raid members and nameplates included — and discards all but the player"). No perf bucket brackets this path, so no capture can see it. This addon's perf captures predate the event (`docs/perf-analysis/`).
- **Reachability:** Every Retail player of any class with the addon enabled, on every aura change of every unit the client tracks, all session. It is heaviest in raids and in nameplate-dense combat.
- **Evidence:** Read from source. The `tests/test_poison.lua:298-303` case drives `OnUnitAura("UNIT_AURA", "party1")` and `"player"` directly, so it pins the in-Lua discard and does not check the registration shape. No capture measures the dispatch cost. The cost figure is **unverified** (it needs an in-client `/cm perf` run, see `03_SMOKE_TESTS.md`).
- **Fix direction (standards-compliant):** the `events-frames-taint-§1` unit-filter frame, `RegisterUnitEvent("UNIT_AURA", "player")`, held on `NS`, torn down in the stand-down and reused across cycles. Not a second AceEvent registration and not a general frame factory.

### F-002 — An effectless consumable in the bags stays `pending` in TooltipCache forever, so every discovery pass re-fetches and re-parses its tooltip about nine times `[perf]`

- **Where:** `core/TooltipCache.lua:714-715` (`local hit = cache[itemID]` / `if hit and not hit.pending then return hit end`), `:753-757` (`if not hasParsedEffect(parsed) and isConsumableItem(itemID) then` … `cache[itemID] = stub`), and the caller `core/Classifier.lua:361-362` (`local tt = KCM.TooltipCache and KCM.TooltipCache.Get(itemID)` / `if not tt or tt.pending then return false end`), reached once per non-subclass-only category from `C.MatchAny` (`:390-391`).
- **Problem:** The partial-tooltip guard keeps any classID-0 item whose body parses to no effect in the `pending` state, so a later `Get` can re-parse it. A pending hit is never served from the cache. Every `Get` re-runs `C_TooltipInfo.GetItemByID`, `Compat.GetItemInfo`, `parseLines` and a fresh stub. The guard was written for the transient "name-only tooltip" case. Nothing ends the pending state for a consumable whose complete body is simply outside the parser's vocabulary: no attempt cap, no time bound, no same-pass memo. And `GET_ITEM_INFO_RECEIVED` does not fire again for such an item (the file's own comment at `:748-750` says so).
- **Impact:** Measured in the scratch repro (see the measurement block): **10 `Get` calls → 10 tooltip fetches**, and **one discovery pass → 9 `Get` calls for one such item**. Each unrecognized consumable in the bags therefore costs about 9 tooltip-data fetches and parses on every `BAG_UPDATE_DELAYED`, every spec change and every login pass, and again on each `GET_ITEM_INFO_RECEIVED` retry. That is allocation and C-API work on the busiest out-of-combat path (looting).
- **Reachability:** Any player whose bags hold a consumable-class item whose `Use:` text none of `core/TooltipCache.lua`'s patterns recognizes, on every bag update. Which live items fall outside the vocabulary was **not** enumerated (that needs a client). The repro uses a synthetic line, so treat the per-player frequency as unverified while the mechanism is measured.
- **Fix direction:** bound the pending state for a complete body (see C-02). It must not finalize a name-only tooltip, which is the case the guard exists for, and must not add a new English-text read beyond the `localization-§4` deviation row's listed reads.

### F-003 — The offline perf runner has been red since 2026-11-15 and nobody re-pinned or explained it, so the next release tag is blocked `[perf]` `[tests]`

- **Where:** `tests/perf.lua:144` (`local RECOMPUTE_BYTES_CEILING = 252000`) and `:195` (`local PROBE_OFF_BYTES_CEILING = 6144`). The write-up is `docs/performance.md:138` and `:160` (quoted in the measurement block).
- **Problem:** Today: recompute **275885.1** B/iter against the 252000 ceiling, and dormant cooldown pass **6400.0** against 6144, under both profiles. A first-parent bisect over `3a6f47a^..HEAD`, `git archive` into scratch, one `tests/perf.lua` run per commit, puts the movement in two steps:
  - `974ca61` (the validate-seeds merge): recompute 247385.5 → **253721.5**. This was already over the ceiling, and the cooldown path did not move.
  - `8d63fe2` (the issue batch #40/#46/#47/#48): recompute 253722.8 → **275884.5**, and cooldown 6000.0 → **6400.0**. +400 bytes is one more slot's duration object: POISON became the sixteenth bar slot. The ceiling comment still reasons from "fifteen slots, one duration object each" (`tests/perf.lua:185`).

  The runner's own rule ("Raise it only by filling in those three lines again; a rise IS the finding", `:143`, `:194`) was not followed at either step. The runner is ungated, so both merges landed green.
- **Impact:** First, the zero-overhead evidence `performance-§9` requires is now a failing assertion that nobody reads. The `off <= on + 1` relation still holds (6400.0 against 6401.3), so the probe itself is still free. Second, `run-automated-tests.sh --suite perf` reports **`perf fail`** today, and `/dev-copilot:bump-version` refuses a tag unless all four suites pass (`automated-tests-§3`, CLAUDE.md *Gate*). So the next release is blocked until this is resolved. The 6336-byte step at `974ca61` has no recorded reason at all.
- **Reachability:** Maintainers only: the next release run, and anyone reading `docs/performance.md`. No player-facing effect (it is a measurement tool), so the reachability cap is Medium.
- **Coverage note:** Scenarios are not counted in `docs/test-cases.md` or the badge (`testing-§7` holds).

## Low

### F-004 — Mid-sweep LibKa0s split: two siblings vendor newer releases, so this addon runs their copies of five files whenever they load `[cross-addon]`

- **Where:** The cross-addon class 2 and 3 rows above. This addon vendors v1.124.1 (`CLAUDE.md`, "Bundles [LibKa0s](…) v1.124.1 (MIT)."). LootHistory vendors v1.128.0 and TradeCraft v1.127.0.
- **Problem:** LibStub admits the higher minor whichever addon loads first. With either sibling installed, ConsumableMaster therefore runs `ForeverDB` 5, `Feed` 5, `DebugLogDiagnostics` minor 16 and `WidgetsHeader` minor 4, plus the extra `Recipes` major in the diagnostics identity header. None of that was tested against this addon's suite. The per-file minors were bumped correctly, so the hazard is **latent**, not live: no two copies share a minor with different bytes. Both changes read as additive (a header name, `SetTint`/`GetTint`).
- **Reachability:** Any player running ConsumableMaster together with Ka0s Loot History or Ka0s TradeCraft. Load order does not matter, because the higher minor wins whichever loads first. Today that changes no behavior this addon uses.
- **Fix direction:** Re-vendor the whole folder to the sweep's tag as its own commit (this branch's purpose). Never an edit in `libs/`.

### F-005 — Code comments still count fifteen categories / slots after POISON made it sixteen `[naming]`

- **Where:** `modules/MacroManager.lua:10-11` ("matching docs/scope.md (one set of 15 / macros shared across the account)"), `core/ConsumableMaster.lua:316` ("covering the 15-category walk"), `tests/perf.lua:127` ("the 15-category walk") and `:185` ("fifteen slots, one duration object each").
- **Problem / impact:** These comments now describe the pre-#47 shape. The `:185` one is the reasoning behind a ceiling (F-003), so it is actively misleading there. On Retail the list is 14 singles + 2 composites = 16 (README rows 1–16). Forever has a different set (README `:38`, "fourteen categories plus the two combo macros").
- **Reachability:** A comment. No runtime effect.

### F-006 — The TOC and CLAUDE.md state library facts the payload no longer matches `[naming]`

- **Where:** `ConsumableMaster.toc:50` ("# LibKa0s — the Ka0s-owned shared library: twenty-five majors, and the file list is"). The vendored v1.124.1 carries **29** (`tests/majors.lua` at the tag, and CLAUDE.md's own 16 consumed + IconBrowser + 12 listed unused). `CLAUDE.md:117` ("…the sighted lizard run with function-count parity, kit revision 51; …") is against a vendored `Kit.VERSION = 68` (`tests/_kit/framework.lua:20`).
- **Problem / impact:** Stale counts in the two files an agent reads first. The project's own rule is to state no count that is not re-derived. The kit-revision clause reads as a current fact.
- **Reachability:** A comment and agent-brief text. No runtime effect.

## Upstream findings

None. No defect was found in `libs/` or `tests/_kit/`. F-004 is a re-vendor in this repo, not a library defect.

## Notes (not findings)

- The prior review (2026-10-07) findings checked again in passing: F-004's spec-change discovery (`core/ConsumableMaster.lua:820`), F-006's slash ID validation (`core/SlashCommands.lua:197-204`) and F-007's unit check (`:816`) are all in place.
- `tests/perf.lua` loads through `Loader.tocFiles("ConsumableMaster.toc")` (`:68`) and asserts no wall-clock figure. `testing-§9` and `performance-§9` hold.
- The standards cross-check ran (v2.127.0, sibling checkout at `969d90b`).
