# Test and sim mode re-look 2026-12-14 — 03 Fix list

Phase 2a of `/dev-copilot:wow-test-sim-mode-data`. Cells refer to `02_COVERAGE.md`'s Forever matrix
rows. Cases are named as they will read in `lua tests/run.lua --list`. Every row is about the focus
feature (WoW Forever's stat priority keyed by talent tree, and the combat hold), so every row is
APPROVED below; the one older-feature row is a carry-over, DEFERRED.

| ID | Priority | Gap | Cells closed | Fix kind | Clients | Decision |
|---|---|---|---|---|---|---|
| TS-1 | P2 | The talent-tree order is confirmed in game for the Druid only; on another class a wrong order names the wrong tree and ranks by its order, and nothing checks it | 7 | smoke | Forever | **APPROVED** |
| TS-2 | P3 | *Follow my current spec* retracking the banner to a new tree key, and holding a viewed tree when unticked, have no case | 12, 13 (K) | suite-only | Forever | **APPROVED** |
| TS-3 | P3 | No case shows a tree's order reaching the picks: the spec-aware ranking under two trees, and a Macros tab viewing a Forever tree key | 8, 9 (K) | suite-only | Forever | **APPROVED** |
| TS-4 | P3 | The in-combat tree read with nothing kept is tested with plain numbers only | 16 | suite-only (secrets) | Forever | **APPROVED** |
| TS-5 | P3 | Two talent events in one fight are not driven | 15 | suite-only | Forever | **APPROVED** |
| TS-6 | P3 | No in-game row previews another tree from the settings, or unticks *Follow* across a tree move | 8, 13 (M) | smoke | Forever | **APPROVED** |
| TS-7 | P3 | No doc says the bar draws only the current tree's picks, where another tree is previewed, or that a mid-fight tree change waits for regen | (doc) | doc | Forever (both docs) | **APPROVED** |

No P1 row: no marker, refusal, send, SavedVariables write, invented id or fidelity break was found
(02, standards check). The tree order (TS-1) is a **Currency** count left unconfirmed, not a known error.

## Owner approval

The owner's instruction for this run, given in the run lead's conversation: **"add test mode/sim mode data
for all the new features you added - e.g. in AbsorbTracker, add sim mode data for the new heal
absorbs"**. Under it, the run lead's computed task approved every P1 row and every P2/P3 row that closes a
gap on one of the 2026-12-13 batch's features (here: CM-51's Forever talent-tree stat priority and
CM-REV's combat hold), and deferred rows about older features for the owner to choose later.

- **APPROVED:** TS-1, TS-2, TS-3, TS-4, TS-5, TS-6, TS-7.
- **DEFERRED:** the 2026-12-09 TS-2 carry-over (older feature, below).

**How the instruction maps onto this addon.** Consumable Master has no test-mode data set and no
simulator to add data to: its test mode is the unlocked live bar (preview-mode's **Exception**), and the
2026-12-09 bundle declined a placeholder bar (its TS-2). So "test and sim data for the new feature" lands
as what this addon's preview surfaces can carry: the settings banner's on-demand tree view made checkable
(TS-2, TS-3, TS-6), the combat paths a simulator could never play driven headlessly (TS-4, TS-5), the
tree data's currency read in game (TS-1), and the docs saying where to look (TS-7). Claude's call; the
alternative is weighed under *Trade-offs*.

## P2 — a player-visible gap

### TS-1. The talent-tree order on every class the owner can log in

**Evidence.** `SpecHelper.LeadingTree` returns a group's `index` in `Groups()`' display order
(`core/SpecHelper.lua:173-189`), and `STAT_TREES` names index 1 to 3 per class
(`defaults/Defaults_StatPriority.lua:285`). The order is LibKa0s-Role's talent seed order, which that
document marks "MATCHED, NOT CONFIRMED"; `docs/forever-quirks.md` records it measured on a Hunter only.
CM51-1 reads it for the Druid. On a Paladin, Priest, Shaman or Warrior a swapped order would put the
banner on *Holy* while the player plays *Retribution*, and pick by the healer's order.

**Fix:** smoke row **CM51-8** (WoW Forever), Results blank: on every class the owner has on Forever with
points spent, open the talent frame, note the tab with the most points, then `/cm dump` → the spec key's
`_t<n>` is that tab's position (1, 2 or 3, left to right), and the Stat Priority banner names that tab.
Repeat for each class; a class with all three trees damage-dealing still owes the check (its orders
differ). *Failure:* any class whose banner names a tab other than the leading one; record the class and
the order seen, which is then a seed change here and a LibKa0s-Role talent seed change upstream.
**Files:** `docs/smoke-tests.md` (the row, and the CM51 index row's range `CM51-1 – CM51-9`). No case
change.

## P3 — depth

### TS-2. The banner's retrack on a tree move, ticked and unticked

**Evidence.** `settings/OptionsShim.lua:249-254` moves `O._viewedSpec` to `GetCurrent()`'s key on
`MSG.SPEC_CHANGED` when `_viewedSpecAuto` is true. The tree case "a talent event re-resolves, and only a
moved tree runs the spec-change path" counts the message; nothing asserts the page follows, or that an
unticked banner keeps its tree.

**Fix:** one case in `tests/test_spectrees.lua`, built with `h.loader.loadFullAddon()` (the shim's bus
target is registered there, as `tests/test_settingsui_optionsui.lua` builds it):
`Trees: a tree move retracks a following banner to the new tree key, and an unticked banner keeps its tree`.
As a Druid on Balance (`11_t1`), `_viewedSpecAuto = true`; a Restoration lead plus `OnTalentTreeChanged`
→ `O._viewedSpec == "11_t3"`. Then `_viewedSpecAuto = false`, `_viewedSpec = "11_t2"`; a Balance lead
plus the event → still `"11_t2"`. `-- red under:` the shim's `SPEC_CHANGED` handler unregistered or
reading a spec id, or `OnSpecChanged` not sending `SPEC_CHANGED` on a tree move; and the unticked half
under a handler that ignores `_viewedSpecAuto`. **Case count +1.** **Smoke:** CM51-2 (ticked), CM51-9 (TS-6,
unticked).

### TS-3. A tree's order reaches the picks and the Macros tabs

**Evidence.** "a Druid with most points in Feral Combat keys 11_t2 and ranks as Feral" asserts
`GetStatPriority`'s list, not a ranking; the ranking cases in `tests/test_statpriority.lua:190-237` use
`t0` keys; the spec-aware category-page cases view Retail's `8_262` only
(`tests/test_settingsui_category.lua:383`, `:457`).

**Fix:** two cases in `tests/test_spectrees.lua`, using `tests/test_statpriority.lua`'s item fixtures
(`item`, `stats`, `buff`):

- `Trees: Stat Food ranks by the tree, Feral Combat and Restoration order the same foods differently` — a
  Strength food and a healing (or Intellect/Spirit) food; `Ranker.SortCandidates("STAT_FOOD", …, ctx)`
  with `ctx.specPriority = GetStatPriority("11_t2")` puts the Strength food first, with `"11_t3"` the
  healing food first. `-- red under:` `getRankedPriority` ignoring the tree key (the pseudo key, or `t0`
  for every tree).
- `Trees: a spec-aware Macros tab viewing a Forever tree ranks by that tree` — `loadFullAddon`, Forever,
  `_viewedSpec = "11_t3"`, `_viewedSpecAuto = false`, the Stat Food tab's ranked list (the
  `test_settingsui_category.lua:383` pattern) leads with the healing food; `"11_t2"` leads with the
  Strength food. `-- red under:` the page reading `GetCurrent()` instead of the viewed tree, or
  `IsSpecKey` rejecting tree keys on the page's path.

**Case count +2.** **Smoke:** CM51-2 (the live pick), CM51-9 (the viewed tree's tab).

### TS-4. The in-combat read with nothing kept, under the kit's secret simulator

**Evidence.** `currentTree` (`core/SpecHelper.lua:205-213`) reads `Role.Groups()` in combat when nothing is
kept (a login straight into a fight, or talents not in yet before it), and `LeadingTree` runs
`tonumber(group.spent)` and `spent > 0` over the answer. The secret-value system is live on Forever
(forever-quirks-§3), whether its talent reads answer secrets in combat is unmeasured, and the only case
("a reading is kept until a talent event, and never cached from combat") feeds plain numbers: `—` under
1.5's rule.

**Fix:** one case in `tests/test_spectrees.lua`:
`Trees: in combat with nothing kept, secret talent points never reach a comparison and nothing is kept`.
`Kit.installSecretValue(env)` and `Kit.installSecretType(env)` (restored in the case), `mock.setCombat(true)`,
`Groups()` rows whose `spent` is `Kit.secret(31)`; `GetCurrent()` does not raise, answers `11_t0`; out of
combat with plain rows the next read answers the real tree (nothing was kept). `-- red under:` a
comparison or arithmetic on `group.spent` before `tonumber` (the kit's mixed-comparison trap), or a reading
cached in combat. The case states in its header what Lua 5.1 cannot model here: the kit's `tonumber` on a
wrapper answers nil, which the client may not; that limit is side finding S-1. **Case count +1.**
**Smoke:** none (CM51-7 covers the fight).

### TS-5. Two talent events in one fight

**Evidence.** The hold keeps the last event (`treeEventHeld = event`, `core/ConsumableMaster.lua:1070`) and
the regen replays once (`:919`). The hold case drives one event.

**Fix:** one case in `tests/test_spectrees.lua`:
`Trees: two talent events in one fight replay once at regen, and the tree read is the latest`. In combat,
`CHARACTER_POINTS_CHANGED` then `PLAYER_TALENT_UPDATE` with the lead moving between them; zero `Groups()`
reads in combat; at regen one read, one `SPEC_CHANGED`, the key of the final rows. `-- red under:` a
replay per held event, or a held event cleared by the second. **Case count +1.** **Smoke:** none (CM51-7).

### TS-6. Previewing another tree from the settings, in game

**Fix:** smoke row **CM51-9** (WoW Forever), Results blank: on a Druid playing Balance, `/cm config` →
Stat Priority, untick **Follow my current spec**, choose **Druid — Restoration** → the list shows the
healer's order; Macros → Stat Food, Flask, Elixir and Scroll rank their candidates for Restoration; the bar's
`KCM_*` icons do **not** change. Spend a point (or respec) so another tree leads → the banner stays on
Restoration. Tick **Follow** → the banner and the tabs return to the tree you play. No Lua error.
**Files:** `docs/smoke-tests.md`. No case change.

### TS-7. The docs say where the tree shows

**Fix:** one sentence each, no new section:

- `docs/macro-bar.md` → *The unlocked bar is this addon's test mode* (`:379-392`): on WoW Forever the
  unlocked bar draws the picks of the tree you play; another tree's order and ranking are previewed on the
  Stat Priority page with *Follow my current spec* unticked, and never on the bar (this bundle's
  trade-off); a tree change in combat waits for the fight to end.
- `docs/scope.md:18`, the same pointer in a clause.

Plus `docs/test-cases.md` regenerated and the README `[Tests]` badge moved for TS-2 to TS-5's five cases
(1717 → 1722 passing, 1718 → 1723 total). No smoke.

## Trade-offs

- **One data set against many states.** No data set and no state word. A state word on the lock verbs is
  ruled out by the exception (anti-pattern #80). The tree states are seen through the banner's selector,
  which already exists; TS-2, TS-3 and TS-6 make it checkable.
- **The viewed tree on the bar (considered, not taken).** preview-mode's Exception MAY draw "the state
  whose settings are in view" in the unlocked view. Here that would mean rewriting the live `KCM_*` macros
  to the viewed tree's picks while the page is open, so the bar's secure buttons would also *use* them,
  and the macros are shared with the player's own action bars. The same reason declined a placeholder bar
  on 2026-12-09 (TS-2). The banner and the Macros tabs show the viewed tree's ranking with no write.
- **A `/cm debug hold` tree value (considered, not taken).** options-ui-§15 allows a one-shot debug hold.
  Holding a tree would rewrite the real macros the same way, and it would answer a question the banner
  already answers. Recorded so the next re-look does not rediscover it.
- **Overflow without noise.** Not applicable: four rows per class in the selector, at most.
- **Determinism.** Fixed inputs throughout; no builder.
- **A scenario against a suite case.** No simulator; the combat paths are combat-only, which no simulation
  may play, so they go to cases (TS-4, TS-5). The player-visible paths go to the banner and smoke rows.
- **Per-client scenarios.** None. Every new case pins Forever with `h.loader.withClient`, so it runs as
  Forever under both kit profiles, the shape `tests/test_spectrees.lua` already uses.
- **Test churn.** Five cases added, none changed. `docs/test-cases.md` and the `[Tests]` badge move
  (1717 → 1722).

## Claude's calls (the open decisions, decided)

| Decision | Call | Why |
|---|---|---|
| Scenario names | **None** | No simulator; nothing here warrants adding one (trade-offs) |
| State words | **None** | The lock verbs take no state (preview-mode Exception, anti-pattern #80); the banner is the tree selector |
| Smoke IDs | **CM51-8** (TS-1), **CM51-9** (TS-6) | The next free IDs in the feature's own `CM51-` range; the index row's range becomes `CM51-1 – CM51-9` |
| Where the cases go | `tests/test_spectrees.lua` for all five | The tree fixtures (`group`, `stubGroups`, `asDruid`, `asForever`) live there; a copy would drift |
| TS-1's priority | P2, not P1 | The order is unconfirmed, not shown wrong; a confirmed mismatch would be a P1 Currency error |

## Side findings (reported, left alone)

- **S-1. An in-combat tree read when nothing is kept** (`core/SpecHelper.lua:205-213`). CM-REV made the
  talent *event* read nothing in combat, citing #51's risk line (resolve out of combat only), but
  `GetCurrent()` itself still reads `Groups()` in combat whenever no reading is kept, and `LeadingTree`
  compares what it gets. If Forever's talent reads answer secrets in combat, that comparison raises. Whether
  `GetCurrent()` should answer `t0` (or the last good key) in combat without reading is a code question for
  `/dev-copilot:review`, not this command; TS-4 pins today's tolerance as far as the kit can.
- **S-2. Root `CLAUDE.md` lists `Role` as shipped unused** (`CLAUDE.md:89`), but CM-51 reads
  `LibKa0s-Role-1.0`'s `Groups()` (`core/SpecHelper.lua:207`). A doc-sync item (`/dev-copilot:sync-docs`).

## Upstream items

- **None to file now.** LibKa0s-Role's talent seed is already marked "MATCHED, NOT CONFIRMED" in its own
  document. If TS-1's row (CM51-8) finds another order on any class, that is a Role seed change and a new
  minor upstream (the document's own rule), filed then with the observed order.

## Deferred carry-overs

| From | Row | Reason | Decision |
|---|---|---|---|
| `docs/test-sim/2026-12-09/` | TS-2: live-data slot states (counts, swipes, flyout, overflow) are seen in the preview only when the bags produce them | Declined there by design: placeholder icons on a secure button would show one thing and use another on click; a non-secure mock bar would be a second render path. Older feature, outside this run's focus | **DEFERRED** for the owner to choose later |
