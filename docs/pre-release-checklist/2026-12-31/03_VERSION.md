# ConsumableMaster: version proposal, 2026-12-31

Base: 2.2.0 (the TOC at 2.2.0-release). Proposed: **2.3.0 (minor)**. The owner confirms it; no version is saved in the attempt file.

Set by b69f023827 "RV-CM: re-vendor LibKa0s v1.148.0 and add Tool window scale". The diff bears it out: `general.toolScale` is a new default (`defaults/Profile.lua:226`) and a new settings row a player can use. Nothing raised or lowered the helper's level. No setting, slash verb or API member was removed or renamed, so it is not major. `proposal.flags` is empty.

| Commit | Level | Reason |
|---|---|---|
| b785d10ad0 Test and sim re-look 2026-12-30: nothing to fix, 1 question | none | touches only paths .pkgmeta ignores |
| 1506f6e249 Debug coverage 2026-12-30: 15 findings, 3 for the library, 18 questions | none | touches only paths .pkgmeta ignores |
| fa33a6539e Seeds: freeze 12.1.7.71586 (retail) and 1.60.1.71619 (forever), 19 questions | none | touches only paths .pkgmeta ignores |
| bc06254a72 Settings review 2026-12-30: coverage, layout and words, 12 questions | none | touches only paths .pkgmeta ignores |
| c995162f4d Standards audit 2026-12-30: 7 deviations against v2.153.1 | none | touches only paths .pkgmeta ignores |
| 9c6a92a271 Re-vendor LibKa0s v1.150.0 | none | touches only paths .pkgmeta ignores |
| 582b8ce5ee Docs: quirks catalog at standard v2.153.1, with the right AbbreviateNumbers call | none | touches only paths .pkgmeta ignores |
| a8b9d15b84 R2-CM: re-vendor LibKa0s v1.149.0 and name this addon's own tool windows | patch | reads as a fix, re-vendor or wording change |
| 5bcb39bfc6 Smoke: the owner passed the 2 checks of the 2026-12-28 issue batch | none | touches only paths .pkgmeta ignores |
| b69f023827 RV-CM: re-vendor LibKa0s v1.148.0 and add Tool window scale | minor | adds default key(s) toolScale |
| 96a5364028 Link the README's License, Standard and Tests badges (LibKa0s#174) | patch | player files changed, nothing new named |
| b20097f449 Re-vendor LibKa0s v1.145.0: no change in game | patch | reads as a fix, re-vendor or wording change |
| 4fa7940fb0 Re-vendor LibKa0s v1.144.0: WebP is binary, no change in game | none | touches only paths .pkgmeta ignores |
| e2bc6c6776 Showcase: publish to CurseForge | patch | player files changed, nothing new named |
| c31a62ca32 Showcase: render the deck | none | touches only paths .pkgmeta ignores |
| 2b48e207af Re-vendor LibKa0s v1.143.0: no visible change | patch | reads as a fix, re-vendor or wording change |

## Release notes, drafted by this check

- Added a **Tool window scale** slider on General → Window. It resizes the debug console and its copy window, the performance window, the icon browser and the skin picker, from half size to double<br>- Master scale, the fade durations, the macro bar's border settings and others like them now say their default in the tooltip

From b69f023 and a8b9d15, read over the 16 commits since 2.2.0-release. There are two highlights, not three to five: nothing else in the range changes anything in game. The de-AI pass ran over the cell. Any accepted question that changes the addon makes these notes stale.

Perf sentence: none. This addon ships `tests/perf.lua`, and no release battery has run yet.
