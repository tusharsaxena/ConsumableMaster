# 04 Execution plan

One commit per adopted candidate, after the re-vendor commit (`32c665b`). Each: the characterization or red test first,
then the code, then `luacheck .` 0/0, `lua tests/run.lua` green under Retail and `KA0S_KIT_CLIENT=forever`, `pytest
tools/seeds`, the 1500-line cap, `docs/test-cases.md` and the README `[Tests]` badge when the count moves, CRLF per `git
check-attr eol`. `libs/` and `tests/_kit/` are not touched again.

## B1. `O.RefuseInCombat` (commit 1)

- **Files:** `settings/Category.lua` (`resetMacrosPage`, the page's `defaultsAction`, `promptResetCategory`,
  `KCM_RESET_CATEGORY.OnAccept`), `settings/General.lua` (the *Reset all priorities* button's `onClick`,
  `KCM_RESET_PRIORITIES.OnAccept`), `settings/OptionsSetup.lua` (the degraded arm answers `RefuseInCombat` false, so no
  page code needs a feature probe), a new suite `tests/test_refuse_in_combat.lua`.
- **Test first:** in combat (the mock's lockdown on), each of the three presses opens no popup and each of the three
  accepts writes nothing (the Macros page rows and lists, a category's bucket, the priorities and `statPriority` keep their
  values), the refusal goes through `O.RefuseInCombat` with its kind and subject, and the host prints no sentence of its
  own; out of combat each press opens its popup and each accept writes as before. Red before the change: the category
  and priorities presses open in combat, and the accepts write or print the host's own sentence.
- **Proves:** the refusal is the library's, on both halves.

## B2. Composer `needs` (commit 2)

- **Files:** `settings/MacroBar.lua`; the suite that pins Macro Bar tooltips.
- **Test first:** every row the *Shaded band color* pair emits ends ` Needs Enable flyout.`, every row the *Background
  color* pair emits ends ` Needs Show background.`, every row the label `FontGroup` emits ends ` Needs Show button
  labels.`, and the host-written companion rows passed as their `extra` end the same way; no row gains `disabledIf`.
- **Proves:** the exact bytes of each tooltip tail.

## B3. `O.PageHeader{ layout = "Flow" }` (commit 3)

- **Files:** `settings/Category.lua`, `tests/test_empty_macro_icon.lua`.
- **Test first:** the band is drawn through `PageHeader` with `layout = "Flow"`; the chooser is drawn into the group the
  library hands the builder (the third argument), and the host acquires no `SimpleGroup` of its own and sets no
  `OnSizeChanged`; a re-render still repaints the preview.
- **Proves:** the chooser's parent is the library's group.

## B4. `Kit.expose`'s simulator (commit 4)

- **Files:** `tests/test_macrobar_display.lua`.
- **Proof:** the two secret cases pass unchanged with `Secrets = h`, and a guard case asserts `h.secret` and
  `h.installSecretValue` are the kit's.

## B5. The out-of-scope sentence (commit 5)

- **Files:** `docs/ARCHITECTURE.md`. Docs only; the gate still runs.
