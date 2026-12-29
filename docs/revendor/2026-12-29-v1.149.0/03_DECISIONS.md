# Decisions

Decided by Ka0sAddonsCommonTasks `docs/2026-12-29-ISSUE_BATCH_2/` (`03_SPEC.md` section 4), so nothing was asked again and
no decline is filed.

| Candidate | Decision |
|---|---|
| Scale tooltip | Adopted now |
| `debugEnabled` | Not used here: no verdict host |
| Charts `valueW` | Not used here: no charts |
| ForeverDB reads | Not used here: `LibKa0s forever: no.` |

## The windows Tool window scale names

The library windows that take the scale are the ones that call `W.ApplyToolScale`. Which of them this addon opens:

| Key | Here | Evidence |
|---|---|---|
| `debugConsole` | yes | `core/DebugLogSetup.lua:190` builds it, `settings/Slash.lua:221` toggles it (`/cm debug`) |
| `copy` | yes | The console's own Copy button (`libs/LibKa0s/DebugLog.lua`, `EnsureCopyWindow`) |
| `export` | no | No `LibKa0s-Export-1.0` in `core`, `modules` or `settings` |
| `simulator` | no | No `LibKa0s-Sim-1.0` in `core`, `modules` or `settings` |
| `performance` | yes | `core/PerfSetup.lua:78` builds it, `settings/Slash.lua:195` opens it (`/cm perf`) |
| `icon` | yes | `settings/Category.lua:1231` draws the library's `IconChooser` (Macros, Empty macro icon), whose button opens the icon browser for this addon (`libs/LibKa0s/OptionsIconChooser.lua:231`) |
| `skinPicker` | yes | `core/SkinSetup.lua:668` (`/cm skin`), and `:611` for a new profile |

`masterScale = true`: Master controls compose a row labelled "Master scale" (path `scale`), read from the running schema.
