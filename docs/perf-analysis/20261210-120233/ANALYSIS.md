# Analysis — 20261210-120233

- **Addon:** ConsumableMaster 1.8.0 (record schema 2, client interface 16001 — WoW Forever)
- **Record validated:** dump `addon` = `ConsumableMaster`, the repository this bundle sits in; dump
  `version` = `1.8.0`, matching `ConsumableMaster.toc:5` (`## Version: 1.8.0`); dump `schema` = 2,
  matching the vendored `libs/LibKa0s/Perf.lua:54` (`lib.SCHEMA = 2`); dump `interface` 16001 is the
  Forever half of the TOC's `## Interface: 120105, 16001` (`ConsumableMaster.toc:1`). Both arms have
  frames (4408 and 7548), so the delta was computed rather than zeroed. Every rounded figure in
  [`report.md`](report.md) reconciles with the four-decimal figure in [`dump.json`](dump.json):
  31.2900 → 31.3 s, 140.8757 → 140.9 fps, 7.0985 → 7.10 ms/frame; 41.1080 → 41.1 s, 183.6139 →
  183.6 fps, 5.4462 → 5.45 ms/frame; 1.6522 → +1.65; `cooldown` 4.9197 → 4.92 ms, 4.9197 / 31.29 =
  0.1572 → 0.157 ms/s, 0.3358 → 0.336; `recompute` 21.4360 → 21.44 ms, 21.436 / 31.29 = 0.6851 →
  0.685 ms/s, 7.8952 → 7.895. The bundle stamp is the record's `timestamp` 1796884353 rendered in
  local time (2026-12-10 12:02:33). The `dump.json` here is byte-identical to the dump line in the
  paste. Nothing failed.
- **Captured:** 2026-12-10 12:02 local (the record's `timestamp`, which is when the run finished),
  label `2026-12-10 11:59`
- **Who / where:** Traxex (realm blank in the record), level 48 Hunter (spec reads `Hunter`) ·
  Desolace (no subzone) · solo
- **Delta:** +1.65 ms/frame — **nominally above the floor, and not attributable to the addon** (see
  The arms)
- **Previous capture:** [20260909-015018](../20260909-015018/ANALYSIS.md)

## Headline

The first ConsumableMaster capture on WoW Forever, the first on 1.8.0, and **the first in which
`recompute` fired at all**: 3 passes in a combat-gated arm, after two captures with none. The
addon's bracketed Lua cost **0.8423 ms per second of combat** (26.3557 ms over the 31.290 s active
arm, [`dump.json`](dump.json)), about 0.006 ms per frame. That average hides the one real finding:
a single `recompute` pass costs **7.15 ms on average and 7.8952 ms at worst**, longer than the arm's
mean 7.0985 ms frame, so each of those three passes would have roughly doubled the frame it landed
in. The frame-time delta (+1.65 ms/frame) is about 276 times what the buckets account for and was
taken on arms of 31 s and 41 s with a 59 s gap between them; it is the environment, not the addon.
The thing to act on is finding out what triggered a full recompute mid-fight, and whether a pass
whose macro writes are all deferred in combat needs to do the whole scoring walk.

## The arms

Both figures come from [`dump.json`](dump.json)'s `fps` block; the rounded forms are in
[`report.md`](report.md).

| Arm | Seconds | Frames | Avg fps | ms/frame |
|---|---|---|---|---|
| active (addon running) | 31.2900 | 4408 | 140.8757 | 7.0985 |
| suspended (addon inert) | 41.1080 | 7548 | 183.6139 | 5.4462 |
| **delta** (active − suspended) | −9.818 | −3140 | −42.7382 | **+1.6522** |

The magnitude is above the ~0.5 ms/frame line at which `performance-§8` says a delta starts to carry
information, so "unresolved" is the wrong word. **"Not attributable" is the right one**, for three
reasons:

1. **The buckets account for almost none of it.** The addon's bracketed Lua ran 26.3557 ms over
   4408 frames in arm A, 0.0060 ms/frame. The delta is about 276 times that. Even with all three
   `recompute` passes counted at full cost, they add 21.436 ms to a 31.29 s arm. Whatever the
   1.65 ms/frame is, it is not this addon's Lua.
2. **The arms are short, and the floor was not measured on arms this short.** The ±0.3 ms/frame
   run-to-run spread in this store's README was calibrated on 60–80 s arms. These are 31.3 s and
   41.1 s, so the spread here is wider by an amount no capture has measured. On WoW Forever these arm
   lengths are the practical limit for this character, so the right reading is to judge the delta
   against a floor that is wider than ±0.3, not to discard the run.
