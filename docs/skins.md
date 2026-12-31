# Skins

How this addon wears `LibKa0s-Skin-1.0` (skinning): the owner seam, the owner tokens, the settings-surface
helpers, the macro bar's HUD style, the first-run picker, the migrations and the tests. Spilled from
[ARCHITECTURE.md → Skins](./ARCHITECTURE.md#skins), which keeps the summary.

The 2026-10-29 skinning rollout (Ka0sAddonsCommonTasks `docs/2026-10-29-SKINNING_ROLLOUT/`, items
CM-RV and CM-01 to CM-05) adopted `LibKa0s-Skin-1.0` (skinning-§1 to skinning-§7) at LibKa0s v1.80.0. The
shape is LootHistory's, the collection's first adopter; the paths, the brand, the owner tokens and
the HUD are this addon's. The 2026-10-30 skin library follow-ups (`docs/2026-10-30-SKIN_LIBRARY_FOLLOWUPS/`,
CM-RV to CM-02) re-vendored LibKa0s v1.81.0 and deleted the workarounds it made unnecessary: the
HUD's own *Ignore fonts* predicate, the reorder lists' owner switch, the panel text's give-back and
the v4 step's companion seed. The 2026-10-30 skin fonts run and the 2026-10-31 font pickers run
(CM-01, CM-F01; LibKa0s v1.82.0 and v1.83.0) added the Font outline, the From skin font flags, the
HUD size, the reserved `/cm skin` verb, the v5 step and the faces below.

