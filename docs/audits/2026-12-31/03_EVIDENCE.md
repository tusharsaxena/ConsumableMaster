# 03. Evidence: Ka0s Consumable Master (2026-12-31)

All commands ran from the repo root at `d9ba63d`. "Default scope" is
`git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)'`.

## CM-114: perf ceilings raised for settings, with no register row

The rule, `options-ui-§29`: "a setting that needs a wider ceiling is a `## Documented deviations` row, never a
quiet edit of the ceiling."

`git diff 9c6a92a..HEAD -- tests/perf.lua`, the lines the settings work moved:

| Ceiling (bytes unless said) | Retail | Forever | Measured now (Retail) |
|---|---|---|---|
| `macroBarPageTabButtonappearance` | 129200 -> 170000; widgets 45 -> 59 | 128600 -> 170000; widgets 45 -> 59 | 166213; 58 widgets |
| `macroBarPageTabText` | 127000 -> 131100 | 128500 -> 131100 | 128453 |
| `macroBarPageTabFlyout` | 146900 -> 152600 | 146900 -> 152600 | 149533 |
| `reportList` | 72800 -> 75300; chat lines 113 -> 118 | 71200 -> 73700; 111 -> 116 | - |
| `reportDumpEvents` | 15900 -> 17100 | 18300 -> 19200 | - |

- `tests/perf.lua:251`: `macroBarPageTabButtonappearance = { bytes = 170000, api = 6, rows = 0, frames = 0, widgets = 59 },`
- `tests/perf.lua:201`: "Re-pinned 2026-12-31 for the 2026-12-30 settings review". The comment gives the reason
  for each and says "No time budget moved."
- The commits: `8523c35` (SET-D1), `51c5711` (SET-D2), `ecca7e5` (SET-D8), `b2137f5` (SET-D9).
- The register, `docs/ARCHITECTURE.md:424` to `:426`, holds `localization-§4`, `compat` and `options-ui-§1` only.
- `grep -n '170000' docs/performance.md` finds nothing. That file does explain the other re-pin of the same
  day, "Re-pinned for the 2026-12-30 seed validation".
- The owner approved the wording changes with "yes, as recommended", and that recommendation said "The perf
  ceiling for this tab may need a small, explained raise" (`docs/pre-release-checklist/attempt.json:221`, `:237`).
  So the raise was approved for *Text* and *Flyout*; only the register row is missing.

Not counted here: the re-pins for the grown seed lists (`e0eae27`) and for `/cm diagnostics` (`ad2ebe9`). They
follow from data and a report, not from a setting, so `options-ui-§29` does not bind them.

## CM-106: hub size

`wc -l docs/ARCHITECTURE.md` gives 490.

## CM-95: record age

The newest bundle, `docs/automated-tests/20261226-134234/`, measured `c0be73b`.
`git rev-list --count c0be73b..HEAD` gives 56.

## The disabled state, measured separately

In a scratch copy outside the repo, on the Retail profile, with a probe suite written for this run:

| Measure | Result |
|---|---|
| Registrations while enabled | 22, 16 of them game events; 2 frames shown |
| After `enabled = false` | 0 registrations, 0 timers or `OnUpdate`, 0 frames shown |
| Each of the 16 events fired unconditionally at its target | all 16 reached a handler; no SavedVariables change, 0 chat lines, 0 frame shows |
| Reserved verbs, the bare `/cm`, `get`, `list` while disabled | none refused, no stored state changed |
| `resync`, `bar`, `lock`, `unlock`, `probe` while disabled | one refusal line each, naming `/cm enable` |
| A slider or color drag in flight when the addon stands down | all 38 such rows had a save timer armed; after the stand-down 0 timers, 0 registrations, 0 frames. The same under the `perf` hold. |

The last row was a new risk: since `ad2ebe9` a canceled drag timer runs its own save
(`settings/OptionsSetup.lua:237`: `scheduleTimer = function(fn, delay) return KCM.After(delay, fn, fn) end,`), and
`NS.CancelTimers` (`core/Namespace.lua:57`) runs such hooks after its walk. A save that armed another timer would
have survived. None does. The save is the player's own change finishing, not a write from a game event.

The teardown is `standDown` at `core/LifecycleSetup.lua:92`: `KCM.HideSkinPicker()` (`:96`),
`KCM.Bus.StandDown()` (`:99`), `KCM.CancelTimers()` (`:108`), `KCM:UnregisterAllEvents()` (`:123`),
`KCM.AuraFilterDown()` (`:127`), `KCM.SeedProbe.StandDown()` (`:130`). `PLAYER_REGEN_ENABLED` is kept only in
combat (`:138`).

## The conformance suite against the ten steps

`tests/test_disabled.lua`: step 1 `:234` and `:263`; 2 through the write seam; 3 `:299`, `:317`, `:340`; 4 `:366`,
`:400`; 5 `:455`; 6 `:480` with the falsification half at `:537`; 7 `:596` to `:801`; 8 `:830`; 9 `:875` to `:915`;
10 `:950` to `:994`. Step 6 asserts `n >= 1` and then its zeros per event (`:525` on).

## Mechanical checks

| Check | Command | Result |
|---|---|---|
| Tests, Retail | `ka0s-bounded lua5.1 tests/run.lua --jobs 4` | 1802 passed, 0 failed, 1 skipped, exit 0 |
| Tests, Forever | the same with `KA0S_KIT_CLIENT=forever` | the same, exit 0 |
| Lint | `ka0s-bounded luacheck .` | 0 warnings / 0 errors in 178 files |
| Complexity | `ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | pass; 0 warnings, 43032 NLOC, 5160 functions, average CCN 2.5, max 15 |
| Offline perf | `ka0s-bounded lua5.1 tests/perf.lua` | 54 budget checks, 0 over |
| Ship payload | `diff -r` of the v1.152.0 tag's `LibKa0s/` | only undeclared icons, the Forever files (`LibKa0s forever: no.`) and `media/sounds/callout` absent; no file differs |
| Test kit | `diff -r` of the tag's `testkit/` against `tests/_kit/` | empty |
| File length | default scope, `wc -l` | 0 over 1500; 8 from 1000 to 1500 |
| Line endings | the playbook's byte check over `git ls-files -z`, no exclusions | 0 strays |
| Re-vendor record | vendored tags against `docs/revendor/` | 105 vendored, 0 unrecorded |
| Section citations | 211 live tracked `.md`, `.lua` and TOC files; `libs/`, `tests/_kit/` and dated records excluded | 1259 citations, 0 past a section's range, 0 bare `§N` (the two quirks files excluded from the bare count) |
| Relative links | the same files | 0 dead |

The provenance line and the icons and forever lines sit together at `CLAUDE.md:61`. `README.md` has no `Bundles`
line, its linked badges resolve, and its H1 is `# Consumable Master (Retail and Forever)`.

**Not run:** the seed validator's `pytest` suite. No in-game check was made.
