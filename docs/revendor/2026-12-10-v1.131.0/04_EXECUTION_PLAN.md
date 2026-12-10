# 04 Execution plan

Nothing adopted beyond the copy, so there is no candidate commit. The re-vendor commit (PF-RV-CM) carries both payloads,
the rolled provenance line, the kept icon declaration, the new host test for A1 (`tests/test_skin_picker.lua`: a new
profile and an emptied store, each closed by the picker's close control with no choice, land on `Skin:DefaultSkin()`
stored and applied, with `skin.pickerSeen` set) and the owed smoke check SKIN-51 in `docs/smoke-tests.md`.
