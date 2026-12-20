-- core/DebugLogSetup.lua — the addon's half of LibKa0s-DebugLog-1.0.
--
-- The console window itself — the drag bar, the flat Copy/Clear/× buttons, the
-- ScrollingMessageFrame, the hand-driven scrollbar, the line counter, the copy
-- box, the Debug: ON/OFF header toggle — used to live here in full. It exists in
-- every Ka0s addon, hand-transcribed, drifting one hex digit at a time, so it is
-- libs/LibKa0s/DebugLog.lua now and this file is only the part that is ours:
-- which font it renders in, where the enable flag actually lives, what the
-- [Init] summary says, who gets repainted when the window opens, and what
-- happens when the library is not installed.
--
-- KCM.DebugLog keeps its exact current shape — a flat table of DOT-callable
-- functions. The library speaks methods (D:Add), and three of its names either
-- collide with ours or inverts one: its `Toggle` flips the WINDOW while ours
-- flips the FLAG. Publishing the instance directly would silently invert
-- `/cm debug`, so the forwarders below are an explicit facade rather than an
-- alias table. ~180 call sites and the whole suite depend on the flat shape.
--
-- Register the shipped monospace font with LibSharedMedia (optional dependency).
--
-- Standard-compliant, not a deviation (Ka0s debug-logging-§2 + docs/scope.md): the
-- standard REQUIRES a shipped monospace font for the debug console and names
-- JetBrains Mono the reference font. The addon is otherwise Blizzard-default in all
-- styling; this developer-facing console needs a fixed-width font for the aligned
-- `<HH:MM:SS> | [tag] …` columns and Blizzard ships no monospace font object, so the
-- standard marks the shipped console font a sanctioned styling exception (audits MUST
-- NOT flag it). Not user-configurable and no LSM picker by design (the LibSharedMedia
-- registration lives in core/MediaSetup.lua now and exists only to expose the face to
-- other addons). FONT_FALLBACK below is Blizzard's own font for the no-library path —
-- the library has no fallback of its own, it calls SetFont on whatever path the
-- descriptor hands it.

local addonName, NS = ...
local KCM = NS
KCM.DebugLog = KCM.DebugLog or {}
local DL = KCM.DebugLog

-- THE BYTES ARE THE LIBRARY'S NOW. This file used to ship its own copy of the
-- face under a media folder of its own and register it with LibSharedMedia
-- against a hardcoded absolute path into this addon. LibKa0s carries the same
-- face and registers the same key against its own copy, and core/MediaSetup.lua
-- loads first — so this file's registration was quietly overwriting the
-- library's on every login with a path only this addon had. One key, one set of
-- bytes, one owner; the registration moved to the seam and the local copy is
-- gone.
local FONT_NAME     = "JetBrains Mono"
-- A REAL CLIENT FONT, and that is the entire point of this rung. SetFont accepts
-- a path to a file that is not there, fails to load it, and the text simply does
-- not draw — no error, no console. Blizzard's narrow Arial is the nearest thing
-- the client ships to fixed width, so a degraded install loses the column
-- alignment and keeps every line on screen.
local FONT_FALLBACK = [[Fonts\ARIALN.TTF]]
local FONT_SIZE     = 10   -- standard reference size (debug-logging-§2)

local function fontPath()
    return (KCM.MediaFont and KCM.MediaFont(FONT_NAME)) or FONT_FALLBACK
end

local lib = LibStub and LibStub("LibKa0s-DebugLog-1.0", true)

