# 03 — Evidence: Ka0s Consumable Master (2026-12-08)

Every `file:line` below was re-read at `HEAD` `6bc3058`, and the quoted text is what is on that line.
Commands ran from the repo root. Lint and suites ran through `~/.claude/dev-copilot/bin/ka0s-bounded`.

## Mechanical checks

### Lint

```
$ ka0s-bounded luacheck .
Total: 0 warnings / 0 errors in 168 files        exit=0
```

Scope: `.luacheckrc` `exclude_files` is `libs/`, `docs/audits/`, `docs/reviews/` and `tests/_kit/`.

### Headless suites, both kit profiles

```
$ ka0s-bounded lua tests/run.lua
1627 passed, 0 failed, 1 skipped, 1628 total     exit=0
$ KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua
1627 passed, 0 failed, 1 skipped, 1628 total     exit=0
```

The single skip is the diagnostics opt-out contract case.

### Complexity, sighted (automated-tests-§3)

```
$ ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle
  complexity  pass  — 0 warnings (fun rate 0.00), 37721 NLOC / 4471 funcs, avg NLOC 7.7, avg CCN 2.5 (max 15) ...
  verdict: green
  record:  newest bundle 20261104-042111 measured 4c3280a, 126 commit(s) behind HEAD
exit=0
```

- **Newest manifest.** `docs/automated-tests/20261104-042111/manifest.json` reads `"release": null`, git sha `4c3280aa…`, with complexity `{status: pass, warnings: 0, blindFiles: 0, crashedFiles: 0, maxCcn: 15}`.
- **Release bundle.** The newest release bundle is `20261009-191755` (`"release": "1.8.0"`).
- **`git rev-list --count 4c3280a..HEAD`** gives `126`.
- **Watch list** (`docs/automated-tests/RESULTS.md:98-125`).
  - *Functions `lizard` warned on*: "None."
  - The band table lists three files: `settings/Category.lua`, `tests/test_settingsui.lua` and `tests/wow_mock.lua`.
  - No disposition is a bare "Accepted" carried across three release runs. Two read "accepted … re-check at 1300", newly crossed at the 1.8.0 release run. So anti-pattern #53 is not met.

### Layout census (layout-§1, default denominator)

```
$ git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)' | wc -l
168
$ git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)' | xargs wc -l | sort -rn | sed -n 2,9p
   1147 tests/test_macrobar_chrome.lua
   1131 settings/Category.lua
   1114 tests/test_settingsui.lua
   1056 core/SlashCommands.lua
   1029 core/ConsumableMaster.lua
   1012 tests/wow_mock.lua
   1002 tests/test_slash.lua
    997 tests/test_macromanager.lua
```

- **Scope.** Every tracked authored `.lua`, `tests/` included. `libs/` and `tests/_kit/` are excluded.
- **Result.** None is over 1500, and seven are in the band. These are `wc -l` figures. The record's LOC column uses lizard's line count, so its `settings/Category.lua` reads 1050.

### Line endings (line-endings)

- (a) `.gitattributes` is present.
- (b) The pin is `* text=auto eol=crlf` at `.gitattributes:26`, which is right for a client-Lua repo.
- (c) `*.sh text eol=lf` and `*.py text eol=lf` are at `:36-37`.
- (d) 20 `binary` lines.
- After stripping CR, the body diffs empty against `line-endings.md:164-247`, the canonical client body.
- (e) The playbook's NUL-separated working-tree check, run verbatim over `git ls-files -z` with the whole tracked set and no exclusions, outputs `0`.

### Vendored LibKa0s (library-stack-§7)

- **Provenance.**
  - `grep -n 'Bundles \[LibKa0s\]' CLAUDE.md` gives `61:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.124.1 (MIT).`
  - `CLAUDE.md:62` reads `LibKa0s icons: chevron-down, chevron-up, clear, close, confirm, copy, eye, info, move, ph:question, reset, search, segment, settings, star, volume-high.`
  - There is no sounds line.
- **README.** `grep -n 'Bundles \[LibKa0s\]' README.md` finds nothing, and the library-heading grep finds nothing.
  - The Standard badge at `README.md:6` is bare.
- **Payload diff.** The library sibling was checked out at the tag `v1.124.1` and extracted to scratch.
  - `diff -r <tag>/LibKa0s libs/LibKa0s` gives 1645 lines.
  - `grep -v media/icons` leaves exactly one: `Only in …/lk/LibKa0s/media/sounds: callout`.
  - The remaining 1644 lines are all `Only in <lib>/media/icons` lines for undeclared icons. There are no `differ` lines and no `Only in libs/LibKa0s` lines.
- **Test kit.** `diff -r <tag>/testkit tests/_kit` is empty.

### Register and issue store

