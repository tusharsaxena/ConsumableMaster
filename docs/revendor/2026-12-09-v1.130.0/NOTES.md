# Notes: gap-triage consumer items and the standards refresh (2026-12-09)

Written 2026-12-09 by the LG consumer pass of the 2026-12-09 addon polish (Ka0sAddonsCommonTasks
`docs/2026-12-09-ADDON_POLISH/GAPS.md`), on `feat/2026-12-09-addon-polish`, after standard v2.129.0
and LibKa0s v1.130.0. Nothing pushed, no GitHub write. This run's `docs/test-sim/2026-12-09/` and
`docs/settings-rework/2026-12-09/` bundles are complete (every ledger row `done`), so they are frozen
(documentation-§3 from v2.129.0). This pass records its outcomes here instead.

## Per-item outcome

This table covers every GAPS cluster whose consumer list or member rows name ConsumableMaster, plus
the *Late rows* table.

| Gap | Consumer note for this addon | Outcome |
|---|---|---|
| G-01 | No code change; close the row as resolved by v2.129.0 | Closed, nothing owed. options-ui-§4 now drops the sub-panel count and makes a LoadOnDemand `_Options` addon a MAY that needs measured load cost. Its absence is never a finding. This addon's five pages (General, Macros, Stat Priority, Macro Bar, Profiles) owe nothing. No doc here cited the old threshold. The member row (plan-data `gaps/ConsumableMaster.md`, row 3) is resolved by the release. |
| G-12 | Confirm ResolveVisibility's unlocked branch covers every case, that `tests/test_macrobar.lua:510` is re-pinned, and that `MB.ApplyLock` re-runs `applyVisibility` (TS-1) | Confirmed. TS-1 is in `4747f24`. `core/MacroBarModel.lua` `BM.ResolveVisibility` answers `[combat] hide; show` for Never while unlocked, and adds the out-of-combat half for Only in combat and for both opposed pairs. The truth table in `tests/test_macrobar.lua` checks all twelve unlocked pairs and the shipped default, plus two locked cases. The frame case checks that `MB.ApplyLock` re-runs `applyVisibility` (which parks it for regen in combat), and that a switched-off bar stays off. That matches preview-mode's new *Placement outranks a visibility rule out of combat*: out of combat only, never over *Enable*, and the stored value is untouched. This pass cites the rule in the resolver's comment, the test's comment and `docs/settings-panel.md`. |
| G-22 | Optional cleanup at re-vendor: hand-threaded Kit/secret members `Kit.expose` now carries | Done by the re-vendor: B4, `f201264`. |
| G-23 | Pick up kit 73 at the re-vendor; name both stores in the Documentation map's out-of-scope sentence | Done by the re-vendor. The kit came in at `32c665b`, and B5, `53c1e78`, names the stores (`docs/ARCHITECTURE.md:334`). There was no local skipDirs waiver to retire. |
| G-26 | Already compliant; re-cite the new bullet at the next standards re-vendor | Done. The page Defaults confirms through `KCM_RESET_MACROS_PAGE` (Yes / No, `timeout = 0`, `whileDead`, `hideOnEscape`). The popup and the tooltip both name the curated lists, and the tooltip names them first. Each tab's *Reset category…* is the separate confirmed per-instance act, and both the press and the accept refuse through `O.RefuseInCombat` (B1). This pass cites options-ui-§13's *A page Defaults that reaches player-curated data confirms first* in `settings/Category.lua` (the `resetMacrosPage` comment) and in `docs/settings-panel.md`. |
| G-28 | Not a nav-rail page; check during the settings rework if a rail is introduced | Nothing owed. The settings rework added no rail (no `O.NavRail` anywhere in `core/`, `modules/` or `settings/`), so the rail tooltip's opening sentence does not apply here. |
| G-29 | Pass `needs = "Enable flyout"` to the flyout shaded-band ColorPair and any other composed group under a host switch | Done by the re-vendor: B2, `9bd0ca3` (the flyout pairs and the label font block). |
| G-36 | Replace `buildEmptyIconBand` / `releaseEmptyIconBand` with `PageHeader{ layout = "Flow" }` | Done by the re-vendor: B3, `31e6f5c`. |
| G-37 | `resetMacrosPage` OnAccept calls `O.RefuseInCombat("defaults", "macros")`; check `settings/MacroBarSlots.lua:168` and `settings/General.lua:72-75` | Done by the re-vendor: B1, `60d8123` (three confirmations, plus the two presses). The two sites to check were ruled in `03_DECISIONS.md`. `MacroBarSlots` refuses a drag write, not a confirmation. `inCombatNotice` defers the Force resync and rewrite buttons rather than refusing a confirmation. Neither is anti-pattern #132. |
| G-02 (late row, joined) | Names AbsorbTracker only | Nothing owed. This addon consumes no Sim API (`Sim` ships in the payload unused, CLAUDE.md). The corrected Sim document arrived with the re-vendor. |
| G-48 (late row) | Names AbsorbTracker: preview-mode's simulator refusal under the unlock-is-preview exception | Nothing owed. The unlocked bar is this addon's test mode under the exception, but the addon ships no simulator, so the refusal has no session to govern. |

