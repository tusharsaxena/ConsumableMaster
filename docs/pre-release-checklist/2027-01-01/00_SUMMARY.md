# ConsumableMaster: release checklist, 2027-01-01

Moment: `check`. Standard v2.154.0. HEAD 29f1b3b on `feat/2026-12-30-pre-release`. Last tag 2.2.0-release (2026-12-26), 73 commits since, merges left out.

Verdict: blocked by B4, which is `not evaluated`. The commit gate was not run on this HEAD, because the chain told this step to run no suite. No question is open in the attempt file.

Proposed version: 2.3.0 (minor), the owner confirms it.

Next: run the commit gate in `CLAUDE.md` at HEAD, then `/dev-copilot:wow-release-checklist commit` again. If it is green and nothing else has changed, the addon is ready for `/dev-copilot:wow-release`.

Blockers: 13 passed / 0 blocking / 2 owed / 2 n/a / 1 not evaluated. Warnings raised: 4.

This replaces the record made earlier today, which B7 and B8 blocked. The owner passed the load check on both clients and the 25 blank checks new since 2.2.0-release (29f1b3b). Only the Result text in `docs/smoke-tests.md` and the earlier record have changed since 1f4ccdb, where the full gate was green.