- The register was read at `docs/ARCHITECTURE.md:758-777`.
- `gh issue list --state all --limit 200 --json number,title,state,labels`:
  - `50 OPEN bug,state:untriaged,severity:medium tests/perf.lua: recompute and dormant allocation over their ceilings`
  - `41 CLOSED state:will-not-do,severity:low RenderTabbedSchema not adopted on the Stat Priority, Macros and Macro Bar pages`
  - `31 CLOSED state:will-not-do,severity:low LibKa0s-Pool-1.0: declined — both widget sets are keyed and secure, not anonymous`
  - `30 CLOSED state:will-not-do,severity:low LibKa0s-Item-1.0: declined — the addon's items are numeric IDs, never links`
  - `28 CLOSED state:will-not-do,severity:low LibKa0s-Widgets-1.0: declined — no control in this addon wants it`
  - `26 CLOSED state:will-not-do,severity:medium Hoist the GCD-suppress curve into LibKa0s instead of duplicating KickCD's copy`
  - `17 CLOSED state:will-not-do,severity:low Add a Wago project ID or record its absence as a tracked deviation`
- **Issue #50's body** carries `275885` / `252000` (recompute) and `6400` / `6144` (dormant).

## Per-finding evidence

### CM-102: one-shot timers survive the stand-down

- **The rule.** `slash-commands.md:216` (v2.127.0) reads: "A callback that can fire after a stand-down **MUST** be armed on a cancelable timer — `C_Timer.NewTimer`, or AceTimer … and that timer **MUST** be canceled at stand-down. The skin notice's combat retry in the per-addon `core/SkinSetup.lua` (`C_Timer.After(NOTICE_RETRY, …)` … whose stood-down branch can still write `db.global.skinNotice`) is the measured case".
- **The skin notice retry.**
  - `core/SkinSetup.lua:619` reads `local NOTICE_RETRY = 5   -- seconds between asks while the player is in combat`.
  - `core/SkinSetup.lua:644` reads `_G.C_Timer.After(NOTICE_RETRY, function()`.
  - `core/SkinSetup.lua:637` reads `H.SkinNotice(nil, noticeStore, true)`. This is the stood-down branch.
  - `core/SkinSetup.lua:629` reads `set = function(v) local g = noticeGlobal(); if g then g.skinNotice = v end end,`.
- **The other sites.**
  - `core/ConsumableMaster.lua:793` reads `C_Timer.After(2, function()`. This is inside the `PLAYER_ENTERING_WORLD` path, under `if not skinPickerOffered then`.
  - `core/ConsumableMaster.lua:363` reads `C_Timer.After(0, function()`. This is the `P.RequestRecompute` coalescer.
  - `core/SeedProbe.lua:67` reads `C_Timer.After(delay, function()`. This is inside `local function after(delay, gen, fn)`.
- **The stand-down's own reasoning.** `core/LifecycleSetup.lua:92-96` begins "The frame-coalescing recompute is disarmed by clearing what its body reads. C_Timer.After hands back no handle to cancel …" and ends "… an at-most-one-frame-old closure that finds nothing pending is not a survivor."
- **Census command, over the TOC-derived load list:**
  `loadlist | xargs grep -n 'C_Timer.After'`
  - Scope: authored `.lua` that the TOC loads; `libs/` and `tests/` are out.
  - Besides the four sites, it found `settings/OptionsShim.lua:171` (a refresh debounce) and `settings/CategoryAddByID.lua:310` and `:372`. All three are reached only by the player acting in the open panel, so they are setup, not game-event survivors, and are not filed.

### CM-102.1

`tests/test_disabled.lua:224` reads `test("Disabled 4: no OnUpdate and no state driver is left armed", function(t)`.
The body asserts `OnUpdate` scripts and state drivers only. There is no `C_Timer` arm count.

### CM-103: the probe store

- **The rule.** `slash-commands.md:40` reads "a probe that records across a session stores under `db.global.probe`, **never** in a SavedVariables global of its own."
- **The verb.** `settings/Slash.lua:318` reads `{"probe",         "Seed probe — record item data for the seed lists; try `/cm probe seed`",`.
- **The register row.**
  - `docs/ARCHITECTURE.md:770` reads `| \`toc-file-§2\`, \`savedvariables-§4\` | The TOC declares a **third** SavedVariables global, \`ConsumableMasterProbeDB\` …`.
  - Its *Why* reads "inside `ConsumableMasterDB` it would ride profile copy, reset and switch".
  - Its re-check trigger reads "or the standard sanctioning a per-addon data store beside the perf ring".
- **The hub's state list.** `docs/ARCHITECTURE.md:220` reads `- **The seed probe's store.** Storage key: the \`ConsumableMasterProbeDB\` SavedVariable (\`schemaVersion\`, \`items\`, \`lastAuctionScan\`), a third global of its own, outside AceDB …`.

### CM-104: the conformance suite

