# 02 — Proposed changes

**Standard resolved:** Ka0s WoW Addon Standard **v2.127.0** (2026-12-07), read from the sibling checkout `../WowAddonStandards` at `969d90b`. That checkout was clean, and its `HEAD` equaled `origin/master` according to `git ls-remote`, so no network fetch was needed. The standards conformance check below ran against it.

## HLD — themes

### T1. Ask the client for only the events this addon wants (F-001)

Move `UNIT_AURA` off the shared AceEvent frame and onto the **unit-filter frame** that `events-frames-taint-§1` carves out by name. One private frame, held on `NS`, calling `RegisterUnitEvent("UNIT_AURA", "player")` and dispatching through one `OnEvent`. It is registered only where the poison model is `spells` (Retail) **and** the player is a rogue. It is unregistered in the stand-down and reused when the addon stands back up.

- *Alternatives rejected.*
  - Keep AceEvent and early-return harder: this is the cost the carve-out exists to stop paying, and an early return is a draw gate on dispatch (anti-pattern #85's shape).
  - A generic "frame per event" helper: forbidden by the carve-out's "What the carve-out does not admit".
  - Registering `UNIT_AURA` only out of combat: the regen edge already covers the in-combat gap, but a register/unregister on every combat edge adds churn for no gain over the unit filter.
- *Trade-off.* One more frame for the teardown to reach by hand, because AceAddon's `UnregisterAllEvents` does not see it. That cost is exactly what the carve-out's MUSTs name, and `tests/test_disabled.lua`'s registration-set assertion is where it gets pinned.

### T2. A tooltip that has arrived whole is final, even when it says nothing this addon reads (F-002)

Keep the partial-tooltip guard. It fixed a real defect (augment runes ranked at 0). But give "pending" an end for a body that is **complete and stable**, and stop re-fetching the same item several times inside one pass.

- *Alternatives rejected.*
  - Finalize on a `Use:` line that parses to nothing: that adds a new English-text read to the parser, beyond the reads `docs/ARCHITECTURE.md`'s `localization-§4` row lists, which would be a new deviation.
  - A per-pass memo threaded through `Classifier.MatchAny`'s callers: it fixes the ×9 but not the per-pass refetch forever.
  - Caching every effectless parse as final at once: it re-opens the name-only-tooltip bug the guard closed.

### T3. Make the offline perf record true again, by deciding, not by editing a number (F-003, F-005's `tests/perf.lua` half)

The runner's rule is that a rise is the finding. So the change is an **owner decision recorded in the runner**:

1. Attribute each step: `974ca61`, +6336 B/iter, cause **not yet identified**; `8d63fe2`, +22162 B/iter and +400 B on the cooldown path, which is POISON's sixteenth slot.
2. For each step, either recover it or re-pin with the three-line record (measured / ceiling / margin).
3. Bring `docs/performance.md` into line in the same change.

- *Alternative rejected.* Raising the two constants alone. That hand-edits the evidence the release gate reads, and it is exactly what the runner's comment forbids.
- *Investigation first.* Before re-pinning `974ca61`'s step, run `tests/perf.lua` across that merge's second-parent commits (the same `git archive` bisect `01_FINDINGS.md` used) to name the commit and the allocation.

### T4. Re-vendor to the sweep tag (F-004)

This is a whole-folder re-vendor of `libs/LibKa0s/` and `tests/_kit/`, plus the CLAUDE.md provenance line, in one commit through `/dev-copilot:wow-revendor-libka0s`. It is the stated purpose of `feat/2026-12-08-collection-sweep`. It is listed here so the cross-addon split has a named exit.

### T5. Counts that match the code (F-005, F-006)

Fix the stale comment and brief counts in place, each naming its members or its source per the project's own rule.

## Upstream change-set

None. No `[upstream]` finding was raised, and **no entry below targets a path under `libs/` or `tests/_kit/`.** C-04 *replaces* those folders wholesale from the library's tag. It is a re-vendor, not an edit.

## LLD — change-set per finding

### C-01 — `UNIT_AURA` on a unit-filter frame, rogues on Retail only (F-001)

- **`core/CoreSetup.lua`:** publish `KCM.SafeRegisterUnitEvent = lib.SafeRegisterUnitEvent` beside `KCM.SafeRegisterEvent`. The library member exists: `libs/LibKa0s/Core.lua:619`, `function lib.SafeRegisterUnitEvent(frame, event, rejected, ...)`. Add the **degraded-branch** counterpart in the same file's fallback block (`pcall(frame.RegisterUnitEvent, frame, event, ...)` plus the rejected-list append), because the stub must answer every member the addon calls (`library-stack-§7` degradation rule).
- **`core/ConsumableMaster.lua`:** drop the `UNIT_AURA` row from `KCM.EVENTS` (`:991`). `KCM:OnUnitAura` stays as the handler. The `t.eq(#KCM.EVENTS, 16, …)` assertion in `tests/test_disabled.lua:162` moves to 15 in the same change.
- **`modules/Poison.lua`:** own the frame:

  ```lua
  -- events-frames-taint-§1's unit-filter frame: its only job is UNIT_AURA for "player".
  local auraFrame                      -- held on P (below), never only in a closure
  function P.StandUpAuraWatch()
      if P.Model() ~= "spells" or select(2, UnitClass("player")) ~= "ROGUE" then return end
      auraFrame = auraFrame or CreateFrame("Frame")
      P.auraFrame = auraFrame
      auraFrame:SetScript("OnEvent", function(_, event, unit) KCM:OnUnitAura(event, unit) end)
      KCM.SafeRegisterUnitEvent(auraFrame, "UNIT_AURA", KCM.RejectedEvents, "player")
  end
  function P.StandDownAuraWatch()
      if auraFrame then auraFrame:UnregisterAllEvents() end
  end
  ```

  `UnitClass` is already in `.luacheckrc`'s `read_globals`.
- **`core/LifecycleSetup.lua`:** call `P.StandDownAuraWatch()` in `standDown` beside `KCM:UnregisterAllEvents()`, and call `P.StandUpAuraWatch()` from `KCM:OnEnable`'s path, so `standUp` reaches it the same way it reaches the event list.
- **`/cm dump events`:** render the unit-filter row as well (`core/SlashDump.lua`), so the dump stays the whole registration set.
- **Tests (pass count moves, so `docs/test-cases.md` and the README `[Tests]` badge move in the same change):**
  - `tests/test_poison.lua`: on Retail as a rogue, the mock records `RegisterUnitEvent` for `UNIT_AURA` with exactly `{ "player" }`; as a warrior and on Forever, no registration at all. Add a `-- red under: register through AceEvent again` comment.
  - `tests/test_disabled.lua`: the stand-down leaves the aura frame's registration set empty, by name; standing up restores it. `-- red under: drop StandDownAuraWatch from standDown`.
- **Risk:** Low. A Retail rogue whose class is read before `PLAYER_LOGIN` gets `nil`, but `OnEnable` runs after login. A talent change does not alter the class, so no re-registration is needed.

### C-02 — Bound TooltipCache's pending state for a complete, stable body (F-002)

- **`core/TooltipCache.lua`, `TC.Get`** (`:712-765`). Two additions, no new text read:
  1. **Same-frame memo.** A pending stub records `fetchedAt = GetTime()`. A `Get` in the same frame returns the stub without re-fetching. This removes the ×9 per discovery pass (the `C.MatchAny` loop runs inside one frame).
  2. **Stable-body finalization.** A pending stub from the effectless-consumable guard (`:753`) records `bodyLines = #data.lines` and `firstFullAt`. It is only recorded when the name resolved **and** `#data.lines >= 2`, so a name-only tooltip never qualifies. A later fetch that sees the same line count at least `FINALIZE_SEC` (proposed 10 s) after `firstFullAt` caches the parse as final, with `noEffect = true`. `TC.Invalidate` (driven by `GET_ITEM_INFO_RECEIVED`) clears both, so a genuine late body still lands.
- **Tests (pass count moves, so inventory and badge move with it):** in `tests/test_tooltipcache.lua`:
  - (a) a characterization case pinning today's guard: a name-only tooltip stays pending across fetches. `-- red under: finalize on any resolved name`.
  - (b) 10 same-frame `Get`s cost 1 fetch.
  - (c) a 2-line effectless body becomes final after `FINALIZE_SEC` of mock time and costs no further fetches.
  - (d) a body that grows from 1 to 2 lines restarts the clock.
- **Measurement that shows it worked:** the scratch repro in `01_FINDINGS.md` (10 Gets → 10 fetches; one pass → 9 Gets). After the change, expect 1 fetch per frame and 0 once finalized. Add it to `tests/perf.lua` as a scenario: one discovery pass over a bag holding N effectless consumables, asserting the fetch **count**.
- **Risk:** Medium. The guard exists for a real race. The 2-line floor and the time window keep the name-only case pending. The Emergency Soul Link `maxLevel` clause (`:674-693`) is unaffected.

### C-03 — Attribute, decide and re-pin the perf ceilings (F-003; part of F-005)

- **Step 1 (investigation):** bisect `974ca61`'s second parent with `tests/perf.lua`, as in `01_FINDINGS.md`, and name the commit and the allocation behind the +6336 B/iter.
- **Step 2 (owner decision):** recover or accept each step.
- **Step 3 (record, `tests/perf.lua:133-147` and `:180-195`):** refill the three-line blocks. For the cooldown arm: `measured 6400.0 … sixteen slots, one duration object each`, `ceiling 6544 = 6400 + one 144-byte slot`, `margin …`. For recompute: the figure measured after any recovery, plus 1.9%, with the attribution of both steps.
- **`docs/performance.md:136-160`:** the same figures and the same attribution, in the same change.
- **No test-count movement:** scenarios are not cases (`testing-§7`).
- **Release note:** this is what turns `run-automated-tests.sh --suite perf` back to `pass` so `/dev-copilot:bump-version` can evaluate the tag. **No commit gate is added** (`performance-§9`; anti-pattern: complexity/perf gate on commits).

### C-04 — Re-vendor LibKa0s to the sweep tag (F-004)

- Run `/dev-copilot:wow-revendor-libka0s`, which moves `libs/LibKa0s/` and `tests/_kit/` whole, plus the `CLAUDE.md` provenance line (`Bundles [LibKa0s](…) vX.Y.Z (MIT).`), in one commit. `tests/test_vendor_sync.lua` then gates the new tag.
- **Pass-count note:** a kit bump can add kit-owned cases. Regenerate `docs/test-cases.md` and the badge in that same commit if the count moves.

### C-05 — Stale counts (F-005, F-006)

| File | Before | After |
|---|---|---|
| `modules/MacroManager.lua:10-11` | "one set of 15 macros" | "one account-wide macro per `KCM.Categories.LIST` row (sixteen on Retail: README rows 1–16)" |
| `core/ConsumableMaster.lua:316` | "the 15-category walk" | "the `KCM.Categories.LIST` walk" |
| `tests/perf.lua:127` | "the 15-category walk" | as above (lands with C-03) |
| `tests/perf.lua:185` | "fifteen slots" | "sixteen slots" (lands with C-03) |
| `ConsumableMaster.toc:50` | "twenty-five majors" | "twenty-nine majors at v1.124.1 (the tag's `tests/majors.lua`)", or whatever count C-04's tag carries, re-derived in that commit |
| `CLAUDE.md:117` | "kit revision 51" | drop the revision (the kit's `Kit.VERSION` is the source), or state the revision that introduced `crashedFiles` as such |

None of these touches `## Version:`, `KCM.VERSION` or the README version (CLAUDE.md *Hard rules*).

## Standards conformance (per change)

- **C-01:** Shaped by `events-frames-taint-§1`, *The unit-filter frame*. One frame, one `RegisterUnitEvent` for one unit, one `OnEvent`, held on `NS` (`P.auraFrame`), unregistered in the disable path by hand, reused across cycles. Registration stays isolated through the `pcall`ed `SafeRegisterUnitEvent` (`events-frames-taint-§1`, "survive one bad name"). Teardown satisfies `slash-commands-§7` ("including the per-unit frames — gone, not gated"). The mock records `RegisterUnitEvent` (`testing-§1` fidelity). Gating by client goes through the Poison model (`KCM.PerClient`), never an interface number (`clients-§3`). **Rejected:** a frame per event or a frame factory, which the carve-out forbids.
- **C-02:** No new tooltip-text read, so the `localization-§4` deviation row is not widened. No new SavedVariables. `layout-§1`: `core/TooltipCache.lua` is 807 lines and stays well under the cap.
- **C-03:** `performance-§9` (deterministic assertions only, zero-overhead scenario kept, outside the green gate). No hand-edited figure: every number is re-measured and recorded with its reason. No commit gate.
- **C-04:** `library-stack-§5` and §7 (whole-folder re-vendor, provenance line moves with the bytes, icons pruned to the declaration). It does not edit either side.
- **C-05:** CLAUDE.md's "never state a count without its source". Edits comments and the brief only.
