# 01. Current state: Ka0s Consumable Master (2026-12-31)

**Standard audited against:** Ka0s WoW Addon Standard **v2.154.0** (2026-12-31).

**Standard source:** network fetch from raw GitHub `master` (`AUDIT.md`, the index, every linked section,
`ADDONS.md`, `CHANGELOG.md`). The sibling checkout `../WowAddonStandards` was clean at
`e0d5927ba4b214e60a2c6542a2f2ed0e1246ba60`, and a `diff` of its `AUDIT.md` and section files against the fetched
ones was empty.

**Tree audited:** `d9ba63db616ac25c29d46f494c3c06c2e92ac44b`, branch `feat/2026-12-30-pre-release`, clean.
The previous audit is `docs/audits/2026-12-30/` (standard v2.153.1, at `9c6a92a`).

**Repo kind:** addon. The detector and `standards/ADDONS.md:24` agree: Clients `Retail · Forever`, launcher
entries Enabled · Locked (the macro bar), skin picker preview `unlock`. The whole standard binds.

**Deviation prefix:** `CM-`, reused. New IDs start at `CM-114`.

**How far this run read.** Every mechanical check was run again on this tree; no result is carried over from
the last bundle. `AUDIT.md`, the source, TOC and settings changes since `9c6a92a`, and the hub's sections from
Settings Schema on were read. The standard's section files were not each read end to end: they were read
through `AUDIT.md`'s checks, the v2.153.1 to v2.154.0 change list, and `options-ui-§24` to `options-ui-§35` and
`performance-§13` directly. A section marked "Meets" below rests on that.

## Section by section

| Section | State | Result |
|---|---|---|
| `layout` | 0 of the authored `.lua` files over 1500 lines; 8 in the 1000 to 1500 band, the largest `core/ConsumableMaster.lua` at 1243. | Meets |
| `toc-file` | One TOC, dual Interface line, 128x128 32-bit TGA icon, `libs\LibKa0s\LibKa0s.xml` once. Two SavedVariables globals. | Meets (`CM-110` closed) |
| `library-stack` | LibKa0s v1.152.0. Payload and test kit match the tag, apart from what the icons and forever lines leave out. The flyout arrow is the catalog's `chevron-right`. | Meets (`CM-112` closed) |
| `architecture` | AceAddon private namespace; message names are constants in `core/Bus.lua`; every schema write through one seam; registries and non-setting state named in `docs/schema.md`. | Meets |
| `savedvariables` | `KCM.SCHEMA_VERSION = 8` with a step table. The new `macroBar.*` keys have defaults, so no step is owed. | Meets |
| `options-ui` | Library options with composed blocks, and a closed settings bundle per run (`docs/settings/2026-12-30/`, `2026-12-31/`). Two settings and two wording changes raised perf ceilings with no register row. | `CM-114`, and one ratified row |
| `options-ui-§36`, save boxes (new in v2.154.0) | No settings page has a save box. The addon has no window with a text box of its own, so the windows half has nothing to bind to. | Meets |
| `standalone-windows`, `frame-layering`, `skinning` | One close-button wrapper (`core/CoreSetup.lua:243`), strata through `LAYERS`, fades through the library, no strata literal. | Meets |
| `preview-mode` | Exempt: the unlocked bar is the preview. | Not applicable |
| `launcher` | Left click opens the panel, right click the menu, in either state. | Meets |
| `slash-commands` | One latch, two holds. The stand-down measured clean, with a slider or color drag in flight as well. The conformance suite now asserts what steps 6 and 8 ask. | Meets (`CM-104` closed) |
| `localization` | English-only tooltip parsing. | Ratified row |
| `events-frames-taint` | One `HookScript`, on the addon's own button. No chat sent as the player. | Meets |
| `public-api` | No public surface. | Not applicable |
| `compat` | Two direct `GetItemCount` reads. | Ratified row |
| `clients`, `client-quirks`, `forever-quirks` | Both quirks files present and stamped v2.154.0. | Meets |
| `debug-logging` | Console, change gates and both diagnostics forms are the library's. | Meets |
| `packaging`, `line-endings`, `lint` | 0 strays from the CRLF pin; luacheck 0/0. | Meets |
| `testing` | 1802 passed, 0 failed, 1 declared skip, on both client profiles. | Meets |
| `performance` | 54 offline budget checks, 0 over. | Meets, see `CM-114` for how three of the ceilings moved |
| `automated-tests` | Runner vendored, records present, long-lived watch entries tracked as `CM-111`. | `CM-95` |
| `documentation` | README, Tier 1 and Tier 2 complete; four map tables, every live doc in them once. The hub is 490 lines. | `CM-106` |
| `audit-review-history` | 105 vendored tags, all recorded. | Meets |
| `versioning-git`, `releasing` | 54 commits since `2.2.0-release`; no version was looked at beyond that. | Meets |
| `naming-cheatsheet`, `anti-patterns` | Nothing beyond the rows filed. | Meets |

## Subsystems

The debug console, options toolkit, slash dispatcher, perf harness and test framework are LibKa0s modules
here. What the addon owns is a descriptor and a stub for each. None is missing.

## Register (read first)

`docs/ARCHITECTURE.md` `## Documented deviations` has three rows, and all three stand: `localization-§4`,
`compat` and `options-ui-§1`. The `toc-file-§2` row was retired on 2026-12-31 with `CM-110`.

Issue store: open #3, #4, #7, #8, #9, #11, all triaged. No declined MUST or SHOULD there lacks a register row.