if not lib then
    -- No console, but the addon still has to answer `/cm debug`, still has to
    -- arm logging, and the options panel still calls in on every refresh. The
    -- cause clause is core/CoreSetup.lua's (one absence, said the same way
    -- everywhere); this seam appends only what is unavailable HERE.
    local announced = false
    local function notice()
        if announced then return end
        announced = true
        if KCM.Say then
            KCM.Say(KCM.LIBKA0S_MISSING ..
                ", so the on-screen debug console is unavailable; diagnostics go to chat.")
        end
    end

    function DL.IsEnabled() return KCM.State and KCM.State.debug == true end

    function DL.SetEnabled(on)
        on = on and true or false
        if KCM.State then KCM.State.debug = on end
        if KCM.Say then
            KCM.Say("debug logging " .. (on and "|cff40ff40ON|r" or "|cffff4040OFF|r"))
        end
        if on then notice() end
        if KCM.Options and KCM.Options.Refresh then KCM.Options.Refresh() end
        return on
    end

    function DL.Toggle() return DL.SetEnabled(not DL.IsEnabled()) end

    -- Show and Toggle_Window are the two entry points a user reaches for on
    -- purpose, so they are the two that explain themselves. Hide and
    -- IsWindowShown stay SILENT: settings/General.lua's Defaults action calls
    -- Hide (the `KCM.DebugLog.Hide` guard in its `defaultsOnClick`) and the global reset's session sweep
    -- (`core/ConsumableMaster.lua`'s restoreSessionRows) writes the row's default
    -- through the same door, while IsWindowShown is a bare status query the
    -- [Debug console] row reads on every refresh -- so a notice on either would
    -- announce a window the user never asked to see, repeatedly. The row itself
    -- does not route through this seam: it is a schema row now
    -- (`state.debugConsole`, composed by MasterControls) resolved by
    -- the row's own get/set (settings/General.lua), which reaches for KCM.DebugLog
    -- at call time and answers false when this degraded path is the one loaded.
    function DL.Show() notice() end
    function DL.Toggle_Window() notice() end
    function DL.Hide() end
    function DL.IsWindowShown() return false end

    -- The diagnostics report (debug-logging-§14) has nowhere to go. It must NOT
    -- take core/Debug.lua's chat fallback the way a debug line does: a report is
    -- hundreds of lines, and the chat frame would be flooded with them. So it says
    -- the collection's one library-absent line, writes nothing and returns 0, the
    -- line count the live instance's RunDiagnostics answers.
    function DL.RunDiagnostics()
        if KCM.Say then
            local L = KCM.L or {}
            local line = L["%s is unavailable: the LibKa0s library did not load."]
                or "%s is unavailable: the LibKa0s library did not load."
            KCM.Say(line:format("/cm diagnostics"))
        end
        return 0
    end

    -- A report (DL.Report on the live arm below) has no console to go to either,
    -- but unlike the diagnostics report it is a few dozen lines the player asked
    -- for by name, and chat is where it was printed before the 2026-11-08 ruling.
    -- So it falls back to chat as it always did, with no pointer line: there is
    -- no console to point at. Answers the line count, as the live arm does. This
    -- is the library-absent arm LibKa0s's own DebugLog docs prescribe (23.11.1.5,
    -- "What a host owes at its re-vendor").
    function DL.Report(_, _, fn)
        local n = 0
        fn(function(line)
            n = n + 1
            if KCM.Say then KCM.Say(line) end
        end)
        return n
    end

    -- The table serializer is the library's (D:Serialize, LibKa0s#79), so with
    -- no library a value is one line: its text, or `<table>` for a table, at the
    -- caller's indent so it reads where the live arm's first line would. The
    -- same one-line answer the library's documented stub gives.
    function DL.Serialize(value, opts)
        local s = KCM.SafeToString or tostring
        local indent = type(opts) == "table" and type(opts.indent) == "string" and opts.indent or "  "
        return { indent .. s(type(value) == "table" and "<table>" or value) }, false
    end

    -- Deliberately publishes NO instance and NO AddLine. core/Debug.lua's
    -- emitter probes `DL and DL.instance` (`core/Debug.lua:39-40`) to decide
    -- whether a console exists, and falls back to the chat frame when it does
    -- not — withholding the instance is exactly what re-arms that fallback.
    -- AddLine is withheld for the matching reason: its one production caller is
    -- the descriptor's `log` sink in core/PerfSetup.lua, inside a table that
    -- file only ever builds when the LibKa0s Perf major loaded (`core/PerfSetup.lua:53` returns
    -- otherwise), so a no-op here would swallow diagnostics rather than degrade
    -- anything. Same for Clear / ShowCopy / RefreshHeader / UpdateScrollBar /
    -- UpdateStatus / the formatters: no consumer outside this file, so there is
    -- nothing to degrade.
    return
