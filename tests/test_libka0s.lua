-- test_libka0s.lua — the vendoring itself, not any one module's wiring.
--
-- Three things go wrong silently when an addon vendors a multi-file LibStub
-- library, and none of them shows up in a pass/fail line on its own:
--
--   * a library file left out of the harness's load list makes the dependent
--     module refuse to register (its guard returns BEFORE LibStub:NewLibrary),
--     so the host's setup file falls back to its stub and the suite happily
--     measures the stub — green, and testing nothing (Ka0s standard
--     testing-§9);
--   * a SHELL file that arrives without its attach file registers normally and
--     `:New` still succeeds, handing back an instance whose attached members
--     are simply missing — a failure that surfaces at CALL time, a panel build
--     away (anti-patterns #48);
--   * an attach file paired against a shell from a DIFFERENT vendored copy,
--     which is the exact skew the one-major-per-module layout exists to
--     prevent (library-stack-§7).
--
-- The per-module wiring lives in each module's own suite. This one is about
-- the copy.

local h = _G.KCM_TEST
local test = h.test
local loader = h.loader

local ROOT = _G.KCM_TEST_ROOT or "."

local function readFile(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local body = f:read("*a")
    f:close()
    return body
end

-- Every major this addon vendors, with the files that belong to it and how a
-- secondary file records which primary it attached to. Declared as a table
-- rather than spelled out inline so a module added to LibKa0s.xml and
-- forgotten here surfaces as a failure rather than as silence.
local MAJORS = {
    {
        major = "LibKa0s-Core-1.0",
        -- CorePixel joined at LibKa0s v1.91.0: the pixel edges section peeled out of Core.lua,
        -- paired on the shell's minor. The first time Core spans two files. CoreIcon (the
        -- 0.08 icon crop) joined at LibKa0s v1.138.0, paired the same way.
        files = { "Core", "CorePixel", "CoreIcon" },
        primary = "Core",
        paired = {
            { file = "CorePixel", minor = "__pixelMinor", shell = "__pixelShellMinor" },
            { file = "CoreIcon",  minor = "__iconMinor",  shell = "__iconShellMinor" },
        },
    },
    {
        major = "LibKa0s-DebugLog-1.0",
        -- DebugLogDiagnostics joined at LibKa0s v1.60.0: the diagnostics report
        -- (debug-logging-§14), a secondary file paired on the shell's minor the
        -- way the Options and Perf attach files are. DebugLogGates joined at
        -- LibKa0s v1.65.0 the same way: the change gates and the at-enable queue.
        -- DebugLogWindow joined at LibKa0s v1.78.0: the console window peeled out of
        -- DebugLog.lua when it learned its skin owner, paired on the shell's minor.
        -- DebugLogTiming joined at LibKa0s v1.137.0: the open timer and the long-frame
        -- watch (LibKa0s#149), paired on the shell's minor.
        files = { "DebugLog", "DebugLogDiagnostics", "DebugLogGates", "DebugLogWindow", "DebugLogTiming" },
        primary = "DebugLog",
        paired = {
            { file = "DebugLogDiagnostics", minor = "__diagMinor", shell = "__diagShellMinor" },
            { file = "DebugLogGates",       minor = "__gatesMinor", shell = "__gatesShellMinor" },
            { file = "DebugLogWindow",      minor = "__windowMinor", shell = "__windowShellMinor" },
            { file = "DebugLogTiming",      minor = "__timingMinor", shell = "__timingShellMinor" },
        },
    },
    {
        major = "LibKa0s-Slash-1.0",
        -- SlashParse joined at LibKa0s v1.66.0: the value parser peeled out of Slash.lua,
        -- paired on the shell's minor.
        files = { "Slash", "SlashParse" },
        primary = "Slash",
        paired = {
            { file = "SlashParse", minor = "__parseMinor", shell = "__parseShellMinor" },
        },
    },
    { major = "LibKa0s-Launcher-1.0", files = { "Launcher" } },
    {
        major = "LibKa0s-Options-1.0",
        -- OptionsTabs joined at LibKa0s v1.39.0: the tab strip, the page banner
        -- and header and the eight geometry seams were PEELED out of Options.lua
        -- into their own attach file. No member moved, was renamed or was lost --
        -- the peel is invisible to a caller -- but the file registers its own
        -- MODULES row, so the inventory here has to name it or the stray check
        -- below reads it as a file registering under a major it does not own.
        -- OptionsNav joined at LibKa0s v1.61.0 the same way: the nav rail (O.NavRail), its own
        -- MODULES row, and a paired minor and shell.
        -- LibKa0s v1.62.0 peeled four more attach files out of three that had outgrown the
        -- 1500-line cap: OptionsRegistry (out of Options), OptionsIds and OptionsIdList (out of
        -- OptionsWidgets) and OptionsCombat (out of OptionsTabs). No member moved, each with its
        -- own MODULES row and a paired minor and shell.
        -- OptionsDrawer joined at LibKa0s v1.73.0 (O.Drawer), with its own MODULES row and a
        -- paired minor and shell.
        -- OptionsKeybinds joined at LibKa0s v1.77.0 (the Keybindings tab's model and rows), the
        -- twelfth Options file, with its own MODULES row and a paired minor and shell.
        -- OptionsAppearance joined at LibKa0s v1.78.0 (the Skin tab, O.AppearanceTab and
        -- O.AppearanceRows) and OptionsSkinPicker at v1.79.0 (the first-run skin picker,
        -- O.SkinPicker and O.HideSkinPicker), each paired on the shell's minor. OptionsSwitch
        -- joined at v1.82.0 (the switched sections, peeled out of OptionsWidgets with
        -- `shownWhen.any`), paired the same way, and OptionsMedia at v1.83.0 (the Ka0sMedia_* preview
        -- pickers), paired the same way. LibKa0s v1.84.0 peeled four more: OptionsFlow (out of
        -- OptionsWidgets), OptionsTabbed (out of OptionsTabs), OptionsIdSuggest (out of OptionsIds)
        -- and OptionsSkinPickerRows (out of OptionsSkinPicker), each paired the same way. LibKa0s v1.93.0
        -- peeled OptionsHeader out of OptionsTabs, paired the same way. LibKa0s v1.105.0 peeled
        -- OptionsSkinPickerQueue (the picker's queue) out of OptionsSkinPicker, paired the same way.
        -- LibKa0s v1.109.0 peeled OptionsComposeMaster (the Master controls block) out of
        -- OptionsCompose, paired the same way.
        -- OptionsIconChooser joined at LibKa0s v1.123.0 (O.IconChooser, LibKa0s#123), paired the same
        -- way; it sits after OptionsMedia, as in LibKa0s.xml.
        -- LibKa0s v1.148.0 added OptionsDefaultLine (a composed row's default sentence, LibKa0s#168)
        -- and peeled OptionsWindowTab (the fade rows and Tool window scale, LibKa0s#167) out of
        -- OptionsAppearance, paired the same way.
        -- OptionsSaveBox joined at LibKa0s v1.151.0 (a text row shows whether its text is stored,
        -- and O.DropSaveDrafts), paired the same way.
        files = { "Options", "OptionsWidgets", "OptionsTabs", "OptionsScroll", "OptionsCompose", "OptionsNav",
                  "OptionsRegistry", "OptionsIds", "OptionsIdList", "OptionsCombat", "OptionsDrawer",
                  "OptionsKeybinds", "OptionsAppearance", "OptionsSkinPicker", "OptionsSwitch",
                  "OptionsMedia", "OptionsIconChooser", "OptionsFlow", "OptionsTabbed", "OptionsIdSuggest",
                  "OptionsSkinPickerRows", "OptionsHeader", "OptionsSkinPickerQueue",
                  "OptionsComposeMaster", "OptionsDefaultLine", "OptionsWindowTab",
                  "OptionsSaveBox" },
        primary = "Options",
        paired = {
            { file = "OptionsWidgets", minor = "__widgetsMinor", shell = "__widgetsShellMinor" },
            { file = "OptionsTabs",    minor = "__tabsMinor",    shell = "__tabsShellMinor" },
            { file = "OptionsScroll",  minor = "__scrollMinor",  shell = "__scrollShellMinor" },
            { file = "OptionsCompose", minor = "__composeMinor", shell = "__composeShellMinor" },
            { file = "OptionsNav",     minor = "__navMinor",     shell = "__navShellMinor" },
            { file = "OptionsRegistry", minor = "__registryMinor", shell = "__registryShellMinor" },
            { file = "OptionsIds",      minor = "__idsMinor",      shell = "__idsShellMinor" },
            { file = "OptionsIdList",   minor = "__idListMinor",   shell = "__idListShellMinor" },
            { file = "OptionsCombat",   minor = "__combatMinor",   shell = "__combatShellMinor" },
            { file = "OptionsDrawer",   minor = "__drawerMinor",   shell = "__drawerShellMinor" },
            { file = "OptionsKeybinds", minor = "__keybindsMinor", shell = "__keybindsShellMinor" },
            { file = "OptionsAppearance", minor = "__appearanceMinor", shell = "__appearanceShellMinor" },
            { file = "OptionsSkinPicker", minor = "__pickerMinor",     shell = "__pickerShellMinor" },
            { file = "OptionsSwitch",     minor = "__switchMinor",     shell = "__switchShellMinor" },
            { file = "OptionsMedia",      minor = "__mediaMinor",      shell = "__mediaShellMinor" },
            { file = "OptionsIconChooser", minor = "__chooserMinor",   shell = "__chooserShellMinor" },
            { file = "OptionsFlow",       minor = "__flowMinor",       shell = "__flowShellMinor" },
            { file = "OptionsTabbed",     minor = "__tabbedMinor",     shell = "__tabbedShellMinor" },
            { file = "OptionsIdSuggest",  minor = "__suggestMinor",    shell = "__suggestShellMinor" },
            { file = "OptionsSkinPickerRows", minor = "__pickerRowsMinor", shell = "__pickerRowsShellMinor" },
            { file = "OptionsHeader",     minor = "__headerMinor",     shell = "__headerShellMinor" },
            { file = "OptionsSkinPickerQueue", minor = "__pickerQueueMinor", shell = "__pickerQueueShellMinor" },
            { file = "OptionsComposeMaster", minor = "__masterMinor", shell = "__masterShellMinor" },
            { file = "OptionsDefaultLine", minor = "__defaultLineMinor", shell = "__defaultLineShellMinor" },
            { file = "OptionsWindowTab",  minor = "__windowTabMinor",  shell = "__windowTabShellMinor" },
            { file = "OptionsSaveBox",    minor = "__saveBoxMinor",    shell = "__saveBoxShellMinor" },
        },
    },
    {
        major = "LibKa0s-Skin-1.0",
        -- New at LibKa0s v1.78.0: the skin engine (core/SkinSetup.lua registers this addon as an
        -- owner) and its seven paired files, in XML order: the nine skins, the paint primitives, the
        -- EllesmereUI provider and the AceGUI rows. SkinOwnerTokens (out of Skin) and SkinDefsOthers
        -- (out of SkinDefs) joined at LibKa0s v1.84.0, paired the same way. SkinPaintHud and
        -- SkinAceConfirm (both out of SkinPaintExtras) joined at LibKa0s v1.91.0, paired the same way.
        -- SkinPaintNav (the tabs and the navigation, out of SkinPaintControls) joined at LibKa0s
        -- v1.109.0, paired the same way. SkinPaintTitle (the bounded header title, out of
        -- SkinPaintExtras) joined at LibKa0s v1.138.0, paired the same way.
        files = { "Skin", "SkinDefs", "SkinPaint", "SkinPaintExtras", "SkinPaintHud", "SkinAceConfirm",
                  "SkinPaintControls", "SkinEUI", "SkinAce", "SkinOwnerTokens", "SkinDefsOthers",
                  "SkinPaintNav", "SkinPaintTitle" },
        primary = "Skin",
        paired = {
            { file = "SkinDefs",          minor = "__defsMinor",     shell = "__defsShellMinor" },
            { file = "SkinPaint",         minor = "__paintMinor",    shell = "__paintShellMinor" },
            { file = "SkinPaintExtras",   minor = "__extrasMinor",   shell = "__extrasShellMinor" },
            { file = "SkinPaintHud",      minor = "__hudMinor",      shell = "__hudShellMinor" },
            { file = "SkinAceConfirm",    minor = "__confirmMinor",  shell = "__confirmShellMinor" },
            { file = "SkinPaintControls", minor = "__controlsMinor", shell = "__controlsShellMinor" },
            { file = "SkinEUI",           minor = "__euiMinor",      shell = "__euiShellMinor" },
            { file = "SkinAce",           minor = "__aceMinor",      shell = "__aceShellMinor" },
            { file = "SkinOwnerTokens",   minor = "__tokensMinor",   shell = "__tokensShellMinor" },
            { file = "SkinDefsOthers",    minor = "__othersMinor",   shell = "__othersShellMinor" },
            { file = "SkinPaintNav",      minor = "__paintNavMinor", shell = "__paintNavShellMinor" },
            { file = "SkinPaintTitle",    minor = "__titleMinor",    shell = "__titleShellMinor" },
        },
    },
    {
        major = "LibKa0s-Perf-1.0",
        -- PerfSampler and PerfCommands joined at LibKa0s v1.66.0: the capture and the
        -- command surface peeled out of Perf.lua, each paired on the probe's minor.
        files = { "Perf", "PerfSampler", "PerfCommands", "PerfPanel" },
        primary = "Perf",
        paired = {
            { file = "PerfSampler",  minor = "__samplerMinor",  shell = "__samplerShellMinor" },
            { file = "PerfCommands", minor = "__commandsMinor", shell = "__commandsShellMinor" },
            { file = "PerfPanel",    minor = "__panelMinor",    shell = "__panelProbeMinor" },
        },
    },
}

test("LibKa0s: the harness load list matches libs/LibKa0s/LibKa0s.xml exactly", function(t)
    local xml = readFile(ROOT .. "/libs/LibKa0s/LibKa0s.xml")
    t.truthy(xml, "libs/LibKa0s/LibKa0s.xml is vendored")
    local fromXml = {}
    for file in (xml or ""):gmatch('<Script%s+file="([^"]+)"') do
        fromXml[#fromXml + 1] = ROOT .. "/libs/LibKa0s/" .. file
    end
    t.truthy(#fromXml > 0, "the XML names at least one script")
    -- The list is no longer hand-maintained: tests/run.lua derives it with
    -- Loader.xmlFiles. What this case still buys is that the DERIVATION is right
    -- — the expected side is re-read from the raw XML text with an independent
    -- pattern, so a parser that dropped a commented-out entry's neighbor, lost
    -- the XML's order, or forgot the directory prefix shows up here rather than
    -- as a library module that quietly never registered.
    t.eqList(loader.LIB_FILES, fromXml, "LIB_FILES is the XML's file list, in the XML's order")
end)

test("LibKa0s: every vendored library file the loader names exists on disk", function(t)
    for _, path in ipairs(loader.LIB_FILES) do
        t.truthy(readFile(path) ~= nil, path .. " is present under libs/")
    end
end)

test("LibKa0s: the TOC loads the library through its own packaged XML", function(t)
    local toc = readFile(ROOT .. "/ConsumableMaster.toc") or ""
    t.truthy(toc:find("libs\\LibKa0s\\LibKa0s.xml", 1, true) ~= nil,
        "TOC lists libs\\LibKa0s\\LibKa0s.xml")
    -- Naming module files individually is partial vendoring spelled
    -- differently, and it drifts the moment the library gains a file.
    t.falsy(toc:find("libs\\LibKa0s\\Core.lua", 1, true),
        "TOC does not name individual LibKa0s module files")
end)

test("LibKa0s: every declared major registers, and reports the minor of every one of its files",
    function(t)
        loader.loadPure()
        local missing = {}
        for _, spec in ipairs(MAJORS) do
            local lib = LibStub(spec.major)
            if not lib then
                missing[#missing + 1] = spec.major .. " (major absent)"
            else
                for _, file in ipairs(spec.files) do
                    local minor = lib.MODULES and lib.MODULES[file]
                    if type(minor) ~= "number" or minor < 1 or minor ~= math.floor(minor) then
                        missing[#missing + 1] = spec.major .. "." .. file ..
                            " minor = " .. tostring(minor)
                    end
                end
                local primaryMinor = lib.MODULES and lib.MODULES[spec.primary or spec.files[1]]
                if primaryMinor ~= lib.MINOR then
                    missing[#missing + 1] = spec.major .. ": MODULES." ..
                        (spec.primary or spec.files[1]) .. " (" .. tostring(primaryMinor) ..
                        ") disagrees with lib.MINOR (" .. tostring(lib.MINOR) .. ")"
                end
            end
        end
        -- Collected rather than asserted inside the loop: aborting on the first
        -- gap leaves the rest unchecked, which is how this shape of suite hides
        -- its second failure behind its first.
        t.eq(table.concat(missing, "; "), "", "every major registered with all of its files")
    end)

test("LibKa0s: no file registers under a major it does not belong to", function(t)
    loader.loadPure()
    local strays = {}
    for _, spec in ipairs(MAJORS) do
        local lib = LibStub(spec.major)
        local owned = {}
        for _, file in ipairs(spec.files) do owned[file] = true end
        for file in pairs((lib and lib.MODULES) or {}) do
            if not owned[file] then
                strays[#strays + 1] = spec.major .. " reports " .. file
            end
        end
    end
    t.eq(table.concat(strays, "; "), "", "each MODULES registry holds only its own major's files")
end)

test("LibKa0s: each attach file is paired to the shell minor it actually attached to", function(t)
    loader.loadPure()
    -- A secondary attached to a primary from a DIFFERENT vendored copy is the
    -- failure the per-module-major layout exists to prevent, and it is
    -- invisible without this: both files load, the major registers, and the
    -- instance looks whole.
    --
    -- Assert the PAIRING, not the number. Comparing MODULES[file] against the
    -- guard's own minor would be a tautology in a single-copy vendoring — both
    -- are written from the same constant three lines apart — and a tautology
    -- that reads as coverage is worse than no case at all (testing-§12).
    -- What can genuinely differ is whether the attach file ran (its guard
    -- field is set) and which shell it attached to.
    local bad = {}
    for _, spec in ipairs(MAJORS) do
        local lib = LibStub(spec.major)
        for _, pair in ipairs(spec.paired or {}) do
            local minor = lib[pair.minor]
            if type(minor) ~= "number" or minor < 1 then
                bad[#bad + 1] = pair.file .. " never attached (" .. pair.minor .. " = " ..
                    tostring(minor) .. ")"
            end
            if lib[pair.shell] ~= lib.MINOR then
                bad[#bad + 1] = pair.file .. " attached to shell minor " ..
                    tostring(lib[pair.shell]) .. ", but the live shell is " .. tostring(lib.MINOR)
            end
        end
    end
    t.eq(table.concat(bad, "; "), "", "every paired secondary names the live shell's minor")
end)

test("LibKa0s: library file basenames are unique across every vendored major", function(t)
    -- LibKa0s's own changelog check plain-searches one file for
    -- "<Basename> minor <N>", so two majors owning a same-named file would
    -- satisfy each other's assertion. The uniqueness holds downstream too:
    -- it is why the Options module ships OptionsWidgets.lua rather than the
    -- bare Widgets.lua a future window module would also want.
    local seen, dupes = {}, {}
    for _, spec in ipairs(MAJORS) do
        for _, file in ipairs(spec.files) do
            if seen[file] then dupes[#dupes + 1] = file end
            seen[file] = true
        end
    end
    t.eq(table.concat(dupes, ", "), "", "no basename is claimed by two majors")
end)

test("LibKa0s: omitting the vendored files leaves every major absent, not half-wired", function(t)
    -- The degraded scenario is loadable rather than hypothetical: every major
    -- but Core returns BEFORE LibStub:NewLibrary when Core is missing, so
    -- feeding the loader a deliberately partial file list is exactly the
    -- install a user with no libs/LibKa0s/ has. Every setup file's fallback is
    -- proven against this, not against a hand-written stub.
    loader.loadPureDegraded()
    for _, spec in ipairs(MAJORS) do
        t.falsy(LibStub(spec.major), spec.major .. " is absent when the files are not loaded")
    end
end)
