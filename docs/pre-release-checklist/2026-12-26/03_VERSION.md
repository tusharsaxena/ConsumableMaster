# ConsumableMaster: version proposal, 2026-12-26

Base: 2.1.0 (TOC `## Version:` at 2.1.0-release).

Proposed: **2.2.0 (minor)**, the owner confirms it. The bump (a87b318 "Release 2.2.0") wrote 2.2.0, re-versioning 521f069 "Release 2.1.1" (same Version History row, retitled; a fresh `--release 2.2.0` battery, `docs/automated-tests/20261226-134234/`).

**Owner ruling (2026-12-26):** every roster addon is released as 2.2.0 ("for all of the addons, make them a minor version increase - so they should all be on 2.2.0 now"; Ka0sAddonsCommonTasks `docs/2026-12-26-RELEASE/00_PLAN.md`, *Later rulings*). The record names 2.2.0 by that ruling. releasing-§3's own reading of the commits differs: **patch (2.1.1)**, as below.

- The helper proposes minor (2.2.0), set only by 6a1a41f "README: Usage in feature sub-sections" from its words. By releasing-§3 that is **lowered**: it restructures README prose and adds no player surface.
- Nothing new a player can use since the tag: no COMMANDS row added, no defaults key added, `docs/settings-panel.md` changed only in the ReorderPool table (lists keep their rows), no new skin token. 70cf5d5 names the existing `/cm config` in the README.
- Patch commits set the releasing-§3 level: f993890 (world-entry and regen work a frame later), 42054fd (icon art cropped 0.08), 81b5f01 and 9673d74 (lists on the pooled ReorderPool), e14bc08 (title text), PL-R-* perf fixes, re-vendors LibKa0s v1.137.0 to v1.142.0; c5700b4 (complexity split, behavior unchanged), the bumps 521f069 and a87b318 and the record c0be73b add nothing.
- No major: no stored setting removed or renamed, no verb removed, schema unchanged (8). `proposal.flags`: none.