- **The seam.** `core/SkinSetup.lua` registers the owner `"ConsumableMaster"` (the folder name) at
  file load, labeled *Ka0s Consumable Master*, with its read and write seams (`KCM.SkinChoice`,
  `KCM.WriteSkinChoice`, which writes every half through `KCM.Schema:Set`) and four **owner tokens**:
  `cm.iconHover` (the priority rows' icon-button hover wash, following `list.hover`), `cm.warn` (the
  settings pages' warning lines, following `sem.warn`), and `cm.tipNote` / `cm.tipSummary` (the
  score tooltip's two grays, following `gtip.muted` / `gtip.subtle`). Each answers Ka0s Default's
  exact pixel and follows its library role in every other skin (DECISIONS X1, X2, X12; gaps CM-G1 to
  CM-G3). It publishes `KCM.Skin`, the owner's facade every surface reads, `KCM.SkinColor` /
  `KCM.SkinEscape` (LootHistory's helpers: a token at the call site's arity, or as a `|cff` escape),
  the settings-surface helpers `KCM.SkinPanelOn` / `SkinPanelColor` / `SkinPanelEscape` /
  `SkinPanelText` (below), the settings marks `KCM.SkinPanelMark` / `SkinPanelMarkOpts` /
  `SkinPanelGlyph` / `SkinPanelGhost` / `SkinPanelMarkText` / `SkinPanelHoverArt` (cause L6: the Ka0s icon in a token's
  tint through `S.Mark`, the client's art while the panel is ignored or degraded), the four `KCM.ApplySkin*` functions, `KCM.SkinAcquire` / `KCM.SkinPaintAce` /
  `KCM.SkinPaintAceTree`, the picker's three functions and `KCM.RunSkinVerb` ([module-map.md](./module-map.md)).
  Without the library a degraded facade answers every vocabulary name and Ka0s Default's values from
  `KCM.SKIN_FALLBACK`, and `tests/test_skin.lua` holds each entry to the live facade's answer.
- **The choice is per profile.** Eight rows under `skin.` ([schema.md](./schema.md)): the source and
  the skin, the Scope's two exceptions (*Ignore settings panel*, on in a new profile, and *Ignore
  fonts*, off), the Font and Texture overrides (`""` for the skin's own), the Font outline and `pickerSeen`. All eight
  are `skipRender`; the library's Skin tab (`O.AppearanceTab`, key `Appearance`) draws the first seven
  as General's last tab, after Maintenance, since the page has no Keybindings tab
  ([settings-panel.md](./settings-panel.md#the-general-pages-skin-tab)). Each row's `apply` moves only
  its own half, so a tab pick or another addon's *Copy to every Ka0s addon* is one effective
  `Skin:SetChoice` and one repaint, while a bare `/cm set skin.skin obsidian` still repaints.
- **Repaint flow.** `KCM.ApplySkinChoice` runs in `KCM:OnInitialize` right after the migrations,
  before the latch, the launcher, the bar or any page is built, and in the profile reaction after
  the migrations ([profiles.md](./profiles.md#reacting-to-a-profile-change)). `Skin:SetChoice`
  repaints every frame recorded for the owner and then fires `KCM.Skin.OnLooksChanged`, on which the
  macro bar re-applies itself (`MacroBar.Update`, which holds itself to `PLAYER_REGEN_ENABLED` in
  combat) and the Profiles page redraws. No skin change rides the bus.
- **The HUD follows the skin** (skinning-§6). The rollout's X4 kept the colors the player's; the
  owner reversed that on 2026-11-01 (FS-CM-FLIP, causes D2, D4 and D6).
  Three composed companions, default true (X3), each the composer's *Use the skin's …* row:
  `macroBar.barBorderStyleFromSkin` (the bar's and the flyout panel's edge and thickness, read
  through `S.BarBorder` in `BB.BarEdge`, `fromSkin = "bar"`: a skin's None defers to the player's
  Show border, stored style and thickness, and a real style wins over all three, Azeroth, High
  Contrast, WoW Default and WoW Midnight stating one; the shipped default is `None`, so Ka0s Default
  still draws no edge, and no migration is owed because AceDB stores no value equal to its default),
  `macroBar.buttonBorderStyleFromSkin` (the buttons' and flyout entries' edge, from the skin's icon
  family, `icon.borderStyle` and `icon.borderSize`, so it governs the thickness too) and
  `macroBar.labelFontFromSkin` (the label face, from `hud.font`). `BB.Follow`
  (`modules/MacroBarButton.lua`) resolves each through `KCM.Skin.Resolve` when the bar is styled,
  never on a hot path, and falls back to the player's pick where the skin leaves the token alone.
  The stack count takes `hud.font` and `hud.outline` at its font object's own size (D6) scaled by
  the skin's HUD size (`S.HudFontSize`, LibKa0s v1.82.0, D-09), all on a font object through
  `S.HudFont`, with the skin's `hud.shadow` where it states one and otherwise the shadow its own
  font object gave it, read off the string so Ka0s Default's pixels hold; the unlocked
  wash `menu.hover` (D4, today's pixel), the flyout arrow `icon.arrow` (D9) and the count's color
  `hud.text`. Eight host rows, each in its block's `extra`, put each swatch and the shadow on the skin:
  `barBackdropColorFromSkin` (`bar.bg`), `barBorderColorFromSkin` (`bar.border`, the bar's and the
  flyout's edge, since U-16: the owner's ruling of 2026-11-20 dropped the 0.25 gray `cm.barBorder`),
  `buttonBackdropColorFromSkin` (`cm.buttonBg`), `buttonBorderColorFromSkin` (`cm.buttonBorder`),
  `flyoutBackdropColorFromSkin` (`cm.flyoutBg`), `flyoutShadeColorFromSkin` (`cm.flyoutShade`),
  `labelColorFromSkin` (`hud.label`) and `labelShadowFromSkin` (`hud.shadow`). The `cm.*` four keep
  today's pixels under Ka0s Default (`cm.buttonBorder`'s is `icon.border`'s black since SF1-CM, the owner's
  ruling: a thin dark edge as under every other skin, where it was white; `cm.buttonBg`, `cm.flyoutBg`
  and `cm.flyoutShade` are owner OVERRIDES under Ka0s Default, U-17 of 2026-11-20) and follow their library role elsewhere (`HUD_TOKENS` in
  `core/SkinSetup.lua`), and they stay out of `KCM.SKIN_FALLBACK`, so a degraded bar draws its stored
  swatches. `BB.Swatch` is the one resolver: a class color first, then the skin, then the stored
  swatch over its shipped default in `defaults/Profile.lua`. Every skin states its own `icon.border`,
  `bar.bg`, `bar.border`, `glow.color` and `cover.dim` (LibKa0s v1.85.0). Sizes and the offset stay the player's. The Font override reaches the labels and counts wherever the label face
  follows the skin; the Texture override has nothing here to change, because the bar draws no bar
  texture. *Ignore fonts* wins over both, the library's way (Skin minor 8, LibKa0s v1.81.0): while
  it is on, `Resolve` answers the stored value for `hud.font` and `hud.outline`, so the label draws
  the player's stored Font (Macro Bar > Text > Font; a stored `FROM_SKIN` answers nil, the shipped face), and
  `Token("hud.font")` answers nil. The count has no font setting of its own (its size and place are
  the player's) and its `SetFont` is not a recorded paint the library could give back, so
  `BB.ApplyCount` reads that nil as "no face" and puts a count the skin's face reached back on the
  face its font object gave it (`NumberFontNormal`), at the player's size when one is picked. `Skin:SetIgnore` fires `OnLooksChanged`, which re-applies the bar, so it is
  live. Each skin draws HUD text in a face of its own (SkinDefs minor 18, LibKa0s v1.83.0): Obsidian
  Expressway, Azeroth Open Sans Semibold, Glass Avant Garde, High Contrast Doris PP, Ember Emblem,
  WoW Default the shipped Ka0s Ubuntu (LibKa0s R3-L6; Ka0s Friz Quadrata TT before, which schema v7
  moves a stored pick of), WoW Midnight Segoe UI Semibold, WoW Forever Fira Sans
  SemiBold, Ka0s Default Prototype. The label draws through `S.HudFont`, whose font object is the only
  place a 12.0.7 client draws a shadow: the stored `labelShadow`, a legibility constant at black 1, -1
  (D7), stands with its companion off or under *Ignore fonts*.
- **Font size, flags and outline (LibKa0s v1.82.0; D-06, D-07, D-09).** The label's font block is
  the minimum set every font setting carries (face with *Use the skin's font*, size, color with *Use
  class color*, flags, shadow). Its *Font flags* lead with **From skin** (`"@skin"`, the default),
  which `BB.LabelFont` draws through `S.FontFlags`, so it follows the Skin tab's **Font outline**
  (`skin.outline`: *All text* and *HUD text only*, the default since LibKa0s v1.83.0, outline the
  bar's text, *Off* does not); a picked flag wins. Every HUD string in the skin's face draws at `S.HudFontSize(stored,
  fromSkin)`: the label while *Use the skin's font* is on, and the stack count always, scaled by the
  skin's HUD size so its text is as wide as Ka0s Default's (Obsidian 13 over 12, Glass 11 over 12);
  as stored with the label's own face and under *Ignore fonts*. The stored size is never rewritten.
  The v5 step moved a stored `"OUTLINE"`, the old default, to From skin once
  ([schema.md](./schema.md#migrations)).
- **The one-time reset (O2).** The profile v4 step `Database.MigrateHudSkinV4` runs
  `Skin.ResetToSkin` on exactly the three style keys (`barBorderStyle`, `buttonBorderStyle`,
  `labelFont`) with `{ companions = true }`, which turns each companion on, stored or not, and
  leaves the stored pick where it was, so unticking
  the companion brings the player's own pick straight back ([schema.md](./schema.md#migrations)).
  **So under Ka0s Default the bar looks different after this run** (DECISIONS X5, D1): the bar and
  the flyout panel lose their 4px *Blizzard Tooltip* edge (Ka0s Default's bar border style is
  *None*), every button and flyout entry takes a flat 2px edge (1px since LibKa0s v1.85.0's R3-FIX, in
  every skin) in the player's own border color, and
  the labels and stack counts read in Ka0s Default's HUD face (Oxanium SemiBold then, Prototype since
  LibKa0s v1.82.0) instead of Friz Quadrata. That is the rulings'
  intended change, not a regression.
- **The one step onto the skin (schema v6).** `Database.FollowSkinV6` calls `Skin.FollowOnce` with
  `D.SKIN_FOLLOW_KEYS`, the eleven companions and `macroBar.labelFlags`, on every `RunMigrations`.
  Its only gate is the profile's own record, `skin.fullSkinReset`, which has a default and no schema
  row, so no Defaults button can walk it back. Stored colors and picks are never written, so unticking
  a companion brings the player's own back; a companion turned off afterwards stays off. Without the
  library the same write runs by hand ([schema.md](./schema.md#migrations)).
- **The settings pages.** The page chrome, the tab strips, the schema rows and the composers are the
  library's and carry the owner already (the Options descriptor passes `addonName`); nothing of
  theirs is painted while *Ignore settings panel* is on. Every AceGUI widget a settings file acquires
  itself goes through `KCM.SkinAcquire` (Create, then `KCM.SkinPaintAce`), so it is painted on the
  same terms and handed back to AceGUI's pool stock. The Profiles page paints AceConfigDialog's tree
  after every Open (`KCM.SkinPaintAceTree`, `settings/Profiles.lua`). The four `KCM*` widgets and the
  raw Stat Priority and Buttons rows have no library painter, so they paint themselves from
  `KCM.Skin`: the owner tokens above, `text.highlight`, `text.disabled`, `text.accent` and
  `sem.unknown` through `S.Text`, and the reorder ghosts the same tokens. They draw through the
  panel helpers in `core/SkinSetup.lua`, never `KCM.SkinColor` or `S.Text` directly
  (`tests/test_skin_surfaces.lua` holds every file under `settings/` and every `KCM*` widget to
  that). `KCM.SkinPanelText` is `S.Text(fs, role, { panel = true })` (SkinPaintExtras minor 6):
  while *Ignore settings panel* is on the library gives the string its template face and color back
  and paints nothing, and the helper then puts the role's stock color on, because these rows draw
  state colors their templates do not carry (the disabled gray and the drag icon's gold on a white
  template). `SkinPanelColor` / `SkinPanelEscape` answer the stock colors (the host copy of Ka0s
  Default, the pixels these rows drew before skins) for the raw colors no primitive draws, gated on
  `Skin:GetIgnore` (D-03). The reorder lists are panel-scoped by default (WidgetsReorder minor 3), so
  they draw minor 1's colors, ghost included. Under Ka0s Default with the box ticked, the default,
  these rows therefore look exactly as before skins, faces included. Toggling the box repaints them
  live: `Skin:SetIgnore` replays the recorded strings and fires `OnLooksChanged`, and the Options
  instance re-renders the open pages.
- **The icon rule on the settings pages** (R5-ICON, LibKa0s `docs/api/README.md` *Icon art: the rule*;
  skinning-§11 since standard v2.137.0). A settings page is a window, so a Blizzard icon on it is
  cropped the library's `ICON_CROP`, 0.08 a side (`KCM.CropIcon`, Core's `CropIcon`; 0.07 before
  IR-R-ConsumableMaster), and edged 1 px in
  `icon.outline`, never the HUD's `icon.border`. `KCM.SkinPanelIcon(tex, edge)` does both for the item
  row's item or spell icon and the Macros page's drag icon. The crop is always applied. The edge is
  `S.IconBorder` on a plain frame the widget owns over the art, never on the art itself, and it is
  untracked at release and hidden while *Ignore settings panel* is on. The Stat Priority spec label's
  inline icon is markup (`KCM.IconText`, Widgets' `IconText`), so it is cropped to 8..92 of 100 and
  has no edge. The icon and score buttons draw an atlas and a catalog mark, which the rule exempts. The
  macro bar and its flyout are HUD: the player's icon zoom crops them (8% by default) and the bar's own
  border edges them. The zoom is floored at the crop when drawn (`KCM.IconFloor`, the owner's R11), so a
  stored value below 8% draws at 8% and is never rewritten; the slider's minimum is 8%. `core/CoreSetup.lua`
  binds the three calls, with 0.08 fallbacks for a degraded install.
- **GameTooltip lines** this addon writes take skin colors (X8): the macro fallback tooltip's
  `gtip.title` / `gtip.value`, the Stat Priority and Buttons rows' `gtip.value`, and the score
  tooltip's `gtip.value`, `cm.tipNote` and `cm.tipSummary`, rendered to escapes at format time. The
  lines a settings page writes go through the panel helpers, so they are stock while *Ignore
  settings panel* is on. The
  tooltip frame is Blizzard's (skinning-§7), and item and spell tooltips are the client's.
- **The library draws the rest for the owner.** The debug console, its copy window and the perf
  panel already passed the folder as `addonName`, the macro bar's drag handle is handed
  `owner = addonName`, and so are the four reorder lists, which the library keeps stock while the
  settings panel is ignored. The windows wear the skin whatever *Ignore settings panel* says (D-01):
  since v1.81.0 *Ignore fonts* reaches their labels (the console's title-bar words, the perf panel's
  columns, the drag handle's label), which draw Prototype under Ka0s Default (Oxanium before LibKa0s v1.82.0), the resize grip takes
  `icon.grip` (the client's art under Ka0s Default and WoW Default), a close mark gets its own tint
  back when it is unpainted, and the drag handle's tooltip takes `gtip.title`, `gtip.value` and
  `gtip.footer` (Ka0s Default's gold, white and gray, as before).
- **The first-run skin picker** (O3; X6). `KCM.MaybeShowSkinPicker` shows the library's picker
  (`O.SkinPicker`) while the profile's `skin.pickerSeen` is false and the addon stands up: once per
  session, two seconds after the first `PLAYER_ENTERING_WORLD`, and after every profile event,
  because a new, copied or reset profile carries its own flag. A start in combat is held for
  `PLAYER_REGEN_ENABLED` on a one-shot bus target. Only the player's close writes `pickerSeen`;
  `KCM.HideSkinPicker` (the stand-down, and first in every profile reaction) takes it down
  unmarked. Its gear opens General on the Skin tab. **Its eye is the unlock** (R6-PV, the library's
  `spec.preview`, OptionsSkinPicker minor 11): the addon has no window and no test mode, so its
  preview mode is `"unlock"`, the unlocked macro bar. On a locked bar the picker unlocks it when it
  shows, the eye locks and unlocks it, and every close (Apply, *Apply to all*, the gear, the close
  mark, Escape, `KCM.HideSkinPicker`) puts back the lock it opened with; a bar already unlocked is
  left alone. Enter and exit are `KCM.MacroBar.SetLocked`, the write `/cm lock` / `/cm unlock`, the
  launcher's *Locked* and the *Lock frame* row land in, so all four stay in step. A restore after a
  profile switch is refused, so the incoming profile keeps its own lock; the guard's profile record
  lasts until the next showing starts, so a restore the library parks through combat and asks after
  the close is refused too. The lock is stored, so a
  `/reload` while the picker is up leaves the bar unlocked until `/cm lock`. The `LibKa0s icons:`
  declaration carries `settings` and `eye` for it. `/cm skin` (`KCM.RunSkinVerb`, `O.SkinVerb`)
  opens the same picker on demand, whatever `pickerSeen` says, and a close still marks the profile seen.
- **The EllesmereUI provider** is the library's (`SkinEUI.lua`). With source `eui` and its gate
  holding, the owner wears EllesmereUI's look; otherwise the Ka0s skin, and the Skin tab names the
  failing condition. `ka0s` to `eui` is live; back needs one reload, which the Skin tab asks for and
  a profile event leaving EllesmereUI announces on one chat line. `## OptionalDeps` names
  EllesmereUI. This addon never reads EllesmereUI's settings itself.
- **What stays unskinned, on purpose.** Chat output (`KCM.PREFIX`, the `ON` / `OFF` marks, the
  `/cm` verbs' highlights, the schema-error line) is not a skinned surface (X7, D11). The three
  StaticPopups, the launcher's tooltip and menu (LibDBIcon and Blizzard's menu), the LibSharedMedia
  pull-outs, the macro icons, Blizzard's pushed and highlight art and the cooldown swipe are the
  client's. A non-applicable item row's 0.4 alpha is state, not chrome (D8).
- **The gates.** The kit's typed-value gate (`tests/_kit/test_skin_values.lua`, kit revision 59,
  `Kit.skinValues` in `tests/run.lua`) fails on a color or texture typed where a skin cannot reach
  it. Every value this addon types sits in a kit category but one, `KCM.SwatchColor`'s scratch
  table, whose row takes the kit's `unreachable default` category. The kit's switch test
  (`tests/_kit/test_skin_switch.lua`) flips a probe skin and fails a surface that does not change,
  or one whose texture, color, font or shadow family stays put while another moves (revision 58);
  `tests/skin_switch_facts.lua` is the declaration, one setter per HUD surface, and a surface left
  out is not tested. It declares every painted surface the skin-defaults audit listed (SD-SK-CM.2,
  LibKa0s#97): the bar, its buttons and its flyout with its entries, the macro bar's tooltip lines,
  and, panel-scoped, the settings widgets' marks, labels, hover washes and icon edges, the
  descriptions, the warning and score-tooltip escapes and the reorder rows' carried copy. The edge
  styles declare `expect = "texture"`, a border texture from the skin. No surface holds a family:
  the U-17 overrides are Ka0s Default values that still follow under every other skin. `tests/test_skin_hud.lua` pins what the
  bar draws, the companions and the reset running once; `tests/test_skin_picker.lua` the picker;
  `tests/test_skin_settings.lua` the settings pages' painting.
