# 05 Summary

**LibKa0s v1.129.0 -> v1.130.0**, base v1.129.0 from the `CLAUDE.md` provenance line (3a), confirmed by the last payload
commit `aa28073` and a clean `diff -rq` of the payload against the v1.129.0 extract. Step 0: `ok`, no base correction.
3h: no unrecorded tag, no span bundle. No refresh file.

## Per-file minors

Callout 7 -> 8, WaypointArrow 3 -> 4, Options 40 -> 41, OptionsWidgets 47 -> 48, OptionsFlow 3 -> 4, OptionsHeader
1 -> 2, OptionsCompose 21 -> 22, OptionsComposeMaster 1 -> 2, Sim 7 -> 8, SimPanel 12 -> 13, SimPanelRender 5 -> 6;
every other file unchanged, none added or removed, no file behind. Kit revision 72 -> 73. Of the moved majors only
`Options` is consumed here.

## Delivered on the copy (class A)

- The composed skin tooltips' *the General page > Skin* location (LG-05), on the Macro Bar Text tab's `FontGroup`.
- OptionsFlow 4's stray-row report (LG-09): no page carries one (`LG09: none`, both profiles), and it now guards them.
- Kit revision 73's prose gate skipping `docs/test-sim/`, `docs/settings-rework/` and `docs/seed-research/` (LG-13).

## Contract blockers

None (01_DELTA 3g). The Test mode row's `default = false` (LG-03) does not reach this addon, which composes no
`testModePath`; no suite pins a moved minor or the kit revision; no Skin facade member moved.

## Icons, credits, stub mirrors

`LibKa0s icons:` line kept unchanged (sixteen names, `CLAUDE.md:62`), no provenance split. The prune removed 362 sound
files (no `LibKa0s sounds:` line) and left the declared icons; after it, the only payload difference from the tag is the
undeclared `media/icons` names and `media/sounds/callout`. No README credit line added or removed (Open Iconic and
Phosphor still ship, no `gi:` mark). No dead stub mirror (`__releaseChrome`: no hit).

## Adopted

| # | Candidate | Commit |
|---|---|---|
| — | Re-vendor: both payloads, the provenance line, `docs/testing.md`'s kit revision | `32c665b` |
| B1 | `O.RefuseInCombat` on the three settings-page confirmations (G-37) | `60d8123` |
| B2 | Composer `needs` on the flyout pairs and the label font block (G-29) | `9bd0ca3` |
| B3 | `O.PageHeader{ layout = "Flow" }` for the Empty macro icon band (G-36) | `31e6f5c` |
| B4 | `Kit.expose`'s secret simulator in `tests/test_macrobar_display.lua` (G-22) | `f201264` |
| B5 | `docs/settings-rework/` named in the Documentation map's frozen stores (G-23) | `53c1e78` |

Against `04_EXECUTION_PLAN.md`: B1 did not touch the Macros page's `defaultsAction`. The library already refuses that press
at the Defaults control (`LibKa0s/Options.lua`, `EnsureDefaultsButton`), so only its accept was the host's. The parity
seam in `tests/test_surface_parity.lua` gained `RefuseInCombat`. B3 also re-counted `tests/test_skin_settings.lua`'s
`KCM.SkinAcquire` sites, 20 to 19, because the band group is the library's now. The re-vendor commit `32c665b` added the
kit's one new prose self-test case without regenerating `docs/test-cases.md` and the badge. `60d8123` carries that
regeneration with its own cases.

## Declined

No GitHub issue (the run makes no GitHub writes). None of these is tracked as a side finding:

- B6 `O.Section(ctx, label, { parent })`: nothing to serve, since no bespoke editor here draws a section heading.
- B7 the composed Test mode row's `default = false`: not applicable, since there is no `testModePath`.
- C `Sim` 8, `Callout` 8, `WaypointArrow` 4: settled. This addon does not consume these majors and has no surface for them.

Side findings written to Ka0sAddonsCommonTasks `docs/2026-12-09-ADDON_POLISH/plan-data/side-findings/ConsumableMaster.md`:
RV130-1 (the "deferred until regen" refusal wording, which no path honors) and RV130-2 (TS-side-1 resolved by B5).

## Skipped or unreached

None. Every candidate was decided.

## Smoke rows owed (Result lines left for the owner)

PRIO-35 (new), PRIO-16, BAR-50 and PANEL-24 (amended), listed under *Pending sign-off* in `docs/smoke-tests.md`.

## Gates

Every gate ran in the foreground through `~/.claude/dev-copilot/bin/ka0s-bounded`. Each row is luacheck, then
`lua tests/run.lua` under Retail and under `KA0S_KIT_CLIENT=forever`, then `pytest tools/seeds`:

| Commit | luacheck | Retail | Forever | pytest |
|---|---|---|---|---|
| `32c665b` | 0/0 | 1683 passed, 0 failed, 1 skipped | same | 34 passed |
| `60d8123` | 0/0 | 1687 passed, 0 failed, 1 skipped | same | 34 passed |
| `9bd0ca3` | 0/0 | 1689 passed, 0 failed, 1 skipped | same | 34 passed |
| `31e6f5c` | 0/0 | 1690 passed, 0 failed, 1 skipped | same | 34 passed |
| `f201264` | 0/0 | 1691 passed, 0 failed, 1 skipped | same | 34 passed |
| `53c1e78` | 0/0 | 1691 passed, 0 failed, 1 skipped | same | 34 passed |

`.luacheckrc` excludes `libs/` and `tests/_kit/`, and every file the candidates touched is inside the checked set. The
1500-line cap holds on every authored file; `docs/test-cases.md` is the generated inventory. The README badge reads
1691/1691.