3. **The arms are not alike.** Arm B ran 9.818 s (31.4%) longer than arm A, began 59 s after arm A
   ended, and averaged 42.7 fps more. Neither arm sits on a round frame time, so no frame limiter is
   visible. A 140.9 → 183.6 fps swing between two pulls a minute apart in the same zone is what a
   different mob, camera angle or amount of on-screen effects looks like.

What suspend removes that the buckets do not count is the engine's cost of drawing the macro bar
itself: 13 shown slots (that count comes from the post-run diagnostics the lead captured, not from
the record) and their cooldown frames are hidden while the addon stands down. Thirteen small action
buttons are not a credible 1.65 ms/frame, and the earlier Retail captures read −0.11 and +0.22 with
the bar shown, so this is a possibility to keep in mind, not an explanation.

## The buckets — what the addon actually cost

Every figure from [`dump.json`](dump.json)'s `buckets`; `ms/s` is `totalMs` over the **active** arm's
31.2900 s, as [`report.md`](report.md) computes it. This addon declares no nesting, so each row is a
root and the two may be added.

| Bucket | Calls | Total ms | ms/s | Max ms | Parent |
|---|---|---|---|---|---|
| `cooldown` | 32 | 4.9197 | 0.1572 | 0.3358 | none declared (`core/PerfSetup.lua:135`) — a root; no `observedWithin` |
| `recompute` | 3 | 21.4360 | 0.6851 | 7.8952 | none declared (`core/PerfSetup.lua:136`) — a root; no `observedWithin` |

**Total accounted cost: 0.8423 ms per second of combat**: 26.3557 ms of Lua across the two roots
over 31.2900 s. That is 0.0842% of combat wall time, or 0.0060 ms per frame against a 7.0985 ms
frame. Neither bucket carries `within`, `observedWithin` or `observedMixed`, so there is no nested
child to leave out and no over- or under-count bound to state: the sum is exact for what was
bracketed. Both declared buckets fired; none is absent.

One containment the descriptor does not declare: `recompute` ends by publishing `MACROBAR_REFRESH`
(`core/ConsumableMaster.lua:261-273`, called at `:303`), and that message's receiver runs
`MB.Refresh` (`modules/MacroBar.lua:778-782`). The bus is CallbackHandler-based
(`core/Bus.lua:140-145`), which dispatches synchronously, so the bar repaint, including each
button's `BB.RefreshCooldown` (`modules/MacroBarButton.lua:411-414`), runs **inside** the `recompute`
bracket. It does not go through `MB.RefreshCooldowns`, so none of it is double-counted in `cooldown`.

The ratios that survive a change of combat duration:

- **`cooldown`: 1.02 calls/s, 0.1537 ms per call, 0.3358 ms worst call** (2.18× the mean, 4.7% of
  one 7.10 ms frame). 0.0073 calls per frame: the repaint fired on fewer than 1 frame in 130.
- **`recompute`: 0.096 passes/s, 7.1453 ms per pass, 7.8952 ms worst pass.** The other two passes
  averaged 6.7704 ms, so the three are alike rather than one outlier. The worst pass is 111% of the
  arm's mean frame time.

### Why `cooldown` costs what it costs

The bracket wraps `MB.RefreshCooldowns` whole (`modules/MacroBar.lua:560-570`).
`SPELL_UPDATE_COOLDOWN` and `BAG_UPDATE_COOLDOWN` both land on `KCM:OnCooldownUpdate`
(`core/ConsumableMaster.lua:782-786`, registered at `:996-997`), so the call count belongs to the
player's rotation, not to the addon. A level-48 Forever hunter in a short solo pull triggered 32 of
them in 31 s. Each call walks every entry in `buttons`, shown or not (slots exist for every
category, `modules/MacroBar.lua:575-589`), calling `BB.RefreshCooldown`
(`modules/MacroBarButton.lua:404-409`) and `FO.RefreshCooldowns` over that slot's **shown** flyout
rows (`modules/MacroBarFlyout.lua:618-624`). Per slot, the pick is resolved and one client cooldown
API is called (`core/MacroDisplay.lua:118-151, 256-258`), and an active item cooldown allocates a
duration object (`core/MacroDisplay.lua:124-127`). `BB.ApplyCooldown` re-reads the bar config and
calls `SetDrawBling` on every frame it touches (`modules/MacroBarButton.lua:355-378`).

### Why `recompute` costs what it costs, and why it ran in combat

