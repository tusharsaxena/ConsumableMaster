# Common tasks

Recipes for the routine modifications. For deeper context on any module, see [module-map.md](./module-map.md) and the per-topic docs.

## Add a new single-pick category

1. Append a row to `KCM.Categories.LIST` in `defaults/Categories.lua`:
   ```lua
   { key="NEW", macroName="KCM_NEW", displayName="New Thing",
     specAware=false, rankerKey="NEW", classifier="NEW",
     emptyText=emptyMacro("no new thing in bags") },
   ```
   `emptyMacro` (top of the file) builds the body from `KCM.PREFIX`, so the row carries no chat-tag literal.
   Set `specAware=true` if the category needs per-spec buckets. A category one client cannot have
   declares it: `clients = { "retail" }` or `{ "forever" }` (clients-§4); the row is then dropped from
   `LIST` and `BY_KEY` on the other client at load, and every step below follows from that.
2. Add a matcher in `core/Classifier.lua`'s `matchers` table — predicate against the consumable `sub` (subClassID) + parsed tooltip.
3. Add a scorer in `modules/Ranker.lua`'s `scorers` table — return a numeric score; higher wins.
4. Add a branch in `Ranker.Explain` for the score-button tooltip — produces `{ {label, value, note?}, ... }` rows that mirror the scorer's additive terms.
5. Create `defaults/Defaults_New.lua`:
   ```lua
   local _, NS = ...
   local KCM = NS
   KCM.SEED = KCM.SEED or {}
   KCM.SEED.NEW = KCM.PerClient({
       retail  = { itemID1, itemID2, ... },
       -- Empty by decision: <why>, or this client's own list (clients-§5).
       forever = {},
   })
   ```
6. Add the file to `ConsumableMaster.toc` in the `# Defaults` section (after `Categories.lua` and `Profile.lua`, before the `# Modules` section).
7. Add the bucket to `CATEGORY_BUCKETS` in `defaults/Profile.lua`; the profile gets it on every client whose `BY_KEY` holds the key:
   ```lua
   NEW = { added = {}, blocked = {}, pins = {}, discovered = {} },   -- non-spec
   NEW = { bySpec = {} },                                              -- spec-aware
   ```
