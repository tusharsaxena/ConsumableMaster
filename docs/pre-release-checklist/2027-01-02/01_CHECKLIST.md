# ConsumableMaster: release checklist, 2027-01-02

HEAD 25945b95 on master. Moment: after-bump. Standard v2.154.0. Carried rows speak of the commit they were read at, and their lists are in the ready record: `git show f1f096b7^:docs/pre-release-checklist/2027-01-02/01_CHECKLIST.md`.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current branch | pass | `git status --porcelain` empty; on master; HEAD and origin/master are both 25945b95 after `git fetch` |
| releasing-§2.B2 | Vendored LibKa0s is the newest tag | pass | carried from the ready record of 2027-01-02: `CLAUDE.md:61` v1.152.0 = the newest remote tag. The byte-identity test runs in the suite (B4) |
| releasing-§2.B3 | Standard reference current | pass | carried from the ready record of 2027-01-02: TOC `## X-Standard:`, README badge and CLAUDE.md section present; both quirks stamps 2.154.0 = the current standard |
| releasing-§2.B4 | Four-suite battery | pass | The gate on this tree, in a clone (f1f096b7, the same tree as HEAD): Total: 0 warnings / 0 errors in 178 files; 1804 passed, 0 failed, 1 skipped, 1805 total (4 shards); 1804 passed, 0 failed, 1 skipped, 1805 total (4 shards). The battery docs/automated-tests/20270102-020003 for 2.3.0 still covers it (`holds --step tests` prints `holds`) |
| releasing-§2.B5 | Interface numbers current | pass | carried from the ready record of 2027-01-02: `ConsumableMaster.toc:1` `120107, 16001`, the shape for `retail+forever`. Retail 120107 came from the chain (`retail=120107`), not from the owner; Forever 16001 matches clients-§1. `badges_match: true` |
| releasing-§2.B6 | Quirks catalogs current | pass | carried from the ready record of 2027-01-02: `docs/midnight-quirks.md` and `docs/forever-quirks.md` present, both stamped 2.154.0 |
| releasing-§2.B7 | Dual-client load check | pass | carried from the ready record of 2027-01-02: REL-LOAD-1, `docs/smoke-tests.md:1165`, Result `:1169`: `Retail: owner reported pass (2027-01-01); Forever: owner reported pass (2027-01-01)`. Both are dated after the tag (2026-12-26) |
| releasing-§2.B8 | No smoke debt since the tag | pass | carried from the ready record of 2027-01-02: `smoke.blocking` empty: 40 checks new or changed since 2.2.0-release, all cleared. The last 25 were recorded on the owner's word of 2027-01-01 (29f1b3b), listed below |
| releasing-§2.B9 | No open critical or high bug | pass | `gh issue list --repo tusharsaxena/ConsumableMaster --state open --label bug` with `severity:critical`, then `severity:high`: both list nothing |
| releasing-§2.B10 | Changed schema has an upgrade test | n/a | carried from the ready record of 2027-01-02: `schema.changed: null`, so the diff of `core/Database.lua` was read: it adds `isNewProfile` and sends the upgrade log line through the at-enable queue. The step table ends at `to = 8` at the tag and at HEAD; no step was added or changed |
| releasing-§2.B11 | Changed hot paths have a fresh capture | n/a | carried from the ready record of 2027-01-02: No `OnUpdate`, combat event or tooltip fill handler changed since 2.2.0-release; judged from the diffs below |
| releasing-§2.B12 | Version named everywhere | pass | `ConsumableMaster.toc` and the README Version History top row (2027-01-02) say 2.3.0, and so does `core/Namespace.lua:23` |
| releasing-§2.B13 | No doc drift outside the README | pass | Only the files changed since the ready record were looked at, 4 of them: each change is the version number (and its release date), the README row. None misstates the code |
| releasing-§2.B14 | CurseForge page matches the repo | pass | The live project, read on authors.curseforge.com after the last save, against master at 25945b95: all 19 fields `same` (`preview` false) |
| releasing-§2.B15 | Test and sim data re-looked at | pass | carried from the ready record of 2027-01-02: `docs/automated-tests/20270102-020003/ANALYSIS.md`, *Preview and simulation data*: Refreshed (4a1cc9f). `docs/test-sim/2026-12-31-3/03_FIX_LIST.md`: nothing to fix, no open P1 row. That look predates 79dfdf9 and 5836944, so `prerelease.py holds --step sim` no longer prints `holds`; the analysis read both changes, which remove unused exports and a comment, and made no new look |
| releasing-§2.B16 | README passes the README check | pass | carried from the ready record of 2027-01-02: No finding. README.md has not changed since the last record. 208 lines, Usage 1230 words (cap 1500), no sub-section over 300 |
| releasing-§2.B17 | No open MUST deviation, Medium or above | pass | carried from the ready record of 2027-01-02: `docs/audits/2026-12-31/02_DEVIATIONS.md` (standard v2.154.0): 0 High, 0 Medium. Its one MUST row, CM-114, is Low and closed: b4686ae, read at `docs/ARCHITECTURE.md:427` |
| releasing-§2.B18 | Log can explain a bug, no unsafe line | pass | carried from the ready record of 2027-01-02: `docs/debug-coverage/2027-01-01-2/03_FIX_LIST.md`: nothing to fix, plan status closed; `prerelease.py holds --step debug` printed `holds` |
| releasing-§2.W1 | Older smoke debt | warn | carried from the ready record of 2027-01-02: 11 older checks, all blank, listed below |
| releasing-§2.W2 | Open lesser bugs and enhancements | warn | carried from the ready record of 2027-01-02: Medium bugs 0, low bugs 0, enhancements 6: #11 items usable only in certain zones, #9 styling for slots with no pick, #8 cooldown and count styling, #7 per-slot keybindings, #4 checkbox to enable, #3 stat weights |
| releasing-§2.W3 | Screenshots older than the look | warn | carried from the ready record of 2027-01-02: `media/screenshots/` last changed 2026-12-27. Since then: 0833c0d (flyout arrow is a chevron), 8523c35 (stack count size and place), 51c5711 (Empty button opacity), b69f023 (Tool window scale), and the settings wording of SET-D4 to SET-D11. Showcase: captured at 3479a06 (2026-12-12), 46 UI commits since. Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots. |
| releasing-§2.W4 | Nothing for players changed | pass | carried from the ready record of 2027-01-02: `pkgmeta.nothing_for_players: false`: 74 player files changed |
| releasing-§2.W5 | Seed lists checked on the current build | pass | carried from the ready record of 2027-01-02: `seeds.py status`: retail `CURRENT 12.1.7.71586 (2026-12-30-retail)`, forever `CURRENT 1.60.1.71619 (2026-12-30-forever)` |
| releasing-§2.W6 | Open MUST deviations graded Low | pass | carried from the ready record of 2027-01-02: None open. CM-114 is closed (B17); CM-106 is a SHOULD the owner answered "not now" on 2026-12-31 |
| releasing-§2.W7 | Noisy debug output, small gaps | warn | carried from the ready record of 2027-01-02: No open row in the addon. 3 wait for LibKa0s, already answered: `libs/LibKa0s/DebugLogTiming.lua:121`, `libs/LibKa0s/OptionsWidgets.lua:1002`, `libs/LibKa0s/Schema.lua:739`. Lines, Retail / Forever: normal session 261 / 260, steady state 1 / 1, report 274 / 285 |

## B13: the files changed since the ready record

- `ConsumableMaster.toc`
- `README.md`
- `core/Namespace.lua`
- `docs/slash-dispatch.md`