`P.Recompute` (`core/ConsumableMaster.lua:275-305`) brackets the whole pass: `runMacroPass` walks
every category in `KCM.Categories.LIST` with a fresh per-pass score cache
(`core/ConsumableMaster.lua:210-238`), each category picks its best owned item through the Selector
(or, for composites, re-assembles the sub-picks; `core/ConsumableMaster.lua:144-175`), and then the
bar repaints synchronously as above. The post-run diagnostics the lead captured report 35 distinct
items in bags, 16 `KCM_*` macros and a 291-entry tooltip cache; those describe the state after the
run, but they are the inputs a pass scores.

**In combat, none of that scoring can change a macro.** A write the pass cannot make is queued for
`PLAYER_REGEN_ENABLED` and the category returns `"deferred"` (`modules/MacroManager.lua:485-499`).
So each of these three passes paid the full ~7 ms walk to produce, at most, queued writes. The
post-run diagnostics show the combat queue at 0 pending, which is consistent with either no pick
changing or the queue having been flushed at regen; the record cannot tell which.

**What triggered the passes is not in the capture.** `recompute` is reached only through
`P.RequestRecompute`, which coalesces requests to one pass per frame
(`core/ConsumableMaster.lua:317-336`). The handlers that request one are `BAG_UPDATE_DELAYED`
(`:788-791`), `GET_ITEM_INFO_RECEIVED` for an item in bags (`:874-898`), `PLAYER_EQUIPMENT_CHANGED`
for the two weapon slots only (`:971-977`), `LEARNED_SPELL_IN_SKILL_LINE` (`:908-913`),
`PLAYER_SPECIALIZATION_CHANGED` (`:793-801`), the rogue-only poison aura and regen paths (`:810-835`,
`:920-925`) and `ADDON_RESTRICTION_STATE_CHANGED` (`:862-871`). For a solo hunter mid-pull, a bag
change (consumed ammo or a used consumable) or an item-info arrival for a bag item is the plausible
set, but that is an inference, not a measurement. Debug logging was off, so the `[Calc]` line that
names each pass's reason (`core/ConsumableMaster.lua:244-252`) was gated out of the paste.

### What the run did not exercise

- **Flyout rows, probably.** `FO.RefreshCooldowns` only repaints shown rows, and nothing in the
  record or the post-run diagnostics says whether a flyout was open, so `cooldown`'s cost per call
  includes an unknown number of flyout rows, probably zero.
- **No flyout rebuild, no `MB.Update`, no macro write.** All three are deliberately held out of
  combat (`modules/MacroBar.lua:526-548`, `modules/MacroManager.lua:485-499`), so a combat-gated
  arm can never measure them (`core/PerfSetup.lua:18-25`).
- **The poison path.** It is rogue-only (`core/ConsumableMaster.lua:916-925`); a hunter walks the
  category but never triggers a poison recompute.
- **Arm B ran nothing.** The latch drops every event and bus registration on suspend, so arm B
  contributes no bucket time. `dump.json` carries one aggregate `buckets` object for the run, so
  "arm A only" is the library's design rather than something this record shows per arm.

## What the capture did not hold constant

From the context block and run log in [`report.md`](report.md):

- **Arm length.** A ran 31.290 s, B ran 41.108 s, 31.4% longer. Both are short of the 60–80 s the
  floor was calibrated on, which on Forever is the practical limit; see The arms.
- **A 59-second gap between the arms.** `Experiment A ENDED` at 12:00:36, `addon SUSPENDED` at
  12:01:30 (54 s later), `Experiment B RECORDING` at 12:01:35. Out-of-combat work in that gap (such
  as looting, which fires `BAG_UPDATE_DELAYED`) ran with no capture window open, so it is not in the
  buckets, but it means the arms were not back to back at the same target.
- **The pulls.** Nothing ties the arms to the same mob, and the 42.7 fps difference says the scene
  was different.
