# ConsumableMaster: owed before the release, 2027-01-01

## The owner, in game

**Load check (B7).** REL-LOAD-1, `docs/smoke-tests.md:1165`:

- **Retail:** log in, then `/reload`. The recorded pass is dated 2026-12-25, before the last tag.
- **WoW Forever:** the same, for the same reason.

**Smoke checks new since 2.2.0-release (B8).** All 25 are blank:

- DISC-10 `docs/smoke-tests.md:324` (new since tag): The 2026-12-30 seed additions classify where they were seeded
- DISC-11 `docs/smoke-tests.md:326` (new since tag): Both qualities of each Vantus Rune work
- PRIO-36 `docs/smoke-tests.md:400` (new since tag): The words of the Macros and Stat Priority pages
- BAR-49 `docs/smoke-tests.md:500` (id line changed since tag): The strip sits on the edge the bar grows away from
- BAR-54 `docs/smoke-tests.md:510` (new since tag): The flyout arrow is the shared chevron
- BAR-55 `docs/smoke-tests.md:512` (new since tag): The stack count's size and place
- BAR-56 `docs/smoke-tests.md:514` (new since tag): An empty button's opacity
- BAR-57 `docs/smoke-tests.md:516` (new since tag): The words of the General tab
- BAR-58 `docs/smoke-tests.md:518` (new since tag): The words of the Layout tab
- BAR-59 `docs/smoke-tests.md:520` (new since tag): The Background rows of Bar appearance follow their switch
- BAR-60 `docs/smoke-tests.md:522` (new since tag): The words of the Button appearance tab
- BAR-61 `docs/smoke-tests.md:524` (new since tag): The Text tab follows Show button labels
- BAR-62 `docs/smoke-tests.md:526` (new since tag): The Flyout tab follows Enable flyout
- BAR-63 `docs/smoke-tests.md:528` (new since tag): The count and empty-button settings on the unlocked bar, at their ends
- DIAG-47 `docs/smoke-tests.md:682` (new since tag): A login upgrade and sweep wait for logging
- DIAG-48 `docs/smoke-tests.md:684` (new since tag): The log says why an item was passed over
- DIAG-49 `docs/smoke-tests.md:686` (new since tag): The log says whether the bar shows
- DIAG-50 `docs/smoke-tests.md:688` (new since tag): A deleted profile is logged
- DIAG-51 `docs/smoke-tests.md:690` (new since tag): A color drag is limited and ends right
- DIAG-52 `docs/smoke-tests.md:692` (new since tag): Retail: poisons that cannot be read
- DIAG-53 `docs/smoke-tests.md:694` (new since tag): An open settings list is quiet
- DIAG-54 `docs/smoke-tests.md:696` (new since tag): The AIO and Poison tabs are quiet while open
- FOREVER-28 `docs/smoke-tests.md:902` (new since tag): The Stamina flask seed classifies and ranks
- PROBE-12 `docs/smoke-tests.md:970` (new since tag): An update keeps the probe's records
- FADE-15 `docs/smoke-tests.md:1142` (new since tag): The scale tooltip names this addon's own windows

## The owner, a decision

- The version: 2.3.0 (minor), and its notes. See `03_VERSION.md`.
- W1: 11 older blank smoke checks (`01_CHECKLIST.md`).
- W2: enhancements #11, #9, #8, #7, #4 and #3 are open. This release adds settings for what #9 and #8 ask, in part.
- W3: the screenshots predate the new flyout arrow, the stack count settings, *Empty button opacity* and *Tool window scale*.
- W7: three debug rows wait for LibKa0s. Nothing to do in this addon.

## A command

- `/dev-copilot:sync-docs`, which puts the dead exports to the owner: remove, or keep (B13). `prerelease.py holds --step docs` prints `holds`, so a plain pre-release run would skip that step; run it by name.
  - `modules/MacroBarButton.lua:58`: `BB.BorderTexture`: no caller in the addon or its tests. Its comment says it is "shared with modules/MacroBar.lua's backdrop", which no longer names it, and `docs/module-map.md:760` still lists it as a public function
  - `modules/Poison.lua:354`: `P._ResetState`: called a test seam, and no test calls it
  - `settings/CategoryPools.lua:298`: `Page.ReorderWidgets`: published, and only the local function behind it is used
  - `modules/Ranker.lua:866, :868, :870, :872`: `R._scorers`, `R._rankedWeight`, `R._scoreByStatPriority`, `R._augAmount`: exposed "for tests / debug code", and neither uses them
  - Removing any of them changes Lua, so the battery (B4) and the debug check (B18) have to run again after it.
- `/dev-copilot:wow-screenshot-showcase`, if you want the screenshots refreshed (W3).

## The bump

- B12: `/dev-copilot:bump-version 2.3.0`, after the record reads ready.

## After the bump is merged and pushed

- B14: `/dev-copilot:wow-update-curseforge-project apply` (releasing-§4 step 6), then `/dev-copilot:wow-release-checklist after-bump commit`.
