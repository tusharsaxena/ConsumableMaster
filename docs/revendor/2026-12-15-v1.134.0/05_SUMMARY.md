# 05 Summary

- **Tag:** v1.133.0 -> v1.134.0 (base from the CLAUDE.md provenance line, 01_DELTA 3a). Moved minors: WidgetsCopyWindow 8->9, WidgetsHeader 5->6, WidgetsFade new at 1, OptionsAppearance 8->9, OptionsSkinPicker 13->14, DebugLog 24->25, ExportWindow 1->2, PerfPanel 14->15, SimPanelRender 7->8, IconBrowser 4->5, WaypointArrow 4->5; kit 75 -> 76. No skew, nothing removed upstream.
- **Span bundle:** none. No base correction.
- **Delivered for free (class A):** the library's windows fade (the debug console and its copy window and the perf panel both ways, the icon browser and the skin picker in only), by this addon's config once FF-2 registered it.
- **Contract blockers:** one, in the suite's own mock: DebugLog 25's logical `D:IsShown` reads `frame:IsShown() == true` through the fader, and `tests/wow_mock.lua`'s `makeStub` answered the chaining no-op. Fixed in FF-1: the stub tracks visibility.
- **Icons:** the `LibKa0s icons:` line kept (18 names); the prune kept the same marks. No sounds line, so all sound files pruned. README credits unchanged. No provenance split, no dead stub mirror.
- **Standard v2.133.0:** the three-place reference is versionless and already correct; both quirks blocks byte-identical to v2.133.0's catalogs, restamped.
- **Adopted:** B1 the Window tab and the registered config, B2 the macro bar through the fader (FF-2). **Not applicable:** B3 the fold's marker (FF-3: no folded window, no hand-built mode word). **Declined:** nothing.
- **Gate:** FF-1: 1722 passed, 0 failed, 1 skipped (1723) under the default and the forever kit profiles; luacheck 0 / 0 in 173 files; `pytest tools/seeds` 34 passed. FF-2: 1731 passed, 0 failed, 1 skipped (1732) under both profiles; luacheck 0 / 0 in 174 files; `pytest tools/seeds` 34 passed.
