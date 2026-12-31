# CLAUDE.md — Ka0s Consumable Master

**Ka0s Consumable Master** — an auto-managed consumable-macro addon for WoW: Midnight and WoW Forever from one codebase (Interface 120107, 16001, Ace3, Lua 5.1, English only).

## Standards compliance (read first)

This addon is built to the **[Ka0s WoW Addon Standard](https://github.com/tusharsaxena/WowAddonStandards)** (declared as `X-Standard` in `ConsumableMaster.toc`). All development here — features, refactors, doc changes — MUST conform to it. That repo is the source of truth for structure, naming, packaging, TOC layout, namespace/bus/compat patterns, and conventions. Frozen compliance audits live under `docs/audits/<date>/` (past code reviews under `docs/reviews/<date>/`).

**Deviation rule (MUST).** If a change you are about to make would deviate from the standard — or you notice existing code that already deviates — **stop and flag it to the user**. Do not silently deviate and do not silently "fix" to match. Let the user decide whether it should be:
1. an **accepted deviation** — this addon intentionally differs; record it as a row in
   [docs/ARCHITECTURE.md](./docs/ARCHITECTURE.md) → `## Documented deviations`, shaped
   `| Rule | What differs | Why | Decided | Re-check trigger |`, where Rule is the
   `filename-§N` reference. That register is the single home: the reasoning may live in the
   issue-audit GitHub issue or an audit bundle and the row cites it, but a deviation not in
   the register is not ratified; or
2. a **change to the standard itself** — the standard's definition should evolve; the update belongs
   upstream in the [WowAddonStandards](https://github.com/tusharsaxena/WowAddonStandards) repo, after
   which this addon conforms to the new rule.

This applies to both new work and anything you discover in passing. When in doubt, treat standard
conformance as a hard requirement and ask.

## The `docs/` set — there is no `agent-context.md`

The canonical `docs/` set is the **trio** — **`ARCHITECTURE.md`** (what this addon is),
**`testing.md`** (how to verify) and **`smoke-tests.md`** (in-game checks) — plus the five
verification-and-record docs `test-cases.md`, `performance.md`, `perf-analysis/README.md`,
`automated-tests/README.md` and `automated-tests/RESULTS.md`, plus the topic-detail docs in three
tiers: Tier 1's six (`scope.md`, `module-map.md`, `schema.md`, `settings-panel.md`,
`data-flow.md`, `common-tasks.md`) always present, whichever Tier 2 triggers have fired, and any
Tier 3 docs this addon ships (`documentation-§3`). `ARCHITECTURE.md` is the hub of that set, not
the whole of it.

**`docs/agent-context.md` does not exist in this repo and MUST NOT be created.** The standard
deleted it in **v2.17.0**; shipping it is **anti-pattern #49**. It held `NEW_ADDON_CONTEXT.md` —
the scaffolding pack — which is fetched at runtime and never stored: a copy in the repo describes
the addon on the day it was born, forever, and because it loads as *working context* a stale copy
does not go quiet, it gets **followed** (documentation-§3). This root `CLAUDE.md` is the repo's
only agent brief.

Older audit bundles, review bundles and plans under `docs/` predate v2.17.0 and still
name the file, and some describe a four-file or a pre-v2.3.0 `agent-context.md`-based set. Those
are **frozen history** — never treat them as a live requirement, and never "restore" the file.

## Hard rules

- **Never auto-stage, auto-commit, or auto-push.** Editing files on disk is fine; touching the git
  index is not — that includes `git add <file>`, `-A`, `-p`, `--renormalize`, and `git stash`.
  Offering to stage or commit at the end of a turn is fine; doing it yourself is not. **Exception:**
  invoking a commit-purpose slash command (e.g. `/dev-copilot:commit`) *is* the instruction — a `y`
  through its confirmation flow authorizes `git add` + `git commit` on the files it named. Pushing
  still needs a separate ask.
- **Never bump the version without an explicit instruction.** Not `KCM.VERSION`
  (`core/Namespace.lua`), not `## Version:` in the TOC, not the README badge or inline
  version, and no changelog entry. Releases are the user's call.
- **Don't create docs or planning files unless asked.** Be terse, cite `file_path:line_number`, and
  comment only where the *why* is non-obvious.

## Vendored payload — the LibKa0s provenance line

Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.152.0 (MIT).
LibKa0s icons: chevron-down, chevron-right, chevron-up, clear, close, confirm, copy, expand, eye, info, minimise, move, ph:question, reset, search, segment, settings, star, volume-high.
LibKa0s forever: no.

Those lines are the answer to "which LibKa0s does this build carry, which of its icons, and does it ship the WoW Forever data?",
and they are a **gate input, not a comment**: `tests/test_vendor_sync.lua` greps them out of this file
and compares both vendored payloads — `libs/LibKa0s/` and `tests/_kit/` — against that tag in the
sibling `../LibKa0s` checkout, with `media/icons/` held to exactly the declared marks. So they move in
the **same commit** as the bytes they describe; a line and a payload that disagree is exactly the drift
the gate exists to catch. The declaration names every mark this addon draws (`KCM.Icon`, and the settings marks' `confirm`, `close` and `star`, `KCM.SkinPanelMark`) and every
mark the library draws on its behalf (the debug console's `close`, `copy`, `clear`; the perf panel's
and copy window's `close`; the id list's `info`; the skin picker's `eye`, the unlock preview's toggle (R6-PV); the icon browser's `search` glyph and `close`, opened from the Macros page's Empty macro icon chooser (IC-CM; FileDataID only, so no glyph catalog); and everything v1.85.0's library-drawn marks owe every consumer, `chevron-down`, `chevron-up`, `confirm`, `move`, `reset`, `volume-high`). They live here rather than in `README.md`
because it answers a maintainer's question on a page written for players — the kit stopped reading
`README.md` at revision 9 (LibKa0s v1.8.1), and there is no fallback.

LibKa0s supplies the chat printer, the debug console, the slash dispatcher, schema CLI, profile verb and sub-command vocabulary, the
settings-panel shell, its row widgets and the schema composers behind the Master controls tab and the font / border / color blocks, the reorder drag behind the priority rows, a composite's two combat sections and the stat-priority list, the shipped art and font, the TOC-manifest reader behind
`KCM.Meta` / `KCM.Version`, the tooltip placement behind the macro bar's tooltips (Tooltip minor 2's `PlaceOr`, `FollowGrowth` and `HideFor` since v1.124.0, RV124A-CM), the macro bar's drag strip and where it sits (DragHandle's place spec since v1.124.0, PS-CM), the icon chooser behind the Macros page's Empty macro icon row (IC-CM), the item-link primitive behind the Add-by-ID box, and the perf-capture
harness, the minimap button and broker plugin behind `core/LauncherSetup.lua`, and the **latch** the
disabled state and the perf harness's suspended arm are two named holds on, plus the spec and spell
ladders and the secret guard behind `KCM.Compat`, the stand-down record behind the bus, the settings
write seam every schema row is written through, and the skins every surface wears (the skin owner, the Skin tab
and the first-run picker behind `core/SkinSetup.lua`), and the fade behind the macro bar's show and hide and the
General page's Window tab (WidgetsFade and `O.FadeRows` since v1.134.0, FF-2: `core/ConsumableMaster.lua` registers
the config, `modules/MacroBar.lua` routes the bar, and the library's own windows fade by it), and the stepped first build behind a long Macros tab's list (the pooled list's `step` option, asked for by `settings/Category.lua` since FU-CM-LISTS; `core/LifecycleSetup.lua` cancels it at the stand-down). **Eighteen**
of its majors are consumed — `Widgets` joined them when the priority rows took the library's drag handle
(`settings/Category.lua`, `settings/StatPriority.lua`), `Launcher` joined at v1.39.0 with the
launcher adoption, `Lifecycle` at v1.41.0 with the stand-down
([ARCHITECTURE.md](./docs/ARCHITECTURE.md#the-disabled-state-is-total)), and `Compat` and `Bus` at
v1.55.0, and `Schema` at v1.56.0 with the write seam
([#39](https://github.com/tusharsaxena/ConsumableMaster/issues/39)), and `Skin` at v1.80.0 with the skinning rollout
([skins.md](./docs/skins.md)), and `Tooltip` at the v1.105.0 adoption with the macro bar's tooltip placement (AD-92-CM, LibKa0s#92; `core/MacroDisplay.lua`, `modules/MacroBar.lua`), and `Role` with the WoW Forever talent-tree stat priority (CM-51, issue #51; `Groups()`, `core/SpecHelper.lua`), and `Stepper` with the 2026-12-19 perf run's stepped Macros list (`settings/Category.lua`, through `ReorderPool`'s stepped first build since FU-CM-LISTS, and the Options idle slot; [performance.md](./docs/performance.md)); `IconBrowser` is reached only through `Options`' icon chooser, the Macros page's Empty macro icon row (IC-CM, v1.124.0), and never called directly; `Pool`, `Glow`, `Sim`, `Toast`, `Charts`, `Callout`, `WaypointArrow`, `TooltipBlock`, `Verdict`, `Feed` and `Export` ship in the payload unused, and `ForeverDB` and `Recipes` do not ship at all: `LibKa0s forever: no.` prunes `LibKa0sForever.xml` and the nine files it lists (`library-stack-§7`, *The Forever data opt-in*). It is vendored whole-folder,
except `media/icons/`, which ships only the declared marks (`tools/prune-icons.lua`; `library-stack-§7`),
and never patched in place — a fix goes upstream and re-vendors ([docs/testing.md](./docs/testing.md#verifying-the-vendored-libka0s-copies)).

## Read the docs

- **[docs/ARCHITECTURE.md](./docs/ARCHITECTURE.md)** — what this addon is: layout, load order,
  namespace pattern, message bus, LibKa0s adoption, and the invariants worth not breaking.
- **[docs/testing.md](./docs/testing.md)** — how to verify: the headless gate, the vendored-LibKa0s
  copy diff, the toolchain, TDD policy, and badge sync.
- **[DEPENDENCIES.md](./DEPENDENCIES.md)** — what to install to build, run, test or release this
  addon, with WSL2/Ubuntu commands and a verification command per tool (`documentation-§7`).
- Topic detail in `docs/` — **Tier 1 is always present**: `scope.md`, `module-map.md`, `schema.md`, `settings-panel.md`, `data-flow.md`, `common-tasks.md`. Conditional and addon-specific docs vary; `docs/ARCHITECTURE.md` → `## Documentation map` lists every page under `docs/` and says which conditional ones do not apply here (`documentation-§3`).
- User-facing reference: [README.md](./README.md).

## Gate

```
lua5.1 tests/run.lua    # headless test harness
KA0S_KIT_CLIENT=forever lua5.1 tests/run.lua    # the same suite under the kit's forever profile (clients-§6)
lua5.1 tests/run.lua --jobs auto    # the same suite sharded across workers; every suite stands on its own
KA0S_KIT_CLIENT=forever lua5.1 tests/run.lua --jobs auto    # sharded, as WoW Forever
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .  # lint; luacheck loads no kit, so it runs bounded (testing-§15)
python3 -m pytest -q tools/seeds    # the seed contract's own tests, as docs/validate-seeds.md -> ## Gate writes them (no network)
```

All six must be green before committing: the addon serves Retail and WoW Forever, so the suite
gates under both kit profiles, plain and sharded ([docs/testing.md](./docs/testing.md#suite-order-and---jobs)). Neither gate can see the vendored library, so after any re-vendor of `libs/LibKa0s/` also run the copy diff in [docs/testing.md](./docs/testing.md#verifying-the-vendored-libka0s-copies). Manual in-game validation: [docs/smoke-tests.md](./docs/smoke-tests.md).

**At release, not at commit.** Produce a full automated-test bundle (its complexity suite is
`~/.claude/dev-copilot/bin/ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity`, the sighted lizard run with function-count parity; a crashed or bounded lizard run is complexity fail, never a pass (`crashedFiles`))
and review its diff before the tag — in the same
change that bumps the version. Between commits it is a **report, not a gate**: never fail a run or
block a commit on it, never tune the invocation, never hand-edit the output. **At the tag it gates** —
`/dev-copilot:bump-version` refuses the bump unless the release run's `manifest.json` shows all four
suites at `pass` and zero functions above CCN 15, where a `skip` is not evaluated rather than a pass.
Rules: `performance-§10`, `automated-tests-§3`; how-to:
[docs/testing.md](./docs/testing.md#automated-test-records--the-consolidated-run).

**Static badges (Hard rule).** The README `[WoW]` and `[Tests]` badges are static and go stale silently — update each in the same change that moves its source. `[Tests]` ↔ `docs/test-cases.md`: when the suite changes (a case added/removed/renamed, or the pass count moves — i.e. whenever a failing test is resolved), regenerate (`lua5.1 tests/run.lua --list > docs/test-cases.md`) and bump the `Tests-<X>/<Y>_passing` count. `[WoW]` ↔ TOC `## Interface:`: both MUST show the same number and move together on every patch bump. Never defer to a follow-up. Details: [docs/testing.md](./docs/testing.md#test-case-inventory--badge).
