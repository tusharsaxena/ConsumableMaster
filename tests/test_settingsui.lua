-- test_settingsui.lua — the addon's half of LibKa0s-Options-1.0.
--
-- tests/test_schema.lua pins what the settings framework DOES — the rows, the
-- read/write seam, the two-tier refresh — and those cases are deliberately left
-- alone: they were written against the host implementation and they are the
-- oracle for the swap. What this suite adds is the part they cannot see. A
-- behavioral assertion about a scroll container passes just as happily against
-- a host copy left in place, which is exactly what "the swap silently no-opped"
-- looks like from the outside.
--
-- The three options-ui CONFORMANCE blocks were peeled out to
-- tests/test_settingsui_optionsui.lua for layout-§1's 1500-line cap, on the seam
-- issue #33 named: options-ui-§13's every-page-draws-a-strip, options-ui-§18's reorder lists, and options-ui-§13's
-- selection-independent wrapped-strip geometry (the last since deleted by CM-20 as
-- a duplicate of the library's own pin). What is left here is the half that goes
-- red when THIS ADDON's settings wiring breaks.
--
-- The Macros page's own controls -- the category reset popup, the Add-by-ID line
-- and the #35 Stat Priority and composite writers -- were peeled out to
-- tests/test_settingsui_category.lua for layout-§1's 1000-1500 band
-- (CM-ATS-02). Every case moved whole.

local h = _G.KCM_TEST
local test = h.test
local loader = h.loader

test("Settings UI: the scrollbar patch IS the library's, not a lookalike", function(t)
    local KCM = loader.loadWithSchema()
    local lib = LibStub("LibKa0s-Options-1.0")
    t.truthy(lib, "LibKa0s-Options-1.0 registered")
    -- The strongest assertion available here: PatchAlwaysShowScrollbar is
    -- lib-level and stateless, so it compares by identity with no instance
    -- indirection. It is also the single largest block the swap deleted — 97
    -- lines the addon had hand-transcribed from another Ka0s addon.
    t.eq(KCM.Settings.Helpers.PatchAlwaysShowScrollbar, lib.PatchAlwaysShowScrollbar,
        "PatchAlwaysShowScrollbar is the library function object")
end)

-- A media row is the library's picker, whatever another addon put in the registry.
--
-- AceGUI's widget registry is process-global, so a client can hold an LSM30_Border
-- from any other addon that vendors AceGUI-3.0-SharedMediaWidgets. Since the owner's
-- ruling of 2026-11-01 that slot means nothing here: the row draws Ka0sMedia_Border,
-- and the library's old fixup is a no-op that must leave the slot alone. The
-- `mutate` hook in tests/run.lua seeds the slot between the library files and the
-- addon's own, which is the only window a real client's registration can be
-- modeled in.
test("Settings UI: an LSM30_Border another addon registered changes no media row", function(t)
    local seededCtor = function() end
    local KCM = loader.loadWithSchema(false, function()
        local Ace = LibStub("AceGUI-3.0")
        Ace:RegisterWidgetType("LSM30_Border", seededCtor, 20)
        -- The two stock types the pickers build on, which the mock does not register.
        Ace:RegisterWidgetType("Dropdown", function() end, 1)
        Ace:RegisterWidgetType("Dropdown-Item-Toggle", function() end, 1)
    end)
    t.truthy(KCM.Settings.optionsUI, "the live arm built an instance")

    local AceGUI = LibStub("AceGUI-3.0")
    local lib = LibStub("LibKa0s-Options-1.0")
    t.eq(lib.__MediaWidgetType("LSM30_Border"), "Ka0sMedia_Border",
        "a row naming the old type still draws the picker")
    t.eq(lib.__MediaWidgetType("border"), "Ka0sMedia_Border", "and so does the media kind")

    t.eq(AceGUI.WidgetRegistry["LSM30_Border"], seededCtor, "the slot is untouched")
    t.eq(AceGUI:GetWidgetVersion("LSM30_Border"), 20, "at the same version")
end)

test("Settings UI: the published instance carries all three of the major's files", function(t)
    local KCM = loader.loadWithSchema()
    local UI = KCM.Settings.Helpers.instance
    t.truthy(UI, "the instance is published for the suite to reach")
    -- One major, ten files at v1.62.0 (Options.lua plus the nine Options*.lua
    -- siblings that each stamp their own lib.MODULES row). Three of them are
    -- probed here: the shell (Options.lua), the widget helpers
    -- (OptionsWidgets.lua) and the scroll patch (OptionsScroll.lua) all attach
    -- onto the same instance. A copy vendored without its siblings would build
    -- panels that lay out wrong, and this is where that shows up. The full
    -- per-file inventory lives in tests/test_libka0s.lua.
    t.truthy(UI.CreatePanel, "the shell attached")
    t.truthy(UI.AttachTooltip, "the widget helpers attached")
    t.truthy(UI.PatchAlwaysShowScrollbar, "the scroll patch attached")
end)

test("Settings UI: LibKa0s-Options tripwire — Options reads no descriptor L", function(t)
    -- The L trap, for the one adopted major that cannot express it in the way
    -- Core cannot. NOT Core's tripwire copied across: Options.lua ships a
    -- lib.STRINGS table of its own, so asserting that table is absent would
    -- fail against a module behaving exactly as designed. The half that
    -- transfers is the source half — Options resolves its user-visible strings
    -- from lib.STRINGS with no descriptor override path anywhere in the major's
    -- files (ten at v1.62.0, derived below from lib.MODULES so a file peeled out
    -- of a scanned one, as OptionsIds.lua, OptionsIdList.lua and
    -- OptionsRegistry.lua were, stays covered), so there is nothing for a
    -- key-echoing locale table to shadow.
    --
    -- `local L = lib.LAYOUT` at the top of Options.lua is GEOMETRY. The layout
    -- assertion below keeps that distinction pinned against a rename.
    --
    -- red under: adding a `d.L` read to any of the major's files.
    loader.loadWithSchema()
    local lib = LibStub("LibKa0s-Options-1.0")
    t.truthy(lib, "the vendored Options major must be registered")
    t.eq(type(rawget(lib, "STRINGS")), "table",
        "Options owning its strings is why this tripwire is shaped unlike Core's")
    t.eq(type(rawget(lib, "LAYOUT")), "table",
        "and `L` inside Options.lua is this geometry table, not a locale one")

    -- The scan list is every file the major registers in lib.MODULES (each
    -- key is the file's basename). The floor below keeps a MODULES registry
    -- that stopped being populated from turning this loop vacuous.
    local files = {}
    for name in pairs(rawget(lib, "MODULES") or {}) do
        files[#files + 1] = name .. ".lua"
    end
    table.sort(files)
    local scanned = table.concat(files, " ")
    for _, want in ipairs({ "Options.lua", "OptionsWidgets.lua", "OptionsScroll.lua",
            "OptionsRegistry.lua", "OptionsIds.lua", "OptionsIdList.lua" }) do
        t.truthy((" " .. scanned .. " "):find(" " .. want .. " ", 1, true),
            want .. " must be in the scanned set (from lib.MODULES): " .. scanned)
    end

    for _, rel in ipairs(files) do
        local fh = assert(io.open("libs/LibKa0s/" .. rel, "r"),
            "cannot open libs/LibKa0s/" .. rel .. " (tests run from the repo root)")
        local src = fh:read("*a")
        fh:close()
        t.falsy(src:find("d.L", 1, true),
            rel .. " now reads a descriptor L — this major can express the trap now, so every "
            .. "host descriptor needs a rendered assertion and this tripwire needs replacing")
    end
end)

-- ── the Blizzard canvas contract (Options minor 5) ─────────────────────────
--
-- Blizzard's Settings window calls OnCommit on apply, OnRefresh on re-show and
-- OnDefault from its own FOOTER defaults control — a different widget from the
-- header Defaults button this addon builds, and not per-page. LibKa0s stamps
-- all three in CreatePanel as of minor 5, so this addon gained a working footer
-- control from a re-vendor without a line of its own changing. Nothing here
-- would notice losing it again: the header button keeps working and looks
-- equivalent to the user.
--
-- rawget throughout, because the frame mock synthesizes a no-op for any
-- PascalCase key — `type(panel.OnDefault) == "function"` is true whether or not
-- anything ever set it.

test("Settings UI: the canvas frame carries OnCommit, OnDefault and OnRefresh", function(t)
    local KCM = loader.loadWithSchema()
    local ctx = KCM.Settings.Helpers.CreatePanel("KCMCanvasPanel1", "C1", { panelKey = "c1" })
    t.eq(type(rawget(ctx.panel, "OnCommit")),  "function", "OnCommit")
    t.eq(type(rawget(ctx.panel, "OnDefault")), "function", "OnDefault")
    t.eq(type(rawget(ctx.panel, "OnRefresh")), "function", "OnRefresh")
end)

test("Settings UI: OnDefault reaches a defaultsOnClick parked after the panel is built", function(t)
    -- settings/Panel.lua parks its handler after CreatePanel returns, because
    -- the Defaults button does not exist until first OnShow. A re-vendor that
    -- turned the library's forwarder back into an assignment would capture nil
    -- while looking correct, and only the footer control would show it — in
    -- game.
    local KCM = loader.loadWithSchema()
    local ctx = KCM.Settings.Helpers.CreatePanel("KCMCanvasPanel2", "C2", { panelKey = "c2" })
    local ran = 0
    ctx.panel.defaultsOnClick = function() ran = ran + 1 end
    rawget(ctx.panel, "OnDefault")()
    t.eq(ran, 1, "the footer control must reach the page's parked defaults action")
end)

test("Settings UI: a page with no defaults action still has a callable, inert OnDefault", function(t)
    -- The About page. The footer control is not per-page, so it can be clicked
    -- while a page that manages nothing is open.
    local KCM = loader.loadWithSchema()
    local ctx = KCM.Settings.Helpers.CreatePanel("KCMCanvasPanel3", "C3", { isMain = true })
    t.falsy(rawget(ctx.panel, "defaultsOnClick"))
    rawget(ctx.panel, "OnDefault")()   -- must not raise
end)

test("Settings UI: the scroll container comes from the library", function(t)
    local KCM = loader.loadWithSchema()
    local H = KCM.Settings.Helpers
    local ctx = H.CreatePanel("KCMTestPanel", "T", { panelKey = "t" })
    local scroll = H.EnsureScroll(ctx)
    t.truthy(scroll, "a scroll container is built")
    t.eq(ctx.scroll, scroll, "…and cached on the ctx the addon threads around")
    -- The marker the host implementation never wrote. It is deliberately
    -- collection-wide rather than per-addon, so two Ka0s addons cannot stack
    -- two overrides on one pooled AceGUI ScrollFrame.
    t.truthy(scroll._ka0sAlwaysScrollbar, "the library's idempotency marker is set")
    t.eq(H.EnsureScroll(ctx), scroll, "a second call reuses it rather than rebuilding")
end)

test("Settings UI: the render helpers are the instance's, not host copies", function(t)
    local KCM = loader.loadWithSchema()
    local H, UI = KCM.Settings.Helpers, KCM.Settings.Helpers.instance
    t.eq(H.AttachTooltip, UI.AttachTooltip, "AttachTooltip is the instance's")
    t.eq(H.AddSpacer, UI.AddSpacer, "AddSpacer is the instance's")
    -- The library spells this one SessionCheckbox; the addon has always called
    -- it CustomCheckbox, and the ~4 page call sites keep that name.
    t.eq(H.CustomCheckbox, UI.SessionCheckbox, "CustomCheckbox is the instance's SessionCheckbox")
    -- Section is the one deliberate WRAPPER rather than a bare binding: the
    -- library sets ctx.lastGroup only inside its own flow engine, which this
    -- addon does not use, so a bare binding would drop the between-sections
    -- spacer forever.
    t.falsy(H.Section == UI.Section, "Section is wrapped, not bound bare")
    -- Driven with the library's own Section stubbed out: it builds a real
    -- AceGUI Heading, and the mock's widget stub answers `h.label` with a
    -- function, which the library's font-object guard cannot index. (The host
    -- implementation carried the identical guard — it was simply never called
    -- headlessly.) What is under test here is the wrapper's one added line.
    local ctx = H.CreatePanel("KCMSectionPanel", "S", { panelKey = "s" })
    local realSection = UI.Section
    UI.Section = function() return nil end
    H.Section(ctx, "First")
    UI.Section = realSection
    t.eq(ctx.lastGroup, "First", "…and the wrapper is what tracks the current section")
end)

test("Settings UI: a panel comes from the library's registry, breadcrumb and all", function(t)
    local KCM = loader.loadWithSchema()
    local H, UI = KCM.Settings.Helpers, KCM.Settings.Helpers.instance
    local ctx = H.CreatePanel("KCMRegistryPanel", "Macro Bar", { panelKey = "macrobar" })
    -- Only O.CreatePanel can put a ctx into the library's private registry, so
    -- this is the assertion a host-built lookalike could not satisfy.
    t.eq(UI.__panelFor("macrobar"), ctx, "the ctx is in the library's own registry")
    -- panel.titleText is the one thing about the composed breadcrumb a test can
    -- read back — a font string is write-only through the frame API. The host's
    -- header recorded nothing, so this is coverage the addon never had.
    t.eq(ctx.panel.titleText, "Ka0s Consumable Master |A:common-icon-forwardarrow:16:16|a Macro Bar",
        "a sub-page composes the brand breadcrumb")
    local main = H.CreatePanel("KCMAboutPanel", "Ka0s Consumable Master", { isMain = true })
    t.eq(main.panel.titleText, "Ka0s Consumable Master",
        "the About page opts out rather than reading the brand twice")
    -- The addon's own render-state fields ride along on the library's ctx: they
    -- back the two-tier refresh (structural rebuild vs in-place re-sync), which
    -- the library has no model for.
    t.eq(ctx._rendered, false, "the ctx still carries the addon's render state")
    t.truthy(ctx.panelKey == "macrobar", "…and the addon's own key alongside the library's")
end)

-- The About logo is a texture path, and a texture path is absolute from
-- `Interface\AddOns\`: a folder name typed into it resolves to nothing on an
-- install whose folder is spelled any other way, and the page shows a blank
-- square. The mock's CreateTexture hands back the frame itself, so the path is
-- read off the SimpleGroup's frame the logo draws into.
test("Settings UI: the About logo path follows the folder name", function(t)
    local KCM = loader.loadWithSchema()
    -- The whole addon cannot be built under another folder name headlessly:
    -- the Bus catalog refuses event keys that do not carry the name, which is
    -- its own rule working. So the rename is applied to the one file this case
    -- is about, re-run on the same namespace the way the client runs it.
    KCM.name = "ConsumableMasterRenamed"
    local chunk = assert(loadfile((_G.KCM_TEST_ROOT or ".") .. "/settings/About.lua"))
    chunk(KCM.name, KCM)
    local path
    local AceGUI = LibStub("AceGUI-3.0")
    local realCreate = AceGUI.Create
    AceGUI.Create = function(self, kind, ...)
        local w = realCreate(self, kind, ...)
        if kind == "SimpleGroup" then
            w.frame.SetTexture = function(_, p) path = path or p end
        end
        return w
    end
    local H = KCM.Settings.Helpers
    local ok, err = pcall(H.BuildAboutContent,
        H.CreatePanel("KCMAboutPanel", "Ka0s Consumable Master", { isMain = true }))
    AceGUI.Create = realCreate
    assert(ok, err)
    t.truthy(type(path) == "string", "the About page drew a logo texture")
    t.truthy(path:find("ConsumableMasterRenamed\\media\\logos\\consumablemasterrenamed.logo.tga", 1, true),
        "the logo path is built from the folder name, got " .. tostring(path))
end)

-- Owner report: the About page showed the logo twice, the second under the
-- Slash Commands heading. A private body drew it as a texture on a pooled
-- AceGUI SimpleGroup frame and never took it off, so the frame came back from
-- the pool as another SimpleGroup still carrying it. The library's
-- BuildLandingPage hides it on release, so the page body must go through it.
test("Settings UI: the About page is drawn by the library's BuildLandingPage, logo and commands", function(t)
    -- red under: the private aboutLogo / aboutSlashCommands body in settings/Panel.lua
    local KCM = loader.loadWithSchema()
    local H = KCM.Settings.Helpers
    -- This load stops short of core/SlashCommands.lua; the rows only have to
    -- come from GetLandingRows, whatever it answers.
    KCM.SlashCommands = { GetLandingRows = function() return { "row one", "row two" } end }
    local seen
    local real = H.BuildLandingPage
    H.BuildLandingPage = function(ctx, spec) seen = spec; return real(ctx, spec) end
    local ok, err = pcall(H.BuildAboutContent,
        H.CreatePanel("KCMAboutPanel", "Ka0s Consumable Master", { isMain = true }))
    H.BuildLandingPage = nil -- the own key came off; __index resolves the library's again
    assert(ok, err)
    t.truthy(seen ~= nil, "BuildAboutContent delegates to the library")
    t.truthy(seen.logo:find("media\\logos\\consumablemaster.logo.tga", 1, true), seen.logo)
    t.eq(seen.logoSize, 300, "the logo keeps its native size")
    t.eq(#seen.sections, 1, "one section: the slash listing")
    t.eq(seen.sections[1].rows()[2], "row two", "the rows are GetLandingRows' own")
end)

-- The Options descriptor's `addonName` (LibKa0s#42, Options minor 28 /
-- OptionsIdList minor 3). It is the addon FOLDER, the one route an IdList help
-- mark has to the library's shipped `info` art; without it the library draws
-- the client's blue disc, and with a wrong one (the MasterControls display
-- label, a typo) the loaded-addon guard does the same. This addon draws no
-- IdList today, so the field is latent here: what is worth pinning is the
-- argument, as the DebugLog descriptor guard in tests/test_debuglog.lua does.
test("Settings UI: the Options descriptor passes addonName, and it is the first vararg", function(t)
    -- red under: deleting the descriptor's addonName line, or reverting the
    -- file's first local to `_`, which turns the field into a silent nil.
    local root = _G.KCM_TEST_ROOT or "."
    local f = assert(io.open(root .. "/settings/OptionsSetup.lua", "r"),
        "cannot open settings/OptionsSetup.lua (tests run from the repo root)")
    local src = f:read("*a")
    f:close()
    t.truthy(src:find("\n%s*addonName%s*=%s*addonName%s*,"),
        "the optionsLib:New descriptor no longer passes addonName = addonName")
    t.truthy(src:find("\nlocal addonName, NS = %.%.%."),
        "the file discards its first vararg, so the descriptor's addonName is nil")
end)

test("Settings UI: the info art the descriptor's addonName reaches is declared and shipped", function(t)
    -- The name is only half the fact: Media.Icon builds a path without asking
    -- whether the file is there, and since LibKa0s v1.74.0 the re-vendor prunes
    -- media/icons/ to the CLAUDE.md `LibKa0s icons:` line, so `info` must be on
    -- that line for the id list's help mark to keep its art.
    local root = _G.KCM_TEST_ROOT or "."
    local VS = dofile(root .. "/tests/_kit/vendor_sync.lua")
    local cf = assert(io.open(root .. "/CLAUDE.md", "rb"))
    local decl = VS.iconDeclaration(cf:read("*a"))
    cf:close()
    local declared = false
    for _, name in ipairs((decl and decl.names) or {}) do
        if name == "info" then declared = true end
    end
    t.truthy(declared, "CLAUDE.md's LibKa0s icons: line does not declare info")
    local fh = io.open(root .. "/libs/LibKa0s/media/icons/info.tga", "rb")
    t.truthy(fh, "libs/LibKa0s/media/icons/info.tga is missing from this build")
    if fh then fh:close() end
end)

test("Settings UI: the library's user-visible strings resolve to prose, not to their own keys",
    function(t)
        local KCM  = loader.loadWithSchema()
        local mock = loader.mock
        local H = KCM.Settings.Helpers
        -- The L trap's shape, applied to the one adopted major that cannot
        -- take the trap: Options.lua has no locale seam at all -- its local
        -- `L` is lib.LAYOUT, which is also why LIBKA0S-05 (issue #24) had to accept the
        -- library's shade of gray for the sidebar combat notice rather than
        -- override it. There is no descriptor field here to get wrong, so
        -- what these pin is the other half of the same requirement: that the
        -- library's own STRINGS reach the user as English through the
        -- accessors this addon actually drives.
        --
        -- The media placeholder first, and it is the sharper of the two: the
        -- string is both the label shown in the dropdown AND the value stored
        -- in SavedVariables, so a key leaking here is written to disk.
        -- Read off the library's deferred hash reader directly. This used to go
        -- through the addon's own flattening wrapper, which M4-C1 retired once
        -- its last caller went; going straight at `Helpers.LSMValues` -- the
        -- library's, through __index -- is what this case wanted anyway, since
        -- the string under test is lib.STRINGS.LSM_NONE and a host wrapper
        -- between the assertion and the string could only hide a leak. The hash
        -- is self-keyed, so the key IS the label shown and stored.
        local values = H.LSMValues("kcm_no_such_media_type")()
        local keys = {}
        for k in pairs(values) do keys[#keys + 1] = k end
        t.eq(#keys, 1, "an unregistered media type still offers exactly one option")
        t.falsy(keys[1]:match("^[A-Z][A-Z0-9_]+$"),
            "the empty-media placeholder resolved to prose, not to its own key: "
            .. keys[1])

        -- The chat half: the per-page render failure, which reaches the user
        -- through KCM.Say. Read off the emitted line rather than off
        -- lib.STRINGS, and never guarded on `if text ~= "" then` -- a refresh
        -- that reported nothing has to fail here.
        local ctx = H.CreatePanel("KCMLTrapPanel", "L", { panelKey = "ltrap" })
        ctx.panel.IsShown = function() return true end
        H.SetRenderer(ctx, function() error("boom") end)
        mock.output = {}
        H.RefreshAllPanels()
        local notice = (mock.output[1] or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        notice = notice:gsub("^%[CM%]%s*", "")
        t.truthy(#notice > 0, "the failure was reported at all")
        t.falsy(notice:match("^[A-Z][A-Z0-9_]+$"),
            "the render-failure notice resolved to prose, not to its own key: " .. notice)
    end)

test("Settings UI: ResetScroll reassigns the refresher list rather than wiping it", function(t)
    local KCM = loader.loadWithSchema()
    local H = KCM.Settings.Helpers
    local ctx = H.CreatePanel("KCMResetPanel", "R", { panelKey = "r" })
    local before = ctx.refreshers
    before[#before + 1] = function() end
    H.ResetScroll(ctx)
    -- Load-bearing, and only observable here: RefreshScalars walks
    -- ctx.refreshers THROUGH the ctx, so a wipe-in-place and a reassign are
    -- indistinguishable from the outside except by identity. Reassigning is
    -- what stops released widgets' closures piling up across re-renders.
    t.falsy(ctx.refreshers == before, "a fresh table is installed")
    t.eq(#ctx.refreshers, 0, "…and it starts empty")
    t.eq(ctx.lastGroup, nil, "the section tracker resets with it")
end)

test("Settings UI: with the library absent no panel is registered, and it says why once",
    function(t)
        -- Loaded for real with libs/LibKa0s/ omitted, so settings/OptionsSetup.lua
        -- takes its own degraded path rather than a hand-written stub.
        local KCM  = loader.loadWithSchemaDegraded()
        local mock = loader.mock
        t.falsy(LibStub("LibKa0s-Options-1.0", true), "the major really is absent")
        t.eq(KCM.Settings.Helpers.instance, nil, "no instance is published")

        -- The schema half is declared above the seam and does not touch it, so
        -- the rows still load and Helpers still reads and writes them. NOT via
        -- /cm list|get|set, though — those three are the schema CLI and they
        -- live in LibKa0s-Slash-1.0, so they degrade with it
        -- (tests/test_slashsetup.lua's degraded block).
        --
        -- CM-R-04: this claim used to be carried by two READS —
        -- `#Schema > 0` and `FindSchema(...)` — and a read cannot go red
        -- over a broken write. The write half is exercised here, through the
        -- settings path the panel itself uses (Helpers.Set → the schema seam), and the
        -- assertion is on what LANDED IN THE PROFILE rather than on what the
        -- call returned: a Set that reports true and stores nothing is exactly
        -- the failure the old pair could not see.
        --
        -- The row it drives is a HAND-DECLARED one. The COMPOSED rows are absent
        -- on this arm by construction — see the case below, which measures the
        -- gap rather than leaving it to be discovered.
        --
        -- red under: making Helpers.Set return true without writing, or having
        -- the stub's resolveRoot walk hand back a throwaway table on the
        -- degraded arm.
        local H = KCM.Settings.Helpers
        t.truthy(#KCM.Settings.Schema > 0, "the schema still loads")
        local row = H.FindSchema("macroBar.buttonSize")
        t.truthy(row, "rows are still resolvable")

        local before = H.Get(row.path)
        t.eq(before, KCM.db.profile.macroBar.buttonSize,
            "the read agrees with the store to begin with")
        t.truthy(H.Set(row.path, before + 1),
            "the write through the settings path reports success")
        t.eq(KCM.db.profile.macroBar.buttonSize, before + 1,
            "…and the new value is what the profile now holds")
        t.eq(H.Get(row.path), before + 1,
            "…and what a read back through the same path returns")
        H.Set(row.path, before)

        mock.output = {}
        local registered = 0
        rawset(_G.Settings, "RegisterAddOnCategory", function() registered = registered + 1 end)
        KCM.Settings.Register()
        t.eq(registered, 0, "no Blizzard category is registered")
        t.eq(KCM.Options.Open(), false, "/cm config answers false rather than doing nothing")

        local notices = 0
        for _, line in ipairs(mock.output) do
            if line:find("settings panel is unavailable", 1, true) then
                notices = notices + 1
            end
        end
        t.eq(notices, 1, "the missing-panel notice is said exactly once")
    end)

test("Settings UI: with the library absent Helpers still reaches both refresh tiers",
    function(t)
        -- The gap the copy-across left. `Helpers.RefreshAllPanels = UI and
        -- UI.RefreshAllPanels` binds nil when UI is nil, and both call sites
        -- call the field BARE. Reproduced as
        -- "attempt to call field 'RefreshAllPanels' (a nil value)".
        --
        -- red under: rebinding either name to `UI and UI.<name>`, or dropping
        -- the degraded no-op arm at the seam in settings/OptionsSetup.lua.
        local KCM = loader.loadWithSchemaDegraded()
        local H   = KCM.Settings.Helpers
        t.eq(type(H.RefreshAllPanels), "function", "the structural tier is callable")
        t.eq(type(H.RefreshScalars), "function", "the in-place tier is callable")

        -- O.Refresh is what the PANEL_REFRESH bus message reaches, and Pipeline
        -- fires that on every recompute — so this is a path a degraded install
        -- takes without the user going anywhere near the settings panel.
        local ok, err = pcall(KCM.Options.Refresh)
        t.truthy(ok, "O.Refresh does not raise on the degraded path: " .. tostring(err))
    end)

test("Settings UI: with the library absent a schema WRITE completes and reports success",
    function(t)
        -- The write half, which the read-only degraded case above cannot see.
        -- SetAndRefresh validated, wrote, fired onChange and THEN called
        -- Helpers.RefreshScalars() — so the raise landed after the mutation had
        -- already persisted, and a pcall'ing caller was told the write failed
        -- while the profile disagreed.
        --
        -- red under: the same two rebindings the case above names.
        local KCM = loader.loadWithSchemaDegraded()
        local H   = KCM.Settings.Helpers
        H.Set("macroBar.tooltips", true)

        local ok, res = pcall(H.SetAndRefresh, "macroBar.tooltips", false)
        t.truthy(ok, "the write does not raise: " .. tostring(res))
        t.eq(res, true, "and it reports the success that actually happened")
        t.eq(KCM.db.profile.macroBar.tooltips, false, "the value landed in the profile")

        -- And the validation half degrades identically: no library, same answer.
        t.eq(H.SetAndRefresh("macroBar.tooltips", "yes please"), false,
            "a wrong-typed write is still rejected with the library absent")
        t.eq(H.SetAndRefresh("macroBar.tooltips", nil), false,
            "and an explicit nil still cannot delete the key")
        t.eq(KCM.db.profile.macroBar.tooltips, false, "neither rejected write moved the value")
    end)

-- THE MEASUREMENT options-ui-§1 asks for, and it is a measurement rather than a
-- reading: the stub's member set is settled by loading the addon with the library
-- absent and comparing the resulting SCHEMA ROW COUNT against the fully-loaded
-- environment, not by anyone's idea of what a page file touches at load.
--
-- What it pins is a real and deliberate gap. The composers (OptionsCompose) are
-- called inside schema-row literals AT FILE LOAD, and options-ui-§1 forbids
-- carrying a copy of library code into the stub — so settings/OptionsSetup.lua's
-- degraded arm publishes them answering an EMPTY row list, the page files finish,
-- and every COMPOSED row is missing. That costs nothing reachable: with the
-- library absent no panel is registered and `/cm list|get|set` are
-- LibKa0s-Slash-1.0's, so there is no surface left that could read them.
--
-- red under: dropping any of the four composer stubs from the degraded arm (the
-- page file then RAISES and takes its whole page's rows with it, live count and
-- degraded count both collapsing), or hand-writing a composed block back into a
-- page file (the gap closes and this case says so).
test("Settings UI: the degraded stub completes every page-file load, composed rows aside",
    function(t)
        local live     = loader.loadWithSchema()
        local degraded = loader.loadWithSchemaDegraded()

        local function paths(KCM)
            local out, composed = {}, 0
            for _, r in ipairs(KCM.Settings.Schema) do
                out[r.path] = true
                if r.__composed then composed = composed + 1 end
            end
            return out, composed
        end

        local livePaths, liveComposed = paths(live)
        local degradedPaths           = paths(degraded)

        t.truthy(liveComposed > 0, "the live arm really does compose rows (" .. liveComposed .. ")")

        local missing, unexpected = {}, {}
        for path in pairs(livePaths) do
            if not degradedPaths[path] then missing[#missing + 1] = path end
        end
        for path in pairs(degradedPaths) do
            if not livePaths[path] then unexpected[#unexpected + 1] = path end
        end
        table.sort(missing)
        t.eq(#unexpected, 0, "the degraded arm declares nothing the live one does not")

        -- Every missing path is a composed one, and every composed one is missing:
        -- a HAND-WRITTEN row that vanished degraded would mean a page file raised.
        for _, path in ipairs(missing) do
            local row = live.Settings.Helpers.FindSchema(path)
            t.truthy(row and row.__composed,
                "'" .. path .. "' is absent degraded, and it is a composed row")
        end
        t.eq(#missing, liveComposed,
            "exactly the composed rows are missing — every hand-written row still loads")
    end)

test("Settings UI: Helpers reads the library's members off the instance, not off a copy",
    function(t)
        -- CM-A-04: Helpers used to re-export eleven members by hand, so any
        -- member the list forgot read back nil at the call site with no way to
        -- tell it apart from one the library never had. It delegates now, so
        -- EVERY member the instance publishes is reachable and is the same
        -- function object.
        --
        -- Walked EXHAUSTIVELY over what the instance publishes rather than over
        -- a hand-listed eight, because a hand-listed eight is the CM-A-04 defect
        -- in miniature: it can only catch a forgotten member that someone
        -- remembered to add to the list.
        --
        -- And reachability is all that is asserted. An earlier version of this
        -- case also demanded `rawget(H, name) == nil` for each of the eight —
        -- which forbids an addon-side wrapper for any of them, even though the
        -- second loop below shows a wrapper is a legitimate, currently-shipped
        -- pattern. A future author who needs to wrap RefreshScalars would ship
        -- behaviorally identical code and redden the suite; and the rawget half
        -- detected nothing the `H[name] == UI[name]` line beside it did not,
        -- since __index delegation is exactly what makes that line pass.
        --
        -- red under: deleting the setmetatable in settings/OptionsSetup.lua, or
        -- reinstating a per-member copy that a library rename can outrun.
        local KCM = loader.loadWithSchema()
        local H   = KCM.Settings.Helpers
        local UI  = H.instance
        t.truthy(UI, "the instance is published")

        -- The two the addon deliberately wraps. Each stays an OWN key that
        -- SHADOWS the library's same-named member — which is the only reason
        -- each can call the instance's version without recursing into itself.
        -- LSMValues was a third until M4-C1: its wrapper flattened the library's
        -- deferred hash into an ordered array for one caller, settings/MacroBar
        -- .lua's issue-#15 workaround, and when M3-04 deleted that the wrapper
        -- had nothing left to adapt for. Dropping it from this list is not a
        -- weakened assertion — the loop below now asserts the OPPOSITE for that
        -- name, that `Helpers.LSMValues` IS the instance's own function rather
        -- than a lookalike, which is the stronger of the two claims.
        local WRAPPED = { CreatePanel = true, Section = true }

        local walked = 0
        for name, member in pairs(UI) do
            if type(member) == "function" then
                walked = walked + 1
                if WRAPPED[name] then
                    t.truthy(rawget(H, name), name .. " is the addon's own wrapper")
                    t.falsy(rawget(H, name) == member, name .. " shadows the library's")
                else
                    t.eq(H[name], member,
                        name .. " resolves through Helpers to the instance's own function")
                end
            end
        end
        t.truthy(walked >= 20, "the whole published surface was walked (" .. walked .. ")")
        for name in pairs(WRAPPED) do
            t.eq(type(UI[name]), "function", name .. " is a member the library really publishes")
        end
    end)

-- ── the two tabbed schema pages: what each tab draws (options-ui-§13) ──────
--
-- Pinned on what the page DRAWS -- the strip's keys and the rows handed to the
-- row engine -- rather than on a tab table the page publishes, so the cases hold
-- whether the strip is hand-built here or drawn by the library's
-- RenderTabbedSchema (the General page's since CM-20). The expected rows are
-- derived from the SCHEMA by panel and group, never from the page's own bucket.
-- Both spies sit on the instance, which is the table the page's H.RenderRows and
-- the library's own O.RenderRows both resolve to.

--- Build `page`, select `tab`, render once. Answers the drawn strip's keys, one
--- entry per RenderRows call ({ paths, afterGroup }), and the ctx.
local function renderPageTab(KCM, page, tab)
    local UI = KCM.Settings.Helpers.instance
    local strip, rendered = nil, {}
    local realStrip, realRows, realCursor = UI.TabStrip, UI.RenderRows, UI.__FlowCursor
    UI.TabStrip = function(ctx, spec) strip = spec; return realStrip(ctx, spec) end
    local depth = 0
    local function record(rows, afterGroup)
        -- The outermost call only: the engine re-enters itself for a nested block.
        if depth ~= 0 then return end
        local paths = {}
        for i, row in ipairs(rows) do paths[i] = row.path end
        rendered[#rendered + 1] = { paths = paths, afterGroup = afterGroup }
    end
    UI.RenderRows = function(ctx, rows, afterGroup, ...)
        record(rows, afterGroup)
        depth = depth + 1
        local ok, err = pcall(realRows, ctx, rows, afterGroup, ...)
        depth = depth - 1
        if not ok then error(err, 0) end
    end
    -- From OptionsTabbed 5 (LibKa0s v1.138.0) a schema tab draws through the flow's
    -- cursor, which a first visit can run in steps, rather than through RenderRows:
    -- the same rows and hooks, entered one call earlier.
    if realCursor then
        UI.__FlowCursor = function(ctx, rows, afterGroup, ...)
            record(rows, afterGroup)
            local cur = realCursor(ctx, rows, afterGroup, ...)
            if not cur then return cur end
            return { run = function(stop)
                depth = depth + 1
                local ok, done = pcall(cur.run, stop)
                depth = depth - 1
                if not ok then error(done, 0) end
                return done
            end }
        end
    end
    -- Built once per load; off screen again afterwards, or the next call's refresh
    -- re-renders this page too and records it under the next tab.
    if not UI.__panelFor(page) then KCM.Settings.builders[page]({}) end
    local ctx = UI.__panelFor(page)
    ctx.panel.IsShown = function() return true end
    ctx.activeTab = tab
    local ok, err = pcall(KCM.Settings.Helpers.RefreshAllPanels)
    ctx.panel.IsShown = function() return false end
    UI.TabStrip, UI.RenderRows, UI.__FlowCursor = realStrip, realRows, realCursor
    if not ok then error(err, 0) end
    local keys = {}
    for i, entry in ipairs(strip and strip.tabs or {}) do keys[i] = entry.key end
    return keys, rendered, ctx
end

--- The schema's paths on `panel`, optionally narrowed to one `group`, in order.
local function schemaPaths(KCM, panel, group)
    local out = {}
    for _, row in ipairs(KCM.Settings.Schema) do
        if row.panel == panel and (group == nil or row.group == group) then
            out[#out + 1] = row.path
        end
    end
    return out
end

-- red under: a tab added, dropped or moved ahead of Master controls, the Window tab
-- anywhere but right after the schema-drawn Master controls (options-ui-§24's SHOULD:
-- before the host tabs and Skin), or the Skin tab anywhere but last (skinning-§3:
-- before Keybindings, or last on a page with none).
test("Settings: the General page's strip is Master controls, Window, Maintenance, then the Skin tab", function(t)
    local KCM = loader.loadFullAddon()
    local keys = renderPageTab(KCM, "general", "Master controls")
    t.eqList(keys, { "Master controls", "Window", "Maintenance", "Appearance" },
        "the General page's four tabs, in order")
end)

-- red under: the Skin tab handing its skipRender rows to the row engine, or a
-- render that is not the library's O.AppearanceRows for this addon's owner.
test("Settings: the Skin tab is the library's Appearance rows, and no schema row", function(t)
    local KCM = loader.loadFullAddon()
    local UI = KCM.Settings.Helpers.instance
    local seen
    local real = UI.AppearanceRows
    UI.AppearanceRows = function(ctx, spec, ...) seen = spec; return real(ctx, spec, ...) end
    local ok, err = pcall(function()
        local keys, rendered, ctx = renderPageTab(KCM, "general", "Appearance")
        t.eq(ctx.activeTab, "Appearance", "the selection held")
        t.eq(#keys, 4, "under the same strip")
        t.eq(#rendered, 0, "no row reaches the row engine")
    end)
    UI.AppearanceRows = real
    if not ok then error(err, 0) end
    t.truthy(seen, "the tab drew the library's Appearance rows")
    t.eq(seen and seen.owner, "ConsumableMaster", "for this addon's skin owner, its folder")
    t.eq(seen and seen.get, KCM.SkinChoice, "reading the stored choice")
    t.eq(seen and seen.set, KCM.WriteSkinChoice, "and writing through the write seam")
end)

-- red under: a Master controls tab that draws a row the schema does not put on
-- the page, drops one, or loses the closing button pair's afterGroup hook.
test("Settings: the Master controls tab draws the page's canonical rows and their tail",
    function(t)
        local KCM = loader.loadFullAddon()
        local _, rendered = renderPageTab(KCM, "general", "Master controls")
        t.eq(#rendered, 1, "one pass of the row engine")
        local want = schemaPaths(KCM, "general", "Master controls")
        t.truthy(#want > 0, "the canonical block is on the page (" .. #want .. " rows)")
        t.eqList(rendered[1] and rendered[1].paths or {}, want,
            "every General row, in declaration order")
        local tail = rendered[1] and rendered[1].afterGroup
        t.eq(type(tail and tail["Master controls"]), "function",
            "the reset pair is hooked after the Master controls group")
    end)

-- red under: a Maintenance tab that draws a schema row, or loses a verb.
test("Settings: the Maintenance tab draws its three verbs and no schema row", function(t)
    local KCM = loader.loadFullAddon()
    local AceGUI = LibStub("AceGUI-3.0")
    local before = #AceGUI.__created
    local keys, rendered, ctx = renderPageTab(KCM, "general", "Maintenance")
    t.eq(ctx.activeTab, "Maintenance", "the selection held")
    t.eq(#keys, 4, "under the same strip")
    t.eq(#rendered, 0, "no row reaches the row engine")
    local seen = {}
    for i = before + 1, #AceGUI.__created do
        local w = AceGUI.__created[i]
        if w.__text then seen[w.__text] = true end
    end
    -- Reset all priorities raises a StaticPopup, so it ends in an ellipsis (options-ui-§21).
    for _, verb in ipairs({ "Force resync", "Force rewrite macros", "Reset all priorities…" }) do
        t.truthy(seen[KCM.L[verb]], verb .. " is drawn")
    end
end)

-- red under: a Macro Bar tab renamed, dropped or reordered.
test("Settings: the Macro Bar page keeps its seven tabs in order", function(t)
    local KCM = loader.loadFullAddon()
    local keys = renderPageTab(KCM, "macrobar", "General")
    t.eqList(keys, {
        "General", "Layout", "Bar appearance", "Button appearance",
        "Text", "Flyout", "Buttons",
    }, "the Macro Bar strip")
end)

-- red under: a tab drawing another group's rows, or its own out of declaration
-- order; or the Buttons tab handing its whole-value rows to the row engine.
test("Settings: every Macro Bar tab draws exactly its group's schema rows", function(t)
    local KCM = loader.loadFullAddon()
    local groups = { "General", "Layout", "Bar appearance", "Button appearance",
        "Text", "Flyout" }
    for _, group in ipairs(groups) do
        local _, rendered = renderPageTab(KCM, "macrobar", group)
        local want = schemaPaths(KCM, "macrobar", group)
        t.truthy(#want > 0, group .. " has rows")
        t.eq(#rendered, 1, group .. ": one pass of the row engine")
        t.eqList(rendered[1] and rendered[1].paths or {}, want, group .. ": its rows, in order")
    end
    local _, rendered = renderPageTab(KCM, "macrobar", "Buttons")
    t.eq(#rendered, 0, "Buttons is the draggable list, not rows")
end)

-- Item 020 (settings layout), the Macro Bar page, row by row: which rows each tab
-- declares, in order, under which heading, and which rows open a line. Written
-- out longhand, because derived from the schema it would agree with the schema
-- whatever that said. Labels are the on-screen words (options-ui-§21).
--
-- The settings rework of 2026-12-09 moved Show tooltips to the last line of
-- Visibility (D-3: the master switch leads alone, options-ui-§7 U-05b) and renamed
-- Labels to Text with its first heading Content (D-8, options-ui-§16 U-10d).
--
-- red under: a row moved back to its old tab or heading, a pair split or
-- re-paired, a relabel reverted, or the slot-order reset leaving the Buttons tab.
local MACROBAR_LAYOUT = {
    General = {
        { "macroBar.enabled",         nil,                "Enable macro bar",     false },
        { "macroBar.combatMode",      "Visibility",       "Combat visibility",    true  },
        { "macroBar.fadeUnlessHover", "Visibility",       "Fade unless hovered",  false },
        { "macroBar.alpha",           "Visibility",       "Bar opacity",          true  },
        { "macroBar.fadeAlpha",       "Visibility",       "Faded opacity",        false },
        { "macroBar.tooltips",        "Visibility",       "Show tooltips",        true  },
    },
    Text = {
        { "macroBar.buttonLabel",     "Content",          "Show button labels",   true  },
        { "macroBar.labelText",       "Content",          "Label text",           false },
        { "macroBar.labelPoint",      "Position",         "Label anchor point",   true  },
    },
    Layout = {
        { "macroBar.orientation", "Arrangement",      "Orientation",         true  },
        { "macroBar.perRow",      "Arrangement",      "Buttons per row",     false },
        { "macroBar.growthH",     "Arrangement",      "Horizontal growth direction", false },
        { "macroBar.growthV",     "Arrangement",      "Vertical growth direction",   false },
        { "macroBar.buttonSize",  "Size and spacing", "Button size (px)",    true  },
        { "macroBar.spacing",     "Size and spacing", "Button spacing (px)", false },
        { "macroBar.padding",     "Size and spacing", "Bar padding (px)",    false },
        { "macroBar.scale",       "Size and spacing", "Bar scale",           false },
    },
    Flyout = {
        { "macroBar.flyout",          "Behavior",  "Enable flyout",                    true  },
        { "macroBar.flyoutAutoClose", "Behavior",  "Auto-close delay (seconds, 0 = off)", false },
        { "macroBar.flyoutMax",       "Behavior",  "Maximum flyout entries",           true  },
        { "macroBar.flyoutInvert",    "Behavior",  "Reverse flyout order",             false },
        { "macroBar.flyoutPoint",     "Placement", "Flyout side",                      true  },
        { "macroBar.flyoutGap",       "Placement", "Spacing from button (px)",         false },
        { "macroBar.flyoutScale",     "Placement", "Flyout button size (% of button)", true  },
        { "macroBar.flyoutSpacing",   "Placement", "Flyout spacing (px)",              false },
        { "macroBar.flyoutPadding",   "Placement", "Flyout padding (px)",              true  },
    },
}

test("Settings: the Macro Bar rows sit where the layout pass put them", function(t)
    local KCM = loader.loadFullAddon()
    local byGroup = KCM.Settings.MACROBAR_GROUP_ROWS
    for group, want in pairs(MACROBAR_LAYOUT) do
        local rows = byGroup[group] or {}
        for i, w in ipairs(want) do
            local row = rows[i] or {}
            t.eq(row.path, w[1], group .. " #" .. i)
            t.eq(row.subgroup, w[2], w[1] .. " sits under " .. tostring(w[2]))
            t.eq(row.label, w[3], w[1] .. " is labeled '" .. w[3] .. "'")
            t.eq(row.startsLine and true or false, w[4], w[1] .. " opens a line: " .. tostring(w[4]))
        end
    end
    -- The leading toggles of the background and border blocks say what they show;
    -- each sits under its own heading, so the noun is already stated (CON-L-new2).
    local H = KCM.Settings.Helpers
    for _, path in ipairs({ "macroBar.barBackdrop", "macroBar.buttonBackdrop", "macroBar.flyoutBackdrop" }) do
        t.eq(H.FindSchema(path).label, "Show background", path)
    end
    for _, path in ipairs({ "macroBar.barBorder", "macroBar.buttonBorder" }) do
        t.eq(H.FindSchema(path).label, "Show border", path .. " keeps the composer's canonical label")
    end
    -- Each background swatch is "Background color" under its own Background heading
    -- (options-ui-§16, U-10b), and Font size keeps the composer's label (anti-pattern #106).
    for _, path in ipairs({ "macroBar.barBackdropColor", "macroBar.buttonBackdropColor",
            "macroBar.flyoutBackdropColor" }) do
        t.eq(H.FindSchema(path).label, "Background color", path)
    end
    t.eq(H.FindSchema("macroBar.labelScale").label, "Font size", "labelScale keeps the canonical label")
    t.eq(H.FindSchema("macroBar.labelOffsetX").label, "Label X offset (px)", "labelOffsetX")
    t.eq(H.FindSchema("macroBar.labelOffsetY").label, "Label Y offset (px)", "labelOffsetY")
    -- The value texts match General visibility's; the declared order and the
    -- stored values do not move (SlashParse prints them in this order).
    local texts = {}
    for i, e in ipairs(H.FindSchema("macroBar.combatMode").values) do texts[i] = e.value .. "=" .. e.text end
    t.eqList(texts, { "ALWAYS=Always", "HIDE_IN_COMBAT=Only out of combat", "ONLY_IN_COMBAT=Only in combat" },
        "Combat visibility's values")
end)

test("Settings: Reset slot order is drawn under the Buttons list, not on General", function(t)
    local KCM = loader.loadFullAddon()
    local AceGUI = LibStub("AceGUI-3.0")
    local function textsOn(tab)
        local before = #AceGUI.__created
        renderPageTab(KCM, "macrobar", tab)
        local seen = {}
        for i = before + 1, #AceGUI.__created do
            local w = AceGUI.__created[i]
            if w.__text then seen[w.__text] = true end
        end
        return seen
    end
    t.falsy(textsOn("General")[KCM.L["Reset slot order"]], "General draws no slot-order reset")
    t.truthy(textsOn("Buttons")[KCM.L["Reset slot order"]], "Buttons draws it")
end)

-- ── the Battle Rez mouseover toggle (settings/Category.lua) ────────────────
--
-- The mock's Blizzard `Settings` global answers every call with a no-op
-- returning nil (wow_mock.lua), so KCM.Settings.Register()'s registerPanel()
-- cannot run headlessly here — `Settings.RegisterCanvasLayoutCategory(...)`
-- would hand back nil and the next line's `main:GetID()` would raise. This
-- suite already has the workaround: skip straight to the per-page builder
-- KCM.Settings.RegisterTab parked in KCM.Settings.builders, and pull the ctx
-- it built back out of the library's own registry via UI.__panelFor (the same
-- accessor "a panel comes from the library's registry" above relies on).
--
-- There is ONE category builder now, not fifteen: the categories are tabs on the
-- Macros page (options-ui-§13). So the page is built once and the tab is chosen
-- with KCM.Options.SetMacroTab before the render — which is a stricter test than
-- the old one, because it also proves the strip actually swaps the body rather
-- than drawing whichever category it was built with.
--
-- settings/Category.lua resolves `local AceGUI = LibStub("AceGUI-3.0")` ONCE
-- at module load, so a spy installed after loadWithSchema() would miss every
-- AceGUI:Create call the file makes — the swap has to bracket the file's own
-- load, mirroring tests/test_widgets.lua's loadWidgets().
h.retailTest("Settings: a targeted category tab offers the mouseover toggle, bound to bucket.mouseover",
    function(t)
        local mock = loader.mock

        local files = {}
        for _, f in ipairs(loader.PURE_LAYER) do files[#files + 1] = f end
        for _, f in ipairs(loader.SETTINGS_SEAM) do files[#files + 1] = f end
        local KCM = loader.loadFiles(files)

        t.truthy(KCM.Categories.Get("BATTLE_REZ").targeted, "Battle Rez is targeted")
        t.falsy(KCM.Categories.Get("BLOODLUST").targeted, "Bloodlust is not targeted")
        t.eq(KCM.db.profile.categories.BATTLE_REZ.mouseover, true, "and defaults on")

        local checkboxes = {}
        local AceGUISpy = setmetatable({
            Create = function(_, kind)
                if kind == "CheckBox" then
                    local w = mock.makeStub()
                    local callbacks = {}
                    w.SetCallback = function(self, event, fn) callbacks[event] = fn; return self end
                    w._callbacks = callbacks
                    checkboxes[#checkboxes + 1] = w
                    return w
                end
                return mock.makeStub()
            end,
            RegisterWidgetType = function() end,
            RegisterLayout     = function() end,
            GetWidgetVersion   = function() return 0 end,
        }, { __index = function() return function() return mock.makeStub() end end })

        local realLibStub = _G.LibStub
        _G.LibStub = function(name, ...)
            if name == "AceGUI-3.0" then return AceGUISpy end
            return realLibStub(name, ...)
        end
        local root = _G.KCM_TEST_ROOT or "."
        local chunk = assert(loadfile(root .. "/settings/Category.lua"))
        chunk("ConsumableMaster", KCM)
        _G.LibStub = realLibStub

        local H, UI = KCM.Settings.Helpers, KCM.Settings.Helpers.instance

        local macrosBuilder = KCM.Settings.builders["macros"]
        t.truthy(macrosBuilder, "the Macros page registered a builder")
        macrosBuilder({})
        local ctx = UI.__panelFor("macros")
        t.truthy(ctx, "the Macros ctx landed in the library's registry")
        t.truthy(KCM.Options.SetMacroTab("BATTLE_REZ"), "the Battle Rez tab is selectable")
        t.eq(ctx.activeTab, "BATTLE_REZ", "and the page is showing it")
        ctx.panel.IsShown = function() return true end

        local recomputeCalls = {}
        local realRequestRecompute = KCM.Pipeline.RequestRecompute
        KCM.Pipeline.RequestRecompute = function(reason)
            recomputeCalls[#recomputeCalls + 1] = reason
            return realRequestRecompute(reason)
        end

        H.RefreshAllPanels()
        t.eq(#checkboxes, 1, "exactly one checkbox rendered on the Battle Rez page")

        local toggle = checkboxes[1]
        t.truthy(toggle._callbacks.OnValueChanged, "the checkbox is wired to a change handler")
        toggle._callbacks.OnValueChanged(toggle, "OnValueChanged", false)

        t.eq(KCM.db.profile.categories.BATTLE_REZ.mouseover, false,
            "unchecking writes a real boolean false, not nil")
        t.truthy(#recomputeCalls >= 1,
            "unchecking fires a recompute rather than waiting for the next bag event")

        -- Same page, different tab: switching to an untargeted category has to
        -- take the checkbox away with it.
        checkboxes = {}
        t.truthy(KCM.Options.SetMacroTab("BLOODLUST"), "the Bloodlust tab is selectable")

        H.RefreshAllPanels()
        t.eq(#checkboxes, 0, "an untargeted category tab renders no mouseover checkbox")

        t.falsy(KCM.Options.SetMacroTab("NO_SUCH_CATEGORY"),
            "a tab that names no category is refused")
        t.eq(ctx.activeTab, "BLOODLUST", "and the page is left on the tab it was on")
    end)

-- ---------------------------------------------------------------------------
-- The panel refresh debounce
-- ---------------------------------------------------------------------------
--
-- O.RequestRefresh is the panel-side twin of Pipeline.RequestRecompute, and
-- until now it had no case at all: tests/test_pipeline.lua pins the coalescing
-- of the recompute burst, nothing pinned the coalescing of the rebuild burst.
-- That is how a debounce that armed one timer PER CALL — 150 of them for the
-- one rebuild the first-open GET_ITEM_INFO_RECEIVED storm is supposed to
-- produce — stayed green for as long as it did. tests/perf.lua's `refreshBurst`
-- scenario carries the byte figure; these carry the behavior.
--
-- WHY THE CLOCK AND THE QUEUE ARE REPLACED. tests/wow_mock.lua's C_Timer.After
-- runs its callback inline and its GetTime is os.clock(), so the shipped pair
-- can say "the timer fired" but cannot say "a second passed and no call came".
-- The debounce is entirely about the second sentence. The stubs below are the
-- shape tests/test_pipeline.lua's coalescing case already uses, plus a clock;
-- `advance` honors the delays and fires each callback AT its due instant, so a
-- callback that re-arms is woken again inside the same advance exactly as the
-- client would wake it.
local function fakeSchedule(KCM)
    local s = { now = 0, armed = 0, rebuilds = 0, rebuiltAt = {}, queue = {} }
    local savedGetTime, savedAfter = _G.GetTime, _G.C_Timer.After

    _G.GetTime = function() return s.now end
    _G.C_Timer.After = function(delay, fn)
        s.armed = s.armed + 1
        s.queue[#s.queue + 1] = { at = s.now + (delay or 0), fn = fn }
    end
    -- Counted at the Helpers seam rather than at O.Refresh, so O.Refresh keeps
    -- running its own bookkeeping — clearing _refreshPending is what makes the
    -- NEXT burst a burst rather than a continuation of this one.
    KCM.Settings.Helpers.RefreshAllPanels = function()
        s.rebuilds = s.rebuilds + 1
        s.rebuiltAt[#s.rebuiltAt + 1] = s.now
    end

    function s.advance(seconds)
        local target = s.now + seconds
        while true do
            local idx
            for i, e in ipairs(s.queue) do
                if e.at <= target and (idx == nil or e.at < s.queue[idx].at) then idx = i end
            end
            if not idx then break end
            local e = table.remove(s.queue, idx)
            s.now = e.at
            e.fn()
        end
        s.now = target
    end

    function s.restore()
        _G.GetTime, _G.C_Timer.After = savedGetTime, savedAfter
    end

    return s
end

-- red under: the token-per-call debounce this replaced, which armed 150.
test("Settings UI: a first-open refresh burst arms one timer, not one per call", function(t)
    local KCM = loader.loadWithSchema()
    local s = fakeSchedule(KCM)

    -- The GIIR storm docs/data-flow.md describes: ~150 non-bag items hydrating
    -- a millisecond apart, each one publishing PANEL_REFRESH.
    for _ = 1, 150 do
        s.now = s.now + 0.001
        KCM.Options.RequestRefresh()
    end
    t.eq(s.armed, 1, "the whole burst is covered by the timer the first call armed")
    t.eq(s.rebuilds, 0, "and nothing rebuilds while the burst is still arriving")

    s.advance(1.0)
    t.eq(s.rebuilds, 1, "one rebuild for one burst, which is the point of the debounce")
    -- Two, not one: the first timer wakes a second after the FIRST call, by
    -- which time the burst had run on for 0.149s, so it re-arms for the quiet
    -- still owed rather than rebuilding early. That re-arm is why tests/perf.lua
    -- puts its ceiling at two timers per burst and not at one.
    t.eq(s.armed, 2, "one re-arm to serve out the quiet the burst consumed, and no more")

    s.restore()
end)

-- red under: rebuilding on the leading edge instead of the trailing one.
test("Settings UI: the rebuild waits out the quiet window before it lands", function(t)
    local KCM = loader.loadWithSchema()
    local s = fakeSchedule(KCM)

    KCM.Options.RequestRefresh()
    s.advance(0.9)
    t.eq(s.rebuilds, 0, "nine tenths of a second in, the window has not closed")

    s.advance(0.2)
    t.eq(s.rebuilds, 1, "and the rebuild lands once the full second of quiet is up")

    s.restore()
end)

-- red under: the token-per-call shape, which never rebuilt here at all. Every
-- arriving call invalidated the pending timer, so a storm whose calls land
-- closer together than the 0.05s floor deferred the rebuild for as long as it
-- ran — the old arithmetic capped the DELAY OF ONE TIMER, never the wait.
test("Settings UI: a storm that never goes quiet still rebuilds at the max wait", function(t)
    local KCM = loader.loadWithSchema()
    local s = fakeSchedule(KCM)

    -- Five seconds of calls ten milliseconds apart. The quiet window never
    -- opens, so only the cap can end the wait.
    for _ = 1, 500 do
        KCM.Options.RequestRefresh()
        s.advance(0.01)
    end

    t.eq(s.rebuilds, 1, "the cap fired exactly once across the five seconds")
    t.near(s.rebuiltAt[1], 3.0, 0.1,
        "and it fired at REFRESH_MAX_WAIT_SEC after the first call, not later")

    s.restore()
end)

-- red under: dropping the armedAt/armedFor compare in onRefreshDue. The red is
-- a stack overflow rather than a failed assertion — every re-arm is answered
-- inline, so onRefreshDue re-enters itself until the stack goes — and it is not
-- confined to this case: with the guard removed, 35 cases across this suite
-- fail on "stack overflow", because anything that reaches a recompute reaches
-- this function. That blast radius is the reason the guard sits in the addon
-- rather than in the mock.
test("Settings UI: a timer that fires early rebuilds instead of re-arming forever", function(t)
    local KCM = loader.loadWithSchema()
    local rebuilds = 0
    KCM.Settings.Helpers.RefreshAllPanels = function() rebuilds = rebuilds + 1 end

    -- The mock's C_Timer.After exactly as shipped: the callback runs inline,
    -- which is a timer that ignored its delay. No quiet period can be observed
    -- through it, so waiting for one is unanswerable and rebuilding is the only
    -- honest answer.
    KCM.Options.RequestRefresh()
    t.eq(rebuilds, 1, "the request was served rather than rescheduled against a clock that is not moving")
end)
