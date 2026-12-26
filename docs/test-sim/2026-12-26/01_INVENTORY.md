# Test and sim mode re-look 2026-12-26 — 01 Inventory (Ka0s Consumable Master)

Phase 1 of `/dev-copilot:wow-test-sim-mode-data` (dev-copilot 2.37.0). It is read-only on addon code
and was run on branch `feat/2026-12-26-release` at `70cf5d5`, with the release's uncommitted quirks
restamps and the untracked `docs/pre-release-checklist/2026-12-26/` left as they were.

**Why now.** The owner asked on 2026-12-26 to "regenerate test/sim mode data for all addons in the
roster", ahead of a release of every addon. The last deep re-look was `docs/test-sim/2026-12-16/`
(TS2, landed and released in `2.1.0-release`). This bundle re-reads what landed since that tag over
`core/ modules/ settings/ locales/` and the TOC, and what the earlier bundles left open.

**The shape of this addon's preview, unchanged.** Consumable Master has no test-mode data set and no
simulator (`CLAUDE.md`, the ships-no-simulator line). Its one positionable display is the optional
macro bar, and its test mode is the **unlocked live bar** (preview-mode's test-mode *Exception*:
*Lock frame* is the switch, no `test` verb, no Test mode row; `settings/General.lua:206-210`,
`docs/macro-bar.md:379`). The 2026-12-09 bundle declined a placeholder bar: a placeholder on a secure
button would show one thing and use another. The skin picker's sample is `core/SkinSetup.lua:534`
(`PREVIEW`), unchanged since the tag.

| Commit(s) | What the player meets | Reaches the preview? |
|---|---|---|
| `42054fd` (IR-R) | Every game icon cropped 0.08 through the library; the bar's *Icon zoom (%)* floors at 8 (`modules/MacroBarButton.lua:557-559`) | **Yes**: the unlocked bar draws the player's own buttons through the floored crop |
| `81b5f01`, `9673d74`, `ea60f3f` (IR-R #161, FU-CM-LISTS) | The Stat Priority, Macros and Buttons lists on the library's pooled `ReorderPool` | No: settings-panel lists, not a display |
| `e47e1b2` (IR-R #154) | `/cm diagnostics` stepped | No |
| (perf run, `core/ConsumableMaster.lua:846`, `:939`) | The world-entry work and the bar's `Update` run a frame after `PLAYER_ENTERING_WORLD`; the fight's held work a frame after regen | The unlocked bar appears one frame later at login; nothing it draws changes |
| WT-CM (`core/Constants.lua`, `KCM.BRAND_SHORT`) | Window titles read "Consumable Master" | No: no window draws sample data |
| `6d3d0d9`, `a185a8c`, `163ec27`, `e5bd7c7`, `c299666`, `482e2a3`, `a594600` | Re-vendors to LibKa0s v1.138.0 through v1.142.0 | No preview surface of the library's moved (no Sim, no strip in use) |
| `d69f41a` to `70cf5d5` | Docs, README, standard references | No |

`modules/MacroBar.lua` (the visibility applier and the lock route the 2026-12-16 TS-1 fixed) is
unchanged since the tag.

## Sources

- **Standard:** v2.142.0 (2026-12-26), from the sibling `../WowAddonStandards` checkout (clean, HEAD
  `10ff37b` equal to `git ls-remote origin master`), sections found through `standards/STANDARDS.md`'s
  Sections list. `preview-mode` read whole; neighbors as the rows need: `options-ui` (§15),
  `launcher`, `skinning`, `standalone-windows` (*Fading in and out*), `clients`, `client-quirks`,
  `forever-quirks`, `savedvariables`, `testing` (§12), `automated-tests` (§5), `anti-patterns` (#80,
  #97, #134).
- **Library:** LibKa0s v1.142.0. No Sim document applies: the addon ships no simulator, so the host
  contract binds nothing here.
- **Clients:** `retail+forever` (`scripts/roster_clients.py ConsumableMaster`).
- **Documented deviations:** the edits to `docs/ARCHITECTURE.md` since the tag add the `ReorderPool`
  site table; no deviation row touches the preview.
- **Earlier answers:** `docs/automated-tests/20261217-222709/ANALYSIS.md` (2.1.0) answers *Refreshed*,
  citing the TS2 commits. The 2026-12-16 bundle carried the 2026-12-09 **TS-2** as Deferred.

## 1.1 What the changes draw

- **The icon floor on the bar.** A stored *Icon zoom (%)* of 0 to 7 now draws at 8, and the slider's
  lowest value is 8; 8 to 40 stand (`modules/MacroBarButton.lua:557-559`, `KCM.CropIcon`,
  `KCM.IconFloor`). States: the floor, a value above it, the 40 ceiling; the bar and its flyout.
- **A frame later at login.** The bar is built or re-shown a frame after `PLAYER_ENTERING_WORLD`
  (`core/ConsumableMaster.lua:846`), cancelled by a stand-down (`KCM.After`). An unlocked bar left
  unlocked at logout shows one frame later; nothing about what it draws changes.

**Event-driven, in the player's words:** none new on the bar. The two above are a look and a timing.

## 1.2 The inventory

- **A. Test mode:** the unlock (*Lock frame*, `MB.SetLocked`, `modules/MacroBar.lua:760`;
  `MB.ApplyLock`, `:737`; the visibility applier, `:513`, with the 2026-12-16 out-of-combat pre-apply
  through `showBar`/`hideBar`, `:169-173`). No data set.
- **B. The unlock preview:** the live bar shown out of combat whatever General and the bar's own
  visibility say (preview-mode, *Placement outranks a visibility rule out of combat*), with its drag
  handle. Unchanged since the 2026-12-16 inventory.
- **C. The simulator:** none.
- **D. One-shot previews:** the skin picker's `PREVIEW` sample (`core/SkinSetup.lua:534`, `:562`),
  unchanged.
- **E. Sample people:** none drawn; `tests/test_sample_names.lua` holds the tree to no `Sample…`/`Mock…`
  person literal outside `tests/`.
- **F. Suites:** `tests/test_fade.lua` (11 cases, the unlock's two at `:247` and `:277`);
  `tests/test_macrobar_chrome.lua:129`, `:147` (the zoom floor, a stored value below 8 drawn at 8);
  `tests/test_icon_rule.lua:177`.
- **G. Smoke rows:** FADE-12 (the unlock under the fade, 2026-12-16); IRRCM-3 (the bar's icon zoom
  floors at 8, both the bar and the flyout): owner reported pass (2026-12-25).
- **H. Docs:** `docs/macro-bar.md:379` (the unlocked bar is the test mode), `:608` (the visibility
  driver and the unlock).

## 1.4 The client split

Both clients for the bar, the unlock and the zoom floor. The preview names no game content of its own
(it draws the player's own items and spells), so Currency is satisfied, not skipped.

## 1.5 Secret values and combat

Unchanged. The unlock is refused in combat through `MB.ApplyLock`'s regen park; the bar is secure and
the fader refuses it in combat. No new combat path.

## 1.7 The baseline

Run on 2026-12-26 at `70cf5d5`, output in the session scratchpad.

| Gate | Result |
|---|---|
| `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` | 0 warnings / 0 errors in 176 files |
| `~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` (Retail) | 1762 passed, 0 failed, 1 skipped (1763) |
| `KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` | 1762 passed, 0 failed, 1 skipped (1763) |

Green under both profiles.
