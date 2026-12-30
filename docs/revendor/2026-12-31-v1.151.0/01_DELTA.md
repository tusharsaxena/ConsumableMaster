Delta: LibKa0s v1.150.0 -> v1.151.0

Run by `/dev-copilot:wow-pre-release` (step `libka0s`). The tag resolves to `ac03634a` in `../LibKa0s`. It was a local tag
on this day, not pushed yet.

## Base

`grep -n 'Bundles' CLAUDE.md` names v1.150.0. So does `CLAUDE.md` at the last commit that touched either payload
(`git log -1 -- libs/LibKa0s tests/_kit` gives `9c6a92a`). The last bundle's base, v1.149.0, is what `9c6a92a^` carried,
so it needs no correction. The walk over every vendored tag against `docs/revendor/` finds none unrecorded, so no span
bundle is owed.

## Payload before the copy

`diff -rq` of `git archive v1.150.0` against `libs/LibKa0s/` and `tests/_kit/`: only the undeclared icons, the sounds and
the ten Forever files are missing here. Nothing had forked.

## Per-file minors

Read from every file of the tag's `LibKa0s.xml`. Two moved and two are new:

| File | Old | New |
|---|---|---|
| `Options.lua` | 43 | 44 |
| `OptionsWidgets.lua` | 49 | 50 |
| `OptionsSaveBox.lua` | (new) | 1 |
| `WidgetsSaveBox.lua` | (new) | 1 |

No file this addon ships is behind the tag, so there is no cross-major skew.

## Test kit

Revision 84 at both tags (`Kit.VERSION`), and `diff -rq` of the two `testkit/` folders is empty.

## Contract changes under the majors this addon looks up

`Options` and `Widgets` are both looked up. Read from the diff of the two `docs/api/Options/` documents (v1.149.0's, still
current at v1.150.0, and v1.151.0's) and from the `CHANGELOG.md` block v1.151.0.

- **A host calls `O.DropSaveDrafts()` when its profile is changed, copied or reset.** New, and owed by every consumer.
  `core/ConsumableMaster.lua`'s `RegisterProfileCallbacks` had no such call.
- **Every `dialogControl = "EditBox"` row is a save box.** This addon has no such row:
  `grep -rnE 'dialogControl|EditBox' core settings modules defaults` finds one EditBox, a name in a list of stubbed Skin
  members (`core/SkinSetup.lua:694`).
- **`O.RestoreDefaults` and `O.RestoreAllDefaults` forget unsaved text.** This addon calls neither.

No `__Attach*` call site exists in this addon.

## Blockers

Two, each with one right fix, both made in the commit that carries the payload:

- The missing `O.DropSaveDrafts()` call. The owner approved it before the run.
- `tests/test_libka0s.lua` lists the files of the Options major, so it needs a row for `OptionsSaveBox`.

No suite pins `Options` 43 or `OptionsWidgets` 49. The harness reads its load list from `LibKa0s.xml`. No suite expects the
whole icon catalog.

## Declarations

- **Icons:** kept. The save box draws `confirm`, which is declared. No Lua that draws an icon has changed since `9c6a92a`.
- **Forever:** `no.` kept. No Lua reads a Forever-only member; every match is a comment naming a source. No TOC line names
  `LibKa0sForever.xml`.