No side-findings row was needed.

## Standards refresh (`/dev-copilot:wow-revendor-standards`, this repo only)

- Standard resolved: **v2.129.0, 2026-12-09**, from the run branch
  (`https://raw.githubusercontent.com/tusharsaxena/WowAddonStandards/feat/2026-12-09-addon-polish`;
  v2.129.0 is not on `master` yet). Fetched: `STANDARDS.md` and the 32 section files its Sections
  list links.
- 3a, the three-place reference: the TOC `## X-Standard:` URL, the bare README badge and the
  `CLAUDE.md` *Standards compliance (read first)* block (stop-and-flag, plus the two-way
  classification) all match documentation-§6. No edit. None of the three carries a version, and none
  should. The two vendored quirks stamps below are where v2.129.0 is recorded.
- 3b sweep: `grep -rEn '§[0-9]+\.[0-9]' . --exclude-dir=.git --exclude-dir=libs --exclude-dir=_kit
  --exclude-dir=audits --exclude-dir=reviews --exclude-dir=automated-tests` gives 6 hits. All six
  are inside the frozen `docs/revendor/2026-09-23-v1.55.0/` bundle (`02_CANDIDATES.md:19`, `:20`,
  `:48`, `:54`; `03_DECISIONS.md:19`, `:21`). They cite the 2026-09-22 sweep's spec files, not the
  standard, and stay as they are. I range-checked every `filename-§N` outside the frozen stores
  (code, tests, config and docs, `docs/superpowers/` included) against the fetched heading counts.
  None was out of range or malformed. The only non-matching hits are the notation's own `filename-§N`
  placeholder (`CLAUDE.md:13`, and line 6 of each quirks file). No code or config hit.
- 3c: the root set is `README.md`, `CLAUDE.md`, `DEPENDENCIES.md` and `LICENSE`. Present in `docs/`:
  the canonical trio (`ARCHITECTURE.md`, `testing.md`, `smoke-tests.md`), the five
  verification-and-record docs (`test-cases.md`, `performance.md`, `perf-analysis/README.md`,
  `automated-tests/README.md`, `automated-tests/RESULTS.md`) and the six Tier 1 docs (`scope.md`,
  `module-map.md`, `schema.md`, `settings-panel.md`, `data-flow.md`, `common-tasks.md`). Nothing is
  missing. There is no `complexity.md`, `file-index.md` or `conventions.md`.
- 3d: Clients is `retail+forever` (from `roster_clients.py`), so the addon carries both
  `docs/midnight-quirks.md` and `docs/forever-quirks.md`. Both vendored blocks were already identical
  to v2.129.0's `client-quirks` and `forever-quirks` once line endings are ignored, so the refresh
  moves only their stamps, v2.127.0 -> v2.129.0. The own sections are untouched, nothing was pruned
  and no entry is misfiled.
- 3e: there is no `docs/agent-context.md`.
- 3f: the gate statements in `docs/testing.md` (*The green gate*) and `docs/automated-tests/README.md`
  (*What gates, and what only records*) already name the commit and release checkpoints. No edit. The
  `docs/automated-tests/RESULTS.md` lead-in is runner-generated (`tests/_kit/run-automated-tests.sh`),
  so this sweep did not touch it. A wording fix there would come from LibKa0s.
- 3g: `.gitattributes` matches line-endings-§5's client body (CRLF pin, the `*.sh` and `*.py`
  carve-outs, binaries marked). Worktree stragglers: 0, from the line-endings-§7 check command. No
  renormalization was run (`git add --renormalize .`, then the working-tree re-checkout, would be
  their own commit).
