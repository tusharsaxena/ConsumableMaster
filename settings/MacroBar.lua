-- settings/MacroBar.lua — Macro Bar page.
--
-- Seven TABS on a pinned strip (options-ui-§13), not seven scrolling sections:
-- General (enable, then the Visibility block: combat driver, hover fade, both
-- opacities and Show tooltips), Layout (arrangement, then size and spacing), Bar
-- appearance and Button appearance (chrome + colors), Text, Flyout, and Buttons (which
-- macros occupy a slot, and the slot-order reset). A tab IS a schema row `group`,
-- so the strip cannot drift from the rows it partitions.
--
-- EVERY SCHEMA-DRAWN TAB COVERS MORE THAN ONE SUBJECT, so each block inside them
-- carries a `subgroup` heading (options-ui-§7): a tab holding a background block,
-- a border block and an icon block is three subjects under one label, and a player
-- scanning it has no way to tell where one ends. The heading is declared by the
-- row exactly as the tab is, so nothing here draws one. General's first line is
-- the one unheaded lead the rule allows (U-05b): the bar's own on/off switch,
-- alone on its line (settings rework 2026-12-09, D-3).
--
-- THE BORDER, BACKGROUND AND FONT BLOCKS ARE COMPOSED (options-ui-§16), not
-- typed out: H.BorderGroup, H.ColorPair and H.FontGroup emit the mandated rows in
-- the mandated order with the class-color companion beside every swatch, and
-- nine addons cannot drift into nine orders. `keys` and `defaults` are what keep
-- the STORED side of this page byte-identical to what it has always written --
-- the composer changes what is DECLARED, never what is stored.
--
-- WHAT IS NOT HERE ANY MORE. `Lock position` and `Reset position` moved to the
-- General page's Master controls tab (options-ui-§15) and were DELETED here: two
-- controls over one setting is exactly what that rule removes. Their stored paths
-- did not move -- `macroBar.locked` is still `macroBar.locked`.
--
-- Every setting is a KCM.Settings.Schema row, so each one is simultaneously a
-- widget here and a `/cm get|set macroBar.<field>` path — one definition, both
-- surfaces. Two of them are WHOLE-VALUE rows the row engine does not draw
-- (architecture-§5): `macroBar.order` and `macroBar.shown`. The Buttons tab draws
-- both as ONE draggable list -- shown slots first, each with a drag handle, then
-- the hidden ones, dimmed -- where a drag splices the order and a tick moves a
-- slot across the rule. Dropping one button onto another on the bar itself still
-- swaps the two (MacroBar.SwapSlots), and Reset slot order, under the list on the
-- same tab, puts the shipped order back.

local _, NS = ...
local KCM = NS
local L = KCM.L
local H = KCM.Settings.Helpers

local BAR_DEFAULTS = KCM.dbDefaults and KCM.dbDefaults.profile
    and KCM.dbDefaults.profile.macroBar or {}

-- Re-apply the whole bar after any setting changes. MacroBar.Update is
-- idempotent and self-defers in combat, so every row can share one apply.
local function applyBar()
    if KCM.MacroBar and KCM.MacroBar.Update then KCM.MacroBar.Update() end
end

