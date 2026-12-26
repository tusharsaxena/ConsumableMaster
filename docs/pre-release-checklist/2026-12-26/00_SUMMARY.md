# ConsumableMaster: pre-release check, 2026-12-26

Standard v2.142.0 (WowAddonStandards master 10ff37b, read from the clean sibling checkout, equal to `git ls-remote origin master`). HEAD 485ee91 on master when checked; the bump's Step 2 then added c5700b4 (REL: complexity: split standDown, repaintInPlace and renderSlotList under CCN 15), the commit the release battery measured. Last tag 2.1.0-release (2026-12-17), 47 commits since. Run as `/dev-copilot:bump-version`'s Step 0b (B4, B12, B15 owed to its later steps, B14 owed until after the bump; never `commit`). Retail interface 120107 confirmed by the owner (`interface=120107`).

Verdict: ready (B4's battery, B12, B14 and B15 owed; B11 waived by the owner for this release)

Proposed version: 2.1.1 (patch, set by f993890 "PL-R-ConsumableMaster: perf-13 world-entry and regen frames", 42054fd, 81b5f01, 9673d74 and the PL-R fixes; the helper's minor from 6a1a41f's words lowered), the owner confirms it.

Next: releasing-§4 step 4, `/dev-copilot:bump-version 2.1.1 interface=120107`

Blockers: 10 passed / 0 blocking / 4 owed / 2 n/a / 0 not evaluated (B11 counted n/a: owner waiver). Warnings raised: 3 (W1, W2, W3).
