# Candidates: LibKa0s v1.150.0 -> v1.151.0

Read from the library's `CHANGELOG.md` block v1.151.0 and its `docs/api/Options/` and `docs/api/Widgets/` documents.

## Delivered by the copy alone

Nothing a player sees. The save box draws on text rows, and this addon has none.

## Owed, not offered

`O.DropSaveDrafts()` in the profile handler: see *Blockers* in `01_DELTA.md`.

## Candidates

None.

| Surface | Why it is not a candidate |
|---|---|
| `W.SaveBox` (WidgetsSaveBox 1) and `O.SaveBox` (OptionsSaveBox 1) | They are for a one-line box a host makes itself and whose text is stored. This addon makes none. The Add an item or spell line is the library's own `IdInput`, with its own Add button (`settings/CategoryAddByID.lua`) |
| `row.draftKey` | For a text row with no path. There is no text row |

The majors this addon ships unused (`CLAUDE.md`, *Vendored payload*) did not move in this range, so none is offered again.
