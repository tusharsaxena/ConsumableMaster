# Execution plan

One commit, RV-CM.

1. The payload whole, the provenance line, the prunes by `tools/prune-icons.lua`.
2. Re-pin `tests/test_libka0s.lua`, the one suite the payload alone turned red (two new Options files).
3. Tests first, red without the row: `tests/test_fade.lua` (the fourth row, its default, a write through the
   addon's seam, `W.ToolScale`, and an open console resized at once) and `tests/test_settingsui_optionsui.lua` (a composed row
   says its default once).
4. `toolScale = true` in `settings/General.lua`, `toolScale = 1` in `defaults/Profile.lua`. An added key, so no schema step.
5. The pins `01_DELTA.md` lists, docs, and smoke rows FADE-13 and FADE-14.
6. The offline perf ceilings the payload and the row move.
