# 03. Evidence: Ka0s Consumable Master (2026-12-30)

All commands ran from the repo root at `9c6a92a`. "Default scope" is
`git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)'`.

## CM-104: the disabled-state suite

`tests/test_disabled.lua:471`, "Disabled 6". The zeros are asserted after a dispatch that reaches nothing:

```lua
    for _, e in ipairs(events) do ran = ran + (mock.base.__fire(e) or 0) end
    ...
    t.eq(ran, 0, "no handler ran")
    t.eq(storedState(KCM), before, "no SavedVariables write originated from a game event")
    t.eq(printed(), "", "nothing was said to the player")
    t.eq(seen.shows, 0, "and nothing was shown")
```

The later loop fires each event with `__fireUnconditional` and asserts only `n >= 1`. Its comment says it
runs "After the three zeros above, because this half runs the handlers on purpose."

`tests/test_disabled.lua:812`, "Disabled 8": asserts the panel opener, the printer and `storedState` for
both clicks. The case holds no frame-show count.

The other steps are covered: 1, 1b, 2 (through `H.SetAndRefresh`), 3, 3b, 3c, 4, 4b, 5, 7 to 7i, 9 to 9c,
10 to 10d. Steps 3, 6 and 10 carry `-- red under:` comments.

### The addon's own behavior, measured separately

In a scratch copy outside the repo, the addon was disabled and every event in the enabled set was fired
unconditionally:

| Measure | Result |
|---|---|
| Events fired | 15, each reaching 1 handler |
| SavedVariables changed | none |
| Chat lines | 0 |
| Frame shows | 0 |
| Registrations left | 0 |
| Timers left | 0 |

The teardown is `standDown` at `core/LifecycleSetup.lua:92`. It calls `KCM.HideSkinPicker()` (`:96`),
`KCM.Bus.StandDown()` (`:99`), `KCM.CancelTimers()` (`:108`), `KCM:UnregisterAllEvents()` (`:123`) and
`KCM.SeedProbe.StandDown()` (`:130`). It keeps `PLAYER_REGEN_ENABLED` only in combat (`:138`). Perf and
disable are two holds on that one latch.

## CM-106: hub size

`wc -l docs/ARCHITECTURE.md` gives 484. The section starts: Module Map 32, Settings Schema 90,
External dependencies 252, Documentation map 358, Documented deviations 413.

## CM-110: the third SavedVariables global

- `ConsumableMaster.toc:15`: `## SavedVariables: ConsumableMasterDB, ConsumableMasterPerfDB, ConsumableMasterProbeDB`
- `ConsumableMaster.toc:12`: `# under db.global.probe (CM-8). Declared for ONE release so the one-time move in`
- `docs/ARCHITECTURE.md:425`, the row's trigger: "The release after the one that ships the move: drop the
  TOC entry, the `.luacheckrc` global, `SP.MigrateLegacy` and its cases in `tests/test_seedprobe.lua`, and
  this row"
- `core/SeedProbeStore.lua:121`: `function SP.MigrateLegacy()`, called at `:146`
- `.luacheckrc:50`: `"ConsumableMasterProbeDB",`

`git merge-base --is-ancestor d24b747 2.0.0-release` succeeds, so the move shipped in 2.0.0. Over every tag
(`git tag`), counting TOCs that declare the global:

| Tag | Tag commit date | Declares `ConsumableMasterProbeDB` |
|---|---|---|
| 1.0.0 to 1.8.0 (13 tags) | - | no |
| 2.0.0-release | 2026-12-13 | yes |
| 2.1.0-release | 2026-12-17 | yes |
| 2.2.0-release | 2026-12-26 | yes |

No release before 2.0.0 declared the global or shipped the probe. No released build ever wrote it; only a
development checkout from before 2026-12-08 did.

## CM-111: watch list past its shelf life

Dispositions from `docs/automated-tests/RESULTS.md:188-193`, and the release run's own
`docs/automated-tests/20261226-134234/ANALYSIS.md`, *Actions* 1 and 2:

