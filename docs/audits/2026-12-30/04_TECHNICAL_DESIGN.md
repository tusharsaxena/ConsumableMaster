# 04. Technical design: Ka0s Consumable Master (2026-12-30)

## CM-110: drop the third SavedVariables global

**Before:** the TOC declares `ConsumableMasterProbeDB`, and `SP.InitStore` runs `SP.MigrateLegacy` at load.

**After:** the TOC declares `ConsumableMasterDB, ConsumableMasterPerfDB`. `SP.InitStore` only returns the
store. Remove:

- the TOC entry and its comment (`ConsumableMaster.toc:11-15`);
- the `.luacheckrc` global;
- `SP.LEGACY_GLOBAL`, `SP.MigrateLegacy` and the helpers only it uses, `adoptLegacy`, `mergeLegacy` and
  `keepNewerScan` (check each has no other caller);
- the migration cases and the "still declares" case in `tests/test_seedprobe.lua`, replaced by one that
  pins the two globals;
- the live mentions in `docs/schema.md`, `docs/module-map.md`, `docs/seed-probe.md`, and the register row
  (add a "Retired on" note);
- PROBE-11 in `docs/smoke-tests.md`, which can no longer pass as written.

**Risk:** very low. No release before 2.0.0 wrote the old global. A development checkout last run before
2026-12-08 would lose its probe records; `docs/seed-research/2026-11-27-forever/` already holds that capture.

## CM-112: the flyout arrow

**Before:** `ChatFrameExpandArrow`, an in-client triangle that the skin tint multiplies.

**After:** `KCM.Icon("chevron-right")`, falling back to the current texture when it answers `nil`. Add
`chevron-right` to the `LibKa0s icons:` line and bring its file from the vendored tag. It points right like
the current art, so `BL.IndicatorAnchor`'s rotations and their test stay as they are.

**Risk:** a visible change. A chevron is thinner than a triangle, so check it at small button sizes and in
every skin. If the owner prefers the triangle, keep it and file a `library-stack-§8` register row instead.
Two suites pin the art or the declared set and need updating (`tests/test_mediasetup.lua:139`).

## CM-111: the watch list

**Before:** six files re-accepted at each release.

**After:** `settings/Category.lua` loses the reset popup block (`KCM_RESET_CATEGORY`,
`KCM_RESET_MACROS_PAGE` and their helpers) to a new `settings/CategoryReset.lua`, listed in the TOC beside
it. That takes it back under 1300; it stays in the band. The five test files' dispositions in `RESULTS.md`
point at `CM-111`, owner: the addon's owner, revisited if one passes 1300.

**Risk:** the popup code uses file locals of `Category.lua`. Move it with its tests green before and after.

## CM-104: the disabled-state suite

**Before:** the zeros in "Disabled 6" cannot go red against a handler that writes, and "Disabled 8" counts
no shows.

**After:** in "Disabled 6", take the stored state, printed text and show count before the unconditional
loop, using KCM's own handlers as "Disabled 6b" does, and assert no change after each event. In
"Disabled 8", instrument the bar with `watchBar` and assert 0 shows after each click. Prove the first with a
temporary handler that writes, and name it in the `-- red under:` comment.

**Risk:** none to players; test-only.

## CM-113: the store list

**Before:** nine stores named. **After:** ten, with `docs/pre-release-checklist/` and what writes it.

## CM-106: hub size

**Before:** 484 lines. **After:** near 400, by moving *LibKa0s adoption* and *Reorder lists* (lines 272 to
304) and the longer part of *The disabled state is total* (157 to 191) into topic docs, each leaving a
summary and one link.

## CM-95

No design. The next release run writes the record.