end

-- The [Init] line's two state clauses (debug-logging-§8's diagnosis list), each
-- absent in the normal case. Logging starts off every session, so a stand-down
-- that happened before it was switched on has no edge line in the log: the
-- summary names it. The dependency check is the once-at-enable line: an
-- optional library the addon degrades without, named only when it is missing.
local OPTIONAL_LIBS = {
    "LibKa0s-Lifecycle-1.0", "LibKa0s-Perf-1.0", "LibKa0s-Launcher-1.0", "LibKa0s-Slash-1.0",
    "LibKa0s-Schema-1.0", "LibKa0s-Options-1.0", "LibKa0s-Widgets-1.0", "LibKa0s-Compat-1.0",
    "LibKa0s-Bus-1.0", "AceGUI-3.0", "AceDBOptions-3.0", "AceConfigDialog-3.0",
    "LibSharedMedia-3.0", "LibDataBroker-1.1", "LibDBIcon-1.0",
}

local function standDownClause()
    if not (KCM.IsStoodDown and KCM.IsStoodDown()) then return "" end
    local holds = KCM.Lifecycle and KCM.Lifecycle:Holds() or {}
    return ", stood down (holds: " .. table.concat(holds, ", ") .. ")"
end

local function missingClause()
    local missing = {}
    for _, major in ipairs(OPTIONAL_LIBS) do
        if not (LibStub and LibStub(major, true)) then missing[#missing + 1] = major end
    end
    if #missing == 0 then return "" end
    return ", missing libraries: " .. table.concat(missing, ", ")
end

local D = lib:New({
    -- Seeds the frame globals: <name>DebugWindow. Exactly reproduces the old
    -- WIN_NAME, which is what /framestack and any user layout addon knows —
    -- the vararg IS "ConsumableMaster", and taking it from the vararg is what
    -- keeps a folder rename from silently desyncing the frame names.
    name  = addonName,

    -- NOT a duplicate of `name`, and deliberately beside it: `name` seeds frame
    -- globals, `addonName` is the addon FOLDER the library builds its texture
    -- paths from. Same string here, different questions everywhere, and a
    -- library that is vendored cannot work the second one out for itself. With
    -- it the console's title bar draws the shared copy, clear and close marks on
    -- both windows; without it the library falls back to word buttons and a
    -- multiplication sign, which is exactly what a degraded install should get.
    addonName = addonName,

    -- The library appends its own " — Debug", composing today's literal title.
    title = "Consumable Master",

    -- The change gate counts the identical calls it holds back, and the line
    -- that finally writes ends "(after N unchanged passes)" (LibKa0s v1.129.0,
    -- DebugLogGates minor 2, CM-17). The [Scan] and no-write [Calc] pass
    -- summaries and the oversize line lean on it; it replaced the host's own
    -- counted gate (KCM.DebugQuiet), which the library re-arms on Clear and on
    -- turning logging on.
    unchangedSuffix = true,

    -- A long report writes its header in the verb's frame and the rest a step a frame (DebugLog
    -- minor 26, performance-§13; the 2026-12-19 perf run): `/cm diagnostics` is ~260 lines and
    -- `/cm dump categories` ~190, past REPORT_SYNC_LINES. The stand-down cancels a fill in flight
    -- (core/LifecycleSetup.lua).
    stepReports = true,

    -- Resolved EAGERLY and as a string, never lazily: lib:New type-checks the
    -- field and raises at construction, which would abort this whole file's
    -- load rather than just the window. Safe here — LibSharedMedia is vendored
    -- far above us in the TOC and the Register call is directly overhead.
    font     = fontPath(),
    fontSize = FONT_SIZE,

    -- The library stores no flag; these two closures ARE the single truth, and
    -- they read and write exactly what core/Debug.lua's gate reads, so the sink
    -- and the console can never disagree.
    isEnabled  = function() return KCM.State and KCM.State.debug == true end,
    setEnabled = function(on)
        if KCM.State then KCM.State.debug = on end
        -- A fresh logging window starts from the current state: the console's
        -- gates (KCM.DebugOnce / KCM.DebugChanged, and the held-pass count) the
        -- library re-arms itself on this same edge.
        -- The one thing the library's own SetEnabled has no hook for. Resolved
        -- at call time: settings/Panel.lua creates KCM.Options long after this
        -- file loads.
        if KCM.Options and KCM.Options.Refresh then KCM.Options.Refresh() end
    end,

    -- A thunk, not `KCM.Say` bare. The library snapshots the printer once at
    -- :New, so a captured value would freeze the load-time function object and
    -- every later swap of KCM.Say — including the suite's — would go unseen.
    -- core/CoreSetup.lua's `sink` carries the identical note.
    print = function(line) KCM.Say(line) end,

    -- The CONTENT of the session summary; the library owns when it is emitted
    -- (on enable, after the bracket line — the flag is session-only and off at
    -- login, so a load-time summary would always be gated off). Returns nil
    -- rather than a '?'-filled line when there is no DB yet: the library emits
    -- whatever it is handed, so a partial line would appear where none does now.
    initSummary = function()
        if not (KCM.db and KCM.db.global) then return nil end
        local s = KCM.SafeToString or tostring
        local profileKey = KCM.db.GetCurrentProfile and KCM.db:GetCurrentProfile() or "?"
        local line = ("%s v%s, schema v%s, profile '%s'"):format(
            "Consumable Master", s(KCM.VERSION), s(KCM.db.global.schemaVersion), s(profileKey))
        -- The event names the client refused (events-frames-taint-§1), named
        -- only when there are any: on a live client the clause is absent.
        local rejected = KCM.RejectedEvents
        if type(rejected) == "table" and #rejected > 0 then
            line = line .. ", rejected events: " .. table.concat(rejected, ", ")
        end
        return line .. standDownClause() .. missingClause()
    end,

    -- The diagnostics report (debug-logging-§14). `brandName` is the plain-text
    -- `Ka0s <Name>` both report markers carry -- the same string settings/Slash.lua
    -- hands LibKa0s-Slash-1.0 -- and NOT `title` above, which is the console's bare
    -- window caption. `diagnostics` asks for the sections at RUN time, because
    -- core/Diagnostics.lua loads after this file; an install where it failed to load
    -- still writes the library's markers and identity header around no sections.
    brandName   = "Ka0s Consumable Master",
    diagnostics = function()
        return KCM.Diagnostics and KCM.Diagnostics.Sections and KCM.Diagnostics.Sections() or {}
    end,

    -- Fires on both OnShow and OnHide. Mandatory, not decorative: Escape and the
    -- × both hide the window WITHOUT going through the options checkbox's own
    -- set(), so without this the panel's [Debug console] row stays checked over
    -- a closed console.
    onVisibilityChanged = function()
        if KCM.Options and KCM.Options.Refresh then KCM.Options.Refresh() end
    end,

    -- No onClear: a Clear re-arms the console's change gates and their held
    -- count in the library (DebugLogGates minor 2), so nothing of the host's
    -- remembers a line nobody can see any more (CM-17).

    -- Composes the library's console-checkbox tooltip. Inert today —
    -- settings/General.lua still renders its own checkbox — but passed so the
    -- descriptor is already right if that is adopted, and because omitting it
    -- silently selects the no-slash wording.
    slash = "/cm",

    -- `skin` is deliberately NOT passed: Core.SKIN IS the shared Ka0s window edge
    -- that every Ka0s window wears (standalone-windows), so taking the
    -- library's is the whole point — a table of our own would draw a console that
    -- matched this addon and no other, and a plain backdrop table would also drop
    -- the bg / border / innerBorder / title arrays ApplySkin guards for. (The
    -- divider under the title is gone: ApplySkin hides any `frame.divider` since
    -- LibKa0s R4-SEP, Ka0sAddonsCommonTasks docs/2026-11-03-SMOKE_ROUND4.)
    -- Nor `L` (the library's English already matches ours) nor `safeToString` (it
    -- defaults to Core's, which is the same function object KCM.SafeToString is
    -- bound to).
})

