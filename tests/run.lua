-- tests/run.lua — headless test entry point, running on the vendored LibKa0s testkit.
--
-- Usage (from the addon root):   lua5.1 tests/run.lua
--                                lua5.1 tests/run.lua --list
-- Runs every tests/test_*.lua under the WoW mock and exits non-zero if any
-- assertion failed (so it can gate commits).
--
-- With --list, loads every suite but runs nothing: prints the docs/test-cases.md
-- inventory body to stdout and exits 0. Regenerate the inventory with:
--     lua tests/run.lua --list > docs/test-cases.md
--
-- THE KIT IS THE HARNESS (testing-§1). Three vendored files do the work that
-- three private ones used to:
--   * tests/_kit/framework.lua — the case registry, the assertion set, the
--     runner and the --list renderer (was tests/harness.lua);
--   * tests/_kit/loader.lua    — reading source off disk and calling each chunk
--     with the client's ("ConsumableMaster", NS) vararg (was tests/loader.lua);
--   * tests/_kit/mock_base.lua — the universal half of the WoW mock, extended
--     by this addon's own tests/wow_mock.lua.
-- A fourth is opted into: tests/_kit/mock_ids.lua (kit revision 20), the id
-- lookups behind the Add-by-ID line's name and link path, handed to
-- tests/wow_mock.lua so this file stays the one reference to each kit file.
-- Never edit tests/_kit/ here: a kit problem is a finding to fix in LibKa0s and
-- re-vendor, and tests/test_vendor_sync.lua fails on a local patch.
--
-- What stays in this file is what is genuinely per-addon: the vendored-library
-- and source load lists, the namespace builders every suite calls, and the
-- suite list.

local function scriptDir()
    local src = arg and arg[0] or "tests/run.lua"
    return (src:match("^(.*)[/\\]tests[/\\]run%.lua$")) or "."
end

local ROOT = scriptDir()
_G.KCM_TEST_ROOT = ROOT

local Kit      = dofile(ROOT .. "/tests/_kit/framework.lua")
local Loader   = dofile(ROOT .. "/tests/_kit/loader.lua")
local mockBase = dofile(ROOT .. "/tests/_kit/mock_base.lua")
local mockIds  = dofile(ROOT .. "/tests/_kit/mock_ids.lua")
local mock     = dofile(ROOT .. "/tests/wow_mock.lua")(mockBase, mockIds)

local ADDON_NAME = "ConsumableMaster"

-- ---------------------------------------------------------------------------
-- Assertions
-- ---------------------------------------------------------------------------
--
-- The kit's assertion set under the case-local names every suite in this repo
-- already uses, so adopting the kit changed no suite body: t.eq / t.truthy /
-- t.falsy / t.near ARE Kit.assertEqual / assertTrue / assertFalse / assertNear.
-- Only `ne`, `eqList` and `contains` are written here — the kit does not carry
-- them — and they report through Kit.fail so a failure blames the caller's line
-- exactly like every kit assertion does.