| Step | Line | Text or finding |
|---|---|---|
| 1 | `tests/test_disabled.lua:148` | `test("Disabled 1: enabled, the addon registers a non-empty set", function(t)`. It takes `R_on` only. `grep -n 'T_on\|F_on' tests/test_disabled.lua` finds nothing. |
| 2 | `:190`, `:198` | `:190` `H.SetAndRefresh("enabled", false)`; `:198` opens "Disabled 3b: /cm disable takes the same route as the checkbox" ✓ |
| 3 | `:184` | `test("Disabled 3: the registration set is EMPTY, by count and by name", function(t)`, with `-- red under:` at `:179` ✓ |
| 6 | `:280-307` | `:296` `for _, e in ipairs(events) do ran = ran + (mock.base.__fire(e) or 0) end`; `:299` `ran = ran + (mock.base.__fire("PLAYER_REGEN_DISABLED") or 0)`; then `t.eq(ran, 0, "no handler ran")`. Reach is proven only in 6b, `:309` `test("Disabled 6b: the harness WOULD have caught a survivor", function(t)`, for `PLAYER_ENTERING_WORLD`. |
| 7 | `:368` | `test("Disabled 7: every reserved verb still answers normally", function(t)`. The body dispatches the reserved verbs, the bare `/cm`, `bar on`, the diagnostics forms and `profile`. There is no `skin` dispatch and no perf-hold assertion. |
| 8 | `:489` | `test("Disabled 8: left-click opens the panel; the menu grays Locked and writes nothing",` ✓ |
| 10 | `:605` | `test("Disabled 10: releasing perf does not stand up an addon disable still holds", function(t)`, with `-- red under:` at `:601` ✓ |

The hub's own claim that `skin` refuses is at `docs/ARCHITECTURE.md:246`: "**Ten of the twenty-five refuse**: `skin`, `resync`, …".

### CM-105 and CM-106: hub shape

- **Hub length.** `wc -l docs/ARCHITECTURE.md` gives `827`.
- **Section line ranges**, from the `grep -n '^## \|^### ' docs/ARCHITECTURE.md` headings:

| Section | Lines | Length |
|---|---|---|
| `## Module Map` | 32 (`### Per-client features` at 81) to 162 | 131 |
| `## Settings Schema` | 163–223 | 61 |
| `## Taint Notes` | 312–320 | 9 |
| `## Tooltip placement` | 333–396 | 64 |
| `## Skins` | 469–676 | 208 |
| `## Known Limitations` | 677–694 | 18 |

- **The rule.** `documentation.md:368` reads "**A mandated section that exceeds roughly 60 lines MUST spill** into its canonical topic doc". Line 370 adds "*Module Map* spills to `module-map.md`".

### CM-107: Tier 2 rows

- **The Conditional table** (`docs/ARCHITECTURE.md:725-736`) has rows for `slash-dispatch.md`, `midnight-quirks.md`, `forever-quirks.md`, `debug.md`, `message-bus.md`, `compat-layer.md`, `profiles.md` and `perf-analysis/README.md`. `grep -n 'known-limitations\|taint.md\|forever-probes' docs/ARCHITECTURE.md` finds no map row.
- **The triggers.**
  - `documentation.md:299` reads "`docs/forever-probes.md` | the roster's **Clients** value includes **Forever** **and** the addon carries at least one **unanswered** WoW Forever probe".
  - `documentation.md:303-304` are the known-limitations and taint triggers.
- **The probe.** `docs/forever-quirks.md:323` contains "Which items carry which subclass on Forever is unconfirmed in game; the owner's `/cm dump bags` settles it." It sits outside the vendored block, which ends at `:313`.

### CM-108: migration target

- **The rule.** `savedvariables.md:21` gives `NS.SCHEMA_VERSION = 2   -- the runner's target: the highest step's \`to\``. `:57` reads "**MUST** hold the runner's target in `NS.SCHEMA_VERSION`".
- **The code.**
  - `core/Database.lua:40` reads `D.CURRENT_SCHEMA = 7`.
  - `core/Database.lua:282` reads `p.schemaVersion = p.schemaVersion or 1`.
  - `core/Database.lua:316` reads `p.schemaVersion = D.CURRENT_SCHEMA`.
  - `defaults/Profile.lua:136` reads `schemaVersion = 0,`.
- **Search.** `grep -rn 'SCHEMA_VERSION' core defaults` finds nothing.

### CM-75: bare chained `§N`

```sh
git ls-files -z -- '*.md' '*.lua' ':!:docs/audits/**' ':!:docs/reviews/**' ':!:docs/automated-tests/*/**' \
  ':!:docs/perf-analysis/*/**' ':!:docs/revendor/*/**' ':!:docs/seed-research/*/**' \
  ':!:docs/superpowers/**' ':!:docs/investigations/**' ':!:libs/**' ':!:tests/_kit/**' \
  | xargs -0 grep -cE '(^|[^A-Za-z-])§[0-9]+' | grep -v ':0$'
```

