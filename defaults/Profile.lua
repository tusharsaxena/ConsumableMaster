-- defaults/Profile.lua — KCM.dbDefaults, the AceDB defaults tree.
--
-- THE declaration site for every shipped default value (savedvariables-§2). A
-- default restated anywhere else — a schema row's `default`, a settings page's
-- fallback, a migration's seed — is a second copy that drifts, so every one of
-- those reads through KCM.dbDefaults instead. `tests/test_schema.lua` pins that
-- rule for the schema rows.
--
-- Loaded SECOND in the TOC's `# Defaults` block, after the whole `# Core` block
-- and right after defaults/Categories.lua, and that order is load-bearing: the
-- per-category buckets, the macro bar's `perRow` and its slot `order` are built
-- from KCM.Categories.BY_KEY, which holds only the categories this client is
-- declared for (clients-§4). So a category absent on this client has no bucket
-- and no slot: it is not created and then hidden. The literals below are still
-- THE declaration site for every bucket's shape; only which of them a client
-- gets is derived.
--
-- What is NOT here: defaults/Categories.lua (the category REGISTRY — keys,
-- labels, macro names, the `targeted` flag) and the defaults/Defaults_*
-- files (the shipped item/spell seed lists). Those describe what the addon
-- knows about the game; this file describes what a fresh profile looks like.

local _, NS = ...
local KCM = NS