8. Options panel picks the category up automatically from `Categories.LIST` — its tab on the **Macros** page is generated, not written.
9. Add the lower-cased key to `KCM.Settings.macroOrder` (`settings/Panel.lua`) at the position you want its tab, then add the UPPER-cased key to `SLOT_ORDER` in `defaults/Profile.lua` in the same position (both lists name every client's categories and are filtered by `BY_KEY`) — the macro bar's default slot order mirrors the tab order, and `tests/test_macrobar.lua` fails if the two drift. (An existing profile self-heals: `MacroBarModel.NormalizeOrder` appends any category its saved order has never seen.) `KCM.Settings.order` (the five pages) and `_validPanels` (the four that carry schema rows) do not change: a category is a tab now, not a page.
10. Add the tab to the expected run in `tests/test_schema_tabs.lua` → "the Macros strip is the designed run of tabs, in order". It is written out longhand on purpose — derived from `Categories.LIST` it would agree with `Categories.LIST` whatever that said.

## Add a new composite category

Composites compose other categories' picks via `[combat]` / `[nocombat]` macro conditionals — they don't pick from their own bag set.

1. Append a row to `KCM.Categories.LIST` with `composite=true`:
   ```lua
   { key="NEW_AIO", macroName="KCM_NEW_AIO", displayName="AIO New",
     composite=true,
     components={ inCombat={"REF1","REF2"}, outOfCombat={"REF3"} },
     emptyText=emptyMacro("no AIO new option available") },
   ```
   `inCombat` / `outOfCombat` ref keys must be existing single-category keys (e.g. `"HS"`, `"HP_POT"`, `"FOOD"`).
2. Add a bucket to `CATEGORY_BUCKETS` in `defaults/Profile.lua`:
   ```lua
   NEW_AIO = {
       enabled          = { REF1=true, REF2=true, REF3=true },
       orderInCombat    = { "REF1", "REF2" },
       orderOutOfCombat = { "REF3" },
   },
   ```
3. **No** Classifier, Ranker, or `Defaults_*` file. **No** `added` / `blocked` / `pins` / `discovered` buckets — composites have no candidate set.
4. The pipeline already branches on `cat.composite` in `Pipeline.RecomputeOne` and dispatches to `MacroManager.SetCompositeMacro`. The Options panel routes `cat.composite` rows to `renderComposite` in `settings/CategoryComposite.lua`. No code changes needed.

See [schema.md](./schema.md#composite-bucket-shape) for the composite bucket shape and [macro-manager.md](./macro-manager.md#composite-body-assembly) for the body-assembly detail.

## Add a category whose model differs per client

POISON (issue #47) is the worked example: one key on both clients, with the pick made differently on each. Keep it one row with no `clients`, and make the model **data** chosen once at load, never a client branch in feature code (clients-§3, clients-§5):

1. Declare the model as a per-client table in the category's seed file, through `KCM.PerClient` (`KCM.POISON_MODEL` in `defaults/Defaults_Poison.lua`). Keep it out of `KCM.SEED`, which `tools/seeds/seeds.py` reads as id lists.
2. Give the bucket a per-client shape the same way in `defaults/Profile.lua`'s `CATEGORY_BUCKETS` (`KCM.PerClient({ retail = {...}, forever = {...} })`).
3. Route the row through its own module with a flag (`poison = true`): `Pipeline.RecomputeOne`, `Selector.ListAvailable` and the Macros tab dispatch on it. The module reads the model's `kind` and nothing else about the client.
4. Declare only the running model's schema rows, at load, in the tab's own settings file (`settings/CategoryPoison.lua`), so no client registers a row it cannot use (clients-§4).
5. An event only one model needs carries a `clients` field in `KCM.EVENTS`; `KCM.ClientEvents` gates it at registration.
6. Test each model under its client with `h.loader.withClient` (`tests/test_poison.lua`), and give each client its own smoke checks.

## Refresh seed item IDs after a patch

The full procedure (sources, in-game `/run` snippet for batch ID dump, common pitfalls) lives in [defaults/README.md](../defaults/README.md). High-level summary: collect candidate IDs (in-game vendors first, then Method.gg / wiki cross-check), verify each in-game with `/cm dump item <id>` (or record them in bulk with the seed probe, `/cm probe seed`, [seed-probe.md](./seed-probe.md)), update the relevant `defaults/Defaults_*.lua` file, then run the [Discovery checks](./smoke-tests.md#discovery) of the smoke suite. To check every list against the game's own data, or to build WoW Forever's lists (the top tier per band, from DB2 plus offline evidence stores), run the seed tool by [validate-seeds.md](./validate-seeds.md).

Updating a defaults file is a zero-migration upgrade for existing users — the candidate set is `(seed ∪ added ∪ discovered) − blocked` at runtime, and the right-side sets live in SavedVariables independent of the seed.

## Fix a misclassification

1. Run `/cm dump item <id>` to see the live `classID`/`subClassID` (`instant:` line) + parsed tooltip.
2. **Wrong class?** Classification keys on the numeric `classID`/`subClassID` (Consumable=0; Potion=1, Flask/Phial=3, Food & Drink=5; WoW Forever adds its own per-client subclasses, [module-map.md → Per-client features](./module-map.md#per-client-features)) — locale-independent, and unchanged across Blizzard's display-string renames, so a subtype rename needs no code change. Only a genuinely new consumable subclass would need a `core/Classifier.lua` edit (add its subclass constant + matcher).
3. **Tooltip parse missing a field?** Check `PATTERNS` in `core/TooltipCache.lua`. Watch for non-breaking spaces (U+00A0 — Lua `%s` does not match) and `|4singular:plural;` grammar escapes. Both are normalized in `normalizeTooltipText`; don't bypass it.
4. Re-run `/cm dump item <id>` to confirm the fix.
5. Run `/cm resync` to rebuild the candidate set, then `/cm dump pick <catKey>` to confirm the item now lands where expected.

For the Midnight-specific gotcha catalog see [midnight-quirks.md](./midnight-quirks.md).

## Verify a behavior change in-game

The pure layer is covered by a headless harness — run `lua5.1 tests/run.lua` and `KA0S_KIT_CLIENT=forever lua5.1 tests/run.lua`, the same two with `--jobs auto` ([testing.md](./testing.md#suite-order-and---jobs); current suite inventory in [test-cases.md](./test-cases.md)) and `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` before committing. In-game behavior still needs manual validation: run the quick pass MACRO-1 in [smoke-tests.md](./smoke-tests.md) as the post-change minimum, and use that file's [Index](./smoke-tests.md#index), which names the themes to run for the code you touched.

If you can only reason about the change from code and cannot test it in WoW, say so explicitly — don't claim it works.
