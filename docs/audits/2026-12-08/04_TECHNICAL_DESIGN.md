# 04 — Technical design: Ka0s Consumable Master (2026-12-08)

The remediation is keyed to the IDs in `02_DEVIATIONS.md`. This bundle is read-only, and the design is executed in a later engagement.

## CM-102 and CM-102.1: cancelable one-shots, canceled at the stand-down

**Shape.** Add one small host registry for the addon's one-shot timers, published from
`core/LifecycleSetup.lua`, which already owns the stand-down.

```lua
-- core/LifecycleSetup.lua
local oneShots = {}          -- handle -> true
function KCM.After(delay, fn)
    if not (C_Timer and C_Timer.NewTimer) then return nil end
    local h
    h = C_Timer.NewTimer(delay, function() oneShots[h] = nil; fn() end)
    oneShots[h] = true
    return h
end
local function cancelOneShots()
    for h in pairs(oneShots) do h:Cancel(); oneShots[h] = nil end
end
-- standDown(): call cancelOneShots() beside KCM:UnregisterAllEvents()
```

**Migrate the four sites:**
1. `core/SkinSetup.lua:644`. Switch to `KCM.After(NOTICE_RETRY, …)`, and clear `noticeWaiting` in `cancelOneShots` through a cancel callback, or reset it on stand-up. This removes the only path to a stood-down `db.global.skinNotice` write from a timer. A tracked combat-end edge (`PLAYER_REGEN_ENABLED` held while it is owed) is the alternative two sibling addons chose. Either satisfies the bullet.
2. `core/ConsumableMaster.lua:793`. Use `KCM.After(2, …)`.
3. `core/ConsumableMaster.lua:363`. Use `KCM.After(0, …)`, and reset `KCM._recomputeScheduled = false` in the stand-down, so a stand-up can arm a fresh pass. Then rewrite the stand-down comment at `core/LifecycleSetup.lua:92-96` to say the pass is canceled, not merely starved.
4. `core/SeedProbe.lua:67`. `after()` arms through `KCM.After`. The generation guard may stay, as defense in depth.

**Test (CM-102.1).**
- **Mock change.** The `C_Timer` mock in `tests/wow_mock.lua` already backs `__fireTimers`. It should also record arms and cancels. If the mock lives in `tests/_kit/`, that change is a LibKa0s testkit request, not a local patch (testing-§1).
- **Step 4 assertion.** After `SetAndRefresh("enabled", false)`, assert that the live count is 0 for timers armed through `After` or `NewTimer`. Arm all four first, by entering combat with the skin notice pending and by requesting a recompute.
- **Falsification comment.** `-- red under: arm the NOTICE_RETRY retry with C_Timer.After again`.

**Risk.** This audit did not verify that `C_Timer.NewTimer` is present on the Forever 1.60.1 client. Guard on its presence, as `KCM.After` does, and confirm it in the FOREVER smoke block when this ships.

## CM-103: the probe store

There are two options, and the owner picks.

- **(a) Move under `db.global.probe`.**
  1. Add a `probe = { schemaVersion = 0, items = {}, lastAuctionScan = nil }` subtree to the `global` defaults.
  2. `SeedProbeStore.Store()` resolves `KCM.db.global.probe`.
  3. A one-time load-pass copy moves `ConsumableMasterProbeDB` into it and then nils the global.
  4. Drop it from `## SavedVariables` in the same release, after one release of reading both.
  5. Retire the register row.

  AceDB's logout strip removes keys equal to their default only, so recorded items persist. `/cm resetall` must not reach `db.global.probe`. Verify `Helpers.ResetAll`'s scope before the move. This audit did not measure it.
- **(b) Re-ratify.** The owner amends the register row to cite `slash-commands-§2`, with a *Why* that answers `db.global` specifically: the probe data size, the AceDB copy cost, or a tools/ reader that expects the global. Keep the re-check trigger honest.

## CM-104: conformance suite completion

All of this is in `tests/test_disabled.lua`.

