# 01. Current state: Ka0s Consumable Master (2026-12-30)

**Standard audited against:** Ka0s WoW Addon Standard **v2.153.1** (2026-12-30).

**Standard source:** the sibling checkout `../WowAddonStandards` at `2a41941c8c3a2b9353ee26bb52b428234448a5c8`.
`git status --porcelain` printed nothing and `HEAD` equals `git ls-remote origin refs/heads/master`.
No fetched copy existed, so there was no third diff to run.

**Tree audited:** `9c6a92a2717f8e8e248ef1eedd5b1c4a635db8cf`, branch `feat/2026-12-30-pre-release`, clean.
The previous audit is `docs/audits/2026-12-08/` (standard v2.127.0).

**Repo kind:** addon. The detector and `standards/ADDONS.md:24` agree: Clients `Retail · Forever`,
launcher entries Enabled · Locked (the macro bar), skin picker preview `unlock`. The whole standard
and the whole `AUDIT.md` playbook bind.

**Deviation prefix:** `CM-`, reused. New IDs start at `CM-110`.

## Section by section

| Section | State | Result |
|---|---|---|
| `layout` | 0 authored `.lua` files over 1500 lines; 8 in the 1000 to 1500 band. `media/` holds logos and screenshots only. | Meets |
| `toc-file` | One TOC, dual Interface line, IconTexture is a 128x128 32-bit type 2 TGA, `libs\LibKa0s\LibKa0s.xml` listed once. `## SavedVariables:` declares three globals (`ConsumableMaster.toc:15`). | `CM-110` |
| `library-stack` | LibKa0s v1.150.0, declared in root `CLAUDE.md`. Payload and test kit match the tag, apart from what the icons and forever lines leave out. Every consumed major goes through a setup file with a stub. The flyout arrow is Blizzard art. | `CM-112` |
| `architecture` | AceAddon-promoted private namespace; message names are constants in `core/Bus.lua`. | Meets |
| `savedvariables` | `KCM.SCHEMA_VERSION = 8` (`core/Database.lua:46`) with a step table; the per-profile stamp is the runner's. No retained history, so the retention rule has nothing to bind to; the 30-day discovered-item sweep (`modules/Selector.lua:633`) is a cache. | Meets |
| `options-ui` | Library options with composed blocks; the stub answers the load-time members. No settings bundle exists yet, which is the settings step's item and not a finding. | Meets, with one ratified row |
| `standalone-windows`, `frame-layering`, `skinning` | One close-button wrapper (`core/CoreSetup.lua`), strata through `LAYERS`, icons cropped through `KCM.CropIcon`, fades through the library. | Meets |
| `preview-mode` | Exempt: the unlocked bar is the preview. | Not applicable |
| `launcher` | Left click opens the panel, right click opens the menu, in either state. No binding is shipped. | Meets |
| `slash-commands` | One latch, two holds. The stand-down measured clean (see `03_EVIDENCE.md`). The conformance suite has two weak steps. | `CM-104` |
| `localization` | English-only tooltip parsing. | Ratified row |
| `events-frames-taint` | One `HookScript`, on the addon's own button. No chat sent as the player. | Meets |
| `public-api` | No public surface. | Not applicable |
| `compat` | Two direct `GetItemCount` reads. | Ratified row |
| `clients`, `client-quirks`, `forever-quirks` | Both quirks files present, both stamped v2.153.1, both blocks byte-equal to their source. | Meets |
| `debug-logging` | Console, change gates and both diagnostics forms are the library's. `KCM.DebugQuiet` is gone. | Meets |
| `packaging`, `line-endings`, `lint` | Every root entry covered; 0 strays from the CRLF pin; luacheck 0/0. | Meets |
| `testing` | 1767 passed, 1 declared skip, on both client profiles. | Meets, apart from `CM-104` |
| `performance` | 54 offline budget checks, 0 over. | Meets |
| `automated-tests` | Runner vendored, records present. Six watch-list files are past their shelf life. | `CM-111`, `CM-95` |
| `documentation` | README, Tier 1 and Tier 2 complete; four map tables. The hub is 484 lines, and one frozen store is not named. | `CM-106`, `CM-113` |
| `audit-review-history` | 103 vendored tags, all recorded. One register row's trigger has fired. | `CM-110` |
| `versioning-git`, `releasing` | See the note on 2.2.0 in `02_DEVIATIONS.md`. | Observation |
| `naming-cheatsheet`, `anti-patterns` | Only the shapes filed above (#53, #63). | See rows |

## Subsystems

The debug console, options toolkit, slash dispatcher, perf harness and test framework are LibKa0s
modules here. What the addon owns is a descriptor and a stub for each. None is missing.

## Register (read first)

`docs/ARCHITECTURE.md` `## Documented deviations` has four rows:

| Rule | Subject | Verdict |
|---|---|---|
| `localization-§4` | English tooltip-text parsing | Stands |
| `compat` | `GetItemCount` read at two sites | Stands |
| `toc-file-§2` | Third SavedVariables global | **Its trigger has fired: `CM-110`** |
| `options-ui-§1` | Library-absent `/cm enable` and `/cm disable` refuse | Stands |

Issue store: open #3, #4, #7, #8, #9, #11, all triaged enhancements. No declined MUST or SHOULD lacks a
register row.
