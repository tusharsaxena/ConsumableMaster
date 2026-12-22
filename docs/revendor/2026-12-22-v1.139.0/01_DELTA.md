Delta: LibKa0s v1.138.0 -> v1.139.0

Recorded before the copy. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.139.0 LibKa0s testkit tools` (tag object d0373e9b, commit d4f23162). The tag is local only: `git -C ../LibKa0s ls-remote --tags origin v1.139.0` prints nothing; it is pushed only at the run's finalize. Run under Ka0sAddonsCommonTasks `docs/2026-12-22-IR_FOLLOWUPS/` (M2), item FU-RV-ConsumableMaster (branch `feat/2026-12-22-ir-followups`), Steps 0 to 4 of `/dev-copilot:wow-revendor-libka0s` 2.31.2, non-interactive: the run's spec (`03_SPEC.md` §2.2) decides adoption, so there is no owner interview and no GitHub write.

## Step 0. Pre-flight (this addon's row)

```
ConsumableMaster  2026-12-22-v1.138.0  base v1.137.0  vendored-before v1.137.0@6d3d0d9  ok
```

Run for this addon only (the roster rows belong to each addon's own FU-RV item). Base correction: none.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `61:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.138.0 (MIT).` The last payload commit (`git log -1 -- libs/LibKa0s tests/_kit` -> 6d3d0d9) carries v1.138.0 too. Before the copy, `diff -rq <v1.138.0 extract>/LibKa0s libs/LibKa0s` lists only the pruned Forever data (`LibKa0sForever.xml` and its six files) and the undeclared `media/icons` and `media/sounds` entries, and `diff -rq --strip-trailing-cr <v1.138.0 extract>/testkit tests/_kit` is empty. Base **v1.138.0**.

`git -C ../LibKa0s log --oneline v1.138.0..v1.139.0` -> 9 commits (FU-LK-VB, FU-LK-POOL, FU-LK-KEEP, FU-LK-163, FU-LK-TIPFONT, FU-LK-REV, FU-LK-REL x3). `git -C ../LibKa0s diff --stat v1.138.0 v1.139.0 -- LibKa0s testkit` -> 9 files changed, 2153 insertions(+), 186 deletions(-), all under `LibKa0s/`; the kit is unchanged.

## 3b/3c. Minors

The 3c loop over the tag's `LibKa0s.xml` and `LibKa0sForever.xml` (every file not listed is unchanged):

| File | old | new |
|---|---|---|
| `TooltipBlock.lua` | `MINOR = 4` | `MINOR = 5` |
| `TooltipBlockRoles.lua` | `ROLES_MINOR = 1` | `ROLES_MINOR = 2` |
| `WidgetsReorder.lua` | `REORDER_MINOR = 8` | `REORDER_MINOR = 9` |
| `WidgetsReorderPool.lua` | `POOL_MINOR = 1` | `POOL_MINOR = 2` |
| `WidgetsVirtualBand.lua` | `BAND_MINOR = 1` | `BAND_MINOR = 2` |
| `ExportWindow.lua` | `WINDOW_MINOR = 3` | `WINDOW_MINOR = 4` |
| `ExportChat.lua` | (new) | `CHAT_MINOR = 1` |
| `OptionsTabbed.lua` | `TABBED_MINOR = 5` | `TABBED_MINOR = 6` |

No cross-major skew (the claimed v1.138.0 payload matched the bytes). Nothing removed upstream; `ExportChat.lua` is new, listed in `LibKa0s.xml` after `ExportWindow.lua`.

## 3d. Diffs

After the copy and before the prune, both content diffs (`diff -rq --strip-trailing-cr`) are empty in both payloads. After the prune the only differences are the undeclared `Only in <extract>/LibKa0s/media/icons` and `media/sounds` lines and the pruned Forever data. Nothing `Only in libs/LibKa0s`.

## 3e. Consumption map

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' core modules settings --include='*.lua'`: Bus, Compat, Core, DebugLog, Env, Item, Launcher, Lifecycle, Media, Options, Perf, Role, Schema (2), Skin (3), Slash, Stepper, Tooltip (2), Widgets (6). Of the moved majors this addon consumes Widgets (WidgetsReorder, WidgetsReorderPool: `settings/StatPriority.lua:744` uses `W.ReorderPool`; `settings/Category.lua:901`, `settings/CategoryComposite.lua:155`, `settings/CategoryPoison.lua:217` and `settings/MacroBarSlots.lua:387` use `W.ReorderList`) and Options (OptionsTabbed). It looks up neither TooltipBlock nor Export; WidgetsVirtualBand is not called.

## 3f. Kit revision

`grep -n 'Kit.VERSION' <extract>/testkit/framework.lua tests/_kit/framework.lua` -> 81 and 81. The kit does not move in this range; it is still copied whole with the library (the pairing rule).

## 3g. Contract delta

No `__Attach*` call in the addon (`grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` finds only comments in `core/SkinSetup.lua`), so no host-supplied member's call site can have moved. Every moved file's changelog block says "Nothing in code" under *What a consumer owes* (tag `CHANGELOG.md`, v1.139.0 block: VirtualBand 2, WidgetsReorder 9 / WidgetsReorderPool 2 "callers that pass none of the new options behave exactly as in v1.138.0", OptionsTabbed 6, ExportWindow 4 / ExportChat 1, TooltipBlock 5). This addon's suites pin none of those minors and its degraded Options stub is not checked for `KeepOwn` / `KeepDefer` parity: a trial copy in scratch ran the full suite green under both kit profiles before this copy. **Blockers: none.**

## 3h. Unrecorded tags

`vendored.txt` minus `recorded.txt` (the skill's 3h walk from the store's horizon) is empty. No span bundle.

## 3i. Icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` -> line 62, directly under the provenance line. Kept as is (18 names). No provenance split. `LibKa0s forever: no.` kept on line 63 and honoured by the prune (the TOC does not list `LibKa0sForever.xml`).

## 3j. Whole-catalog tests

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'` finds `tests/test_mediasetup.lua:148` (reads `Media.ICONS` names only), the declared-set probes at `tests/test_mediasetup.lua:161-182` and `tests/test_settingsui.lua:338` (`info`, declared). Nothing to fix.
