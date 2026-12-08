# Settings rework 2026-12-09 — Lead approval

**Decision: approve-amended.**

Approved on the owner's behalf by the run lead's delegate, under the owner ruling in
`Ka0sAddonsCommonTasks/docs/2026-12-09-ADDON_POLISH/00_PLAN.md`. Judged against
`01_INVENTORY.md` and `02_PROPOSAL.md` in this folder, the live settings code, and the standard's
`options-ui` section (v2.128.0). The proposal files are not changed by this approval.

## Open decisions, ruled

| Q | Ruling | Why |
|---|---|---|
| Q1 Macros Defaults scope | **(a)** page-wide, behind a confirmation popup | `options-ui-§13`: the per-page Defaults "MUST NOT narrow to the visible tab". `settings/Category.lua:1118-1121` does exactly that today, and its comment says the narrowing is deliberate. Per-tab reset survives as *Reset category…*, so no capability is lost. |
| Q2 Empty macro icon | **(a)** one row in a Macros band via `O.PageHeader` | One shared setting drawn sixteen times inside per-category content is the single biggest findability defect on the page. The band makes it read as page-wide. |
| Q3 Show tooltips | **(a)** last line of *Visibility* | The current comment at `settings/MacroBar.lua:130` puts two rows unheaded, and `options-ui-§7` (U-05b) allows only one. A one-row *Tooltips* subsection breaks U-05c; Button appearance undoes CON-L04. The row stays on the same tab, so muscle memory barely moves. |
| Q4 Labels tab | **(a)** rename to *Text*, its first subsection to *Content* | U-10d is a MUST bullet in `options-ui-§16`; it is also the name every sibling uses. A `group` is not a stored path. |
| Q5 composed-tooltip overrides | **(a)**, with amendment A-1 | Anti-pattern #106 is real, the rows are already being edited, and a second pass over the same rows later is the churn. |

## Owner's checks

- **Easier to find?** Yes. The two real wins are Q2 (a shared setting stops masquerading as
  per-category) and D-6 (dependent rows finally say which switch they need). Q1 makes the header
  button mean what its label and position say.
- **Every schema path kept?** Yes. Only `group`, `subgroup`, declaration order, the band placement,
  the Macros Defaults scope and words move. No path, default, range, stored value or schema version
  changes, so no migration.
- **Breaks the standard or muscle memory for no gain?** No. Every move is backed by a cited MUST or
  SHOULD (`options-ui-§7`, `§13`, `§14`, `§16`). Three placements change, two of them within the same
  tab. The one renamed tab keeps its strip position.
- **Churn for its own sake?** Mostly not. The General, Stat Priority and Profiles layouts are left
  alone, sixteen Macros tabs are kept rather than merged, and the flyout reach is fixed in words
  rather than new rows. The three *Background color* relabels are a SHOULD (U-10b) and cheap; kept.

## Amendments (binding on Phase 2b)

- **A-1 (Q5).** Moving a decorate-map tooltip onto a composer's `tooltips` field is legal only
  where the canonical tooltip misdescribes the host's wiring (`options-ui-§16`). For each override
  in S-1, 2b states that reason in a one-line code comment, or drops the override and takes the
  canonical tooltip. The *Font size (% of button)* relabel reverts to the canonical label in every
  case; the unit goes into the tooltip.
- **A-2 (Q1).** The page-wide reset gets a test that is red under today's behavior: open the Macros
  page on one tab, change rows and lists on two other categories, press Defaults, confirm, and
  assert both are restored. A second assertion pins what the tooltip promises is kept (discovered
  items, stat priorities) as untouched. The confirmation popup names the scope in its text and the
  reset stays refused in combat like every other panel write.
- **A-3 (Q2 fallback).** If `O.IconChooser` will not draw inside the `O.PageHeader` frame on
  LibKa0s v1.129.0, the fallback is Q2(b) in full: keep the row on every tab with the *Shared by
  every macro on every tab.* sentence **and** add the `options-ui-§14` row to
  `docs/ARCHITECTURE.md` → `## Documented deviations`, plus the upstream gap. Section 4 of the
  proposal omits the deviation row; Q2(b) is the binding wording.
- **A-4 (S-2).** 2b already rewrites `docs/settings-panel.md`, so it corrects the row counts there
  (102 / 100 rows; Macros 11 / 9) in the same commit rather than leaving them for
  `/dev-copilot:sync-docs`.
- **A-5 (S-3).** Fix the banner picker tooltip at `settings/StatPriority.lua:805` to name each
  client's own spec-aware tabs (Forever adds Elixir and Scroll). Words only; same rework.
- **A-6.** Rewrite the code comments that describe the old layout in the same change: the header
  comment at `settings/MacroBar.lua:130-136` (Show tooltips unheaded), the Defaults comment at
  `settings/Category.lua:1114-1117` (per-category scope), and the `TABS` entry at `:813`.

S-4 and S-5 stay as recorded: no change.