local function fmt(v)
    if type(v) == "table" then
        local parts = {}
        for k, val in pairs(v) do parts[#parts + 1] = tostring(k) .. "=" .. tostring(val) end
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    return tostring(v)
end

local T = {
    eq     = Kit.assertEqual,
    truthy = Kit.assertTrue,
    falsy  = Kit.assertFalse,
    near   = Kit.assertNear,
    skip   = Kit.skip,
}

function T.ne(a, b, msg)
    if a == b then Kit.fail((msg or "ne") .. ": expected not " .. fmt(b), 2) end
end

--- Assert array `a` equals array `b` element-by-element.
function T.eqList(a, b, msg)
    a, b = a or {}, b or {}
    if #a ~= #b then
        Kit.fail((msg or "eqList") .. ": length " .. #a .. " ~= " .. #b
            .. " (got " .. fmt(a) .. ", want " .. fmt(b) .. ")", 2)
        return
    end
    for i = 1, #a do
        if a[i] ~= b[i] then
            Kit.fail((msg or "eqList") .. "[" .. i .. "]: got " .. fmt(a[i])
                .. ", want " .. fmt(b[i]), 2)
        end
    end
end

function T.contains(list, val, msg)
    for _, v in ipairs(list or {}) do if v == val then return end end
    Kit.fail((msg or "contains") .. ": " .. fmt(val) .. " not in " .. fmt(list), 2)
end

-- ---------------------------------------------------------------------------
-- Source loading
-- ---------------------------------------------------------------------------
--
-- Works across the namespace migration: each chunk is called with the WoW addon
-- vararg convention ("ConsumableMaster", NS), which Loader.addonName turns on.
-- Pre-migration files read `_G.KCM` (the mock's AceAddon:NewAddon returns it as
-- the same NS table); post-migration files read the vararg. Either way every
-- module lands on one shared namespace table.

Loader.addonName = ADDON_NAME

local L = { mock = mock }

-- Resolved lazily so a path tolerates either the flat (pre-move) or
-- core/modules (post-move) layout: each entry is tried at its listed path and,
-- failing that, at the alternate location.
--
-- MEMOIZED, and that is not a tidy-up — it is where this repo's green gate went.
-- Every build re-resolved every file in its list, and the probe costs up to five
-- `io.open` calls per file, so several hundred builds drove 28,768 of them: the
-- gate spent roughly 22 of its 25.6 seconds waiting on the filesystem rather than
-- working, at 15% CPU. A source file cannot move while the runner is running, so
-- the answer is a constant for the life of the process. Caching the PATH changes
-- no isolation — `Loader.load` still reads, compiles and runs the chunk on every
-- build exactly as before; only the search for where the file lives is hoisted,
-- the same shape of fix as the kit's own chunk cache (testing-§14).
local resolveCache = {}
local function resolve(rel)
    local hit = resolveCache[rel]
    if hit then return hit end
    local candidates = {
        ROOT .. "/" .. rel,
        ROOT .. "/core/" .. rel,
        ROOT .. "/modules/" .. rel,
    }
    -- also try basename under core/ and modules/ for moved files
    local base = rel:match("([^/]+)$")
    candidates[#candidates + 1] = ROOT .. "/core/" .. base
    candidates[#candidates + 1] = ROOT .. "/modules/" .. base
    for _, p in ipairs(candidates) do
        local f = io.open(p, "r")
        if f then f:close(); resolveCache[rel] = p; return p end
    end
    local fallback = ROOT .. "/" .. rel
    resolveCache[rel] = fallback
    return fallback
end

-- The vendored library files, DERIVED from libs/LibKa0s/LibKa0s.xml in the order
-- the XML declares them, as directly-loadable paths (Loader.xmlFiles prefixes the
-- XML's own directory). They cannot come from the TOC the way the addon's own
-- files do: the TOC names one aggregate XML, and Loader.tocFiles skips `libs\`
-- outright — so before the kit shipped a derivation, every runner in the
-- collection re-typed the same list by hand.
--
-- Getting this list wrong is silent, which is why it must not be typed: a module
-- whose dependency is absent returns BEFORE LibStub:NewLibrary, so the major is
-- never registered, the host's setup file takes its degradation stub, and the
-- suite happily measures the stub while staying green (Ka0s standard
-- testing-§9). A missing XML raises rather than yielding an empty list, which
-- would read exactly like a clean run.
L.LIB_FILES = Loader.xmlFiles(ROOT .. "/libs/LibKa0s/LibKa0s.xml")

-- Compiled once and re-executed per build. Every suite rebuilds its whole
-- environment (mock.install wipes the LibStub registry), so the chunks have to
-- run again on each build — but they only have to be READ from disk once, and
-- these sixteen files run several hundred times across the suite. They run in the
-- kit loader's environment, exactly as Loader.load would run them, so the two
-- paths cannot drift; only the disk read is hoisted.
local libChunks
-- The vendored library's mock set: the kit stamps the active client profile
-- (KA0S_KIT_CLIENT) onto it once, and LibKa0s-Compat-1.0 reads WOW_PROJECT_* off
-- it at call time. L.withClient below re-stamps it for one case.
local libMocks = {}
local libEnv = Loader.makeEnv(libMocks)
local function loadLibs()
    if not libChunks then
        libChunks = {}
        for _, path in ipairs(L.LIB_FILES) do
            local chunk, err = loadfile(path)
            if not chunk then
                error("loader: could not load " .. path .. ": " .. tostring(err))
            end
            setfenv(chunk, libEnv)
            libChunks[#libChunks + 1] = chunk
        end
    end
    for _, chunk in ipairs(libChunks) do chunk() end
end

-- The addon's own files, in the TOC's order. Derived rather than
-- hand-maintained, so a file added to the TOC cannot go untested.
function L.tocFiles()
    return Loader.tocFiles(ROOT .. "/" .. ADDON_NAME .. ".toc")
end

-- What the PURE LAYER is NOT. The pure layer is "the whole addon minus anything
-- that needs a live client seam", and it is DERIVED — the TOC's order, filtered
-- by this exclusion set — rather than re-typed. A hand-typed subset was the
-- second load list in this file that could silently disagree with the TOC
-- (testing-§9): a module added to the TOC simply never reached the several
-- hundred pure-layer builds, and nothing said so.
--
-- Every exclusion carries its reason, because an entry added here without one is
-- how coverage quietly leaves:
local PURE_LAYER_OMITS = {
    -- Session state and the debug console/sink. tests/test_debug.lua builds the
    -- sink WITHOUT the console on purpose, to reach the chat-fallback path, so
    -- these three come in only through L.loadConsole.
    ["core/State.lua"]           = true,
    ["core/Debug.lua"]           = true,
    ["core/DebugLogSetup.lua"]   = true,
    -- Its Get() parser needs live C_TooltipInfo data. L.loadFiles loads the real
    -- file afterwards and swaps ONLY Get(), so IsUsableByPlayer still runs for
    -- real — see the comment at that swap.
    ["core/TooltipCache.lua"]    = true,
    -- The slash surface and the settings pages: exercised by their own suites
    -- through L.loadWithSchema / L.loadFullAddon, which is where the panel and
    -- dispatcher seams are actually under test.
    ["core/SlashDump.lua"]       = true,
    ["core/SlashCommands.lua"]   = true,
    ["settings/OptionsSetup.lua"] = true,
    ["settings/Panel.lua"]       = true,
    ["settings/PanelRows.lua"]   = true,
    ["settings/About.lua"]       = true,
    ["settings/OptionsShim.lua"] = true,
    ["settings/General.lua"]     = true,
    ["settings/MacroBar.lua"]    = true,
    ["settings/MacroBarSlots.lua"] = true,
    ["settings/StatPriority.lua"] = true,
    ["settings/Category.lua"]    = true,
    ["settings/CategoryReset.lua"] = true,
    ["settings/CategoryPools.lua"] = true,
    ["settings/CategoryAddByID.lua"] = true,
    ["settings/CategoryComposite.lua"] = true,
    ["settings/CategoryPoison.lua"] = true,
    ["settings/Slash.lua"]       = true,
    -- The frame layer: every one of these builds real widgets at load, which is
    -- what tests/test_macrobar.lua and tests/test_widgets.lua drive deliberately
    -- through the full-addon load.
    ["core/PerfSetup.lua"]         = true,
    ["modules/MacroBarFlyout.lua"] = true,
    ["modules/MacroBarButton.lua"] = true,
    ["modules/MacroBar.lua"]       = true,
    ["modules/KCMIconButton.lua"]  = true,
    ["modules/KCMScoreButton.lua"] = true,
    ["modules/KCMMacroDragIcon.lua"] = true,
    ["modules/KCMItemRow.lua"]     = true,
    -- The Profiles page: AceConfigDialog draws it, off the harness's AceConfig
    -- fakes, and tests/test_profiles.lua reaches it through the full-addon load.
    ["settings/Profiles.lua"]      = true,
}

L.PURE_LAYER = {}
for _, rel in ipairs(L.tocFiles()) do
    if not PURE_LAYER_OMITS[rel] then
        L.PURE_LAYER[#L.PURE_LAYER + 1] = rel
    end
end

-- Load an explicit list of source files onto a fresh mocked namespace.
-- Returns the namespace table (KCM / NS).
--
-- `omitLibs` deliberately skips the vendored LibKa0s files, which is how the
-- degraded path is exercised: the addon is loaded FOR REAL with the library
-- absent and each setup file takes its own fallback, rather than a test
-- hand-stubbing the namespace member it then asserts on (testing-§8).
--
-- A PARTIAL FILE LIST is the other half of that: `files` is an arbitrary subset,
-- so a caller can build the same seam twice — once with the library and once
-- without — and compare the two surfaces (Kit.assertSurfaceParity) without
-- either arm being hand-written.
--
-- `mutate` runs AFTER the mock and the vendored library and BEFORE the addon's
-- own files, which is the only window in which the process-global state a real
-- client would already be carrying can be put there. Everything a case can reach
-- from outside is either too early (the mock has not been installed) or too late
-- (the addon has already read it). It exists for exactly one thing today:
-- seeding an AceGUI widget slot, so a case can show that a media row ignores the
-- LSM30_* type another addon registered.
function L.loadFiles(files, omitLibs, mutate)
    local NS = {}
    mock.install(NS)
    if not omitLibs then loadLibs() end
    -- WoW hands every file in an addon the SAME private table as its second
    -- vararg. Model that exactly by threading one fresh `NS` to every chunk —
    -- and clear any `_G.KCM` a prior suite's mock left behind so nothing stale
    -- leaks in before ConsumableMaster's AceAddon promotion runs.
    _G.KCM = nil
    if mutate then mutate(NS) end
    for _, rel in ipairs(files) do
        Loader.load(resolve(rel), NS, {})
    end
    local KCM = NS
    -- The pipeline expects a db; simulate AceDB:New so KCM.db.profile exists.
    if not KCM.db and KCM.OnInitialize then
        pcall(function() KCM:OnInitialize() end)
    end
    -- The pure layer never loads the real TooltipCache's Get() (its parser
    -- needs live C_TooltipInfo data). But IsUsableByPlayer's level-verdict
    -- logic — the pending check, the min/max compare, the reason strings —
    -- is pure Lua with no client dependency, and Selector's levelBlocked()
    -- gate has to be exercised against the REAL thing, not a hand-rolled
    -- copy that can silently drift from it. So load the real
    -- core/TooltipCache.lua onto this NS (giving it real Get/IsUsableByPlayer/
    -- Invalidate/InvalidateAll) and then swap ONLY Get() for one sourced from
    -- the mock's injected `tt` tables. IsUsableByPlayer keeps calling
    -- `TC.Get(itemID)` through the shared KCM.TooltipCache table, so it runs
    -- unmodified against mock data. If core/TooltipCache.lua's IsUsableByPlayer
    -- ever changes, this picks it up for free — nothing here to keep in sync.
    if not KCM.TooltipCache then
        Loader.load(resolve("core/TooltipCache.lua"), KCM, {})
        KCM.TooltipCache.Get = function(id)
            local it = mock.items[id]
            if not it then return { pending = true } end
            local tt = {}
            for k, v in pairs(it.tt or {}) do tt[k] = v end
            tt.itemName = tt.itemName or it.name
            if it.pending then tt.pending = true end
            return tt
        end
    end
    return KCM
end

-- The common case: the pure logic layer with a live db.profile.
function L.loadPure()
    return L.loadFiles(L.PURE_LAYER)
end

-- The pure layer with libs/LibKa0s/ absent, so every setup file runs its
-- degradation stub for real.
function L.loadPureDegraded()
    return L.loadFiles(L.PURE_LAYER, true)
end

-- Pure layer + the debug console and its gated sink, in TOC order.
--
-- core/DebugLogSetup.lua is deliberately NOT in PURE_LAYER: tests/test_debug.lua
-- builds the sink WITHOUT the console on purpose, to exercise the chat-fallback
-- path. `omitLibs` runs the whole stack with libs/LibKa0s/ absent so
-- core/DebugLogSetup.lua takes its real degradation stub rather than a
-- hand-written one (testing-§8).
function L.loadConsole(omitLibs)
    local files = {}
    for _, f in ipairs(L.PURE_LAYER) do files[#files + 1] = f end
    files[#files + 1] = "core/State.lua"
    files[#files + 1] = "core/DebugLogSetup.lua"
    files[#files + 1] = "core/Debug.lua"
    return L.loadFiles(files, omitLibs)
end

-- Load the ENTIRE addon in the exact order the TOC declares (skipping the
-- libs XML, which the mock provides). This is the headless proxy for an
-- in-game load — it catches load-order breaks (a file referencing another's
-- symbols before it loads) that the pure-layer subset can't.
function L.loadFullAddon(omitLibs)
    return L.loadFiles(L.tocFiles(), omitLibs)
end

-- Pure layer + the options seam and the settings schema, for schema tests.
--
-- `omitLibs` runs it with libs/LibKa0s/ absent, so settings/OptionsSetup.lua
-- takes its real degradation path — no instance, no panel registered — rather
-- than a hand-stubbed one (testing-§8). The schema half in settings/Panel.lua
-- never touches the seam and keeps working either way, which is what the
-- degraded suite pins.
--
-- The two load in the TOC's order and BOTH are needed: Panel.lua reads
-- KCM.Settings.optionsUI as a file-scope local, so loading it alone would pin a
-- degraded panel on an arm that has the library.
--- The SCHEMA ROWS are no longer Panel.lua's: the Master controls block is
--- COMPOSED in settings/General.lua (options-ui-§15) and the Macro Bar page has
--- always declared its own fifty-odd rows, so a "settings schema" that stopped at
--- Panel.lua is now an empty schema.
--- settings/OptionsShim.lua rides with Panel.lua rather than being a third
--- entry a suite could forget: the KCM.Options shim was Panel.lua's closing
--- block until the 1500-line peel, and the suites that load this seam call
--- O.Open, O.Refresh and O.RequestRefresh on the strength of having loaded the
--- panel. Leaving it out would answer those with nil on exactly the arms that
--- pin the degraded install.
L.SETTINGS_SEAM = {
    "settings/OptionsSetup.lua", "settings/Panel.lua", "settings/PanelRows.lua",
    "settings/About.lua", "settings/OptionsShim.lua",
    "settings/General.lua", "settings/MacroBar.lua", "settings/MacroBarSlots.lua",
}

function L.loadWithSchema(omitLibs, mutate)
    local files = {}
    for _, f in ipairs(L.PURE_LAYER) do files[#files + 1] = f end
    for _, f in ipairs(L.SETTINGS_SEAM) do files[#files + 1] = f end
    return L.loadFiles(files, omitLibs, mutate)
end

function L.loadWithSchemaDegraded()
    return L.loadWithSchema(true)
end

-- Ka0s Default by name, for a case that pins its values. Under the forever kit
-- profile the client's default skin is WoW Forever (LibKa0s v1.94.0, Skin minor
-- 18; skinning-§2), so a fresh build wears that; this puts the build on Ka0s
-- Default, both the stored profile pair and the applied choice, and answers the
-- namespace so it wraps a loader call. A no-op under the retail profile.
L.CLIENT_SKIN = dofile(ROOT .. "/tests/_kit/mock_client.lua").current() == "forever" and "forever" or "ka0s"

function L.wearKa0s(KCM)
    local p = KCM.db and KCM.db.profile
    if p and p.skin then p.skin.source, p.skin.skin = "ka0s", "ka0s" end
    local Skin = _G.LibStub and _G.LibStub("LibKa0s-Skin-1.0", true)
    if Skin and Skin:IsOwner(ADDON_NAME) then Skin:SetChoice(ADDON_NAME, "ka0s", "ka0s") end
    return KCM
end

-- Run `fn` as if on client `name` ("retail" | "forever"), whatever the kit
-- profile: the library's mock set is re-stamped with that profile, so
-- LibKa0s-Compat-1.0's ClientKey and ForClient answer it, and put back on the way
-- out, pass or fail. The addon reads the client at LOAD (the category gate and the
-- seed selection), so `fn` builds its own namespace inside. This is how a
-- per-client case runs its other client under either profile (clients-§6).
function L.withClient(name, fn)
    local MockClient = Loader.MockClient
    local prev = MockClient.current()
    MockClient.apply(libMocks, name)
    local ok, err = pcall(fn)
    MockClient.apply(libMocks, prev)
    if not ok then error(err, 0) end
end

-- Record every path the settings write seam is asked to write, in order: the
-- LibKa0s-Schema-1.0 instance settings/Panel.lua publishes as
-- KCM.Settings.Helpers.schema, whose Set and SetMany the doors (SetAndRefresh,
-- SetManyAndRefresh, KCM.Schema) look up at call time. A batch records each of
-- its entries. Answers the list and a restorer.
function L.spySeamWrites(KCM)
    local S = KCM.Settings.Helpers.schema
    local set, many = S.Set, S.SetMany
    local paths = {}
    S.Set = function(path, ...)
        paths[#paths + 1] = path
        return set(path, ...)
    end
    S.SetMany = function(entries, ...)
        for _, e in ipairs(entries or {}) do paths[#paths + 1] = e.path end
        return many(entries, ...)
    end
    return paths, function() S.Set, S.SetMany = set, many end
end

-- ---------------------------------------------------------------------------
-- The test global
-- ---------------------------------------------------------------------------
--
-- Kit.expose merges the kit's registry and assertions into this repo's own test
-- table, so the global keeps the loader and the mock every suite reaches for.
-- `test` is wrapped rather than taken straight from the kit for one reason: this
-- repo's cases are written `function(t) ... end` and take their assertions as an
-- argument, so the wrapper threads T in.

local KCM_TEST = Kit.expose({ loader = L, T = T, mock = mock })

-- Where Kit.assertSurfaceParity(stub, "<major>") looks a live major up. Kit.expose
-- auto-wires `mock.LibStub` only when the mock carries one, and this addon's does
-- not: tests/wow_mock.lua builds a fresh LibStub on every `mock.install` and
-- publishes it as `_G.LibStub` alone. So the source is a callable that asks
-- whichever LibStub the LAST build installed, at the moment of the call -- the
-- by-name parity cases load their degraded arm first and their live arm last,
-- and the live arm's registry is the one they mean.
Kit.setSurfaceSource(function(name, silent)
    return _G.LibStub and _G.LibStub(name, silent)
end)

-- Captured before any case installs the mock. `mock.install` replaces _G.print
-- with the chat-output capture the suites assert on, and the kit's runner prints
-- its PASS/FAIL/SKIP lines through the global — so the first case would silently
-- swallow the entire run's report. Restoring it on the way out of every body,
-- pass or fail, is the whole fix: the mock still owns `print` for the duration of
-- the case, and nothing else ever sees the capture.
local realprint = print

function KCM_TEST.test(name, fn, skipReason)
    Kit.test(name, fn and function()
        local ok, err = pcall(fn, T)
        _G.print = realprint
        -- Level 0: `err` is either a message that already carries its position
        -- or the kit's skip sentinel, and re-stamping either is wrong.
        if not ok then error(err, 0) end
    end or nil, skipReason)
end

-- A case that pins RETAIL's content -- a Retail-only category, a Retail seed
-- list, the Retail tab strip or slot order -- registered so it runs as Retail
-- under BOTH kit profiles (L.withClient). Under the forever profile those
-- categories are absent and the seeds are Forever's own lists, which the WoW Forever
-- cases (tests/test_forever.lua) pin instead; this keeps Retail's behavior
-- pinned, unchanged, on every run.
function KCM_TEST.retailTest(name, fn, skipReason)
    KCM_TEST.test(name, fn and function(t)
        L.withClient("retail", function() fn(t) end)
    end or nil, skipReason)
end

_G.KCM_TEST = KCM_TEST

-- ---------------------------------------------------------------------------
-- The suite list
-- ---------------------------------------------------------------------------

-- DECLARED, not discovered. `ls tests/test_*.lua` was one line shorter and could
-- not fail: a suite file nobody remembered to write still ran zero cases, and a
-- suite that vanished took its coverage with it in silence, because the list and
-- the directory were the same fact stated once. Kit.assertSuiteInventory below
-- compares this list against the directory in BOTH directions and reports every
-- divergence in one message — which only means something if the list is written
-- down (Ka0s standard testing-§9, the third list that MUST be pinned).
--
-- A suite being written can stay listed as { name = "test_foo", pending = "why" }
-- — it registers as a SKIP rather than as nothing, and declaring `pending` on a
-- file that does exist is itself an error.
local SUITES = {
    "test_addbyid",
    "test_bagscanner",
    "test_bulklog",
    "test_bus",
    "test_categories",
    "test_classifier",
    "test_compat",
    "test_constants",
    "test_coresetup",
    "test_database",
    "test_debug",
    "test_debuglog",
    -- What the log carries and what it holds back (debug-logging-§8/debug-logging-§9, DL-CM-02).
    "test_debugcoverage",
    "test_docmap",
    "test_defaults",
    "test_disabled",
    -- The diagnostics report's ConsumableMaster half (DX-CM): its sections, the debug word
    -- and the read-only guarantee. After test_disabled, which establishes the verbs first.
    "test_diagnostics",
    "test_envsetup",
    -- The WoW Forever port, step 1: the category gate, the empty seeds and the four
    -- Forever-only categories, each case on the client it names (clients-§6).
    "test_forever",
    -- The rogue poison category (issue #47): Forever's per-hand items, Retail's spells.
    "test_poison",
    "test_itemsetup",
    -- The item row's crafting-quality glyph, memoized per item ID (issue #12).
    "test_itemrow_quality",
    "test_events",
    -- The fade (LibKa0s#98): the Window tab, the registered config, the macro bar through the
    -- fader, and the debug console by this addon's config (FF-2).
    "test_fade",
    "test_harness",
    "test_id",
    "test_libka0s",
    -- The lines LibKa0s writes into this addon's log through the `debug` each
    -- descriptor is handed, once and never beside a host copy (DG-CM-01).
    "test_librarylines",
    "test_launcher",
    "test_launcher_skin_entry",
    "test_lintconfig",
    "test_load",
    "test_locale",
    "test_macrobar",
    "test_macrobar_chrome",
    "test_macrobar_buttons",
    "test_macrobar_layout",
    "test_macrobar_display",
    -- The stack count's size and place, and an empty button's opacity (settings review 2026-12-30).
    "test_macrobar_count",
    "test_macrobar_flyout",
    -- Where each frame sits: the layers table and the bar's strata and level bands (item 030).
    "test_macrobar_layers",
    -- Where the bar's own tooltips open: beside the whole display, never the cursor (AD-92-CM).
    "test_macrobar_tooltips",
    "test_macromanager",
    -- The empty-state macro icon and the Macros page's chooser for it (IC-CM).
    "test_empty_macro_icon",
    "test_mediasetup",
    "test_perfsetup",
    "test_pipeline",
    "test_profiles",
    "test_ranker",
    "test_register",
    "test_refuse_in_combat",
    "test_runner_list",
    -- One source of sample names: no Sample*/Mock* literal outside tests/ (FB2-CM-01, LibKa0s#104).
    "test_sample_names",
    "test_schema",
    "test_schema_adoption",
    "test_schema_tabs",
    "test_selector",
    "test_selector_discovery",
    "test_selector_pins",
    -- The seed probe (core/SeedProbe.lua, core/SeedProbeStore.lua; docs/seed-probe.md).
    "test_seedprobe",
    -- The LibKa0s-Skin-1.0 seam (core/SkinSetup.lua; skinning-§1/skinning-§2/skinning-§3).
    "test_skin",
    "test_skin_surfaces",
    -- The icon rule on the settings pages (R5-ICON).
    "test_icon_rule",
    "test_skin_hud",
    "test_skin_flip",
    "test_skin_outline",
    "test_skin_picker",
    "test_skin_verb",
    "test_skin_settings",
    "test_settingsui",
    "test_settingsui_category",
    -- The Macros list under the 2026-12-19 perf run (PL-R-ConsumableMaster): in-place repaint, steps.
    "test_macros_list",
    "test_settingsui_optionsui",
    "test_settings_gaps",
    -- Item 020 (settings layout): what the General, Macros and Stat Priority pages say.
    "test_settings_layout",
    "test_slash",
    "test_slash_degraded",
    "test_slash_profile",
    "test_slash_report",
    "test_slash_store",
    "test_slashsetup",
    -- Issue #48: the stat priority per client -- its shape, seeds, scoring, parser, page and verbs.
    "test_statpriority",
    "test_spechelper",
    -- WoW Forever's talent-tree specs (issue #51, CM-51).
    "test_spectrees",
    "test_surface_parity",
    "test_tooltipcache",
    "test_vendor_sync",
    "test_weaponslots",
    "test_widgets",
    -- The kit's own gates, each declared by the pair (basename, kit directory) in the
    -- literal form testing-§9 prescribes; the kit (revision 45, as vendored from
    -- LibKa0s v1.83.0; since revision 25) resolves the relative `dir` against the
    -- runner's root, so an invocation by path still finds them. A bare
    -- name wires tests/<name>.lua and says nothing about tests/_kit/<name>.lua, and the
    -- inventory fails the run on any kit suite left undeclared, so a gate cannot arrive
    -- with a re-vendor and then quietly run nothing. This repo wires the kit's copy of
    -- each and keeps no hand-written one beside it: two gates over one rule is two
    -- copies to keep whole (localization-§5, layout-§1).
    --   test_eol        -- the working-tree line-ending gate (kit revision 15)
    --   test_prose      -- the US-English prose gate (kit revision 24)
    --   test_layout_cap -- the 1500-line cap gate over the census in
    --                      docs/ARCHITECTURE.md (kit revision 25)
    --   test_diagnostics_contract -- the debug-logging-§14 dispatcher contract (kit
    --                      revision 27), wired below through Kit.diagnostics
    --   test_lizard_sighted -- the sighted complexity shadow and its parity reader
    --                      (kit revision 35, automated-tests-§3)
    --   test_skin_values -- the typed-value gate: every color and texture a host types
    --                      goes through a token or an allow row naming a cause (kit
    --                      revision 50, skinning-§1), wired below through Kit.skinValues
    --   test_skin_switch -- each declared painted surface changes on a skin switch (kit
    --                      revision 50), wired below through Kit.skinSwitch
    --   test_toc_paths   -- every path a TOC comment names resolves (kit revision 68)
    --   test_foreverdb_loads -- no addon file loads ForeverDB itself; the library's scheduler
    --                      does (kit revision 78, performance-§14)
    { name = "test_eol",                  dir = "tests/_kit/" },
    { name = "test_prose",                dir = "tests/_kit/" },
    { name = "test_layout_cap",           dir = "tests/_kit/" },
    { name = "test_diagnostics_contract", dir = "tests/_kit/" },
    { name = "test_lizard_sighted",       dir = "tests/_kit/" },
    { name = "test_skin_values",          dir = "tests/_kit/" },
    { name = "test_skin_switch",          dir = "tests/_kit/" },
    { name = "test_client_globals", dir = "tests/_kit/" },
    { name = "test_toc_paths",            dir = "tests/_kit/" },
    { name = "test_foreverdb_loads",      dir = "tests/_kit/" },
}

-- The kit's diagnostics contract (debug-logging-§14), wired to THIS addon's dispatcher: the five
-- facts tests/_kit/test_diagnostics_contract.lua reads. `reset` builds a fresh whole addon, past
-- OnEnable, before every case, so no case inherits another's console, flag or latch; the other
-- facts read that instance at call time. Every form goes through `/cm`'s own handler, and the
-- disabled state is the one a player reaches, through the single write seam.
--
-- THE PRINT RESTORE, AGAIN. Every contract case builds an addon, and building installs the mock's
-- chat capture as _G.print, which is the function the kit reports PASS and FAIL through. The
-- suite registers through Kit.test directly, not through KCM_TEST.test above, so nothing handed
-- the real print back and the rest of the run, summary included, went into the capture. The
-- wrapper below is KCM_TEST.test's restore for the kit's own suites.
-- The typed-value gate (kit revision 50): every value this addon types sits in a kit category but
-- one. Kit revision 58 (LibKa0s v1.108.0) reads four-number tables, and finds the class-color
-- resolver's scratch table, whose every channel lib.RGBA overwrites before the color is read; it
-- takes the kit's row category for a value no player sees (the owner's U-6). The switch test's
-- painted surfaces are their own file, the one list an audit reads.
Kit.skinValues = {
    rows = {
        { file = "core/CoreSetup.lua", substring = "local swatch = { 1, 1, 1, 1 }",
          why = "KCM.SwatchColor's scratch table: lib.RGBA writes all four channels before it is read",
          category = "unreachable default" },
    },
}
Kit.skinSwitch = dofile(ROOT .. "/tests/skin_switch_facts.lua")(L, ADDON_NAME, realprint)

local diagKCM
local kitTest = Kit.test
Kit.test = function(name, fn, skipReason)
    return kitTest(name, fn and function(...)
        local ok, err = pcall(fn, ...)
        _G.print = realprint
        if not ok then error(err, 0) end
    end or nil, skipReason)
end
Kit.diagnostics = {
    brand       = "Ka0s Consumable Master",
    reset       = function()
        diagKCM = L.loadFullAddon()
        diagKCM:OnEnable()
    end,
    dispatch    = function(line) diagKCM:OnSlashCommand(line) end,
    console     = function() return diagKCM.DebugLog.instance end,
    setDebug    = function(on) diagKCM.State.debug = on and true or false end,
    setDisabled = function(off) diagKCM.Settings.Helpers.SetAndRefresh("enabled", not off) end,
}

Kit.run({ dir = ROOT .. "/tests/", suites = SUITES })
