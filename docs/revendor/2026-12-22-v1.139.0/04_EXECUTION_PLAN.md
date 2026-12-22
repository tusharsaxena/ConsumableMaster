# 04 Execution plan

Nothing is implemented under this bundle beyond the re-vendor commit (`FU-RV-ConsumableMaster: re-vendor LibKa0s v1.139.0`): both payloads whole from the tag, the provenance line rolled, the icons and `LibKa0s forever: no.` lines kept, and the icon, sound and Forever data prune. No contract blocker, so no host or test change.

The adoption B1 is implemented by `FU-CM-LISTS` in the same run, with its characterization tests first and the gate green (`ka0s-bounded lua tests/run.lua` under both kit profiles, `ka0s-bounded luacheck .` at 0/0, `tests/perf.lua` exit 0). Its commits carry the `FU-CM-LISTS: ` subject prefix.
