# Dependencies — Ka0s Consumable Master

Everything you need installed to run, develop, test or release this addon, with commands that work
on **WSL2 / Ubuntu** (the collection's development environment). Required by the Ka0s WoW Addon
Standard, `documentation-§7`.

Every entry names **what needs it and how that is known** — a `file:line`, an import, or a
documented command. Nothing here is listed on a hunch; where something is only plausibly required,
it says so in those words.

This file answers **what to install**. [`docs/testing.md`](./docs/testing.md) answers **how to
verify**. Neither repeats the other.

---

## 1. Runtime (in-game) — what a player needs

**World of Warcraft, Retail or WoW Forever,** at the interface the TOC declares for that client:
`## Interface: 120107, 16001`, Retail's number first and Forever's second (toc-file-§3). One codebase
serves both clients. Nothing else.

| Thing | Required? | Evidence |
|-------|-----------|----------|
| WoW Retail client (Interface 120107) or WoW Forever client (Interface 16001) | Yes, one of the two | `ConsumableMaster.toc`, its `## Interface: 120107, 16001` line |
| Any other addon | **No** | The TOC has **no `## Dependencies:` line at all** — there is no hard addon dependency. |
| EllesmereUI | No — **optional** | Named last on the TOC's `## OptionalDeps` line (`ConsumableMaster.toc`) so it loads first when a player has it; it is one of the two skin sources (`core/SkinSetup.lua`, the `eui` source; [`docs/skins.md`](./docs/skins.md)). Not vendored and never required: without it the addon wears its Ka0s skin. |
| Ace3, LibStub, CallbackHandler-1.0, LibSharedMedia-3.0, LibDataBroker-1.1, LibDBIcon-1.0 | No — **vendored** | Listed in the TOC's `## OptionalDeps` line (`ConsumableMaster.toc`) and shipped inside the package under `libs/` (`libs/AceAddon-3.0/`, `libs/AceConfig-3.0/`, `libs/AceConsole-3.0/`, `libs/AceDB-3.0/`, `libs/AceDBOptions-3.0/`, `libs/AceEvent-3.0/`, `libs/AceGUI-3.0/`, `libs/CallbackHandler-1.0/`, `libs/LibDBIcon-1.0/`, `libs/LibDataBroker-1.1/`, `libs/LibSharedMedia-3.0/`, `libs/LibStub/`). If the player also runs a standalone copy, LibStub picks the newer one. The two broker libraries are the launcher's (`launcher-§1`) and arrived with it; they are copied from the sibling BankLedger checkout, which carries both, rather than fetched. Ace3: WoWUIDev/Ace3@ac3d1225 (untagged master; LibKa0s#76). |
| `LibKa0s` | No — **vendored** | `libs/LibKa0s/`; the release is named in **one** place, the `Bundles [LibKa0s](…) vX.Y.Z (MIT).` line in **`CLAUDE.md`** (it moved out of `README.md` at test-kit revision 9), and byte-verified against that LibKa0s tag by `tests/test_vendor_sync.lua`. No version is restated here on purpose: this row carried `v1.25.0` for a whole release after the payload had moved on, because a second place to name the tag is a second place to forget it, and only the `CLAUDE.md` line is wired to the gate. |

**Large data: none** (performance-§14, documentation-§7). The addon loads no LoadOnDemand data addon: no `*LoadAddOn` call outside `libs/` and `tests/`, and no ForeverDB read, which the kit's `test_foreverdb_loads` suite checks on every run. Its only embedded data are the seed tables under `defaults/` (about 124 KB of Lua on disk, loaded by the TOC with the rest of the addon); their load is not yet measured against the 5 ms step budget (performance-§13), and the 2026-12-19 perf audit counts them as no large dependency.

Nothing is fetched at package time: `.pkgmeta` has **no `externals:` block** and sets
`enable-nolib-creation: no`. The player installs one folder (`library-stack`, `packaging`).

---

## 2. Development — the contributor toolchain

Four things, and `git`, plus the dev-copilot plugin's bounded runner. Install the first set with:

```sh
sudo apt update
sudo apt install -y lua5.1 luarocks git
sudo luarocks install luacheck
sudo apt install -y pipx && pipx ensurepath && pipx install lizard
```

Then open a new shell (`pipx ensurepath` edits your profile) and run the verification column below.

| Tool | Version | Why — with evidence | Install | Verify |
|------|---------|---------------------|---------|--------|
| **Lua 5.1** — and the binary **must be named `lua5.1` on `PATH`** | **5.1 exactly. Not a preference.** | Three independent reasons. (a) The suite **shells out to the literal string `lua5.1`**: `tests/test_runner_list.lua`, `listOutput` (`io.popen("lua5.1 " .. root .. "/tests/run.lua --list 2>&1")`) and the case "--list exits 0 without running the suite" (`os.execute("lua5.1 " .. root .. "/tests/run.lua --list > /dev/null 2>&1")`). With no `lua5.1` on `PATH` those cases fail, no matter what `lua` points at. (b) The client runs 5.1, so the harness targets 5.1 and lint enforces it: `.luacheckrc` sets `std = "lua51"`, which rejects anything outside the 5.1 standard library. (c) The vendored test kit — which **is** the harness, loaded by `tests/run.lua` — sandboxes every chunk with `setfenv` (`tests/_kit/loader.lua`, `Loader.load` and `Loader.loadSource`), and `setfenv` does not exist after 5.1. | `sudo apt install -y lua5.1` | `lua5.1 -v` → `Lua 5.1.5` |
| **luacheck** | **Any recent.** Pinning would be false precision — the config uses no version-specific feature. | The lint half of the green gate. `docs/testing.md` "The green gate", `CLAUDE.md` "Gate" block; configured by `.luacheckrc`. | `sudo apt install -y luarocks && sudo luarocks install luacheck` | `luacheck --version` |
| **lizard** | **Any recent.** Same reasoning — the invocation uses only stock flags. Record whatever version you used in the report header. | Feeds the `complexity` suite of `tests/_kit/run-automated-tests.sh`, recorded in every run bundle (`automated-tests`). Also run by the headless suite: `tests/_kit/test_lizard_sighted.lua`, the case "lizard sighted: lizard lists every function of a hazard fixture once it is sanitized", runs `lizard -l lua` over a fixture and records a `skip` (not a pass) when `lizard` is not on `PATH`. | `sudo apt install -y pipx && pipx ensurepath && pipx install lizard` | `lizard --version` |
| **`~/.claude/dev-copilot/bin/ka0s-bounded`** (the dev-copilot plugin) | Whatever the plugin ships. | Runs `luacheck .` under a time limit: `luacheck` loads no test kit, so nothing else bounds it and the plugin's bounded-runs hook refuses it bare. Exit 124 is the time limit, 137 is killed; neither is a pass. | Install the dev-copilot Claude Code plugin | `ls ~/.claude/dev-copilot/bin/ka0s-bounded` |
| **git** | Any recent. | Beyond version control, twelve suites **execute `git`**: `tests/test_vendor_sync.lua` delegates to the vendored kit, whose `tests/_kit/vendor_sync.lua` (`VendorSync.register`) runs `git -C "<sibling>" …` to compare `libs/LibKa0s/` and `tests/_kit/` against the LibKa0s tag this repo's `CLAUDE.md` claims; `tests/test_lintconfig.lua`, `trackedLua` (`git ls-files`), `tests/_kit/test_eol.lua`, `trackedAttrs` (`git ls-files | git check-attr text eol`), `tests/_kit/test_layout_cap.lua`, `trackedFiles`, `tests/_kit/test_prose.lua`, `trackedPaths` (`git ls-files -z`), `tests/test_skin_surfaces.lua` (`git ls-files` over the settings surfaces), `tests/test_sample_names.lua`, `trackedText` (`git ls-files -z`), `tests/_kit/test_skin_values.lua` (`tests/_kit/skin_values.lua`, `git ls-files` over the host's patterns), `tests/_kit/test_client_globals.lua` (`tests/_kit/client_globals.lua`, `git ls-files '*.lua' '*.toc'`), `tests/_kit/test_toc_paths.lua` (`tests/_kit/toc_paths.lua`, `TP.collect`, `git ls-files -z`; kit revision 68), `tests/_kit/test_foreverdb_loads.lua` (`tests/_kit/foreverdb_loads.lua`, `FL.collect`, `git -C <root> ls-files '*.lua'`) and `tests/test_locale.lua` (the kit's glyph guard, `tests/_kit/glyphs.lua`, `git ls-files -z -- '*.lua'`) read the tracked set. Those eleven fail without `git`; the vendor-sync pair cannot read the sibling either and reports a `skip` (`tests/_kit/vendor_sync.lua`, `siblingTag`), not a pass. | `sudo apt install -y git` | `git --version` |
| **A sibling `LibKa0s` checkout** (not software) | matching the tag the `Bundles [LibKa0s](…)` line in `CLAUDE.md` names | `tests/_kit/vendor_sync.lua`, `resolveOpts`, resolves `opts.sibling or (root .. DEFAULT_SIBLING)` (`DEFAULT_SIBLING` is `/../LibKa0s`). Absent, the two vendor-sync cases **report a `skip` carrying their reason rather than failing** — `siblingTag()` calls `T.skip("<sibling> checkout absent — the vendored payload was NOT compared")` when the sibling has no `HEAD:LibKa0s/Core.lua`, which is the one sanctioned quiet case. The suite is still green without the checkout, but the vendored-payload check is then not actually running, and a `skip` is not a pass. | `git clone https://github.com/tusharsaxena/LibKa0s ../LibKa0s` | `ls ../LibKa0s/LibKa0s` |
| **POSIX `ls`** | any | Directory listing shells out rather than depending on LuaFileSystem: `tests/_kit/inventory.lua`, `listDir` (`collect(('ls -A "%s" 2>/dev/null'):format(dir))`, with a `dir /b` cmd.exe fallback on the next line), and `tests/test_register.lua`, `glob` (`ls -1`). Present on any Ubuntu; listed because it is a real, non-obvious runtime requirement of the harness. | preinstalled (coreutils) | `ls --version` |
| **POSIX `find`** | any | The vendor-sync gate lists the local payload files by shelling out: `tests/_kit/vendor_sync.lua`, `localNames` (`cd "<dir>" && find . -type f`, with a `dir /b /s` cmd.exe fallback). Present on any Ubuntu. | preinstalled (findutils) | `find --version` |
| **`diff`** | any | The vendored-copy check in `docs/testing.md` "Verifying the vendored LibKa0s copies" is four `diff -r` invocations, run after any re-vendor and before any release. | preinstalled (diffutils) | `diff --version` |
| **`luac`** (optional) | 5.1 | Single-file syntax check, `docs/testing.md` "The green gate". Ships with the `lua5.1` package. | included with `lua5.1` | `luac -v` |

### Why `pipx` and not `pip` for lizard

Ubuntu 24.04 marks its system Python **externally managed** (PEP 668), so `pip install lizard`
**fails** with an `error: externally-managed-environment` — an instruction that looks correct and
is not. `pipx` installs the tool into its own virtualenv and puts the entry point on `PATH`, which
is what you want for a command-line tool anyway.

The documented alternative, if you would rather not install `pipx`:

```sh
pip3 install --user --break-system-packages lizard
```

That flag overrides the PEP 668 marker deliberately. It works, but it writes into the
system-managed user site directory, which is the situation PEP 668 exists to prevent. Prefer
`pipx`.

### Not required, despite appearances

- **LuaFileSystem (`lfs`).** Deliberately avoided — `tests/_kit/inventory.lua`, `listDir`, shells out to
  `ls -A` (with a `dir /b` fallback) specifically so `lfs` is not a dependency. Do not add it.
- **Any Lua later than 5.1.** "5.2 will probably work" is false here: `lua5.1` is named literally
  in two test cases (above) and `.luacheckrc` pins `std = "lua51"`.
- **A WoW client, to develop.** The whole suite runs headless against `tests/wow_mock.lua`. You
  need the client only for the in-game smoke tests (`docs/smoke-tests.md`).

### Seed validation — Python 3 and network access (optional)

Only for re-validating the seed lists against the game's data (`/dev-copilot:wow-validate-seeds`, the
contract in [`docs/validate-seeds.md`](./docs/validate-seeds.md), issue #49). Nothing in the addon,
its headless suite or its lint needs either. The one exception is Python 3 alone: the commit gate in
`CLAUDE.md` runs the validator's offline tests (`python3 -m pytest -q tools/seeds`, since SF-GATE-01),
which need no network.

| Tool | Version | Why — with evidence | Install | Verify |
|------|---------|---------------------|---------|--------|
| **Python 3** | **3.8 or later**, standard library only (no `pip` package) | `tools/seeds/seeds.py` (its docstring: "Python 3.8+ and its standard library only"); `from __future__ import annotations` and `typing` keep it 3.8-safe | preinstalled on Ubuntu (`sudo apt install -y python3`) | `python3 --version` |
| **pytest** (optional) | any recent | The contract's gate runs `python3 -m pytest -q tools/seeds`. `tools/seeds/test_seeds.py` is plain `unittest`, so `python3 -m unittest discover -s tools/seeds` runs it without pytest. | `sudo apt install -y python3-pytest` | `python3 -m pytest --version` |
| **Network access to wago.tools** | — | `seeds.py derive` (without `--replay`) and `status` call `https://wago.tools/api/builds` and `https://wago.tools/db2/<Table>/csv?build=<build>` (`BUILDS_URL`, `CSV_URL`), with the identifying `USER_AGENT` the site requires (urllib's default gets HTTP 403). A new Retail build downloads about 200 MB into the git-ignored `tools/seeds/.cache/`; `derive --replay` and the tests need no network. | — | `curl -sA ConsumableMaster-seed-check https://wago.tools/api/builds \| head -c 80` |

---

## 3. Release / assets

**None of this is needed to build, run or test the addon.** You can fix a typo, run both gates and
ship a change with nothing beyond section 2 installed.

| Thing | Needed for | Notes |
|-------|-----------|-------|
| **The CurseForge packager** | Producing the distributable zip | Runs on CurseForge's side from `.pkgmeta`; nothing to install locally. `.pkgmeta` has no `externals:` block, so packaging fetches nothing. |
| **`lizard`** | The `complexity` suite of the automated-test run made before a release tag | Already listed in section 2. Its absence means the report is **stale, not that the addon is non-compliant** (`performance-§10`) — leave the previous report committed with its own header and say so in the release notes. Never hand-edit it. |
| **`diff`, `git`, a sibling `LibKa0s`** | The pre-release vendored-copy check | `docs/testing.md` "Verifying the vendored LibKa0s copies". Already listed in section 2. |

### Bundled assets — licensed content, not build dependencies

These ship inside the addon. They are **not** software you install and **not** things any build
step regenerates, so they are recorded here for their licensing rather than as dependencies:

- **Logos and screenshots** — `media/logos/`, `media/screenshots/`. Hand-produced and committed.
  `media/screenshots/` is excluded from the package (`.pkgmeta` ignore list). These are the only
  assets this addon ships **of its own**.
- **JetBrains Mono and the declared icons** — no longer ours. They arrive inside the vendored LibKa0s
  payload (`libs/LibKa0s/media/fonts/JetBrainsMono-Regular.ttf` under the SIL Open Font License,
  `libs/LibKa0s/media/fonts/JetBrainsMono-OFL.txt`; `libs/LibKa0s/media/icons/`, which carries only the marks the `LibKa0s icons:` line declares, seventeen Open Iconic TGAs and Phosphor's `phosphor/question.tga`, with
  `LICENSE-open-iconic.txt`, `phosphor/LICENSE-phosphor.txt` and `CREDITS.txt`, cut by `tools/prune-icons.lua` at re-vendor), and the
  library owns both the bytes and the LibSharedMedia registration — `core/MediaSetup.lua` simply
  tells it this addon's folder name so it can build a path. This repo used to carry its own copy of
  the face under `media/fonts/` and register the same LSM key against its own path, which is one
  collision whose winner was load order; the duplicate is gone. Their licensing is recorded in the
  LibKa0s repo beside the art. Nothing on your machine needs JetBrains Mono installed; the client
  reads the `.ttf` out of the addon folder.

**No image or font tooling is required.** There is no script in this repo that regenerates any
asset — no `scripts/` directory, no Pillow, no ImageMagick, and the one Python tool
(`tools/seeds/seeds.py`, section 2) writes seed ids, not assets. If one is added, it belongs in this
section in the same change.

### Not evidenced

Nothing else was found. Specifically: no Python is used anywhere in this repo beyond the seed
validator under `tools/seeds/` (section 2), no vendored binaries exist, and no system library is
linked against. If you hit a missing tool that is not on this page,
that is a bug in this page — fix it here in the same change (`documentation-§7`,
`documentation-§5`).

---

## 4. Am I set up correctly?

Run these from the repo root. The first three and the fifth must be green; the fourth is a report, not a gate.

```sh
lua5.1 tests/run.lua                                    # headless suite — exits non-zero on failure
KA0S_KIT_CLIENT=forever lua5.1 tests/run.lua            # the same suite as WoW Forever (clients-§6)
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .    # lint — must be 0 warnings, 0 errors
bash tests/_kit/run-automated-tests.sh --suite complexity   # sighted complexity report (automated-tests-§3)
python3 -m pytest -q tools/seeds                        # the seed validator's offline tests (docs/validate-seeds.md)
```

The first three and the fifth are the commit gate (`CLAUDE.md` → Gate): the addon serves Retail and WoW Forever, so the suite gates under
both kit profiles, and the gate runs the first two again with `--jobs auto` (no extra install; [`docs/testing.md`](./docs/testing.md#suite-order-and---jobs)). The fourth is the **release** checkpoint — regenerate
a full automated-test bundle and read its diff before tagging; it never gates a commit. Full detail, and
the vendored-copy diff to run after any re-vendor, in [`docs/testing.md`](./docs/testing.md). The fifth is the
seed validator's own suite, part of [`docs/validate-seeds.md`](./docs/validate-seeds.md)'s gate and, since SF-GATE-01, of the commit gate too.