-- A "Use the skin's ..." companion (FS-CM-FLIP; LibKa0s Options doc, Moving to this version): a
-- host row in the block's `extra`, written when no composer drew one for a swatch or a shadow.
-- From OptionsCompose minor 20 (LibKa0s v1.108.0) the composers emit the same companion at the same
-- path and skip one an `extra` row declares, so these rows, and their tooltips, stay the host's. Its
-- swatch stays live and keeps its value (options-ui-§17), so no companion grays it; Font
-- shadow, a toggle, is grayed by the composer while its companion is on. A swatch and its companions
-- are grayed only together, by the switch of the section they sit in (`block`'s `off`).
local function skinRow(key, label, tooltip)
    return { path = "macroBar." .. key, type = "bool", label = label, tooltip = tooltip,
             default = BAR_DEFAULTS[key] }
end

-- ---------------------------------------------------------------------------
-- Schema rows
-- ---------------------------------------------------------------------------
-- `row()` appends to KCM.Settings.Schema AND to this page's per-group bucket, so
-- the strip's draw is "render this group's rows, in declaration order" rather
-- than a second hand-written layout that can disagree with the schema. Defaults
-- are sourced from dbDefaults, never duplicated as literals (architecture-§5).

local GROUP_ORDER = {}
local groupRows   = {}

local function collect(spec)
    local list = groupRows[spec.group]
    if not list then
        list = {}
        groupRows[spec.group]   = list
        GROUP_ORDER[#GROUP_ORDER + 1] = spec.group
    end
    list[#list + 1] = spec
end

local function row(spec)
    local field = spec.path:match("([^.]+)$")
    spec.panel    = "macrobar"
    spec.section  = "macrobar"
    spec.default  = BAR_DEFAULTS[field]
    spec.apply    = spec.apply or applyBar
    H.AddRow(spec)
    collect(spec)
    return spec
end

-- A COMPOSED block: registered through the shared splice (which stamps `panel`,
-- `section` and this addon's per-row extras) and then collected in the same
-- order, so a composed block and a hand-written row are indistinguishable to the
-- renderer below. `decorate` carries RANGES only. A composed row's words are the
-- composer's; where the canonical tooltip misdescribes this addon's wiring the
-- block passes the composer's own `tooltips` field and says why beside it, and no
-- label is replaced (options-ui-§16, anti-pattern #106; settings rework 2026-12-09, A-1).
-- `off` is the block's switch, an `offIf` predicate: while it is off every row of the block is gray.
-- A row the composer already grays for its skin companion stays gray for either reason.
local function eitherOff(off, own)
    if own == nil then return off end
    return function(r)
        if off() then return true end
        if type(own) == "function" then return own(r) end
        return H.Get(own) == true
    end
end

local function block(rows, decorate, off)
    H.RegisterRows(rows, "macrobar", "macrobar", decorate)
    for _, r in ipairs(rows) do
        r.apply = r.apply or applyBar
        if off then r.disabledIf = eitherOff(off, r.disabledIf) end
        collect(r)
    end
    return rows
end

local function enum(...)
    local out = {}
    for i = 1, select("#", ...), 2 do
        out[#out + 1] = { value = select(i, ...), text = select(i + 1, ...) }
    end
    return out
end

-- The nine points a label or a count is pinned to (MacroBarLayout.LABEL_POINTS).
local function anchorPoints()
    return enum(
        "TOP_LEFT",      L["Top left"],
        "TOP_CENTER",    L["Top center"],
        "TOP_RIGHT",     L["Top right"],
        "LEFT",          L["Left"],
        "CENTER",        L["Center"],
        "RIGHT",         L["Right"],
        "BOTTOM_LEFT",   L["Bottom left"],
        "BOTTOM_CENTER", L["Bottom center"],
        "BOTTOM_RIGHT",  L["Bottom right"])
end

-- The `disabledIf` of a row that does nothing while the switch at `path` is off (options-ui-§22):
-- grayed until it is on. Only an explicit false is off, as the drawing code reads every switch
-- here. One predicate per switch, shared by its rows.
local offPredicates = {}
local function offIf(path)
    local off = offPredicates[path]
    if not off then
        off = function() return H.Get(path) == false end
        offPredicates[path] = off
    end
    return off
end

-- ── General ────────────────────────────────────────────────────────────────
--
-- The bar's on/off switch leads the tab unheaded and alone (options-ui-§7, U-05b),
-- then the Visibility block: WHEN the bar shows (Combat visibility), how opaque it
-- is at each end of the hover fade, and whether hovering shows a tooltip. Bar
-- opacity and Faded opacity sit side by side because they are the two ends of one
-- fade (item 020, CON-L06). Show tooltips is the block's last line: it is a
-- bar-wide hover behavior that also gates the flyout entries' tooltips, not a
-- property of the icon (CON-L04), and a second unheaded setting row beside the
-- master switch is what U-05b forbids (settings rework 2026-12-09, D-3). Every
-- move is a declaration edit: no path, default or range moved.
--
-- THE WORDS on this page follow options-ui-§32 since the settings review of 2026-12-30: what the row
-- does, "Default: ...", "Needs ..." and last "Multiplied by ...". A host row types its own default
-- sentence, and tests/test_settings_layout.lua holds each one against the shipped default.

row{
    path = "macroBar.enabled", type = "bool", group = "General",
    label = L["Enable macro bar"],
    tooltip = L["Turn the macro bar on. While it is off, the bar is hidden and does no work. Default: on."],
    -- Apply-only, and deliberately so (CM-R-05): the write has already landed
    -- by the time an apply runs. MB.ApplyEnabled re-reads the flag and
    -- reconciles the frames, and it owns the in-combat "will appear/hide when
    -- combat ends" notice — which is why `/cm bar on|off` routes back through
    -- Schema:Set to this same row rather than applying on its own.
    apply = function()
        if KCM.MacroBar and KCM.MacroBar.ApplyEnabled then
            KCM.MacroBar.ApplyEnabled()
        end
    end,
}
-- The value TEXTS match General visibility's words (options-ui-§21, CON-L14); the
-- declared ORDER and the stored values do not move, because SlashParse's
-- allowedText prints the allowed values in this order and `/cm set`'s error output
-- would change with it. "Only out of combat" is what HIDE_IN_COMBAT has always
-- meant (MacroBarModel.ResolveVisibility).
row{
    path = "macroBar.combatMode", type = "string",
    group = "General", subgroup = L["Visibility"], startsLine = true,
    values = enum(
        "ALWAYS",          L["Always"],
        "HIDE_IN_COMBAT",  L["Only out of combat"],
        "ONLY_IN_COMBAT",  L["Only in combat"]),
    label = L["Combat visibility"],
    tooltip = L["When the bar shows, in and out of combat. It changes the moment combat starts or ends. The bar also has to be allowed by General visibility on the General page > Master controls. Default: Always."],
}
row{
    path = "macroBar.fadeUnlessHover", type = "bool",
    group = "General", subgroup = L["Visibility"],
    label = L["Fade unless hovered"],
    tooltip = L["Keep the bar faded until you move the mouse over it. Faded buttons still work; only their opacity changes. Default: off."],
}
row{
    path = "macroBar.alpha", type = "number", min = 0.1, max = 1.0, step = 0.05, isPercent = true,
    group = "General", subgroup = L["Visibility"], startsLine = true,
    label = L["Bar opacity"],
    tooltip = L["Opacity of the whole bar when it is not faded out. Default: 100%. Multiplied by Master opacity on the General page > Master controls."],
}
row{
    path = "macroBar.fadeAlpha", type = "number", min = 0.0, max = 1.0, step = 0.05, isPercent = true,
    group = "General", subgroup = L["Visibility"],
    label = L["Faded opacity"],
    tooltip = L["Opacity of the bar while it is faded. 0% hides it until you move the mouse over it. Default: 15%. Needs Fade unless hovered. Multiplied by Master opacity on the General page > Master controls."],
    disabledIf = offIf("macroBar.fadeUnlessHover"),
}
row{
    path = "macroBar.tooltips", type = "bool",
    group = "General", subgroup = L["Visibility"], startsLine = true,
    label = L["Show tooltips"],
    tooltip = L["Show the picked item's or spell's tooltip when you hover a bar button or a flyout entry. Default: on."],
}

-- ── Layout ─────────────────────────────────────────────────────────────────
--
-- Two blocks (CON-L08): how the grid is ARRANGED, then how big it is. Orientation
-- leads Buttons per row because it decides whether "per row" is a row or a column,
-- and direction pairs with direction. Pixel rows say "(px)" (options-ui-§21).

row{
    path = "macroBar.orientation", type = "string",
    group = "Layout", subgroup = L["Arrangement"], startsLine = true,
    values = enum("HORIZONTAL", L["Horizontal (fill rows)"], "VERTICAL", L["Vertical (fill columns)"]),
    label = L["Orientation"],
    tooltip = L["Which axis the buttons fill first. Horizontal runs along a row then wraps to the next row; Vertical runs down a column then wraps to the next column. Default: Horizontal (fill rows)."],
}
-- `max` is derived rather than a literal: it's the slot count, and a
-- hardcoded number is exactly what just went stale (13 -> 15 when this
-- branch added two categories). settings/ loads after defaults/ in
-- ConsumableMaster.toc, so KCM.Categories.LIST already exists here.
row{
    path = "macroBar.perRow", type = "number", min = 1,
    max = KCM.Categories and KCM.Categories.LIST and #KCM.Categories.LIST or 13,
    step = 1, group = "Layout", subgroup = L["Arrangement"],
    label = L["Buttons per row"],
    tooltip = L["How many buttons fit along the axis the bar fills first — a row when the orientation is Horizontal, a column when it is Vertical. The maximum puts every macro on one line. Default: 16."],
}
row{
    path = "macroBar.growthH", type = "string", group = "Layout", subgroup = L["Arrangement"],
    values = enum("RIGHT", L["Right"], "LEFT", L["Left"]),
    label = L["Horizontal growth direction"],
    tooltip = L["Which way new buttons are added across the bar. Default: Right."],
}
row{
    path = "macroBar.growthV", type = "string", group = "Layout", subgroup = L["Arrangement"],
    values = enum("DOWN", L["Down"], "UP", L["Up"]),
    label = L["Vertical growth direction"],
    tooltip = L["Which way new buttons are added up and down the bar. Default: Down."],
}
row{
    path = "macroBar.buttonSize", type = "number", min = 16, max = 64, step = 1,
    group = "Layout", subgroup = L["Size and spacing"], startsLine = true,
    label = L["Button size (px)"],
    tooltip = L["Width and height of each button, in pixels. Default: 36 px."],
}
row{
    path = "macroBar.spacing", type = "number", min = 0, max = 24, step = 1,
    group = "Layout", subgroup = L["Size and spacing"],
    label = L["Button spacing (px)"],
    tooltip = L["Gap between adjacent buttons, in pixels. Default: 4 px."],
}
row{
    path = "macroBar.padding", type = "number", min = 0, max = 24, step = 1,
    group = "Layout", subgroup = L["Size and spacing"],
    label = L["Bar padding (px)"],
    tooltip = L["Inset between the outer buttons and the edge of the bar's backdrop, in pixels. Default: 4 px."],
}
-- The BAR's own scale, not the addon's. The General page's Master scale is a
-- separate, addon-wide setting and the two compose (options-ui-§15); neither is
-- the other's duplicate and neither may be conflated with it.
row{
    path = "macroBar.scale", type = "number", min = 0.5, max = 2.0, step = 0.05,
    group = "Layout", subgroup = L["Size and spacing"],
    label = L["Bar scale"],
    tooltip = L["Scales this bar, buttons and backdrop together. Default: 1. Multiplied by Master scale on the General page > Master controls."],
}

-- ── Bar appearance ─────────────────────────────────────────────────────────
--
-- A BACKGROUND, NOT A BAR (options-ui-§16). The macro bar is a button container
-- with a backdrop and no fill texture, so it takes a swatch and its class-color
-- companion and nothing else; a "bar texture" picker here would be a control
-- wired to nothing. That is why the swatch is composed with H.ColorPair and the
-- bar composer is not called anywhere in this addon.

-- The leading toggles read `Show background` / `Show border` (CON-L-new2,
-- options-ui-§16's own name for the border one): each sits under its own heading,
-- so the noun is already stated, and no subsection repeats the tab it sits on.
row{
    path = "macroBar.barBackdrop", type = "bool",
    group = "Bar appearance", subgroup = L["Background"], startsLine = true,
    label = L["Show background"],
    tooltip = L["Draw a filled backdrop behind the buttons. Default: on."],
}
block(H.ColorPair{
    page = "macrobar", group = "Bar appearance", subgroup = L["Background"],
    prefix = "macroBar.",
    key = "barBackdropColor", companionKey = "useClassColorBarBackdrop",
    label = L["Background color"],
    defaults = {
        barBackdropColor         = BAR_DEFAULTS.barBackdropColor,
        useClassColorBarBackdrop = BAR_DEFAULTS.useClassColorBarBackdrop,
    },
    -- PLAYER, not a tracked unit: this bar describes nothing but the player's own
    -- macros, and modules/MacroBar.lua's applyBackdrop resolves it with a nil unit
    -- through KCM.SwatchColor.
    classColor = { source = "player" },
    needs = L["Show background"],
    extra = { skinRow("barBackdropColorFromSkin", L["Use the skin's color"],
        L["Fill the bar's backdrop with the skin's color. Background color is not read while this is on. Default: on. Needs Show background."]) },
}, nil, offIf("macroBar.barBackdrop"))
block(H.BorderGroup{
    page = "macrobar", group = "Bar appearance", subgroup = L["Border"],
    show = true, prefix = "macroBar.",
    keys = {
        borderShow          = "barBorder",
        borderStyle         = "barBorderStyle",
        borderSize          = "barBorderSize",
        borderColor         = "barBorderColor",
        useClassColorBorder = "useClassColorBarBorder",
    },
    defaults = {
        borderShow          = BAR_DEFAULTS.barBorder,
        borderStyle         = BAR_DEFAULTS.barBorderStyle,
        borderSize          = BAR_DEFAULTS.barBorderSize,
        borderColor         = BAR_DEFAULTS.barBorderColor,
        useClassColorBorder = BAR_DEFAULTS.useClassColorBarBorder,
        borderStyleFromSkin = BAR_DEFAULTS.barBorderStyleFromSkin,
    },
    -- `macroBar.barBorderStyleFromSkin` (CM-03): a real `bar.borderStyle` in a skin
    -- takes the bar's and the flyout's edge, thickness included (FS-CM-FLIP), and the
    -- composer grays the rows. A skin's None defers, so they stay live and drawn.
    fromSkin = "bar",
    classColor = { source = "player" },
    -- Keyed by the composer's LEAF. The canonical words describe one element's border; this
    -- block also draws the flyout panel's edge (modules/MacroBarFlyout.lua's BB.BarEdge), so each
    -- canonical tooltip misdescribes the wiring (options-ui-§16; settings rework 2026-12-09, D-5).
    tooltips = {
        -- Misdescribes the wiring: the toggle shows or hides the flyout panel's border too.
        borderShow  = L["Draw a border around the bar and around the flyout panel."],
        -- Misdescribes the wiring: the texture is drawn on the flyout panel's edge too.
        borderStyle = L["LibSharedMedia border texture for the bar's and the flyout panel's edge. Any border another addon registers shows up here too."],
        -- Misdescribes the wiring: the thickness is the flyout panel's border's too.
        borderSize  = L["Thickness of the bar's and the flyout panel's border, in pixels."],
        -- Misdescribes the wiring: the color tints the flyout panel's border too.
        borderColor = L["Color and opacity of the bar's and the flyout panel's border."],
    },
    extra = { skinRow("barBorderColorFromSkin", L["Use the skin's color"],
        L["Draw the bar's and the flyout's border in the skin's color. Border color is not read while this is on. Default: on."]) },
}, {
    ["macroBar.barBorderSize"] = { min = 1, max = 16, step = 1 },
})

-- ── Button appearance ──────────────────────────────────────────────────────

row{
    path = "macroBar.buttonBackdrop", type = "bool",
    group = "Button appearance", subgroup = L["Background"], startsLine = true,
    label = L["Show background"],
    tooltip = L["Fill each button behind its icon. Visible mainly while an icon is still loading. Default: on."],
}
block(H.ColorPair{
    page = "macrobar", group = "Button appearance", subgroup = L["Background"],
    prefix = "macroBar.",
    key = "buttonBackdropColor", companionKey = "useClassColorButtonBackdrop",
    label = L["Background color"],
    defaults = {
        buttonBackdropColor         = BAR_DEFAULTS.buttonBackdropColor,
        useClassColorButtonBackdrop = BAR_DEFAULTS.useClassColorButtonBackdrop,
    },
    classColor = { source = "player" },
    needs = L["Show background"],
    extra = { skinRow("buttonBackdropColorFromSkin", L["Use the skin's color"],
        L["Fill each button with the skin's color. Background color is not read while this is on. Default: on. Needs Show background."]) },
}, nil, offIf("macroBar.buttonBackdrop"))
-- `buttonBorderOffset` is a legitimate extra of the same kind, so it goes in
-- `extra` and is appended AFTER the mandated four — never interleaved with them
-- (options-ui-§16).
block(H.BorderGroup{
    page = "macrobar", group = "Button appearance", subgroup = L["Border"],
    show = true, prefix = "macroBar.",
    keys = {
        borderShow          = "buttonBorder",
        borderStyle         = "buttonBorderStyle",
        borderSize          = "buttonBorderSize",
        borderColor         = "buttonBorderColor",
        useClassColorBorder = "useClassColorButtonBorder",
    },
    defaults = {
        borderShow          = BAR_DEFAULTS.buttonBorder,
        borderStyle         = BAR_DEFAULTS.buttonBorderStyle,
        borderSize          = BAR_DEFAULTS.buttonBorderSize,
        borderColor         = BAR_DEFAULTS.buttonBorderColor,
        useClassColorBorder = BAR_DEFAULTS.useClassColorButtonBorder,
        borderStyleFromSkin = BAR_DEFAULTS.buttonBorderStyleFromSkin,
    },
    -- `macroBar.buttonBorderStyleFromSkin` (CM-03): the buttons are icons, so
    -- they follow the skin's ICON border family (`icon.borderStyle` and
    -- `icon.borderSize`), which governs the thickness slider as well.
    fromSkin = "icon",
    classColor = { source = "player" },
    extra = {
        {
            path = "macroBar.buttonBorderOffset", type = "number",
            min = 0, max = 16, step = 1,
            label = L["Border offset (px)"],
            tooltip = L["Pushes the border outward, away from the icon. Raise this if a thick border is bleeding over the artwork; 0 draws it centered on the button's edge. Default: 2 px. Needs Show border."],
            disabledIf = offIf("macroBar.buttonBorder"),
            default = BAR_DEFAULTS.buttonBorderOffset,
        },
        skinRow("buttonBorderColorFromSkin", L["Use the skin's color"],
            L["Draw each button's border in the skin's color. Border color is not read while this is on. Default: on."]),
    },
}, {
    ["macroBar.buttonBorderSize"] = { min = 1, max = 16, step = 1 },
})
row{
    -- min 8: the library's icon crop (KCM.ICON_CROP, 0.08), the floor every bar icon draws at
    -- (R11); a stored value below it still loads and draws at the floor.
    path = "macroBar.iconZoom", type = "number", min = 8, max = 40, step = 1,
    group = "Button appearance", subgroup = L["Icon"], startsLine = true,
    label = L["Icon zoom (%)"],
    tooltip = L["Crops this percentage off each side of the icon. A little zoom trims the dark edge baked into most item icons so it doesn't read as a second border. Default: 8%."],
}
row{
    path = "macroBar.showGCD", type = "bool",
    group = "Button appearance", subgroup = L["Icon"],
    label = L["Show GCD swipe"],
    tooltip = L["Show the short swipe every button makes after you use an ability. While it is off, the last second or so of a real cooldown is hidden too. Default: off."],
}
row{
    -- Never 0: a button nobody can see could still be clicked.
    path = "macroBar.emptyAlpha", type = "number", min = 0.1, max = 1.0, step = 0.05, isPercent = true,
    group = "Button appearance", subgroup = L["Icon"], startsLine = true,
    label = L["Empty button opacity"],
    tooltip = L["Opacity of a button's icon while its macro has nothing to use. Clicking it still says why. Default: 100%."],
}
-- The stack count, a section of its own led by its switch (settings review 2026-12-30, D-1). Size
-- and place only: font, color and outline are the skin's (options-ui-§25). Drawn by BB.ApplyCount
-- on the bar's buttons and on the flyout's entries alike.
row{
    path = "macroBar.showCount", type = "bool",
    group = "Button appearance", subgroup = L["Stack count"], startsLine = true,
    label = L["Show stack count"],
    tooltip = L["Show how many of the picked item you carry, on each button and flyout entry. Default: on."],
}
row{
    path = "macroBar.countSize", type = "number", min = 0, max = 32, step = 1,
    group = "Button appearance", subgroup = L["Stack count"], startsLine = true,
    label = L["Count size (px, 0 = game)"],
    tooltip = L["Height of the stack count, in pixels. 0 keeps the game's own size. Default: 0 px. Needs Show stack count."],
    disabledIf = offIf("macroBar.showCount"),
}
row{
    path = "macroBar.countPoint", type = "string",
    group = "Button appearance", subgroup = L["Stack count"],
    values = anchorPoints(),
    label = L["Count anchor point"],
    tooltip = L["The point of the button the stack count is pinned to. Default: Bottom right. Needs Show stack count."],
    disabledIf = offIf("macroBar.showCount"),
}
row{
    path = "macroBar.countOffsetX", type = "number", min = -20, max = 20, step = 1,
    group = "Button appearance", subgroup = L["Stack count"], startsLine = true,
    label = L["X offset (px)"],
    tooltip = L["Horizontal offset from the anchor, in pixels. Default: -2 px. Needs Show stack count."],
    disabledIf = offIf("macroBar.showCount"),
}
row{
    path = "macroBar.countOffsetY", type = "number", min = -20, max = 20, step = 1,
    group = "Button appearance", subgroup = L["Stack count"],
    label = L["Y offset (px)"],
    tooltip = L["Vertical offset from the anchor, in pixels. Default: 2 px. Needs Show stack count."],
    disabledIf = offIf("macroBar.showCount"),
}

-- ── Text ───────────────────────────────────────────────────────────────────
--
-- The tab styling the buttons' text is named Text (options-ui-§16, U-10d; it read
-- Labels until the settings rework of 2026-12-09, D-8). Three blocks, three
-- headings: what the label SAYS (Content, which no longer restates the tab's
-- name), where it SITS (Position, not Layout, which is a tab on this page:
-- CON-L10), and how it is DRAWN. The last of those is the canonical font group
-- (options-ui-§16), composed. The host rows under Content and Position do nothing
-- while Show button labels is off, so they are gray then and their tooltips say so (options-ui-§21, -§22).

row{
    path = "macroBar.buttonLabel", type = "bool",
    group = "Text", subgroup = L["Content"], startsLine = true,
    label = L["Show button labels"],
    tooltip = L["Label each button with its category name. The text scales with the button size. Default: on."],
}
row{
    path = "macroBar.labelText", type = "string", group = "Text", subgroup = L["Content"],
    values = enum(
        "AUTO",  L["Auto (shorten to fit)"],
        "FULL",  L["Always full name"],
        "SHORT", L["Always short name"]),
    label = L["Label text"],
    tooltip = L["Auto uses the full category name and falls back to a short form only when the full one won't fit inside the button. Default: Always short name. Needs Show button labels."],
    disabledIf = offIf("macroBar.buttonLabel"),
}
row{
    path = "macroBar.labelPoint", type = "string",
    group = "Text", subgroup = L["Position"], startsLine = true,
    values = anchorPoints(),
    label = L["Label anchor point"],
    tooltip = L["The point of the button the label is pinned to. Default: Bottom center. Needs Show button labels."],
    disabledIf = offIf("macroBar.buttonLabel"),
}
row{
    path = "macroBar.labelPlacement", type = "string", group = "Text", subgroup = L["Position"],
    values = enum("INSIDE", L["Inside the button"], "OUTSIDE", L["Outside the button"]),
    label = L["Label placement"],
    tooltip = L["Inside draws the label over the icon; Outside pushes it just beyond that edge of the button. Outside labels can overlap a neighboring button when spacing is tight. Default: Outside the button. Needs Show button labels."],
    disabledIf = offIf("macroBar.buttonLabel"),
}
row{
    path = "macroBar.labelOffsetX", type = "number", min = -20, max = 20, step = 1,
    group = "Text", subgroup = L["Position"],
    label = L["Label X offset (px)"],
    tooltip = L["Horizontal offset from the anchor, in pixels. Default: 0 px. Needs Show button labels."],
    disabledIf = offIf("macroBar.buttonLabel"),
}
row{
    path = "macroBar.labelOffsetY", type = "number", min = -20, max = 20, step = 1,
    group = "Text", subgroup = L["Position"],
    label = L["Label Y offset (px)"],
    tooltip = L["Vertical offset from the anchor, in pixels. Default: 3 px. Needs Show button labels."],
    disabledIf = offIf("macroBar.buttonLabel"),
}
block(H.FontGroup{
    page = "macrobar", group = "Text", subgroup = L["Font"], prefix = "macroBar.",
    keys = {
        font              = "labelFont",
        -- The canonical `Font size` row, stored as this addon's `labelScale`. The
        -- size is a PERCENTAGE of the button rather than a point height, so the
        -- labels keep their proportions when the bar is resized — which is why its
        -- tooltip is the host's (below) and the range is restored to the shipped
        -- 10-50. The label stays canonical (options-ui-§16); the unit is in the tooltip.
        fontSize          = "labelScale",
        fontColor         = "labelColor",
        useClassColorFont = "useClassColorLabel",
        fontFlags         = "labelFlags",
        fontShadow        = "labelShadow",
    },
    -- Keyed by the composer's LEAF name, not by this addon's stored key: `keys`
    -- renames the path, `defaults` fills the row the leaf names.
    defaults = {
        fontSize          = BAR_DEFAULTS.labelScale,
        fontColor         = BAR_DEFAULTS.labelColor,
        useClassColorFont = BAR_DEFAULTS.useClassColorLabel,
        fontShadow        = BAR_DEFAULTS.labelShadow,
        fontFromSkin      = BAR_DEFAULTS.labelFontFromSkin,
    },
    -- `macroBar.labelFontFromSkin` (CM-03): the labels' face follows the skin's
    -- `hud.font`; the size stays the player's. `flagsFromSkin` (LibKa0s v1.82.0,
    -- compose minor 14, ruling D-07) leads the flags with From skin, the default,
    -- which follows the Skin tab's Font outline; a picked flag wins. Together they
    -- are D-07's minimum font setting. The color and the shadow take their own
    -- companions (FS-CM-FLIP); the face and the flags' defaults are the composer's.
    fromSkin = true,
    flagsFromSkin = true,
    classColor = { source = "player" },
    -- options-ui-§21's dependent tail on every row the block emits (OptionsCompose minor 22,
    -- LibKa0s v1.130.0, G-29), after the fontSize override below; the two companions in `extra`
    -- take none from the composer, so theirs is in their own words.
    needs = L["Show button labels"],
    tooltips = {
        -- Misdescribes the wiring: the canonical words say points, and this size is a percentage of the button.
        fontSize = L["Label font size, as a percentage of the button's size (%), so labels stay proportional when you resize the bar. Clamped to a legible 6-24pt."],
    },
    extra = {
        skinRow("labelColorFromSkin", L["Use the skin's color"],
            L["Draw the button labels in the skin's color. Font color is not read while this is on. Default: on. Needs Show button labels."]),
        skinRow("labelShadowFromSkin", L["Use the skin's shadow"],
            L["Draw the skin's shadow behind the labels. Font shadow is not read while this is on. Default: on. Needs Show button labels."]),
    },
}, {
    -- The composer's spec carries no range field, and its 6-32 default would
    -- silently CLAMP a profile that had already stored 40%. So the shipped range
    -- is restored here; the tooltip above says what the number means.
    ["macroBar.labelScale"] = { min = 10, max = 50, step = 1 },
}, offIf("macroBar.buttonLabel"))

-- ── Flyout ─────────────────────────────────────────────────────────────────
--
-- What the flyout DOES (Behavior), then where it opens and how big it is
-- (Placement), its panel (Background) and the band and arrow it draws on the bar
-- button (Indicator, not Icon: Button appearance > Icon is about icons). Item 020,
-- CON-L11/L12: only declaration order, startsLine and the headings moved.

row{
    path = "macroBar.flyout", type = "bool",
    group = "Flyout", subgroup = L["Behavior"], startsLine = true,
    label = L["Enable flyout"],
    tooltip = L["Turn the flyout on: a small arrow on each button that opens every item or spell in that category you can use now. While it is off, the buttons have no arrow. Entries look like the bar's buttons (Macro Bar > Button appearance), and the panel's border is Macro Bar > Bar appearance > Border. Default: on."],
}
row{
    path = "macroBar.flyoutAutoClose", type = "number", min = 0, max = 30, step = 0.5,
    group = "Flyout", subgroup = L["Behavior"],
    label = L["Auto-close delay (seconds, 0 = off)"],
    tooltip = L["How long to wait before closing an open flyout you are not using. Moving the mouse away or clicking always closes it at once. Default: 1 second. Needs Enable flyout."],
    disabledIf = offIf("macroBar.flyout"),
}
row{
    path = "macroBar.flyoutMax", type = "number", min = 1, max = 16, step = 1,
    group = "Flyout", subgroup = L["Behavior"], startsLine = true,
    label = L["Maximum flyout entries"],
    tooltip = L["The most entries a flyout shows. With more to offer, it shows the top-ranked ones. Default: 12. Needs Enable flyout."],
    disabledIf = offIf("macroBar.flyout"),
}
row{
    path = "macroBar.flyoutInvert", type = "bool", group = "Flyout", subgroup = L["Behavior"],
    label = L["Reverse flyout order"],
    tooltip = L["By default the highest-ranked item sits closest to the button. Turn this on to put it furthest away. Default: off. Needs Enable flyout."],
    disabledIf = offIf("macroBar.flyout"),
}
row{
    path = "macroBar.flyoutPoint", type = "string",
    group = "Flyout", subgroup = L["Placement"], startsLine = true,
    values = enum("TOP", L["Top"], "BOTTOM", L["Bottom"], "LEFT", L["Left"], "RIGHT", L["Right"]),
    label = L["Flyout side"],
    tooltip = L["Which edge the arrow sits on, and the direction the flyout grows from there. Default: Top. Needs Enable flyout."],
    disabledIf = offIf("macroBar.flyout"),
}
row{
    path = "macroBar.flyoutGap", type = "number", min = 0, max = 20, step = 1,
    group = "Flyout", subgroup = L["Placement"],
    label = L["Spacing from button (px)"],
    tooltip = L["Gap between the button and the first flyout entry, in pixels. Raise it if a thick border overlaps the flyout. Default: 4 px. Needs Enable flyout."],
    disabledIf = offIf("macroBar.flyout"),
}
row{
    path = "macroBar.flyoutScale", type = "number", min = 40, max = 150, step = 5,
    group = "Flyout", subgroup = L["Placement"], startsLine = true,
    label = L["Flyout button size (% of button)"],
    tooltip = L["Flyout entry size as a percentage of the main button size. Default: 100%. Needs Enable flyout."],
    disabledIf = offIf("macroBar.flyout"),
}
row{
    path = "macroBar.flyoutSpacing", type = "number", min = 0, max = 16, step = 1,
    group = "Flyout", subgroup = L["Placement"],
    label = L["Flyout spacing (px)"],
    tooltip = L["Gap between flyout entries, in pixels. Default: 2 px. Needs Enable flyout."],
    disabledIf = offIf("macroBar.flyout"),
}
row{
    path = "macroBar.flyoutPadding", type = "number", min = 0, max = 16, step = 1,
    group = "Flyout", subgroup = L["Placement"], startsLine = true,
    label = L["Flyout padding (px)"],
    tooltip = L["Inset between the flyout's entries and the edge of its panel, in pixels. Default: 3 px. Needs Enable flyout."],
    disabledIf = offIf("macroBar.flyout"),
}
row{
    path = "macroBar.flyoutBackdrop", type = "bool",
    group = "Flyout", subgroup = L["Background"], startsLine = true,
    label = L["Show background"],
    tooltip = L["Draw a panel behind the flyout. Worth keeping on: without it, a flyout opening over a second row of bar buttons looks just like more bar. Its border is Macro Bar > Bar appearance > Border. Default: on. Needs Enable flyout."],
    disabledIf = offIf("macroBar.flyout"),
}
block(H.ColorPair{
    page = "macrobar", group = "Flyout", subgroup = L["Background"],
    prefix = "macroBar.",
    key = "flyoutBackdropColor", companionKey = "useClassColorFlyoutBackdrop",
    label = L["Background color"],
    defaults = {
        flyoutBackdropColor         = BAR_DEFAULTS.flyoutBackdropColor,
        useClassColorFlyoutBackdrop = BAR_DEFAULTS.useClassColorFlyoutBackdrop,
    },
    classColor = { source = "player" },
    -- The panel is drawn only while Show background is on, which itself needs Enable flyout
    -- (OptionsCompose minor 22's `needs`, G-29).
    needs = L["Show background"],
    extra = { skinRow("flyoutBackdropColorFromSkin", L["Use the skin's color"],
        L["Fill the flyout's panel with the skin's color. Background color is not read while this is on. Default: on. Needs Show background."]) },
}, nil, eitherOff(offIf("macroBar.flyout"), offIf("macroBar.flyoutBackdrop")))
row{
    path = "macroBar.flyoutIndicatorScale", type = "number", min = 5, max = 50, step = 1,
    group = "Flyout", subgroup = L["Indicator"], startsLine = true,
    label = L["Shaded band thickness (% of icon)"],
    tooltip = L["How deep the shaded strip across the icon is, as a percentage of the button — so it keeps its proportions when you resize the bar. Raise it for an easier hover target; it is capped at half the button, and the button label automatically moves clear when the two share an edge. Default: 33%. Needs Enable flyout."],
    disabledIf = offIf("macroBar.flyout"),
}
row{
    path = "macroBar.flyoutArrowScale", type = "number", min = 25, max = 250, step = 5,
    group = "Flyout", subgroup = L["Indicator"],
    label = L["Arrow size (% of band)"],
    tooltip = L["Arrow size as a percentage of the shaded band's thickness. Over 100% the arrow deliberately overflows the band onto the icon, which keeps it readable on small buttons. Default: 100%. Needs Enable flyout."],
    disabledIf = offIf("macroBar.flyout"),
}
block(H.ColorPair{
    page = "macrobar", group = "Flyout", subgroup = L["Indicator"],
    prefix = "macroBar.",
    key = "flyoutShadeColor", companionKey = "useClassColorFlyoutShade",
    label = L["Shaded band color"],
    defaults = {
        flyoutShadeColor         = BAR_DEFAULTS.flyoutShadeColor,
        useClassColorFlyoutShade = BAR_DEFAULTS.useClassColorFlyoutShade,
    },
    classColor = { source = "player" },
    -- Every Indicator row beside it ends "Needs Enable flyout."; the composed pair says it through
    -- the composer (OptionsCompose minor 22, G-29), never through `tooltips`.
    needs = L["Enable flyout"],
    extra = { skinRow("flyoutShadeColorFromSkin", L["Use the skin's color"],
        L["Draw the shaded band in the skin's color. Shaded band color is not read while this is on. Default: on. Needs Enable flyout."]) },
}, nil, offIf("macroBar.flyout"))

-- ── Buttons ────────────────────────────────────────────────────────────────
--
-- The two WHOLE-VALUE rows behind the Buttons tab (architecture-§5). A list over
-- a FIXED member set -- the shipped categories -- that the player only reorders
-- or toggles is a value, written whole through the helper like any other row.
-- The row engine draws neither: the tab draws them as one draggable list
-- (settings/MacroBarSlots.lua), a length no schema knows, and a drag on the bar
-- itself writes the order too. Being rows is what puts every write -- the list's
-- drag and tick, the bar's swap, Reset slot order, the page's Defaults, `/cm set`
-- -- through one seam.
local function slotKeys()
    return KCM.MacroBarModel and KCM.MacroBarModel.AllKeys() or {}
end
row{
    path = "macroBar.order", type = "order", group = "Buttons", members = slotKeys,
    label = L["Slot order"],
    tooltip = L["The order the macros sit in on the bar. Drag a button by its handle (Macro Bar > Buttons), or drop one button onto another on the bar itself to swap the two; Reset slot order puts the shipped order back."],
}
row{
    path = "macroBar.shown", type = "map", group = "Buttons", members = slotKeys, valueType = "bool",
    label = L["Buttons on the bar"],
    tooltip = L["Which macros have a button on the bar. A macro this does not name has one."],
}

-- ---------------------------------------------------------------------------
-- Actions
-- ---------------------------------------------------------------------------

-- Through the schema helper: `macroBar.order` is a row, its validator stores a
-- copy of the shipped order, and its apply re-applies the bar.
local function doResetOrder()
    if not (KCM.Schema and KCM.Schema:Set("macroBar.order", BAR_DEFAULTS.order or {})) then return end
    H.RefreshAllPanels()
    KCM.Say("macro bar slot order reset.")
end

-- Top-right Defaults button (options-ui-§5): every setting on THIS PAGE back to
-- its shipped value, plus the bar's position, slot order and per-macro
-- visibility. Other pages' settings are untouched — including
-- `macroBar.locked`, which is stored in the same table but is the General page's
-- row now and comes back with its own page.
--
-- EVERY ROW THROUGH THE SCHEMA HELPER, IN PLACE (architecture-§5). This used to
-- replace the whole `macroBar` table with a copy of the defaults, which skipped
-- every row's validation and left anything holding the old table reading a stale
-- one. It is one batch, so the bar is still re-applied once and the page still
-- rebuilt once, as the whole-table write did. It is a bulk reset, so it logs one
-- `[Set] reset Macro Bar page: N rows` line and no row of its own
-- (debug-logging-§10).
--
-- A table default (every color) goes in as a COPY: a row's `default` IS the
-- dbDefaults table, and storing it would alias the defaults into the profile.
local function doResetPage()
    local cfg = KCM.db and KCM.db.profile and KCM.db.profile.macroBar
    if not cfg then return end
    -- The slot order and visibility ARE rows, so the walk resets them with
    -- everything else.
    local entries = {}
    for _, def in ipairs(KCM.Settings.Schema) do
        if def.panel == "macrobar" and def.default ~= nil then
            local v = def.default
            entries[#entries + 1] = { path = def.path, value = type(v) == "table" and CopyTable(v) or v }
        end
    end
    -- The batch is all or nothing, so it runs FIRST: a refused batch writes no
    -- row, and the position must not move on its own either.
    if not H.SetManyAndRefresh(entries, {
        onChange = applyBar, structural = true,
        bulk = { act = "reset", scope = "Macro Bar page" },
    }) then
        KCM.Say(L["Macro bar defaults were not applied; the bar's position was left as it was."])
        return
    end
    -- The drag-written position has no row, so it goes back through the one
    -- function that owns it.
    if KCM.MacroBar and KCM.MacroBar.ResetPosition then KCM.MacroBar.ResetPosition() end
end

-- ---------------------------------------------------------------------------
-- Renderer
-- ---------------------------------------------------------------------------

-- ---------------------------------------------------------------------------
-- The tab strip (options-ui-§13)
-- ---------------------------------------------------------------------------
--
-- Seven sections, one scroll: the page was a wall a player had to read past to
-- reach the one setting they came for. Each section is a tab now, and only the
-- active one draws.
--
-- One entry per tab, and the `group` string IS the partition key its rows carry
-- — there is no second field naming the tab, for the reason options-ui-§13 gives
-- against one: a tab list declared apart from the rows goes stale the first time
-- a section is renamed and nothing says so. tests/test_schema_tabs.lua pins the two
-- against each other.
--
-- Order: General first (the master toggle for this bar, then the Visibility block
-- that used to be a tab of its own, item 020, CON-L05, and since 2026-12-09 ends
-- with Show tooltips), then the three geometry-and-paint tabs in the order a bar is
-- built (Layout, Bar appearance, Button appearance), then Text (the buttons' labels,
-- so it sits with them), Flyout (its own surface), and Buttons last: what is ON the bar
-- is set once and left. Its Reset slot order sits under the list it resets
-- (CON-L07).
--
-- Three renames. "Labels" became "Text" in the settings rework of 2026-12-09
-- (options-ui-§16, U-10d: a tab styling a surface's text is named Text). "Bar" became "General" because on a page called Macro Bar the
-- word carried nothing and it collided with "Bar appearance" two tabs along.
-- "Macros on the bar" became "Buttons" for the same reason — every tab here is
-- about the bar, and what the tab actually lists is one entry per BUTTON the bar
-- can carry. It read "Contents" for one release; "Buttons" names the things on
-- screen rather than the abstraction, and it is the word the rest of the page
-- already uses (Button appearance). "Bar appearance" and "Button appearance" KEEP their qualifiers:
-- two surfaces coexist on this page, each with its own backdrop and border, so
-- there the word is doing real work.
--
-- THE STRIP IS BUILT HERE, NOT BY RenderTabbedSchema, and deliberately (issue
-- #41). That call's tab click clears the scroll and re-renders itself with no
-- host hook ahead of the clear, so cancelReorder could not run before
-- ResetScroll on a switch away from the Buttons tab -- the one ordering this page
-- cannot give up. Re-check if the library grows such a hook.
--
-- EVERY SCHEMA-BACKED TAB DRAWS THROUGH THE LIBRARY'S ROW ENGINE. Declaration
-- order IS the layout — the pairing, the `startsLine` flushes and the subsection
-- headings are all read off the rows — so there is no second, hand-written
-- ordering here that could disagree with the schema the strip partitions.

local function drawGroup(group)
    return function(ctx)
        H.RenderRows(ctx, groupRows[group] or {}, nil, nil, { noHeadings = true })
    end
end

-- Reset slot order sits BELOW the list it resets (CON-L07): the list is where the
-- order is edited, so the act that undoes the edits belongs with it. The handler
-- is the one the General tab used to carry.
local function drawButtons(ctx)
    H.Label(ctx, L["Drag a button by its handle to change its place, here or on the bar itself. Click its tick to take it off the bar: hidden buttons wait below the line, and one you put back joins the end of the bar."],
        "medium")
    local scroll = H.EnsureScroll(ctx)
    H.AddSpacer(scroll, H.ROW_VSPACER)
    -- settings/MacroBarSlots.lua's, reached at RENDER time and guarded: a load that
    -- lost that file costs the tab its list, not the page.
    local slots = KCM.Settings.MacroBarSlots
    if slots and slots.Render then slots.Render(ctx, scroll) end
    H.AddSpacer(scroll, H.ROW_VSPACER)
    H.Button(ctx, {
        text    = L["Reset slot order"],
        tooltip = L["Put the buttons back in the shipped order, undoing any drag-and-drop rearranging."],
        onClick = doResetOrder,
    })
end

-- `group` is the schema partition key AND the tab key; `label` is what the strip
-- shows. Buttons is the one tab whose rows the row engine does not draw -- its two
-- whole-value rows are one draggable list, a length no schema knows -- and
-- tests/test_schema_tabs.lua exempts it BY NAME rather than by relaxing the rule.
local TABS = {
    { group = "General",           label = L["General"],           draw = drawGroup("General") },
    { group = "Layout",            label = L["Layout"],            draw = drawGroup("Layout") },
    { group = "Bar appearance",    label = L["Bar appearance"],    draw = drawGroup("Bar appearance") },
    { group = "Button appearance", label = L["Button appearance"], draw = drawGroup("Button appearance") },
    { group = "Text",              label = L["Text"],              draw = drawGroup("Text") },
    { group = "Flyout",            label = L["Flyout"],            draw = drawGroup("Flyout") },
    { group = "Buttons",           label = L["Buttons"],           draw = drawButtons },
}
KCM.Settings.MACROBAR_TABS = TABS
-- Published for the suite, which has no other way to read back the order a tab's
-- rows are declared in without re-deriving it from the whole schema.
KCM.Settings.MACROBAR_GROUP_ROWS  = groupRows
KCM.Settings.MACROBAR_GROUP_ORDER = GROUP_ORDER

local function activeTab(ctx)
    for _, tab in ipairs(TABS) do
        if tab.group == ctx.activeTab then return tab end
    end
    ctx.activeTab = TABS[1].group
    return TABS[1]
end

local function render(ctx)
    -- BEFORE ResetScroll and before the first widget, on every tab -- see
    -- cancelReorder in settings/MacroBarSlots.lua.
    local slots = KCM.Settings.MacroBarSlots
    if slots and slots.Cancel then slots.Cancel(ctx) end
    H.ResetScroll(ctx)
    local scroll = H.EnsureScroll(ctx)

    local tab = activeTab(ctx)
    local strip = {}
    for i, entry in ipairs(TABS) do
        strip[i] = { key = entry.group, label = entry.label }
    end
    H.TabStrip(ctx, {
        tabs     = strip,
        value    = ctx.activeTab,
        onSelect = function(key)
            if key == ctx.activeTab then return end
            ctx.activeTab = key
            render(ctx)
        end,
    })

    tab.draw(ctx)

    if scroll.DoLayout then scroll:DoLayout() end
end

local function Build(mainCategory)
    if not (Settings and Settings.RegisterCanvasLayoutSubcategory) then
        return nil
    end

    local ctx = H.CreatePanel("KCMMacroBarPanel", L["Macro Bar"], {
        panelKey        = "macrobar",
        defaultsAction  = doResetPage,
        -- What the button resets, said on the button (options-ui-§13).
        defaultsTooltip = L["Restore every Macro Bar setting on this profile to its default: every tab, and the bar's position. Lock frame and the other Master controls (General page) are not changed."],
    })
    H.SetRenderer(ctx, render)
    return Settings.RegisterCanvasLayoutSubcategory(mainCategory, ctx.panel, L["Macro Bar"])
end

if KCM.Settings and KCM.Settings.RegisterTab then
    KCM.Settings.RegisterTab("macrobar", Build)
end