| File | Lines | Accepted release runs |
|---|---|---|
| `settings/Category.lua` | 1340 | 3, and past the 1300 re-check |
| `tests/test_disabled.lua` | 1028 | 3 |
| `tests/test_macrobar_chrome.lua` | 1194 | 3 |
| `tests/test_slash.lua` | 1071 | 3 |
| `tests/test_settingsui.lua` | 1152 | 4 |
| `tests/wow_mock.lua` | 1055 | 4 |

*Actions* 1 reads: "`settings/Category.lua` is at 1340, past its 1300 re-check, at its third accepted
release run. Peel the reset popup block (the named seam) or record a tracked deviation ID". The popups are
at `settings/Category.lua:344` (`KCM_RESET_CATEGORY`) and `:439` (`KCM_RESET_MACROS_PAGE`).

`core/ConsumableMaster.lua` (1193) and `core/SlashCommands.lua` (1106) are on notice, not accepted.
Default scope, `wc -l`: 0 files over 1500.

## CM-112: the flyout arrow

- `modules/MacroBarFlyout.lua:48`: `local ARROW_TEXTURE = [[Interface\ChatFrame\ChatFrameExpandArrow]]`
- `modules/MacroBarFlyout.lua:327`: `indicator.arrow:SetTexture(ARROW_TEXTURE)`
- `libs/LibKa0s/Media.lua:113`: `"chevron-left", "chevron-right", "chevron-up", "chevron-down",`
- `CLAUDE.md:62` declares `chevron-down, chevron-up`, so two of the four already ship.
- `tests/test_macrobar_layout.lua:323`: "Source texture rests pointing RIGHT, hence RIGHT is the
  unrotated case."

The register holds no row for it. The skin tint is already applied (`:520`).

## CM-113: the frozen-store list

`docs/ARCHITECTURE.md:361` names nine stores: `docs/audits/`, `docs/reviews/`, `docs/automated-tests/`,
`docs/superpowers/`, `docs/perf-analysis/`, `docs/revendor/`, `docs/seed-research/`, `docs/test-sim/`,
`docs/settings-rework/`. `grep -c pre-release-checklist docs/ARCHITECTURE.md` gives 0.
`git ls-files docs/pre-release-checklist` gives 5 files, all under `2026-12-26/`.

## CM-95: record age

The newest bundle, `20261226-134234`, measured `c0be73b`. `git rev-list --count c0be73b..HEAD` gives 21.

## Mechanical checks

| Check | Command | Result |
|---|---|---|
| Tests, Retail | `ka0s-bounded lua5.1 tests/run.lua` | 1767 passed, 0 failed, 1 skipped, exit 0 |
| Tests, Forever | the same with `KA0S_KIT_CLIENT=forever` | the same, exit 0 |
| Lint | `ka0s-bounded luacheck .` | 0 warnings / 0 errors in 176 files |
| Complexity | `ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | pass; 0 warnings, 41880 NLOC, 5030 functions, average CCN 2.5, max 15 |
| Offline perf | `ka0s-bounded lua5.1 tests/perf.lua` | 54 budget checks, 0 over |
| Ship payload | `diff -r` of the v1.150.0 tag's `LibKa0s/` | only the undeclared icons, the Forever files (`LibKa0s forever: no.`) and `media/sounds/callout` |
| Test kit | `diff -r` of the tag's `testkit/` against `tests/_kit/` | empty |
| Line endings | the playbook's byte check over `git ls-files -z`, no exclusions | 0 strays |
| Re-vendor record | vendored tags against `docs/revendor/` | 103 vendored, 0 unrecorded |
| Retired global notation | 282 live tracked files | 0 |
| Bare `§N` | 209 live authored files; frozen stores, `libs/`, `tests/_kit/` and the two quirks files excluded | 0 |
| Links | relative links and anchors in live `.md` files | 0 dead |
| Quirks blocks | both vendored blocks against their source | 0 lines differ |

The provenance line and the icons line sit together in root `CLAUDE.md`. `README.md` has no `Bundles`
line, its three linked badges resolve, and its H1 is `# Consumable Master (Retail and Forever)`.

**Not run:** the seed validator's `pytest` suite, and the `--jobs auto` form of the test run. No in-game
check was made.
