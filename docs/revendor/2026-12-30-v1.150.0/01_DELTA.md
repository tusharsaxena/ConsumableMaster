Delta: LibKa0s v1.149.0 -> v1.150.0

Run by `/dev-copilot:wow-pre-release` (step `libka0s`). The tag resolves to `a3048753` in `../LibKa0s`.

## Base

`grep -n 'Bundles' CLAUDE.md` names v1.149.0. So does `CLAUDE.md` at the last commit that touched either payload
(`git log -1 -- libs/LibKa0s tests/_kit` gives `a8b9d15`). The last bundle's base, v1.148.0, is what `a8b9d15^`
carried, so it needs no correction. The walk over every vendored tag against `docs/revendor/` finds none
unrecorded, so no span bundle is owed.

## Payload before the copy

`diff -r` of `git archive v1.149.0` against `libs/LibKa0s/` and `tests/_kit/`: only the undeclared icons, the sounds
and the ten Forever files are missing here. Nothing had forked.

## Per-file minors

Read from every file of the tag's `LibKa0s.xml` and `LibKa0sForever.xml`. One moved, and it is pruned here:

| File | Old | New | Here |
|---|---|---|---|
| `ForeverDBCreatures.lua` | 5 | 6 | Not shipped (`LibKa0s forever: no.`) |

No file this addon ships is behind the tag, so there is no cross-major skew.

## Test kit

Revision 83 -> 84 (`Kit.VERSION`, `tests/_kit/framework.lua:20`). `degradation.lua` lists `RecipeTaught` among the members
a ForeverDB stand-in answers nil to. Both payloads move in one commit.

## Contract changes under the majors this addon looks up

None. `git -C ../LibKa0s diff --stat v1.149.0 v1.150.0 -- LibKa0s` names one file, `ForeverDBCreatures.lua`, and no
Lua here looks up `LibKa0s-ForeverDB-1.0`.

## Blockers

None. No suite pins `ForeverDBCreatures` 5 or `KIT_VERSION` 83 (`tests/test_macrobar_display.lua:328` asks for 73 or later).
No suite expects the whole icon catalog.

## Declarations

- **Icons:** kept. The library-drawn table in `docs/releasing.md` is the same at both tags, and no Lua here has changed
  since `a8b9d15`, so the evidence for the line has not moved.
- **Forever:** `no.` kept. No Lua reads a Forever-only member; every match is a comment naming a source. No TOC line names
  `LibKa0sForever.xml`.
