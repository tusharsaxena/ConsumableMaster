# 02 Candidates

Sources: `git -C ../LibKa0s log --oneline v1.138.0..v1.139.0`, the tag's `CHANGELOG.md` v1.139.0 block (each section's *What a consumer owes* and *To adopt*), and the `docs/api/` documents of the moved majors. The run's spec (Ka0sAddonsCommonTasks `docs/2026-12-22-IR_FOLLOWUPS/03_SPEC.md` §2.2, owner ruling C6) pre-decides adoption, so 03 records decisions without an interview.

## A. Delivered on the copy (no host change)

- **A1. VirtualBand never redraws inside its own pass** (WidgetsVirtualBand 2, FU-LK-VB). This addon draws no band; carried for the shared copy.
- **A2. A tooltip's role fonts survive another addon's show** (TooltipBlock 5, TooltipBlockRoles 2). Not looked up here.
- **A3. Drag engine hooks** (WidgetsReorder 9): a list without `__dropAt` / `__clamp` drags exactly as before, so the four `ReorderList` sites and StatPriority's pool are unchanged.

## B. Host change required

- **B1. Pooled reorder list extensions: kinds, mixed heights, headings, host widgets (`release`, `Attach` / `Park`, `restyle`) and a stepped first build** (WidgetsReorderPool 2; `docs/api/Widgets/version-35.4.9.19.3.8.9.9.8.2.3.1.1.1.1.1.2.2-docs.md:79` and its *Migrating a site that stayed on `ReorderList`* at :81). Touches `settings/Category.lua`, `settings/CategoryComposite.lua`, `settings/CategoryPoison.lua`, `settings/MacroBarSlots.lua`, `settings/StatPriority.lua` (its attic dance to `Attach` / `Park`). Replaces host code (the sites' own Stepper fill). Recommendation: adopt, per 03_SPEC §2.2.
- **B2. `O.KeepOwn` / `O.KeepDefer` kept bodies with host-owned objects** (OptionsTabbed 6; `docs/api/Options/version-43.5.48.5.7.3.10.19.6.2.4.22.4.15.8.5.8.9.15.4.1.2.6.3-docs.md:24`, `:30`). The spec assigns it to Quick Comms' pages only.
- **B3. `W.RowBox` / `W.ReleaseRowBox`** (WidgetsReorder 9). No boxed non-reorder list in this addon.
- **B4. ExportWindow chat, host rows and memory; `Export.ChatSend`** (ExportWindow 4, ExportChat 1). No export in this addon.

## C. Whole-module adoption

None new. TooltipBlock and Export stay unconsumed for the reasons in CLAUDE.md's module paragraph.