- **The environment between the arms is unwitnessed.** Debug logging was off during the run (the
  lead's notes from the post-run diagnostics say it was turned on at 12:02:34, after the report), so
  the log is `[Perf]` only. "Nothing happened between the arms" is not something this run can claim;
  only that the perf harness reported nothing. There is one `run started` banner and no world
  transition in the log.
- **`context` is stamped once, at run start** (11:59:56), so "Desolace, solo" is evidence about the
  start of the run; arm B's zone is inferred from the absence of a transition.
- **The suspend is clean in the log.** `addon SUSPENDED — inert` precedes arm B arming, and `addon
  RESUMED — events and frames restored` follows arm B ending, as `performance-§6` requires.
- **Open world, solo, a quiet zone**, which is what `performance-§7` asks for.

## What moved

Compared against [20260909-015018](../20260909-015018/dump.json) on `ms/s` and per-call ratios,
never raw totals. **This comparison is weak**: different client (Forever 16001 against Retail
120100), different addon version (1.8.0 against 1.5.0), different class and level (level-48 Hunter
against a level-90 Protection Paladin), and arms of 31 s against 59 s.

| Figure | 20260909-015018 | 20261210-120233 | Movement |
|---|---|---|---|
| Accounted cost | 2.8733 ms/s | 0.8423 ms/s | −71%; the mix changed completely (below) |
| `cooldown` ms/s | 2.8733 | 0.1572 | −94.5% |
| `cooldown` calls/s | 30.2865 | 1.0227 | −96.6% |
| `cooldown` ms per call | 0.09487 | 0.15374 | +62% |
| `cooldown` worst call | 0.2845 ms | 0.3358 ms | +18% |
| `recompute` | never fired | 3 calls, 7.1453 ms/pass, 7.8952 ms worst | **first in-game figure** |
| frame-time delta | +0.2230 (unresolved) | +1.6522 (not attributable) | not comparable; see The arms |

- **`cooldown` fell 94.5% because the driver all but stopped**, not because the path got cheaper:
  the call rate dropped from 30.3/s to 1.0/s, from a Retail tank's rotation to a Forever hunter's.
- **`cooldown` per call rose 62%** on 32 samples, across a client change and three minor versions.
  Forever's cooldown APIs, the number of populated slots and how many slots had an active cooldown
  (an active one allocates a duration object, `core/MacroDisplay.lua:124-127`) all differ, so this
  is worth watching on the next Forever capture, not acting on.
- **`recompute` moved from absent to the largest bucket.** Before this run no capture in the store
  had an in-game figure for it; now it carries 81% of the accounted cost (21.436 of 26.3557 ms).
- **20260909-015018's actions.** Action 1 (take a capture that exercises `recompute`) is **closed by
  this capture**. Action 2 (debug logging on before the run) is **still open**: logging went on after
  the run, and that is why the passes' reasons are unknown. Action 3 (bump `## Interface`) is
  **closed**: the TOC now reads `120105, 16001` (`ConsumableMaster.toc:1`). Action 4 (correct the
  README's `interface` note) is **closed**: the README's field notes now say the field is the
  client's. Action 5 (nothing to do on `cooldown` cost) **still holds**.

## Actions

1. **Find out what triggered a full recompute mid-fight.** Turn debug logging on before arm A of the
   next Forever capture, so each pass's `[Calc]` line (`core/ConsumableMaster.lua:244-252`) names its
   reason. Three passes in a 31 s solo pull is the first in-game evidence that the pipeline runs in
   combat at all, and the reason decides whether Action 2 is worth doing. **Carried forward** from
   20260909-015018's Action 2 (debug on before the run), still open, and sharpened here by a concrete
   question.
2. **Consider skipping the scoring walk in combat.** Every macro write is deferred to regen in combat
   (`modules/MacroManager.lua:485-499`), yet `P.Recompute` (`core/ConsumableMaster.lua:275-305`) pays
   the whole category walk, about 7 ms here, longer than a mean frame. One option: in combat, mark
   the pass pending and run it once at `PLAYER_REGEN_ENABLED`, refreshing only the bar's counts and
   cooldowns now. The risk is a stale icon or count on the bar until combat ends, and
   `KCM:OnRegenEnabled` (`core/ConsumableMaster.lua:810-835`) would have to own the deferred pass. Do
   this only if Action 1 shows the passes are routine (for example one per bag change) rather than a
   one-off. **New here.**
3. **Correct the scenario description at `docs/performance.md:125`.** It calls `recompute` "the full
   out-of-combat pass"; this capture recorded three passes inside a combat-gated arm. **New here.**
4. **Watch `cooldown` ms per call on the next Forever capture** (0.1537 here against 0.0949 on
   Retail). Thirty-two samples on a different client are a reading, not a trend. **New here.**
5. **None on `cooldown` cost.** 0.157 ms/s and a 0.3358 ms worst call. **Carried forward** from
   20260909-015018's Action 5.

**Baseline for Forever (solo level-48 hunter, 1.8.0):** 0.8423 ms/s accounted cost; `cooldown`
1.02 calls/s at 0.1537 ms per call, 0.3358 ms worst; `recompute` 0.096 passes/s at 7.1453 ms per
pass, 7.8952 ms worst.
