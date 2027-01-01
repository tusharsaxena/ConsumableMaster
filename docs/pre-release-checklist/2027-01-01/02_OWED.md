# ConsumableMaster: owed before the release, 2027-01-01

## The owner, a decision

- The version: 2.3.0 (minor), and its notes. See `03_VERSION.md`.
- W1: 11 older blank smoke checks (`01_CHECKLIST.md`): SLASH-19, SLASH-20, PANEL-36, MACRO-25, PRIO-34, BAR-47, COMBAT-18, DIAG-34, DIAG-46, SKIN-51, POISON-15. The 2027-01-01 results did not include them. They do not block.
- W2: enhancements #11, #9, #8, #7, #4 and #3 are open. This release adds settings for what #9 and #8 ask, in part.
- W3: the screenshots predate the new flyout arrow, the stack count settings, *Empty button opacity* and *Tool window scale*.
- W7: three debug rows wait for LibKa0s. Nothing to do in this addon.

## A command

- B4: the commit gate in `CLAUDE.md`, run at HEAD, then `/dev-copilot:wow-release-checklist commit`. This is the only thing blocking.
- W3: `/dev-copilot:wow-screenshot-showcase`, if you want the screenshots refreshed.

## The bump

- B12: `/dev-copilot:bump-version 2.3.0`, after the record reads ready.

## After the bump is merged and pushed

- B14: `/dev-copilot:wow-update-curseforge-project apply` (releasing-§4 step 6), then `/dev-copilot:wow-release-checklist after-bump commit`.
