# ConsumableMaster: version proposal, 2026-12-26

Base: 2.1.0 (TOC `## Version:` at 2.1.0-release).

Proposed: **2.1.1 (patch)**, the owner confirms it.

- The helper proposed minor (2.2.0), set only by 6a1a41f "README: Usage in feature sub-sections" from its words. **Lowered**: it restructures README prose and adds no player surface.
- Nothing new a player can use since the tag: no COMMANDS row added, no defaults key added, `docs/settings-panel.md` changed only in the ReorderPool table (lists keep their rows), no new skin token. 70cf5d5 names the existing `/cm config` in the README.
- Patch commits set the level: f993890 (world-entry and regen work a frame later), 42054fd (icon art cropped 0.08), 81b5f01 and 9673d74 (lists on the pooled ReorderPool), e14bc08 (title text), PL-R-* perf fixes, re-vendors LibKa0s v1.137.0 to v1.142.0.
- No major: no stored setting removed or renamed, no verb removed, schema unchanged (8). `proposal.flags`: none.
