# 01 — Current state: Ka0s Consumable Master (2026-12-08)

**Standard audited against:** Ka0s WoW Addon Standard **v2.127.0** (2026-12-07).
**Standard source:** the sibling checkout `../WowAddonStandards` at `969d90b85ff0d81d1f0e1d3cd3eb2d8ef96cd27f`.
All three sibling checks passed. `git status --porcelain` printed nothing, and `HEAD` equals
`git ls-remote origin refs/heads/master`. Every section file was read from that tree, so no network
copy was needed.

**Tree audited:** `HEAD` is `6bc3058b15980bb81e1b7531fe51cdb8cf17b114` ("CS-00: restamp the vendored
quirks catalog block(s) to standard v2.127.0"), on branch `feat/2026-12-08-collection-sweep`, with a
clean working tree. That is 255 commits after `862151a`, the tree the previous audit
(`docs/audits/2026-10-07/`, standard v2.76.1) measured.

**Repo kind:** Addon. The `dev-copilot-profile` detector says so, there is a root `.toc`, and
`standards/ADDONS.md:23` lists the addon with these values:

| Field | Value |
|---|---|
| Clients | `Retail · Forever` |
| Launcher menu entries | Enabled · Locked (the macro bar) |
| Skin picker preview | `unlock` |
| Sim mode checkbox | `none` |

The whole standard and the whole `AUDIT.md` playbook bind this repo.

**Deviation ID prefix:** `CM-`, reused from earlier runs. New IDs start at `CM-102`.

## Identity and TOC (toc-file, clients)

- **Interface line.** `## Interface: 120105, 16001` is a dual-client line (Retail 12.1.5, Forever 1.60.1) under toc-file-§3.
- **Version.** `## Version: 1.8.0`.
- **Title.** `Ka0s Consumable Master`.
- **IconTexture.** `media\logos\consumablemaster.logo.128.tga`. The TGA header bytes are
  `0 0 2 … 128 0 128 0 32 8`: type 2, 128×128, 32 bpp. That meets layout-§4.
- **SavedVariables.** `ConsumableMasterDB, ConsumableMasterPerfDB, ConsumableMasterProbeDB`. A third global is declared; see the register and `CM-103`.
- **Other fields.** `X-License: MIT`, `X-Standard`, and `X-Curse-Project-ID: 1522944` are present. OptionalDeps names EllesmereUI.
- **File listing.**
  - `libs\LibKa0s\LibKa0s.xml` is listed once, last in `# Libraries`.
  - Load-bearing positions are annotated in `# Core`. CoreSetup names SlashDump and SlashCommands, which closes `CM-98`.
  - The `# Defaults` seed files are marked conventional, which closes `CM-83`.
- **Per-client data.** `defaults/Categories.lua` filters its per-client rows through `KCM.Compat.ForClient` (`defaults/Categories.lua:296`).

## Repo root and documentation (documentation)

**Root docs.** The root holds `README.md`, `CLAUDE.md`, `DEPENDENCIES.md` and `LICENSE`. There is no root `CHANGELOG.md`.

**README.md**
- The H1 is `# Consumable Master`. The TOC Title and the launcher label (`core/LauncherSetup.lua:141`)
  both read `Ka0s Consumable Master`, so the label rule is met.
- Badges:
  - A dual-client WoW badge, `Midnight_12.1.5_and_Forever_1.60.1`.
  - A **bare** Standard badge, at line 6.
  - A Tests badge reading `1627/1627`. That matches `docs/test-cases.md:2008` (`| **Total** | **1627** |`) and today's run (1627 passed).
- The description opens with "Supports Retail and WoW Forever."
- None of these are present: a logo, a library inventory, a `Bundles [LibKa0s]` line.
- `## Reporting a bug` is present.
- `## Credits` credits Open Iconic and Phosphor, the icon sets the declaration ships.

**CLAUDE.md**
- Provenance line (`CLAUDE.md:61`): `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.124.1 (MIT).`
- Icon declaration on the next line (`CLAUDE.md:62`): `LibKa0s icons: chevron-down, chevron-up, clear, close, confirm, copy, eye, info, move, ph:question, reset, search, segment, settings, star, volume-high.`
- The declaration covers `close`, `copy` and `clear` (the console is wired) and `info`.

**`docs/` shape (documentation-§3)**

| Tier | State |
|---|---|
| Canonical trio | `ARCHITECTURE.md`, `testing.md`, `smoke-tests.md`: present |
| Verification and record | `test-cases.md`, `performance.md`, `automated-tests/README.md`, `automated-tests/RESULTS.md`, `perf-analysis/README.md`: present. Harness wired. |
| Tier 1 | `scope.md`, `module-map.md`, `schema.md`, `settings-panel.md`, `data-flow.md`, `common-tasks.md`: all present under the canonical names |
| Tier 2 present | `slash-dispatch.md`, `midnight-quirks.md`, `forever-quirks.md`, `debug.md`, `compat-layer.md`, `profiles.md` |
| Tier 2 marked *Not applicable* | `message-bus.md`: 5 messages, against a threshold of more than 10 |
| Tier 2 with no row at all | `known-limitations.md`, `taint.md`, `forever-probes.md` (`CM-107`) |
| Tier 3 | `macro-bar.md`, `macro-manager.md`, `seed-probe.md`, `validate-seeds.md` |

- **Quirks files.** Both are present, as the `Retail · Forever` client value requires. Each opens with its own client's vendored block, stamped v2.127.0. Both blocks diff empty against `client-quirks.md` and `forever-quirks.md` in the standard.
- **No stray filenames.** There is no non-canonical Tier 1/2 filename, no `file-index.md`, no `conventions.md`, and no retired `docs/complexity.md`.
- **Hub size.**
  - `docs/ARCHITECTURE.md` is 827 lines (`CM-106`).
  - Its `## Module Map` runs 131 lines (32–162) and has not spilled (`CM-105`).
  - `## Settings Schema` runs 61 lines, at the threshold.
  - Addon-specific sections: `## Skins` 208 lines, `## Tooltip placement` 64.
- **`## Documentation map`.** It has four tables: Required, Conditional, Verification and record, and Addon-specific. Every `.md` under `docs/` outside the frozen stores has one row, with no dangling rows.

## Architecture and library wiring (architecture, library-stack)

The addon is AceAddon-promoted (`core/ConsumableMaster.lua`). It consumes `LibKa0s` v1.124.1
through setup seams, each of which looks up `LibStub("LibKa0s-<M>-1.0", true)` and keeps a
degradation stub.

| Setup file | Module |
|---|---|
| `core/CoreSetup.lua:64` | Core |
| `core/DebugLogSetup.lua:59` | DebugLog |
| `core/MediaSetup.lua:61` | Media |
| `core/SkinSetup.lua:108` | Skin |
| `core/EnvSetup.lua:57` | Env |
| `core/ItemSetup.lua:53` | Item |
| `core/LauncherSetup.lua:98` | Launcher |
| `core/PerfSetup.lua:39` | Perf |
| `core/LifecycleSetup.lua:49` | Lifecycle |
| `core/Bus.lua:53` | Bus |
| `core/Compat.lua:34` | Compat |
| `settings/OptionsSetup.lua:164` | Options |
| `settings/Slash.lua:468` | Slash |
| `core/MacroDisplay.lua:187` | Tooltip |
| `settings/SchemaStub.lua` | Schema |

- **Stub parity.** `tests/test_surface_parity.lua` checks it for Core, DebugLog, Slash, Options, Compat, Bus and Schema. `tests/test_skin.lua:84` checks it for Skin.
- **No hand-rolled copies.** The addon has no console, widget maker, dispatcher or test framework of its own (anti-patterns #47).
- **Payload diff.** `diff -r` of the v1.124.1 tag's `LibKa0s/` against `libs/LibKa0s/` gives 1645 lines. Of those:
  - 1644 are `Only in <lib>/media/icons` lines for icons the declaration leaves out.
  - 1 is `Only in <lib>/media/sounds: callout`. No sounds line is declared, so that is none.
  - All 1645 are the declaration working as intended. That is compliant.
- **Test kit.** `diff -r testkit tests/_kit` is empty. Kit `VERSION = 68`.
- **Reused registries.** The re-vendor store `docs/revendor/` records 81 tags against 81 vendored, so `CM-91` stays closed.

## Settings and options (options-ui, skinning, settings)

- **Schema.** The schema is in `settings/`. Master controls come from `H.MasterControls`. The General page draws through `H.RenderTabbedSchema` (`settings/General.lua:547`).
- **Hand-built tab strips.** The Stat Priority, Category and Macro Bar pages draw their strips with `H.TabStrip` (`settings/StatPriority.lua:820`, `settings/Category.lua:1065`, `settings/MacroBar.lua:844`). This was declined in #41 and is recorded in open-evolutions:383.
- **Skin.** The skin owner is registered at file load (`core/SkinSetup.lua:785`).
- **Keybindings.** There is no `Bindings.xml`, so no Keybindings tab is owed.
- **Widget greps came back clean.** There are no `ScrollUp-Up` textures, no `LSM30_` widgets and no Keybinding widget in addon code. Vocabulary greps found no unit-suffix labels, no `Max` labels, no `alpha` labels, no `&` groups and no arrow glyphs.
- **Display characters.** The non-ASCII characters found in display strings are `—` and `→`. `—` is in the localization-§7 safe set. `→` appears only in a debug-console line (`core/ConsumableMaster.lua:602`, `KCM.Debug`), and the console face carries arrows (debug-logging-§2). Neither is filed.

## SavedVariables (savedvariables)

- **AceDB.** `ConsumableMasterDB` is the AceDB tree. Its defaults are declared once, in `defaults/Profile.lua`.
- **Migration runner.**
  - The runner is per-profile, in `core/Database.lua:281-318`, gated by a per-profile `p.schemaVersion` with a default of `0` (`defaults/Profile.lua:136`).
  - Its target is `D.CURRENT_SCHEMA = 7` (`core/Database.lua:40`), not `NS.SCHEMA_VERSION` (`CM-108`).
- **State named outside the helper.** The hub's *Other state written outside the helper* (`docs/ARCHITECTURE.md:202-222`) names four pieces of state: the macro fingerprint cache, the bar position, the perf ring and the probe store.
- **Not named.** `db.global.skinNotice`, written through `core/SkinSetup.lua:629`, is the library's skin-notice record and is not named there. It is left as an observation; see `CM-102`.

## Slash surface and the disabled state (slash-commands)

- **COMMANDS.** The table has 25 rows: help, config, skin, version, enable, disable, perf, debug,
  diagnostics, resync, rewritemacros, reset, resetall, list, get, set, profile, bar, lock, unlock,
  priority, stat, aio, dump, probe. `probe` is top-level (`settings/Slash.lua:318`).
- **`LIVE_VERBS`** (`settings/Slash.lua:368`) widens the library's reserved list with `dump` and `profile`.
- **Descriptor.** It passes `isEnabled`, `liveVerbs` and `debug`.
- **Library tag.** The vendored tag v1.124.1 is above the v1.42.0 adoption floor.
- **Stand-down.** It is the Lifecycle latch's `standDown` (`core/LifecycleSetup.lua:82-122`). It does these things:
  - hides the skin picker;
  - `Bus.StandDown()`;
  - clears the recompute flag;
  - hides the macro bar at the source;
  - `KCM:UnregisterAllEvents()`;
  - `SeedProbe.StandDown()`;
  - holds `PLAYER_REGEN_ENABLED` only when it is in combat.
- **One latch, two holds.** Perf and disable are two holds on one latch (`HOLD_DISABLED`, `core/LifecycleSetup.lua:184`). There is no parallel teardown.
- **Survivors.** Four one-shot `C_Timer.After` sites can fire after a stand-down (`CM-102`).
- **Conformance suite.** `tests/test_disabled.lua` (705 lines) is present and in the gate. Steps 2, 3, 8, 9 and 10 are complete. Steps 1, 4, 6 and 7 are partial (`CM-104`, `CM-102.1`).

## Events, frames, taint, layering, tooltips

- **Hooks.** There is no Blizzard `hooksecurefunc`. `modules/MacroBarFlyout.lua:143` is a `HookScript` on the addon's own button.
- **Blizzard handler calls (events-frames-taint-§10).** The only one is `StaticPopup_Show`, the addon's own popups, which is the sanctioned confirmation API.
- **Chat as the player.** None, so events-frames-taint-§11 does not apply.
- **Frame layering.** There are no literal stratas or absolute levels. Relative levels go through `LAYERS` (`core/Constants.lua:62`).
- **HUD tooltips.** They go through LibKa0s-Tooltip. The `ANCHOR_RIGHT` sites are canvas-only and pinned by `tests/test_macrobar_tooltips.lua`.
- **Close button.** `MakeCloseButton` appears only in its wrapper (`core/CoreSetup.lua:208`).

## Debug, diagnostics and reports (debug-logging)

- **Console and diagnostics.** The console is wired. `/cm diagnostics` and `/cm debug diagnostics` both route to the library.
- **Reports.** Reports go through `KCM.DebugLog.Report`, which forwards to `D:Report`. The stub covers `Report` and `Serialize` (`core/DebugLogSetup.lua:131,144`).
- **Host change gate.** `KCM.DebugQuiet` (`core/ConsumableMaster.lua:142`) is still present (`CM-101`).

## Localization (localization)

The addon is English-only. This is a ratified deviation (register row `localization-§4`, decided
2026-08-05 and widened 2026-11-27). `locales/enUS.lua` is a shell.

## Tooling and gates (lint, testing, automated-tests, line-endings, packaging)

- **luacheck.** `0 warnings / 0 errors in 168 files`, exit 0.
- **Tests, Retail profile.** `lua tests/run.lua` gives 1627 passed, 0 failed, 1 skipped, 1628 total, exit 0.
- **Tests, Forever profile.** `KA0S_KIT_CLIENT=forever` gives the same, exit 0.
- **Complexity.** The sighted suite passes: 0 warnings, 37721 NLOC across 4471 functions, average CCN 2.5, max 15.
  - The record's newest bundle is `20261104-042111` at `4c3280a`, 126 commits behind (`CM-95`).
- **Layout cap.** Of the 168 authored `.lua` files, none is over the 1500-line cap. Seven are in the 1000–1500 band.
- **Line endings.**
  - `.gitattributes` is byte-identical to line-endings-§5's client body.
  - The pin is `* text=auto eol=crlf`.
  - The `*.sh` and `*.py` carve-outs are present.
  - 20 `binary` lines.
  - Zero tracked files disagree with the pin.
- **Packaging.** `.pkgmeta` ignores `CLAUDE.md`, `DEPENDENCIES.md` and `tools/`.

## Register and issue store (read first)

**`## Documented deviations`** (`docs/ARCHITECTURE.md:758`) has four rows:

| Rule | Subject | Decided |
|---|---|---|
| `localization-§4` | English-only | 2026-08-05; widened 2026-11-27 |
| `compat` | `GetItemCount` read directly | 2026-08-05; narrowed 2026-09-24 |
| `toc-file-§2`, `savedvariables-§4` | `ConsumableMasterProbeDB` | 2026-11-08 |
| `options-ui-§1` | library-absent enable/disable | 2026-09-24 |

There are also two retired notes. Every evidence id resolves, which closes `CM-99`.

**Issue store** (`gh issue list --state all`):

- **Open:** #50, #15, #13, #12, #11, #9, #8, #7, #4, #3.
- **`state:will-not-do`:** #41, #31, #30, #28, #26, the superseded #20–#25, #19, #18, #17, #14.
- **Formats.** There is no `docs/pending/LEDGER.md` and no `[status]` title prefix.