-- The public surface, unchanged in name, arity and return value. Plain
-- functions, not methods: core/Debug.lua (IsEnabled), core/PerfSetup.lua
-- (AddLine, Show) and settings/General.lua (SetEnabled, Hide) all dot-call,
-- and three suites reach KCM.DebugLog.AddLine as their interception seam.
function DL.AddLine(tag, msg)  D:Add(tag, msg) end
function DL.IsEnabled()        return D:IsEnabled() end
function DL.Show()             D:Show() end
function DL.Hide()             D:Hide() end
function DL.Clear()            D:Clear() end
-- ShowCopy, RefreshHeader, UpdateScrollBar and UpdateStatus are test seams:
-- no shipped file calls them (tests/test_debuglog.lua, tests/test_surface_parity.lua).
function DL.ShowCopy()         D:ShowCopy() end
function DL.RefreshHeader()    D:RefreshHeader() end
function DL.UpdateScrollBar()  D:UpdateScrollBar() end
function DL.UpdateStatus()     D:UpdateStatus() end
function DL.RunDiagnostics(spec) return D:RunDiagnostics(spec) end

-- A REPORT: a multi-line read-out the player asks for to inspect or share
-- (`/cm dump <target>`, `/cm priority <cat> list`, `/cm aio <key> list`). The
-- owner's ruling of 2026-11-08: a report goes to this console, not chat, and
-- chat gets one line pointing at it (docs/debug.md, "Reports").
--
-- The library's D:Report (DebugLog minor 23, LibKa0s#79), which this file's own
-- body was the reference for: `fn(out)` writes the body through `out`, one call
-- per line, collected first, so a verb that only refuses says its refusal to
-- chat through KCM.Say, writes nothing through `out`, and no report or pointer
-- is written. Otherwise a `/cm <title>` header (the descriptor's `slash`) and
-- the body, ungated, the console revealed if hidden, and one chat pointer
-- through the descriptor's `print`. A body that raises keeps what it wrote and
-- costs one `<title> failed: <err>` line. Answers the line count, header
-- included, or 0.
--
-- `tag` is the console tag (debug-logging-§3): `Dump`, `Priority`, `AIO`.
-- `title` is the command without the slash, e.g. "dump bags".
function DL.Report(tag, title, fn) return D:Report(tag, title, fn) end

-- The table serializer the dumps render a table with: the library's
-- D:Serialize (LibKa0s#79), ported from this addon's own. `lines, truncated`.
function DL.Serialize(value, opts) return D:Serialize(value, opts) end

-- Window, not flag. The library spells this one `Toggle`; ours has always meant
-- the other thing (below), and a name-for-name alias would invert `/cm debug`.
function DL.Toggle_Window()    D:Toggle() end
function DL.IsWindowShown()    return D:IsShown() end

-- The library's SetEnabled returns nothing; ours has always answered the new
-- flag, and the slash layer and the suite both read it.
function DL.SetEnabled(on)
    D:SetEnabled(on)
    return not not on
end

-- Flag, not window. Deliberately NOT bound to the library's `Toggle`.
function DL.Toggle() return DL.SetEnabled(not DL.IsEnabled()) end

DL.FormatPlain, DL.FormatColored = lib.FormatPlain, lib.FormatColored

-- The instance itself, so the suite can assert IDENTITY against the library
-- rather than lookalike behavior, and so D:FindLine / D:BufferSize / D:CopyText
-- are reachable without monkeypatching the forwarders they bypass.
DL.instance = D
