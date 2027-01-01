# ConsumableMaster: version proposal, 2027-01-02

Carried from the record of 2027-01-01: nothing but documents changed since.

Base: 2.2.0 (the TOC at 2.2.0-release). Proposed: **2.3.0 (minor)**. The owner confirms it; no version is saved in the attempt file.

Set by:

- 51c571156c "SET-D2: Empty button opacity for a button with nothing to use": adds default key(s) emptyAlpha
- 8523c35e23 "SET-D1: size and place settings for the stack count": adds default key(s) countOffsetX, countOffsetY, countPoint, countSize
- b69f023827 "RV-CM: re-vendor LibKa0s v1.148.0 and add Tool window scale": adds default key(s) toolScale

The diffs bear these out: each is a new default and a settings row a player can use. Nothing raised or lowered the helper's level. No default was removed, no slash verb was removed or renamed, no migration step changed, and there is no `NS.API` surface. 1b16027992 drops the `ConsumableMasterProbeDB` global, a developer probe store whose records moved in 2.0.0, so it breaks nothing for a player. 79dfdf9 and 5836944 remove ten internal names nobody called, which is patch level. `proposal.flags` is empty.

| Commit | Level | Reason |
|---|---|---|
| 05f8ca7e13 Record release checklist 2027-01-01 | none | touches only paths .pkgmeta ignores |
| 29f1b3be01 Smoke tests: the open release checks passed, the owner's word 2027-01-01 | none | touches only paths .pkgmeta ignores |
| 82de329eb7 Record release checklist 2027-01-01 | none | touches only paths .pkgmeta ignores |
| 1f4ccdbe09 Record automated tests 20270101-130208 for 2.3.0 | none | touches only paths .pkgmeta ignores |
| 20b2bc0b17 Debug coverage 2027-01-01, second check: nothing to fix | none | touches only paths .pkgmeta ignores |
| 58369442bb DEAD:addon:unused-exports: drop KCM.Settings.PANEL_TITLE too | patch | player files changed, nothing new named |
| fb442f8720 Record release checklist 2027-01-01 | none | touches only paths .pkgmeta ignores |
| 9a85bbe5f0 Record automated tests 20270101-114759 for 2.3.0 | none | touches only paths .pkgmeta ignores |
| c0b08d87c0 Debug coverage 2027-01-01: nothing to fix | none | touches only paths .pkgmeta ignores |
| 79dfdf977e DEAD:addon:unused-exports: remove the nine exports nothing uses | patch | player files changed, nothing new named |
| cc79e00873 Pre-release: the owner's answers to the last list, 2027-01-01 | none | touches only paths .pkgmeta ignores |
| bdd6282e23 Docs: ask about the nine exports nothing uses | none | touches only paths .pkgmeta ignores |
| 6b525c6693 Record release checklist 2027-01-01 | none | touches only paths .pkgmeta ignores |
| 3d5735c248 Record automated tests 20270101-031607 for 2.3.0 | none | touches only paths .pkgmeta ignores |
| 8082af30ba README: the configuration line is one sentence (documentation-§1 item 5) | patch | player files changed, nothing new named |
| 8bc152a904 Docs: the debug page names the [TIMING] lines and what keeps them quiet | none | touches only paths .pkgmeta ignores |
| 3345aed795 Test and sim re-look 2026-12-31, third: nothing to fix | none | touches only paths .pkgmeta ignores |
| 7de925d521 Debug coverage 2026-12-31, third check: nothing to fix | none | touches only paths .pkgmeta ignores |
| 48cb560eeb DC-1: time the Macros page's first draw and tab changes only | patch | player files changed, nothing new named |
| b4686ae43f CM-114: record the five perf ceilings the settings review raised | none | touches only paths .pkgmeta ignores |
| 708b2016ee Pre-release: the owner's answers to the last list, 2026-12-31 | none | touches only paths .pkgmeta ignores |
| de7e718c56 README: name Tool window scale, the stack count and Empty button opacity | patch | player files changed, nothing new named |
| 0edaf7a005 Docs: sync with the save box removal and the Buttons tab's quiet log | none | touches only paths .pkgmeta ignores |
| a169b910f8 Test and sim re-look 2026-12-31, second: nothing to fix | none | touches only paths .pkgmeta ignores |
| a1740ad290 Debug coverage 2026-12-31, second check: the slot list measured, one new finding | none | touches only paths .pkgmeta ignores |
| ffa5d75f6d DC-1: log the open Buttons tab's slot list only when it changes | patch | player files changed, nothing new named |
| 00c193fec2 Settings review 2026-12-31, second: nothing new against v2.154.0 | none | touches only paths .pkgmeta ignores |
| 92ba15f4c7 Standards audit 2026-12-31 against v2.154.0: minor deviations | none | touches only paths .pkgmeta ignores |
| d9ba63db61 Docs: quirks catalogs restamped to standard v2.154.0 | none | touches only paths .pkgmeta ignores |
| 17062cdca5 Pre-release: the owner's answers to the second list, 2026-12-31 | none | touches only paths .pkgmeta ignores |
| bc0a206803 SB-SET: Re-vendor LibKa0s v1.152.0, and take out what the save box asked for | patch | reads as a fix, re-vendor or wording change |
| a9a16958d3 Split the profile handler, which the save box call took over CCN 15 | patch | player files changed, nothing new named |
| 866343945e README: the skin and fade facts match the code | patch | player files changed, nothing new named |
| be26677f79 Docs: sync with the 2026-12-30 settings, debug and reset work | none | touches only paths .pkgmeta ignores |
| 4a1cc9faa7 TS-1 + TS-2 + TS-3: Test and sim re-look 2026-12-31 | patch | player files changed, nothing new named |
| abe1b3239b Debug coverage 2026-12-31: the approved rows measured, one new finding | none | touches only paths .pkgmeta ignores |
| ad2ebe900b DC-1 + DC-2 + DC-3 + DC-4 + DC-5 + DC-6 + DC-7 + DC-8 + DC-9 + DC-10 + DC-11 + DC-12 + DC-13 + DC-14 + DC-15: Build the approved debug coverage rows | patch | player files changed, nothing new named |
| 53975d9e93 Settings review 2026-12-31: every element covered, no questions | none | touches only paths .pkgmeta ignores |
| 53b653bea4 SET-D3: write down what is fixed on purpose | none | touches only paths .pkgmeta ignores |
| 827017081e SET-D10 + SET-D11: the words of the Macros and Stat Priority pages | patch | player files changed, nothing new named |
| b2137f55a3 SET-D9: the words of Macro Bar > Flyout | patch | player files changed, nothing new named |
| ecca7e50fc SET-D8: the words of Macro Bar > Text | patch | player files changed, nothing new named |
| a9ab252faf SET-D6 + SET-D7: the words of Macro Bar > Bar appearance and Button appearance | patch | player files changed, nothing new named |
| 935776519f SET-D5: the words of Macro Bar > Layout | patch | player files changed, nothing new named |
| 9ec877b508 SET-D4: the words of Macro Bar > General | patch | player files changed, nothing new named |
| 51c571156c SET-D2: Empty button opacity for a button with nothing to use | minor | adds default key(s) emptyAlpha |
| 8523c35e23 SET-D1: size and place settings for the stack count | minor | adds default key(s) countOffsetX, countOffsetY, countPoint, countSize |
| 3496924f5d CM-113: name docs/pre-release-checklist/ in the documentation map | none | touches only paths .pkgmeta ignores |
| 0833c0df3c CM-112: draw the flyout arrow from the LibKa0s catalog | patch | player files changed, nothing new named |
| 78a171b95b CM-111: move the Macros page resets out of settings/Category.lua | patch | player files changed, nothing new named |
| 2eb6a0313e CM-104: assert the disabled-state zeros over handlers that run | none | touches only paths .pkgmeta ignores |
| 1b16027992 CM-110: drop the third SavedVariables global | patch | player files changed, nothing new named |
| 7fdc1a5dd7 Re-vendor LibKa0s v1.151.0 | patch | reads as a fix, re-vendor or wording change |
| e0eae27ded Seeds: re-validated against 12.1.7.71586 (retail) and 1.60.1.71619 (forever) | patch | player files changed, nothing new named |
| 2d655e08d7 Docs: the pre-release docs step, held back while the seed rulings were open | none | touches only paths .pkgmeta ignores |
| c90e0ec693 Pre-release: LibKa0s findings filed upstream | none | touches only paths .pkgmeta ignores |
| 896a0100d2 Pre-release: the owner's answers of 2026-12-31 | none | touches only paths .pkgmeta ignores |
| 89c12b980e Record release checklist 2026-12-31 | none | touches only paths .pkgmeta ignores |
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

## Release notes, drafted by the chain's version step

- Added settings for the stack count on the macro bar and its flyouts: its size, the point of the button it sits at, and its offsets, all under Macro Bar > Button appearance<br>- Added **Empty button opacity**, which fades a button's icon while its macro has nothing to use<br>- Added a **Tool window scale** slider on General > Window that sizes the addon's own windows, such as the debug console and the skin picker, from half size to double<br>- Added new items to the built-in lists: on Retail, five stat meals, Smuggler's Enchanted Edge, the lower quality of Vantus Rune: Radiant and both qualities of Vantus Rune: Tides; on WoW Forever, Flask of Natural Accuracy

The words are the version step's, not the owner's, and have not changed since this morning's draft. The de-AI pass ran on that draft and was not run again.

Perf sentence: none. All four suites covered this release (`docs/automated-tests/20270101-130208/`).