- **Step 1.**
  - Capture `T_on`, the armed timer set from the mock above, and `F_on`, the shown frames from `watchBar(frames)`, beside `R_on`.
  - Assert `F_on` is non-empty on a default profile.
- **Step 6.**
  - For each `event` in `R_on`, fire it through `mock.base.__fireUnconditional(event)` while enabled and assert at least 1 per event. That is the reach proof.
  - Then, disabled, fire each through `__fire` and assert 0 writes, 0 prints and 0 shows.
  - Keep the combat-entry event by name.
  - Move 6b's single-event proof into this loop.
- **Step 7.**
  - Iterate `NS.COMMANDS` while disabled.
  - For live verbs, assert normal output. For the ten feature verbs, assert exactly one tagged refusal line naming `/cm enable`, and no write. That list includes `skin`.
  - Add a held-perf case asserting "Not available during a performance capture." on one feature verb.

## CM-105 and CM-106: hub spill

1. Move the body of `## Module Map` (`docs/ARCHITECTURE.md:32-162`), including `### Per-client features`, into `docs/module-map.md`. The hub keeps an 8–12-line summary and exactly one link.
2. Move `## Skins` (`:469-676`) into a new Tier 3 `docs/skins.md`, registered in the Addon-specific table, and keep a short summary. `## Tooltip placement` (64 lines) can stay, or move into `docs/macro-bar.md`.
3. Re-measure. The target is under roughly 400 lines.

## CM-107: Tier 2 answers

- **Not applicable rows.** In the Conditional table, add:
  - `known-limitations.md`: *Not applicable*. The Known Limitations section is 18 lines, under the spill threshold.
  - `taint.md`: *Not applicable*. The Taint Notes section is 9 lines.
- **Forever probes doc.** Write `docs/forever-probes.md` with one entry per unanswered probe. Each entry carries:
  - the assumption: which Forever items carry which consumable subclass;
  - the guard in code: `core/Classifier.lua`'s per-client lists;
  - the verb the owner types: `/cm dump bags`, or `/cm probe`;
  - what answers it.

  Register it as *Present*, citing the trigger. When the owner answers it, record the answer in `docs/forever-quirks.md` and remove the entry. The trigger then stops firing, and the row becomes *Not applicable*.

## CM-108: schema target naming

In `core/Database.lua`, publish `NS.SCHEMA_VERSION = 7` and set `D.CURRENT_SCHEMA = NS.SCHEMA_VERSION` for existing readers, or replace those readers. Replace `p.schemaVersion or 1` with `or 0`, which matches the declared default, or delete it. Optionally fold the inline blocks into a `STEPS` table (`{ to = 2, run = D.MigrateMacroBarV2 }`, …), with the runner writing the stamp after each `run` returns. `tests/test_schema.lua` and the migration tests pin the behavior first.

## CM-75: citation form

Spell out each of the 11 continuations in full: `skinning-§1, skinning-§3`; `debug-logging-§8, debug-logging-§9`; `frame-layering-§1 to frame-layering-§5`. These are comment and doc edits only. Re-run the `03_EVIDENCE.md` command to confirm 0 outside the vendored blocks.

## CM-95, CM-101, CM-109

- **CM-95.** Record a release run at the next tag, and give dispositions for the four newly banded files.
- **CM-101.** No change until the library's change gates answer the "(after N unchanged passes)" suffix.
- **CM-109.** Triage #50 before the release run. The recompute allocation is 9.5% over its ceiling, and the dormant allocation is 4.2% over.

## Adoption declines: one documentation home

Following the owner's instruction, the declines should not be filed as issues. They should live in **`docs/adoption-declines.md`**, a Tier 3 doc registered in the hub's Addon-specific table. It should have one row per decline:

| Column | Content |
|---|---|
| Module or feature | |
| Why declined | |
| Decided | date |
| Source | issue number, if one exists |
| What would reopen it | |
| Review status | |

Seed it from `02_DEVIATIONS.md` § *Adoption declines* (D-1 to D-6). It is not the deviation register. A decline of a module the addon does not need is not a deviation, and it must not go in `## Documented deviations`. If a decline is ever of a MUST or SHOULD, it moves to the register.