-- Every category's profile bucket, declared once. Built into the profile below
-- for the keys KCM.Categories.BY_KEY holds, so VANTUS / AUG_RUNE / BLOODLUST /
-- BATTLE_REZ get a bucket on Retail only and ELIXIR / BANDAGE / SCROLL /
-- PROT_POT on WoW Forever only (defaults/Categories.lua's `clients`).
local CATEGORY_BUCKETS = {
    FOOD      = { added = {}, blocked = {}, pins = {}, discovered = {} },
    DRINK     = { added = {}, blocked = {}, pins = {}, discovered = {} },
    HP_POT    = { added = {}, blocked = {}, pins = {}, discovered = {} },
    MP_POT    = { added = {}, blocked = {}, pins = {}, discovered = {} },
    HS        = { added = {}, blocked = {}, pins = {}, discovered = {} },
    VANTUS    = { added = {}, blocked = {}, pins = {}, discovered = {} },
    AUG_RUNE  = { added = {}, blocked = {}, pins = {}, discovered = {} },
    BLOODLUST  = { added = {}, blocked = {}, pins = {}, discovered = {} },
    -- `mouseover` drives the targeting clause MacroManager splices into
    -- the body; see defaults/Categories.lua's `targeted` field.
    BATTLE_REZ = { added = {}, blocked = {}, pins = {}, discovered = {}, mouseover = true },
    BANDAGE   = { added = {}, blocked = {}, pins = {}, discovered = {} },
    PROT_POT  = { added = {}, blocked = {}, pins = {}, discovered = {} },
    STAT_FOOD = { bySpec = {} },
    CMBT_POT  = { bySpec = {} },
    FLASK     = { bySpec = {} },
    WPN_ENCH  = { bySpec = {} },
    ELIXIR    = { bySpec = {} },
    SCROLL    = { bySpec = {} },
    -- Rogue poisons (issue #47): one key, one bucket shape per client, picked once like the seed
    -- lists (clients-§5). WoW Forever: the family each weapon hand takes (defaults/Defaults_Poison.lua's
    -- `families`), over the usual item bucket. Retail: the order the macro tries the lethal and the
    -- non-lethal poisons in, and which of them it may cast at all (`enabled`, a flag map that reads
    -- unset as on, as a composite's does).
    POISON    = KCM.PerClient({
        retail  = {
            added = {}, blocked = {}, pins = {}, discovered = {},
            lethal    = { "DEADLY", "AMPLIFYING", "INSTANT", "WOUND" },
            nonLethal = { "ATROPHIC", "NUMBING", "CRIPPLING" },
            enabled   = {},
        },
        forever = {
            added = {}, blocked = {}, pins = {}, discovered = {},
            mainHand = "INSTANT",
            offHand  = "DEADLY",
        },
    }),
    -- Composite categories. No item buckets (added/blocked/pins/
    -- discovered) — picks come from the underlying single categories
    -- at recompute time. `enabled[ref]` toggles a sub-category in/out
    -- of the macro body; `orderInCombat` / `orderOutOfCombat` are the
    -- sub-category refs in the order they appear in the macro body
    -- (also drives the row order in the panel). Sub-categories are
    -- locked to their section: HS+HP_POT/MP_POT only ever go into
    -- inCombat, FOOD/DRINK only ever go into outOfCombat.
    HP_AIO    = {
        enabled = { HS = true, HP_POT = true, FOOD = true },
        orderInCombat = { "HS", "HP_POT" },
        orderOutOfCombat = { "FOOD" },
    },
    MP_AIO    = {
        enabled = { MP_POT = true, DRINK = true },
        orderInCombat = { "MP_POT" },
        orderOutOfCombat = { "DRINK" },
    },
}

-- The macro bar's default slot order across every client's categories.
-- Mirrors the cosmetic settings-tab order in KCM.Settings.macroOrder
-- (settings/Panel.lua), which loads much later, so tests/test_macrobar.lua
-- asserts the two never drift. Filtered by BY_KEY below, so Retail's order is
-- its fifteen plus POISON beside WPN_ENCH, and Forever's puts each of its four
-- categories beside its nearest kin.
local SLOT_ORDER = {
    "FOOD", "DRINK", "HP_POT", "MP_POT", "HS", "BANDAGE",
    "HP_AIO", "MP_AIO",
    "FLASK", "ELIXIR", "CMBT_POT", "PROT_POT", "STAT_FOOD", "SCROLL", "WPN_ENCH", "POISON",
    "AUG_RUNE", "VANTUS",
    "BLOODLUST", "BATTLE_REZ",
}

local BY_KEY = KCM.Categories.BY_KEY

local function clientBuckets()
    local out = {}
    for key, bucket in pairs(CATEGORY_BUCKETS) do
        if BY_KEY[key] then out[key] = bucket end
    end
    return out
end

local function clientOrder()
    local out = {}
    for _, key in ipairs(SLOT_ORDER) do
        if BY_KEY[key] then out[#out + 1] = key end
    end
    return out
end

KCM.dbDefaults = {
    -- Schema shape is account-wide, so its version lives in `global`, not
    -- `profile` (savedvariables-§1). Database.RunMigrations reads it.
    global = {
        -- 0, the pre-migration floor, and never a version the runner reaches
        -- (savedvariables-§1). Two AceDB behaviors rule out a real version here.
        -- removeDefaults strips a stored value equal to its default at logout, so
        -- a default equal to a stamp the runner writes would erase that stamp and
        -- mask the next migration. And AceDB backfills a declared default onto a
        -- legacy store that has no stamp at all, so a real version here would make
        -- an account from before the runner read as already walked. 0 has neither
        -- problem: any stamp the runner writes differs from it and persists, and
        -- an account with no stamp reads 0 and runs every step. Every step is
        -- idempotent, so a genuinely fresh account passing through them is a
        -- no-op that just stamps Database.CURRENT_SCHEMA. It never moves when
        -- CURRENT_SCHEMA does.
        schemaVersion = 0,
        -- LibDBIcon-1.0's OWN table, and the whole of the minimap button's
        -- stored state (launcher-§3). `hide` is the library's key -- it writes
        -- it when the player uses the button's own menu, and it writes
        -- `minimapPos` in beside it when they drag the button -- so there is
        -- deliberately no second `show` key alongside it to disagree with.
        --
        -- GLOBAL, not profile, and that is the decision rather than where it
        -- landed. A minimap button belongs to the INSTALLATION: switching
        -- profiles must not move the player's buttons, and options-ui-§12's
        -- *Reset all settings* is a profile reset by definition, so a
        -- profile-scoped `hide` would come back false and a button the player
        -- deliberately hid would reappear.
        --
        -- Declaring it here is what MATERIALIZES the table, which is the only
        -- seeding it gets: a whole-section write over a table a schema row
        -- stores into would be architecture-§5's business, and the
        -- `global.minimap.shown` row stores into this one -- its path says
        -- SHOWN, its get/set invert onto this `hide` key, which never moves.
        minimap = {
            hide = false,     -- shipped SHOWN; the Master controls row says shown and inverts
        },
    },
    profile = {
        enabled = true,    -- master enable; when false the addon stands down (core/LifecycleSetup.lua) and a recompute writes no macros
        -- NB: the debug flag is session-only (KCM.State.debug), never persisted.
        --
        -- The three ADDON-WIDE master controls (options-ui-§15). They are not the
        -- macro bar's own `macroBar.scale` / `macroBar.alpha` / `macroBar.combatMode`
        -- and MUST NOT be conflated with them: those describe one instance, these
        -- describe the whole addon's display, and modules/MacroBar.lua composes the
        -- two (master × bar) rather than letting either win. `visibility` is a
        -- four-value dropdown and never a boolean -- a boolean can only ever answer
        -- two of the four.
        visibility = "always",   -- always | inCombat | outOfCombat | never
        scale      = 1.0,
        alpha      = 1.0,
        -- This client's categories only (CATEGORY_BUCKETS above).
        categories = clientBuckets(),
        statPriority = {}, -- [specKey] = { primary = "AGI", secondary = {...} }  -- user overrides only
        -- The icon an EMPTY-STATE macro stores (IC-CM): a FileDataID, chosen on the Macros
        -- page's icon chooser (settings/Category.lua) and read only by
        -- modules/MacroManager.lua's EmptyIcon. An active macro always stores 134400 so
        -- #showtooltip draws the pick, and this never reaches it. The client's own icon
        -- (core/Compat.lua) by default; a new key with a default, so AceDB merges it into
        -- every existing profile and no migration is owed.
        emptyMacroIcon = KCM.EMPTY_ICON,
        -- The skin this addon wears (skinning-§2: per addon, per profile), applied through
        -- core/SkinSetup.lua and written only through the schema seam (settings/General.lua's
        -- skipRender rows; the Skin tab draws them). `source` is "ka0s" (the Ka0s skins) or "eui"
        -- (EllesmereUI's); "ka0s"/"ka0s" is Ka0s Default. The Scope's two exceptions: a new profile
        -- leaves the settings panel the client's and skins the fonts (LootHistory's defaults, the
        -- owner's call of 2026-10-27). `font` and `texture` are the Skin tab's overrides, an LSM key
        -- each, "" for the skin's own. `pickerSeen`: the first-run skin picker was closed on this
        -- profile; false on every profile, old and new, so every player sees it once (the
        -- rollout's O3). New keys with defaults, so AceDB merges them into every existing profile
        -- and no migration is owed.
        skin = {
            source      = "ka0s",
            -- The client's default skin: WoW Forever on the Forever client, Ka0s Default on
            -- Retail (skinning-§2; core/SkinSetup.lua).
            skin        = KCM.DEFAULT_SKIN or "ka0s",
            ignorePanel = true,
            ignoreFonts = false,
            font        = "",
            texture     = "",
            -- The Font outline (LibKa0s v1.82.0, Skin minor 9, ruling D-06): "all" text, "hud"
            -- text only, or "off". Drawn by the Skin tab's Font outline dropdown; a new key with a
            -- default, so AceDB merges it into every existing profile and no migration is owed. "hud"
            -- since LibKa0s v1.83.0 (D-10): a profile that never chose takes it, a stored mode stays.
            outline     = "hud",
            pickerSeen  = false,
            -- This profile has been through the one step onto the skin (core/Database.lua's
            -- D.FollowSkinV6, Skin.FollowOnce). False until it has. No schema row, so nothing
            -- draws it and no Defaults path can walk it back to false.
            fullSkinReset = false,
        },
        macroState = {},
        -- The fade (LibKa0s#98; standalone-windows, *Fading in and out*; options-ui-§24): how the
        -- macro bar and the library's windows (the debug console, its copy window, the perf panel,
        -- the icon browser, the skin picker) fade in on show and out on hide. Drawn by the General
        -- page's Window tab (settings/General.lua, the library's O.FadeRows) and read by the fader
        -- through the config core/ConsumableMaster.lua registers. The library's defaults
        -- (W.FADE_DEFAULTS: on, 0.2 s, 0.2 s). New keys with defaults, so AceDB merges them into
        -- every existing profile and no migration is owed.
        general = {
            fade    = true,
            fadeIn  = 0.2,
            fadeOut = 0.2,
            -- The scale of the library's own windows (Tool window scale, LibKa0s#167).
            toolScale = 1,
        },
        -- The CM-only macro bar (modules/MacroBar.lua). On and UNLOCKED out of
        -- the box so the feature is discoverable — a bar the user never sees is
        -- a bar they never configure, and unlocked means the drag handle is
        -- right there to place it. Turning it off hides the frames and takes
        -- their visibility and flyout drivers and the fade tick off (the frames
        -- are kept and shown again on re-enable), so opting out costs nothing
        -- per frame. Existing profiles get the same treatment once, via the
        -- schema-v2 step in core/Database.lua.
        --
        -- Every scalar here EXCEPT point, relPoint, x and y has a matching
        -- KCM.Settings.Schema row, which is what gives it a widget on the Macro
        -- Bar tab AND `/cm get|set macroBar.<field>` for free. The four anchor
        -- fields have no row: only a drag or a reset (`/cm bar reset`, Reset
        -- position) writes them.
        macroBar = {
            enabled  = true,
            locked   = false,
            -- Anchor is always relative to UIParent; the bar persists its own
            -- point after a drag (MacroBar.savePosition).
            point    = "CENTER",
            relPoint = "CENTER",
            x        = 0,
            y        = 0,          -- dead center of the screen
            scale    = 1.0,
            alpha    = 1.0,
            -- Grid. `perRow` counts buttons along the axis `orientation` fills
            -- first (row for HORIZONTAL, column for VERTICAL); one row of every
            -- managed macro, so the category count: sixteen on either client.
            -- Derived since the WoW Forever port moved this file after
            -- defaults/Categories.lua; tests/test_macrobar.lua still pins it.
            buttonSize  = 36,
            spacing     = 4,
            padding     = 4,
            perRow      = #KCM.Categories.LIST,
            orientation = "HORIZONTAL",   -- HORIZONTAL | VERTICAL
            growthH     = "RIGHT",        -- RIGHT | LEFT
            growthV     = "DOWN",         -- DOWN | UP
            -- Chrome. Border styles are LibSharedMedia "border" names, drawn as
            -- the edgeFile of a BackdropTemplate; `buttonBorderOffset` pushes
            -- the button's edge slices outward so they don't bleed over the
            -- icon (the old fixed action-button slot art always did).
            -- Every `useClassColor*` below is the companion options-ui-§17 requires
            -- beside its swatch, default OFF. All of them are PLAYER-scoped: this
            -- addon paints one bar that belongs to the player and tracks no unit, so
            -- there is no other class for any of them to mean.
            barBackdrop         = true,
            barBackdropColor    = { 0, 0, 0, 0.5 },
            useClassColorBarBackdrop = false,
            barBorder           = true,
            -- "None" since LibKa0s v1.85.0: a skin's None defers to this, so Ka0s Default
            -- would draw a real default here. No migration: AceDB never stores a value
            -- that equals its default, so a profile that kept "Blizzard Tooltip" holds no
            -- key to move, a stored pick is the player's and draws, and every existing
            -- profile reaches this build through the v6 step with the companion on.
            barBorderStyle      = "None",
            barBorderSize       = 4,
            barBorderColor      = { 0.25, 0.25, 0.25, 1 },  -- read with the companion off; on, U-16's black
            -- Never move this default: AceDB refills a picked color's untouched channels from it.
            useClassColorBarBorder = false,
            -- The three HUD style companions (skinning-§6, the composer's
            -- `fromSkin`; CM-03): while on, the style is the skin's and its
            -- picker shows the skin's value. TRUE by default (the rollout's
            -- X3), so a new or reset profile follows the skin exactly as an
            -- existing one does after core/Database.lua's one-time v4 reset
            -- (O2). The bar's and the buttons' border families both govern
            -- their thickness, with one difference: the bar's stored style,
            -- Show border and thickness draw under a skin whose style is None
            -- (S.BarBorder); only a real style in a skin replaces them.
            --
            -- Every color and the label's shadow follow too (FS-CM-FLIP, the
            -- owner's ruling of 2026-11-01, causes D2, D4 and D6), each with a
            -- companion of its own, TRUE by default. The swatches stay stored,
            -- for a player who turns one off, and a class color comes first and
            -- has no companion. Sizes and the offset stay the player's.
            barBorderStyleFromSkin = true,
            barBackdropColorFromSkin    = true,
            barBorderColorFromSkin      = true,
            buttonBackdropColorFromSkin = true,
            buttonBorderColorFromSkin   = true,
            labelColorFromSkin          = true,
            labelShadowFromSkin         = true,
            flyoutBackdropColorFromSkin = true,
            flyoutShadeColorFromSkin    = true,
            buttonBackdrop      = true,
            buttonBackdropColor = { 0, 0, 0, 0.6 },
            useClassColorButtonBackdrop = false,
            buttonBorder        = true,
            buttonBorderStyle   = "Blizzard Tooltip",
            buttonBorderSize    = 4,
            buttonBorderOffset  = 2,
            buttonBorderColor   = { 0, 0, 0, 1 },  -- the skin's icon.border, dark (SF1-CM)
            useClassColorButtonBorder = false,
            buttonBorderStyleFromSkin = true,
            iconZoom            = 8,     -- % crop per side; trims the icon's own dark edge
            showCount           = true,
            -- The stack count on a button and on a flyout entry (settings review 2026-12-30,
            -- D-1): its height in px, 0 the game's own size, and where it is pinned. The
            -- defaults are the corner it has always sat in. Font, color and outline are the skin's.
            countSize           = 0,
            countPoint          = "BOTTOM_RIGHT",   -- 9-way grid; see MacroBarLayout.LABEL_POINTS
            countOffsetX        = -2,
            countOffsetY        = 2,
            -- The icon of a button whose macro has nothing to use (the same review, D-2). 1 draws
            -- it as any other. The icon texture alone fades, never the secure button.
            emptyAlpha          = 1.0,
            tooltips            = true,
            -- OFF suppresses the ~1.5s global-cooldown swipe on every button
            -- (default OFF, i.e. suppression is ON out of the box). A REAL
            -- cooldown's swipe is unaffected either way. See
            -- modules/MacroBarButton.lua's GCD-suppress curve.
            showGCD             = false,
            -- Per-button labels. On by default, tucked just under the bottom
            -- edge so they never fight the icon or the flyout band on top, and
            -- using each category's shortName (defaults/Categories.lua) so a
            -- 13-slot bar stays readable without per-label measuring.
            buttonLabel    = true,
            labelText      = "SHORT",           -- AUTO | FULL | SHORT
            labelPoint     = "BOTTOM_CENTER",   -- 9-way grid; see MacroBarLayout.LABEL_POINTS
            labelPlacement = "OUTSIDE",         -- INSIDE | OUTSIDE
            labelScale     = 25,                -- % of button size, clamped to 6-24pt
            labelOffsetX   = 0,
            labelOffsetY   = 3,                 -- positive nudges it back up over the edge
            -- The canonical FONT block (options-ui-§16). `labelFlags` is a STRING and
            -- replaces the `labelOutline` boolean a profile written before schema v3
            -- carries; core/Database.lua's v3 step is what converts one to the other.
            -- `labelScale` is this addon's font SIZE, expressed as a percentage of the
            -- button so the labels stay proportional when the bar is resized.
            -- `labelFlags` defaults to "@skin", the Font flags' From skin (LibKa0s v1.82.0,
            -- ruling D-07): drawn through S.FontFlags, so it follows the Skin tab's Font
            -- outline; a profile that stored the old default "OUTLINE" moves to it once
            -- (core/Database.lua's v5 step).
            -- The Ka0s pick (LibKa0s v1.85.0, FS-D1): a player who turns the
            -- companion off lands on Ka0s Default's face, not on a client one.
            labelFont      = "Ka0s Prototype",
            labelFlags     = "@skin",
            labelShadow    = false,
            labelColor     = { 1, 0.82, 0, 1 },
            useClassColorLabel = false,
            labelFontFromSkin  = true,
            -- Hover flyout (modules/MacroBarFlyout.lua). On by default.
            -- `flyoutPoint` sets BOTH the indicator's edge and the direction the
            -- flyout grows; entry 1 (the top-ranked candidate) always sits
            -- closest to the button unless `flyoutInvert` reverses the list.
            -- `flyoutMax` is capped again by MacroBarFlyout.MAX_ENTRIES, since
            -- the button pool can only grow out of combat.
            flyout              = true,
            flyoutPoint         = "TOP",   -- TOP | BOTTOM | LEFT | RIGHT
            flyoutInvert        = false,
            flyoutMax           = 12,
            flyoutSpacing       = 2,
            flyoutPadding       = 3,       -- inset around the strip, inside its backdrop
            flyoutBackdrop      = true,
            flyoutBackdropColor = { 0, 0, 0, 0.85 },
            useClassColorFlyoutBackdrop = false,
            -- Gap between the button and the first entry, so a thick or offset
            -- button border can't overlap it. Lives inside the flyout's own
            -- (mouse-enabled) frame, so it is not dead space for the hover.
            flyoutGap           = 4,
            flyoutScale         = 100,     -- % of buttonSize
            -- The indicator is a shaded band INSIDE the icon along `flyoutPoint`'s
            -- edge, carrying a small arrow. Thickness is clamped to half the
            -- button so it can never swallow the artwork.
            -- Band thickness is a PERCENTAGE of the button, so it keeps its
            -- proportions when the bar is resized (capped at half the icon).
            flyoutIndicatorScale = 33,
            flyoutShadeColor    = { 0, 0, 0, 0.8 },
            useClassColorFlyoutShade = false,
            flyoutArrowScale    = 100,     -- arrow size as % of band thickness
            -- Seconds of no interaction before an open flyout closes itself.
            -- 0 = never (hover-out and clicking still close it).
            flyoutAutoClose     = 1,
            -- Visibility. combatMode is handed to a secure state driver so it
            -- works mid-combat; fadeUnlessHover is a plain alpha fade.
            combatMode      = "ALWAYS",   -- ALWAYS | HIDE_IN_COMBAT | ONLY_IN_COMBAT
            fadeUnlessHover = false,
            fadeAlpha       = 0.15,
            -- Slot order: this client's categories in SLOT_ORDER's order (above).
            order = clientOrder(),
            -- [catKey] = false hides that slot. Unset means visible, so a
            -- category shipped after the profile was written appears by default.
            shown = {},
        },
    },
}
