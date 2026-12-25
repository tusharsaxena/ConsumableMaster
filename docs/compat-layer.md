# Compat layer

`core/Compat.lua` is the one seam between this addon and the client APIs Blizzard is moving from flat
globals into namespaces (`compat`). Feature modules call `KCM.Compat.X` and never the raw API, so a
rename is one edit in one file. Every rung is read at **call time**, never captured at load, so a
test can swap either rung and a client that lacks one falls through to the next.

Six members (`GetSpecialization`, `GetSpecializationInfo`, `GetSpellName`, `IsSecret`, and the
client helpers `ClientKey` and `ForClient`, wired by the WoW Forever port) are
`LibKa0s-Compat-1.0`'s, bound onto `KCM.Compat` by name. `ClientKey` is the one place the addon asks
which client it is on (clients-§3): `KCM.SEED_CLIENT` reads it once at load and `KCM.PerClient`
answers a `{ retail, forever }` pair's list for that client (clients-§5); `ForClient` gates every
category row in `defaults/Categories.lua` (clients-§4). Without the library both answer as Retail:
`ClientKey` the absent value nil, which the seed selection reads as Retail's lists, and `ForClient` a
stub that admits nil, `"both"` and any list naming `"retail"`. `KCM.SEED_CLIENT` also picks
`KCM.EMPTY_ICON`, the icon an empty-state macro stores: `7704166` (the cooking pot) on Retail,
`134328` (`inv_misc_note_02`) on WoW Forever, whose client has no file 7704166. The library documents them, and so does
[module-map.md → LibKa0s adoption](./module-map.md#libka0s-adoption). This page covers only the four shims the
addon owns itself.

| Shim | Wraps | Answers | Callers |
|---|---|---|---|
| `GetNumSpecializationsForClassID(classID)` | `C_SpecializationInfo.GetNumSpecializationsForClassID`, then the global | the spec count, or `0` when neither exists, because every caller loops `1..n` | `core/SpecHelper.lua`, `core/SlashCommands.lua`, `settings/StatPriority.lua` |
| `GetSpecializationInfoForClassID(classID, index)` | `C_SpecializationInfo.GetSpecializationInfoForClassID`, then the global | `specID, specName, ...`, or `nil` | the same three |
| `ClassIDs()` | `C_SpecializationInfo.GetAllClassIDs` on WoW Forever, else `1..GetNumClasses()` | a fresh array of the playable class ids, empty when neither answers. Forever's nine ids skip 6 and 10, and its `GetNumClasses` answers 9, so a `1..n` loop never reached the Druid (11) (CM-51, issue #51; [forever-quirks.md](./forever-quirks.md)) | `core/SpecHelper.lua` (`AllSpecs`, on both clients) |
| `GetItemInfo(item)` | `C_Item.GetItemInfo`, then the deprecated `GetItemInfo` global as a guarded fallback | every return the client gives, or `nil` with neither API or before the item's data streams in | `modules/Ranker.lua` (quality and item level, memoized per recompute pass), `core/TooltipCache.lua` (name and required level), `modules/KCMItemRow.lua` (the name fallback and the item link), `modules/Poison.lua` (`nameOf`, an unseeded poison rank's name for its family), `core/SeedProbeStore.lua` (`captureInfo`, the probe record's item fields), and the fallback rungs of `core/Classifier.lua` and `core/WeaponSlots.lua` behind `C_Item.GetItemInfoInstant` |

The two class-ID readers stay host code because this addon is their only consumer in the collection,
and the library takes a member only when two addons agree on it. `ClassIDs` is a host copy of KickCD's
`Compat.ClassIDs`: with two consumers, a `LibKa0s-Compat-1.0` member is the follow-up. `GetItemInfo` is host code because
the library carries no item resolver (LibKa0s's Compat document, *What is not here*).

## What still reads a client global directly

`GetItemCount`, in `modules/KCMItemRow.lua` (`refreshLabelText`) and as the fallback rung in `core/MacroDisplay.lua` (`MD.CountForID`).
That is a ratified deviation, and the `compat` row in
[ARCHITECTURE.md → Documented deviations](./ARCHITECTURE.md#documented-deviations) is its one home.

## Tests

`tests/test_compat.lua` covers each shim: the namespaced rung preferred, the global reached when the
namespaced call is absent, and the absent value when neither exists. `ClassIDs` is covered in
`tests/test_spectrees.lua`, beside the talent-tree specs it serves: Forever's `GetAllClassIDs`, else
`1..GetNumClasses`. `tests/test_ranker.lua` pins the
Ranker's use of the seam. It scores with the `GetItemInfo` global removed.