- **Output.**

| File | Hit lines |
|---|---|
| `docs/ARCHITECTURE.md` | 1 |
| `docs/common-tasks.md` | 1 |
| `docs/forever-quirks.md` | 23 |
| `docs/midnight-quirks.md` | 13 |
| `docs/module-map.md` | 1 |
| `modules/MacroManager.lua` | 1 |
| `modules/Poison.lua` | 1 |
| `tests/run.lua` | 2 |
| `tests/test_debugcoverage.lua` | 1 |
| `tests/test_macrobar_layers.lua` | 1 |
| `tests/test_schema.lua` | 1 |
| `tests/test_skin.lua` | 1 |

- **Vendored blocks.** An awk pass that skips the `BEGIN VENDORED` to `END VENDORED` span prints **no** hit for either quirks file. All 36 quirks-file hits are inside the vendored catalog text, and they are excluded.
- **Count.** 47 total, minus 36 vendored, leaves **11**.
- **Scope.** Tracked `.md` and `.lua`. Excluded: the frozen stores, `libs/` and `tests/_kit/`.
- **Sample lines.**
  - `docs/ARCHITECTURE.md:472`: "adopted `LibKa0s-Skin-1.0` (skinning-§1 to §7)".
  - `modules/MacroManager.lua:755`: `--- deferred work, §9's quiet steady state).`
  - `tests/run.lua:529`: `(debug-logging-§8/§9, DL-CM-02)`.
- **Retired notation.** The same pathspecs over `*.md` with `grep -nE '§[0-9]+\.[0-9]'` give `0`.

### CM-95, CM-101, CM-109

- **CM-95.** The figures are above.
- **CM-101.**
  - `core/ConsumableMaster.lua:142` reads `KCM.DebugQuiet = KCM.DebugQuiet or {}`.
  - `:143` reads `local Q = KCM.DebugQuiet`.
- **CM-109.** The figures are in issue #50's body, above.

## Non-findings checked (no entry)

- **TOC fields.** All are present and in order. `## Interface: 120105, 16001` is dual-client. The IconTexture TGA header reads `0 0 2 0 0 0 0 0 0 0 0 0 128 0 128 0 32 8`.
- **README.** The badges, the H1 label rule (`core/LauncherSetup.lua:141` `label = "Ka0s Consumable Master",`) and Credits all pass. The Tests badge `1627/1627` matches `docs/test-cases.md:2008` `| **Total** | **1627** |`.
- **Quirks blocks.** Both are stamped `v2.127.0` (`docs/midnight-quirks.md:5`, `docs/forever-quirks.md:5`) and both diff empty against the standard's catalogs.
- **Launcher.**
  - It passes `isEnabled` and `isLocked` and no `isTestMode` (`core/LauncherSetup.lua:166-197`).
  - It wires `debug` and `debugAtEnable` (`:216`, `:226`).
  - There is no `Bindings.xml`.
- **Disabled-state registrations.** `KCM:UnregisterAllEvents()` and `Bus.StandDown()` cover the registration set. The only survivor is the held `PLAYER_REGEN_ENABLED`. The suite's step 3 count is 0.
- **Taint.** No Blizzard `hooksecurefunc`. `StaticPopup_Show` is the only Blizzard UI call, on the addon's own dialogs (`settings/General.lua:237`, `:431`; `settings/Category.lua:373`, `:382`; `settings/Slash.lua:274`). There is no chat sender.
- **Options.**
  - Grep results:

| Search | Result |
|---|---|
| `ScrollUp-Up` | none |
| `LSM30_` | none |
| Keybinding widget in addon code | none |
| unit-suffix labels | none |
| `Max` labels | none |
| `alpha` labels | none |
| `&` groups | none |
| arrow glyphs in panel strings | none |

  - `H.MasterControls` is at `settings/General.lua:182`.
- **Report seam.** `D:Report` is reached through `KCM.DebugLog.Report`, and the stub answers `Report` (`core/DebugLogSetup.lua:131`) and `Serialize` (`:144`).
- **Superpowers files** added since 2026-10-07 match the spec and plan shapes:
  - `docs/superpowers/specs/2026-11-08-forever-port-design.md`
  - `docs/superpowers/specs/2026-11-08-seed-probe-design.md`
  - `docs/superpowers/plans/2026-11-08-forever-port.md`
  - `docs/superpowers/plans/2026-11-27-issue-batch-40-46-47-48.md`
- **Smoke tests.** `docs/smoke-tests.md` has 77 Forever mentions, including the FOREVER-1–26 block, and covers tooltip placement (BAR-9, BAR-10, BAR-40).
