-- tests/perf.lua — the offline performance runner (performance-§9).
--
--   lua tests/perf.lua [--out <path>] [--label <text>]
--
-- DELIBERATELY OUTSIDE THE GREEN GATE. `lua tests/run.lua` does not invoke this, and nothing about
-- a commit depends on it. Wall-clock numbers on a developer machine are not stable enough to fail
-- a build on, and a perf suite that fails spuriously gets disabled within a week. The
-- automated-tests runner records it and lets it gate the TAG, never the run.
--
-- What it DOES assert is the deterministic half — bytes allocated per pass, and the zero-overhead
-- property of the instrumentation itself. Those are machine-independent, so a real regression
-- (someone puts an allocation in the cooldown repaint, or un-gates a Perf bracket) fails here
-- loudly while a busy CPU never does. Exit code is non-zero on an assertion failure.
--
-- Section 5 adds the frame-budget checks (performance-§13): wall clock against the owner's budgets
-- times the kit's machine factor, and deterministic counts against BUDGET_CEIL. A breach there
-- also exits non-zero.
--
-- Timings are printed for orientation only. Read them as ratios between scenarios in one run,
-- never as absolute numbers to compare across machines.
--
-- WHAT IS WORTH MEASURING HERE, and what is not. core/PerfSetup.lua says it at length: this
-- addon's expensive paths are deliberately OUT of combat — the flyout rebuild is skipped in
-- combat, MB.Update defers wholesale, and macro writes wait for regen. The one path that runs at
-- near-frame frequency mid-fight is the cooldown repaint, which walks every bar button plus every
-- shown flyout row. That is why it is scenario 2 and why the zero-overhead pair is measured over
-- it rather than over the recompute.
--
-- Output is the shared record schema, encoded by the SAME KCM.Perf.EncodeJSON the in-game probe
-- uses, so an offline record and an in-game record are guaranteed to be the same shape.

local realprint = print   -- mock.install replaces _G.print with the chat capture

local Loader   = dofile("tests/_kit/loader.lua")
local mockBase = dofile("tests/_kit/mock_base.lua")
local mock     = dofile("tests/wow_mock.lua")(mockBase)

-- Each dofile of the kit loader returns a FRESH table, so this runner sets its own addonName
-- rather than inheriting one from tests/run.lua. Addon chunks are called as
-- ("ConsumableMaster", NS) to match the client's `local addonName, NS = ...` header.
Loader.addonName = "ConsumableMaster"

-- ── arguments ───────────────────────────────────────────────────────────────────────────────

local opts = { out = nil, label = "offline" }
do
    local i = 1
    while arg and arg[i] do
        local a = arg[i]
        if a == "--out" then opts.out = arg[i + 1]; i = i + 2
        elseif a == "--label" then opts.label = arg[i + 1] or opts.label; i = i + 2
        else
            io.stderr:write("unknown argument: " .. tostring(a) .. "\n")
            io.stderr:write("usage: lua tests/perf.lua [--out <path>] [--label <text>]\n")
            os.exit(2)
        end
    end
end

-- ── environment ─────────────────────────────────────────────────────────────────────────────

local NS = {}
mock.install(NS)
_G.KCM = nil

-- Both lists are DERIVED, never typed here. The library half comes from
-- libs/LibKa0s/LibKa0s.xml — the file the TOC actually reaches — and getting it wrong is silent:
-- a module whose dependency is absent returns BEFORE LibStub:NewLibrary, so the major never
-- registers, core/PerfSetup.lua returns early, KCM.Perf is nil, and the zero-overhead scenario
-- below would happily measure two identical arms with no probe in either.
Loader.loadAll(Loader.xmlFiles("libs/LibKa0s/LibKa0s.xml"), NS, {})
Loader.loadAll(Loader.tocFiles("ConsumableMaster.toc"), NS, {})

local KCM = NS
pcall(function() KCM:OnInitialize() end)

if not (KCM.db and KCM.Perf and KCM.Perf.Note) then
    io.stderr:write("perf: the addon did not load with a live db and a live KCM.Perf — "
        .. "run this from the repo root\n")
    os.exit(2)
end

-- ── frame budgets: the harness (performance-§13, LibKa0s#149) ───────────────────────────────
--
-- The budget checks go through the kit's tests/_kit/perf_budget.lua, which prints one `budget:`
-- line each (the shape run-automated-tests.sh records) and judges two ways: wall clock against the
-- owner's budgets (first open 50 ms, a transition or repaint 16 ms, any other frame 16 ms) times the
-- kit's machine factor, and the DETERMINISTIC figures strictly against the ceilings in BUDGET_CEIL
-- below. It is built here, before the bar's first build, so that build is one of them; the rest
-- of the checks are section 5.
--
-- The counters every check samples:
--   api      client API calls: every global function whose name starts upper-case, and every
--            function member of a C_* table, wrapped by PB.countCalls (frame methods are not
--            counted, as performance-§9 has it). A file that captured a global in a load-time local
--            is not counted; the count is a regression line, not a census.
--   frames   CreateFrame calls (counted before the API wrap, so the API count includes them too).
--   widgets  AceGUI widgets acquired, counted by the Create wrapper below (the mock log is popped).
--   rows     Macros priority rows built: KCMItemRow acquisitions, one a candidate row.
-- None allocates per call. (Retail's recompute reads 145041.3 bytes/iter with them, 11 less than
-- before: the first-build check's full collection leaves a different heap, not a cheaper pass.)
local PB     = dofile("tests/_kit/perf_budget.lua")
local AceGUI = LibStub("AceGUI-3.0")
local framesMade, itemRows, widgetsMade = 0, 0, 0
do
    local realCreateFrame = _G.CreateFrame
    _G.CreateFrame = function(...) framesMade = framesMade + 1; return realCreateFrame(...) end
    -- The widgets counter is ours, and the mock's creation log (`__created`) is popped again after
    -- every Create. Left to grow, that log doubled its array inside whichever check crossed the next
    -- power of two, and that check's byte ceiling had to absorb a 128-512 KB rehash that was not the
    -- page's (FU-CM-REV). Nothing in this script reads the log.
    local realCreate = AceGUI.Create
    AceGUI.Create = function(self, wtype, ...)
        if wtype == "KCMItemRow" then itemRows = itemRows + 1 end
        local w = realCreate(self, wtype, ...)
        local log = self.__created
        if log[#log] == w then log[#log] = nil end
        widgetsMade = widgetsMade + 1
        return w
    end
end
local apiCalls
do
    local client, names = {}, {}
    for k in pairs(_G) do names[#names + 1] = k end
    for _, k in ipairs(names) do
        local v = rawget(_G, k)
        if type(k) == "string" and k:match("^[A-Z]") and k ~= "LibStub"
            and (type(v) == "function" or (type(v) == "table" and k:sub(1, 2) == "C_")) then
            client[k] = v
        end
    end
    apiCalls = PB.countCalls(client)   -- wraps C_* members in place, swaps the functions in client
    for k, v in pairs(client) do
        if type(v) == "function" then _G[k] = v end
    end
end
local B = PB.new{ print = realprint, counters = {
    api     = apiCalls.count,
    frames  = function() return framesMade end,
    widgets = function() return widgetsMade end,
    rows    = function() return itemRows end,
} }
local BUDGET_CLIENT = KCM.SEED_CLIENT or "retail"

-- THE CEILINGS, one row per check and kit profile (the tab lists, seeds and rows differ by client):
-- the figures measured when the scenarios were added (PL-R-ConsumableMaster, 2026-12-20, three
-- runs per profile, identical) plus about 2%, rounded up; a zero stays zero. Every figure is
-- deterministic under the mock. A count that has to grow (a new control on a tab) moves its row in
-- the same commit, and the commit says why. Lower them freely.
--
-- Re-pinned 2026-12-20 for fix-list items 3-7 (in-place repaint, steps): every macros* row, plus
-- statPriorityFirstOpen (the drag handles the Macros tabs used to leave in the library's handle pool
-- are fewer now, so the Stat Priority page makes its own: frames +2 Retail, +9 Forever) and
-- macroBarPageTabText. A bytes figure near 256, 512 or 640 KB above its neighbors (Retail's
-- macroBarPageTabText) was not the page: it was the kit mock's AceGUI creation log (`__created`, one
-- entry a widget, never trimmed) doubling its array inside that check. FU-CM-REV retired that: the
-- Create wrapper above pops the log, so no check carries the doubling any more.
--
-- Re-pinned 2026-12-22 for LibKa0s#161 (IR-R-ConsumableMaster): the Stat Priority list is the
-- library's ReorderPool, which builds each row's frame, handle and box once on the first open
-- (statPriorityFirstOpen frames +4 Retail, +12 Forever, bytes +2.5%) and binds the same rows on every
-- repaint (statPrioritySpecSwitch bytes -16% Retail, -36% Forever, widgets 16 -> 13 and 27 -> 11).
-- And for LibKa0s#154: `/cm diagnostics` is stepped now (DebugLogDiagnostics minor 19 honors the
-- console's stepReports), so reportDiagnostics writes 4 lines in the verb's frame, not 279 / 292,
-- and gains a reportDiagnosticsStep row (50 lines a step).
--
-- Re-pinned 2026-12-22 for FU-CM-LISTS: every Macros list is the library's ReorderPool too, one a
-- single tab and one a composite or Retail Poison section, kept by name across renders. A tab's
-- first visit builds each row's frame, handle and box on top of the widgets it drew before (frames
-- +4 to +26 a transition, +4 to +10 a step; api up by the row frames' own calls), while it makes
-- one AceGUI widget fewer a row (the stepped group and the per-row slot are gone: widgets -1 to
-- -10). A tab the page has built already makes no row (macrosTabFOOD, macrosTabDRINK,
-- macrosTabMPAIO, macrosRepaint: rows 9 -> 0, widgets 79 -> 30, bytes about -50%). The Buttons
-- tab's two lists are one pool with a rule row.
--
-- Re-pinned 2026-12-22 for FU-CM-REV: the Create wrapper pops the mock's `__created` log and counts
-- widgets itself, so the log no longer doubles its array inside one check. The three rows that had
-- absorbed a doubling come back to the page's own figure plus about 2%: Forever
-- generalTabMastercontrols 231300 -> 63500 and macroBarPageTabBarappearance 259100 -> 97300 (now
-- both profiles' figure), Retail macroBarPageTabText 655200 -> 127000. With the log gone a few
-- rows' heaps settle differently: macrosTabHPPOT rose about 4 KB on both profiles (213409 Retail,
-- 259258 Forever, under ceilings of 213500 and 260300) and was re-pinned (217700, 264500); Forever
-- macrosTabDRINK fell 132365 -> 116176 and was lowered (135100 -> 118500). Five runs a profile;
-- bytes vary by up to about 1 KB between runs, so each pin is over the highest.
--
-- LibKa0s v1.148.0 (2026-12-28, RV-CM): each composed row's tooltip works out its default at the
-- hover, about 160 bytes a row a page draws, which moved the tabs of composed rows by 1.3 to 2.6 KB
-- (generalFirstOpen, generalTabMastercontrols, macroBarPageTabBarappearance,
-- macroBarPageTabButtonappearance and, on Forever, macroBarPageTabText); a run without the new row reads
-- them the same. generalTabWindow draws its fourth row, Tool window scale (32734 -> 36670). The figures
-- plus 2%. No widget, frame or API ceiling moved.
--
-- Re-pinned 2026-12-31 for the 2026-12-30 seed validation (docs/seed-research/2026-12-30-*): the seeds
-- grew, so each list ranks, draws and reports more rows. Retail STAT_FOOD +5, VANTUS +3 (one row to
-- four) and WPN_ENCH +1 ids move macrosTabSTATFOOD, macrosTabVANTUS, macrosStepWPNENCH, the bar's
-- build, update and refresh, reportDumpPick, reportPriorityList and reportDiagnostics; Forever's FLASK +1 moves
-- macrosTabFLASK. Three identical runs a profile; every row was under its ceiling before the seeds
-- moved. The figures plus 2%. No time budget moved.
--
-- Re-pinned 2026-12-31 for the 2026-12-30 settings review (docs/settings/2026-12-30/04_PLAN.md).
-- D-1 gives Button appearance four rows and a heading for the stack count: 126.6 -> 157.9 KB and
-- 44 -> 55 widgets, and `/cm list` (reportList) prints four more lines, on both profiles. D-2 adds one
-- more row there (165.4 KB, 58 widgets) and one event pair, which `/cm dump events` (reportDumpEvents)
-- prints. D-8 and D-9 gray Text's and Flyout's rows with their switch, a check a drawn row
-- (126.1 -> 128.5 KB and 146.1 -> 149.5 KB). The figures plus 2%. The bar's own build, update and refresh did not move. No time budget moved.
--
-- Re-pinned 2026-12-31 for the 2026-12-30 debug coverage list (docs/debug-coverage/2026-12-30/, DC-9 and
-- DC-10): `/cm diagnostics` (reportDiagnostics) now asks ownership of a category's whole priority, says why
-- an owned item is skipped, and names what each combined macro would pick. Retail 360200 -> 374300 bytes
-- and 411 -> 539 calls (366943 and 528 measured), Forever 454700 -> 480700 and 1032 -> 1329 (471224 and
-- 1302). The figures plus 2%. No other row and no time budget moved.
local BUDGET_CEIL = {
    retail = {
        macroBarFirstBuild              = { bytes = 381200, api = 1018, rows = 0, frames = 8, widgets = 0 },
        macrosFirstOpen                 = { bytes = 362600, api = 113, rows = 9, frames = 46, widgets = 73 },
        macrosTabFOOD                   = { bytes = 132500, api = 66, rows = 0, frames = 0, widgets = 30 },
        macrosStepFOOD                  = { bytes = 23200, api = 9, rows = 2, frames = 4, widgets = 6 },
        macrosTabDRINK                  = { bytes = 116600, api = 42, rows = 0, frames = 0, widgets = 30 },
        macrosTabHPPOT                  = { bytes = 217700, api = 60, rows = 5, frames = 14, widgets = 50 },
        macrosTabMPPOT                  = { bytes = 188800, api = 45, rows = 4, frames = 11, widgets = 45 },
        macrosTabHS                     = { bytes = 164500, api = 25, rows = 3, frames = 8, widgets = 40 },
        macrosTabHPAIO                  = { bytes = 169100, api = 61, rows = 4, frames = 12, widgets = 39 },
        macrosTabMPAIO                  = { bytes = 99900, api = 29, rows = 0, frames = 0, widgets = 27 },
        macrosTabFLASK                  = { bytes = 235000, api = 65, rows = 6, frames = 17, widgets = 57 },
        macrosTabCMBTPOT                = { bytes = 260600, api = 73, rows = 7, frames = 20, widgets = 62 },
        macrosTabSTATFOOD               = { bytes = 328300, api = 233, rows = 9, frames = 26, widgets = 72 },
        macrosStepSTATFOOD              = { bytes = 71800, api = 21, rows = 4, frames = 10, widgets = 16 },
        macrosTabWPNENCH                = { bytes = 307500, api = 85, rows = 9, frames = 26, widgets = 73 },
        macrosStepWPNENCH               = { bytes = 45800, api = 17, rows = 3, frames = 7, widgets = 11 },
        macrosTabPOISON                 = { bytes = 228500, api = 32, rows = 8, frames = 24, widgets = 56 },
        macrosTabAUGRUNE                = { bytes = 308400, api = 113, rows = 9, frames = 26, widgets = 71 },
        macrosStepAUGRUNE               = { bytes = 68300, api = 21, rows = 4, frames = 10, widgets = 16 },
        macrosTabVANTUS                 = { bytes = 207000, api = 47, rows = 5, frames = 14, widgets = 50 },
        macrosTabBLOODLUST              = { bytes = 270500, api = 46, rows = 8, frames = 23, widgets = 66 },
        macrosTabBATTLEREZ              = { bytes = 234500, api = 34, rows = 6, frames = 17, widgets = 58 },
        macrosRepaint                   = { bytes = 124600, api = 69, rows = 0, frames = 0, widgets = 30 },
        macrosScalars                   = { bytes = 0, api = 0, rows = 0, frames = 0, widgets = 0 },
        macrosRepaintPipeline           = { bytes = 22900, api = 73, rows = 0, frames = 0, widgets = 0 },
        statPriorityFirstOpen           = { bytes = 94800, api = 53, rows = 0, frames = 20, widgets = 15 },
        statPrioritySpecSwitch          = { bytes = 46800, api = 30, rows = 0, frames = 2, widgets = 13 },
        generalFirstOpen                = { bytes = 84900, api = 8, rows = 0, frames = 6, widgets = 22 },
        generalTabMastercontrols        = { bytes = 65900, api = 2, rows = 0, frames = 0, widgets = 20 },
        generalTabWindow                = { bytes = 37500, api = 2, rows = 0, frames = 0, widgets = 8 },
        generalTabMaintenance           = { bytes = 24800, api = 2, rows = 0, frames = 0, widgets = 6 },
        generalTabSkin                  = { bytes = 152900, api = 2, rows = 0, frames = 0, widgets = 49 },
        macroBarPageFirstOpen           = { bytes = 83900, api = 11, rows = 0, frames = 9, widgets = 20 },
        macroBarPageTabGeneral          = { bytes = 56900, api = 2, rows = 0, frames = 0, widgets = 18 },
        macroBarPageTabLayout           = { bytes = 70100, api = 2, rows = 0, frames = 0, widgets = 23 },
        macroBarPageTabBarappearance    = { bytes = 100300, api = 16, rows = 0, frames = 0, widgets = 32 },
        macroBarPageTabButtonappearance = { bytes = 170000, api = 6, rows = 0, frames = 0, widgets = 59 },
        macroBarPageTabText             = { bytes = 131100, api = 6, rows = 0, frames = 0, widgets = 41 },
        macroBarPageTabFlyout           = { bytes = 152600, api = 2, rows = 0, frames = 0, widgets = 54 },
        macroBarPageTabButtons          = { bytes = 219300, api = 67, rows = 0, frames = 66, widgets = 22 },
        macroBarUpdate                  = { bytes = 98500, api = 971, rows = 0, frames = 0, widgets = 0 },
        macroBarRefresh                 = { bytes = 87400, api = 551, rows = 0, frames = 0, widgets = 0 },
        macroBarUnlock                  = { bytes = 1100, api = 6, rows = 0, frames = 0, widgets = 0 },
        reportDumpCategories            = { bytes = 165200, api = 59, rows = 0, frames = 18, widgets = 0, lines = 2, chat = 2 },
        reportDumpCategoriesStep        = { bytes = 18700, api = 2, rows = 0, frames = 0, widgets = 0, lines = 51, chat = 0 },
        reportDumpStatPriority          = { bytes = 10700, api = 4, rows = 0, frames = 0, widgets = 0, lines = 10, chat = 2 },
        reportDumpBags                  = { bytes = 3900, api = 7, rows = 0, frames = 0, widgets = 0, lines = 3, chat = 2 },
        reportDumpPick                  = { bytes = 70000, api = 379, rows = 0, frames = 0, widgets = 0, lines = 41, chat = 2 },
        reportDumpEvents                = { bytes = 17100, api = 2, rows = 0, frames = 0, widgets = 0, lines = 18, chat = 2 },
        reportPriorityList              = { bytes = 60500, api = 289, rows = 0, frames = 0, widgets = 0, lines = 38, chat = 2 },
        reportAIOList                   = { bytes = 5600, api = 0, rows = 0, frames = 0, widgets = 0, lines = 8, chat = 2 },
        reportList                      = { bytes = 75300, api = 0, rows = 0, frames = 0, widgets = 0, lines = 0, chat = 118 },
        reportDiagnostics               = { bytes = 374300, api = 539, rows = 0, frames = 0, widgets = 0, lines = 5, chat = 3 },
        reportDiagnosticsStep           = { bytes = 21300, api = 2, rows = 0, frames = 0, widgets = 0, lines = 51, chat = 0 },
    },
    forever = {
        macroBarFirstBuild              = { bytes = 481900, api = 1330, rows = 0, frames = 8, widgets = 0 },
        macrosFirstOpen                 = { bytes = 312100, api = 91, rows = 7, frames = 40, widgets = 63 },
        macrosTabFOOD                   = { bytes = 125500, api = 50, rows = 0, frames = 0, widgets = 30 },
        macrosTabDRINK                  = { bytes = 118500, api = 50, rows = 0, frames = 0, widgets = 30 },
        macrosTabHPPOT                  = { bytes = 264500, api = 88, rows = 7, frames = 20, widgets = 61 },
        macrosTabMPPOT                  = { bytes = 258400, api = 88, rows = 7, frames = 20, widgets = 61 },
        macrosTabHS                     = { bytes = 308800, api = 128, rows = 9, frames = 26, widgets = 71 },
        macrosStepHS                    = { bytes = 66800, api = 21, rows = 4, frames = 10, widgets = 16 },
        macrosTabBANDAGE                = { bytes = 231600, api = 59, rows = 6, frames = 17, widgets = 56 },
        macrosTabHPAIO                  = { bytes = 169700, api = 101, rows = 4, frames = 12, widgets = 39 },
        macrosTabMPAIO                  = { bytes = 101700, api = 44, rows = 0, frames = 0, widgets = 27 },
        macrosTabFLASK                  = { bytes = 241600, api = 81, rows = 6, frames = 17, widgets = 57 },
        macrosTabELIXIR                 = { bytes = 357500, api = 493, rows = 9, frames = 26, widgets = 72 },
        macrosStepELIXIR                = { bytes = 71800, api = 21, rows = 4, frames = 10, widgets = 16 },
        macrosTabCMBTPOT                = { bytes = 325300, api = 227, rows = 9, frames = 26, widgets = 72 },
        macrosStepCMBTPOT               = { bytes = 67900, api = 21, rows = 4, frames = 10, widgets = 16 },
        macrosTabPROTPOT                = { bytes = 303800, api = 102, rows = 9, frames = 26, widgets = 71 },
        macrosStepPROTPOT               = { bytes = 45200, api = 15, rows = 3, frames = 7, widgets = 11 },
        macrosTabSTATFOOD               = { bytes = 351100, api = 429, rows = 9, frames = 26, widgets = 72 },
        macrosStepSTATFOOD              = { bytes = 77700, api = 21, rows = 4, frames = 10, widgets = 16 },
        macrosTabSCROLL                 = { bytes = 330500, api = 282, rows = 9, frames = 26, widgets = 72 },
        macrosStepSCROLL                = { bytes = 67800, api = 21, rows = 4, frames = 10, widgets = 16 },
        macrosTabWPNENCH                = { bytes = 310300, api = 118, rows = 9, frames = 26, widgets = 73 },
        macrosStepWPNENCH               = { bytes = 66600, api = 24, rows = 4, frames = 10, widgets = 16 },
        macrosTabPOISON                 = { bytes = 324500, api = 105, rows = 9, frames = 26, widgets = 77 },
        macrosStepPOISON                = { bytes = 68500, api = 24, rows = 4, frames = 10, widgets = 16 },
        macrosRepaint                   = { bytes = 118300, api = 50, rows = 0, frames = 0, widgets = 30 },
        macrosScalars                   = { bytes = 0, api = 0, rows = 0, frames = 0, widgets = 0 },
        macrosRepaintPipeline           = { bytes = 16600, api = 55, rows = 0, frames = 0, widgets = 0 },
        statPriorityFirstOpen           = { bytes = 242300, api = 113, rows = 0, frames = 73, widgets = 13 },
        statPrioritySpecSwitch          = { bytes = 75300, api = 4, rows = 0, frames = 2, widgets = 11 },
        generalFirstOpen                = { bytes = 84900, api = 8, rows = 0, frames = 6, widgets = 22 },
        generalTabMastercontrols        = { bytes = 65900, api = 2, rows = 0, frames = 0, widgets = 20 },
        generalTabWindow                = { bytes = 37500, api = 2, rows = 0, frames = 0, widgets = 8 },
        generalTabMaintenance           = { bytes = 24800, api = 2, rows = 0, frames = 0, widgets = 6 },
        generalTabSkin                  = { bytes = 153000, api = 2, rows = 0, frames = 0, widgets = 49 },
        macroBarPageFirstOpen           = { bytes = 83900, api = 11, rows = 0, frames = 9, widgets = 20 },
        macroBarPageTabGeneral          = { bytes = 56900, api = 2, rows = 0, frames = 0, widgets = 18 },
        macroBarPageTabLayout           = { bytes = 70100, api = 2, rows = 0, frames = 0, widgets = 23 },
        macroBarPageTabBarappearance    = { bytes = 100300, api = 16, rows = 0, frames = 0, widgets = 32 },
        macroBarPageTabButtonappearance = { bytes = 170000, api = 6, rows = 0, frames = 0, widgets = 59 },
        macroBarPageTabText             = { bytes = 131100, api = 6, rows = 0, frames = 0, widgets = 41 },
        macroBarPageTabFlyout           = { bytes = 152600, api = 2, rows = 0, frames = 0, widgets = 54 },
        macroBarPageTabButtons          = { bytes = 220600, api = 67, rows = 0, frames = 66, widgets = 22 },
        macroBarUpdate                  = { bytes = 172600, api = 1284, rows = 0, frames = 0, widgets = 0 },
        macroBarRefresh                 = { bytes = 161600, api = 864, rows = 0, frames = 0, widgets = 0 },
        macroBarUnlock                  = { bytes = 1100, api = 6, rows = 0, frames = 0, widgets = 0 },
        reportDumpCategories            = { bytes = 164500, api = 55, rows = 0, frames = 18, widgets = 0, lines = 2, chat = 2 },
        reportDumpCategoriesStep        = { bytes = 18700, api = 2, rows = 0, frames = 0, widgets = 0, lines = 51, chat = 0 },
        reportDumpStatPriority          = { bytes = 20500, api = 2, rows = 0, frames = 0, widgets = 0, lines = 19, chat = 2 },
        reportDumpBags                  = { bytes = 3900, api = 7, rows = 0, frames = 0, widgets = 0, lines = 3, chat = 2 },
        reportDumpPick                  = { bytes = 99600, api = 593, rows = 0, frames = 0, widgets = 0, lines = 47, chat = 2 },
        reportDumpEvents                = { bytes = 19200, api = 0, rows = 0, frames = 0, widgets = 0, lines = 20, chat = 2 },
        reportPriorityList              = { bytes = 87500, api = 503, rows = 0, frames = 0, widgets = 0, lines = 44, chat = 2 },
        reportAIOList                   = { bytes = 5600, api = 0, rows = 0, frames = 0, widgets = 0, lines = 8, chat = 2 },
        reportList                      = { bytes = 73700, api = 0, rows = 0, frames = 0, widgets = 0, lines = 0, chat = 116 },
        reportDiagnostics               = { bytes = 480700, api = 1329, rows = 0, frames = 0, widgets = 0, lines = 5, chat = 3 },
        reportDiagnosticsStep           = { bytes = 20900, api = 2, rows = 0, frames = 0, widgets = 0, lines = 51, chat = 0 },
    },
}
local function ceil(name) return BUDGET_CEIL[BUDGET_CLIENT][name] end

-- Build the bar for real, so the cooldown walk below has buttons to walk. Every slot is created
-- (modules/MacroBar.lua creates them for ALL categories, not just the visible ones), which is the
-- worst realistic case and the one the user is running. The bar is on and unlocked by default, so
-- this is MacroBar.Update's first build, the one PLAYER_ENTERING_WORLD runs: a frame check.
B:frame("macroBarFirstBuild", function() KCM.MacroBar.Update() end, { ceilings = ceil("macroBarFirstBuild") })

-- ── measurement helpers ─────────────────────────────────────────────────────────────────────

local results = {}
local failures = {}

local function assert_(cond, msg)
    if not cond then failures[#failures + 1] = msg end
    return cond
end

--- Run `fn` `iterations` times, reporting wall time and bytes allocated PER ITERATION.
---
--- The allocation figure is the load-bearing one, and garbage per repaint is what turns a
--- cheap-looking function into a frame-rate problem once it runs at near-frame frequency in combat.
--- The collector is stopped across the loop, so the figure is what the loop allocated. With it
--- running the figure was a residue: a cycle landing inside the loop subtracted from it, so it
--- followed the live heap and the collector's pacing and moved with unrelated code.
local function measure(name, iterations, fn)
    collectgarbage("collect")
    collectgarbage("collect")
    collectgarbage("stop")
    local kbBefore = collectgarbage("count")
    local t0 = os.clock()
    for i = 1, iterations do fn(i) end
    local elapsed = os.clock() - t0
    local kbAfter = collectgarbage("count")
    collectgarbage("restart")

    local r = {
        name         = name,
        iterations   = iterations,
        totalMs      = elapsed * 1000,
        msPerIter    = (elapsed * 1000) / iterations,
        bytesPerIter = ((kbAfter - kbBefore) * 1024) / iterations,
    }
    results[#results + 1] = r
    return r
end

-- ── scenarios ───────────────────────────────────────────────────────────────────────────────

local BURST = 200

-- 1. The recompute pass — the category walk (sixteen on Retail: fourteen singles and the two
--    composites), the composite re-picks and every macro write.
--    Coalesced to at most one per frame by RequestRecompute, and skipped outright in combat, so
--    this is an out-of-combat cost.
local recompute = measure("recompute", BURST, function()
    KCM.Pipeline.Recompute("perf")
end)

-- The pass walks a different category list and seed on each client, so each kit profile
-- (KA0S_KIT_CLIENT, clients-§6) carries its own ceiling; the single ceiling before 2026-12-08 was
-- Retail's, and the Forever run had never been under it.
local CLIENT = KCM.SEED_CLIENT or "retail"

-- PINNED 2026-12-08 (ConsumableMaster#50), three consecutive runs per profile, after the frame
-- stub stopped building a closure per method lookup (74 KB of the old figure was the mock) and
-- Ranker.SortCandidates stopped building a row table per candidate (57 KB, 16.5 KB of it #48's).
--
--   measured   retail  144525.1 bytes/iter, identical to the tenth in all three runs.
--              forever 293500.9 bytes/iter, likewise.
--              Then +528 on both (145053.1 / 294028.9), CM-2: the pass arms one one-shot, and
--              KCM.After's cancelable NewTimer handle and its wrapper closures cost that much
--              more than a bare C_Timer.After. Spent on purpose, so a stand-down can cancel it;
--              the ceilings below stand.
--   ceiling    retail  147300 = the measured figure plus 1.9%.
--              forever 299100 = the measured figure plus 1.9%.
--   margin     DERIVED from the last real step. POISON-01 (#47), the sixteenth category, added
--              5602 bytes: the Retail line trips at under half a step that size, and the Forever
--              line at about one. The rest of the figure is CM-06's per-pass scoreCache memo
--              rows, spent on purpose (one row per candidate, scored once per refresh).
--
-- RE-PINNED (forever only) 2026-12-20, PL-R-ConsumableMaster, three consecutive runs.
--
--   measured   forever 305388.1 bytes/iter, identical in all three; retail unchanged at 145052.4.
--              Bisected to e765709 (CM-51, spec-aware stat priorities keyed by talent tree):
--              294028.2 at its parent, 305388.1 at it, flat since. The +11360 is the stat order
--              now RESOLVING: the mock's class lands on its seeded "<classID>_t0" order where the
--              pseudo spec key used to miss the seed and fall to the one-stat class fallback.
--              Most of it is ten SpecHelper.CleanRanked copies a pass of that full ranked list;
--              the rest is GetCurrent's tree lookup (thirty a pass, uncached on the mock because
--              its Role.Groups() is empty; cached in game once talents load). Spent on
--              purpose: it is the feature working, so the ceiling moves rather than the code.
--   ceiling    forever 311200 = the measured figure plus 1.9%.
--   margin     As above: POISON-01's 5602-byte step still trips it at about one step.
--
-- History: pinned 247385.5 / 252000 on 2026-10-31; the 2026-11-27 batch (#47, #48) and earlier
-- drift carried Retail to 275885.1 before the fixes above recovered it. Forever 299100 from
-- 2026-12-08 until CM-51 (2026-12-14) took it over; the suite failed on Forever until 2026-12-20.
--
-- RE-PINNED (retail only) 2026-12-31, the 2026-12-30 seed validation, three consecutive runs.
--
--   measured   retail  159793.3 bytes/iter, identical in all three; 145052.4 before the seeds moved.
--              The +14740 is nine more seeded ids (STAT_FOOD +5, VANTUS +3, WPN_ENCH +1), about
--              1640 bytes each: every candidate is scored once a pass and keeps one memo row.
--              Spent on purpose, by owner rulings on the seeds.
--   ceiling    retail  162900 = the measured figure plus 1.9%.
--
-- Lower it freely; raise it only by filling in those lines again — a rise IS the finding.
local RECOMPUTE_BYTES_CEILINGS = { retail = 162900, forever = 311200 }
local RECOMPUTE_BYTES_CEILING = RECOMPUTE_BYTES_CEILINGS[CLIENT] or RECOMPUTE_BYTES_CEILINGS.retail
assert_(recompute.bytesPerIter <= RECOMPUTE_BYTES_CEILING,
    ("a recompute pass allocated %.1f bytes/iter, over the %d-byte %s ceiling")
        :format(recompute.bytesPerIter, RECOMPUTE_BYTES_CEILING, CLIENT))

-- 2. The cooldown repaint — SPELL_UPDATE_COOLDOWN and BAG_UPDATE_COOLDOWN both land here, and each
--    one walks every bar button plus every shown flyout row. THE near-frame-frequency path in
--    combat, and the bucket a capture attributes a delta to.
measure("cooldownRefresh", BURST, function()
    KCM.MacroBar.RefreshCooldowns()
end)

-- 3. ZERO OVERHEAD — the scenario this file exists for.
--
--    performance-§2's gating idiom is `local t0 = (Perf and Perf.on) and debugprofilestop() or nil`
--    over a load-time upvalue: with no capture open that is an upvalue read, a nil test and a field
--    read, and it must allocate NOTHING. If the instrumentation is not free when dormant then the
--    measurement tool is itself the regression, and every capture it produces is measuring itself.
--
--    Both arms run the SAME path (the cooldown walk), once with the brackets dormant and once with
--    them armed, so the only difference between the two figures is the probe.
local probeOff = measure("probeOverheadOff", BURST, function()
    KCM.MacroBar.RefreshCooldowns()
end)

KCM.Perf.on = true
local probeOn = measure("probeOverheadOn", BURST, function()
    KCM.MacroBar.RefreshCooldowns()
end)
KCM.Perf.on = false

-- The relation alone cannot go red the way it matters (testing-§12): if a regression adds
-- allocation to the cooldown path itself, BOTH arms rise together and `off <= on + 1` still holds.
-- The dormant arm therefore also carries an ABSOLUTE ceiling. Raise it only with a recorded
-- reason — a rise IS the finding, and the headroom below is deliberately thin.
--
-- RE-PINNED 2026-12-08 (ConsumableMaster#50), three consecutive runs per profile, both profiles.
--
--   measured   0.0 bytes/iter with the brackets dormant, on retail and forever alike. The old
--              6000.0 (6400.0 once POISON made sixteen slots) was never a duration object, as
--              this comment used to say: no slot is active under the mock, so none is built. It
--              was the mock's frame stub, three method lookups per slot (`cd.SetDrawBling`,
--              `cd:SetDrawBling(...)`, `cd:Clear()`), each building a fresh closure and, being
--              vararg, a 5.1 compat `arg` table per call: 48 + (48 + 136) + (48 + 120) = 400
--              bytes a slot. In the client those are C methods and the path allocates nothing.
--   ceiling    128 = two empty tables.
--   margin     Measured rather than asserted: one empty table costs 64 bytes/pass under this
--              interpreter, so the line ADMITS TWO before it trips. A regression that adds a
--              table PER SLOT — the realistic shape — costs sixteen of them and trips at once.
--
-- Raise it only by filling in those three lines again — a rise IS the finding.
local PROBE_OFF_BYTES_CEILING = 128

assert_(probeOff.bytesPerIter <= PROBE_OFF_BYTES_CEILING,
    ("a dormant pass allocated %.1f bytes/iter, over the %d-byte ceiling — the cooldown path grew")
        :format(probeOff.bytesPerIter, PROBE_OFF_BYTES_CEILING))
assert_(probeOff.bytesPerIter <= probeOn.bytesPerIter + 1,
    ("a dormant bracket allocated %.1f bytes/iter against an armed %.1f — the gating idiom is wrong")
        :format(probeOff.bytesPerIter, probeOn.bytesPerIter))

-- 4. THE FIRST-OPEN REFRESH BURST — the panel-side debounce, which is a one-off cost and is here
--    for exactly that reason.
--
--    docs/data-flow.md's GIIR split: opening the settings panel for the first time in a session
--    hydrates roughly 150 priority-list items that are not in bags, and each arrival publishes
--    PANEL_REFRESH, which lands on KCM.Options.RequestRefresh. One player action, 150 calls, and
--    one panel rebuild is meant to come out the far end. Nothing else in this file and nothing in
--    any in-game capture attributes a byte to that path, so for as long as it went unmeasured
--    "the debounce is cheap" was an assertion rather than a reading — which is why the plan for
--    this item gates the fix on the scenario and not the other way round.
--
--    THE TWO STUBS BELOW ARE THE INSTRUMENT, not a convenience.
--
--    tests/wow_mock.lua's C_Timer.After runs its callback synchronously. Under it a trailing-edge
--    debounce refreshes on EVERY call, so a scenario driven through the mock as shipped would be
--    measuring RefreshAllPanels 150 times and would report the same figure whatever the debounce
--    did. The stub keeps the most recently scheduled callback and runs it once the burst has gone
--    quiet, which is what the client does; it is also the shape tests/_kit/mock_base.lua uses, and
--    the shape tests/test_pipeline.lua's coalescing case already borrows. It allocates nothing, so
--    the figure below is the ADDON's allocation alone — the client's per-timer ticker table sits on
--    top of it and is not counted here.
--
--    GetTime is the mock's os.clock(), which advances by microseconds across a 150-call loop. That
--    is a storm that never goes quiet, so every iteration would run into the next one and the
--    burst boundary the scenario is about would not exist. A virtual clock the body steps by hand
--    gives each iteration one clean burst: 150 calls a millisecond apart, then a second of silence.
local REFRESH_BURST_CALLS = 150
local timersScheduled = 0
local refreshBurst
do
    local dueFn
    local savedAfter   = _G.C_Timer.After
    local savedGetTime = _G.GetTime
    local vnow = 0
    _G.GetTime = function() return vnow end
    _G.C_Timer.After = function(_, fn) timersScheduled = timersScheduled + 1; dueFn = fn end

    refreshBurst = measure("refreshBurst", BURST, function()
        for _ = 1, REFRESH_BURST_CALLS do
            vnow = vnow + 0.001
            KCM.Options.RequestRefresh()
        end
        vnow = vnow + 1.0            -- the events stop; the debounce window closes
        local fn = dueFn
        dueFn = nil
        if fn then fn() end          -- the tail of the burst, where the one rebuild belongs
    end)

    _G.C_Timer.After = savedAfter
    _G.GetTime       = savedGetTime
end

-- The load-bearing assertion of this scenario is a COUNT. The number of timers a burst arms is a
-- property of the debounce itself: it is an integer, it is the same on every machine, and it is
-- the defect stated directly. Two per burst rather than one, because a burst that straddles the
-- REFRESH_MAX_WAIT_SEC cap legitimately re-arms once and pinning it at exactly one would forbid
-- the cap from working.
local TIMERS_PER_BURST_CEILING = 2
assert_(timersScheduled <= BURST * TIMERS_PER_BURST_CEILING,
    ("a %d-call burst armed %.1f timers, over the %d-per-burst ceiling — the debounce is scheduling "
     .. "per call rather than per burst"):format(REFRESH_BURST_CALLS,
        timersScheduled / BURST, TIMERS_PER_BURST_CEILING))

-- And a byte ceiling beside it, because the count alone does not forbid the closure: a shape that
-- armed one timer and still built a fresh callback per call would pass the line above.
--
-- BASELINED 2026-09-08, three consecutive runs.
--
--   measured   0.0 bytes/burst, identical in all three. The debounce writes numbers onto O and
--              nothing else, and numbers are not heap objects in 5.1, so the honest reading of
--              this path is zero rather than a small figure.
--   ceiling    1024 bytes/burst.
--   margin     DERIVED from the defect this line exists to catch, which is the one that was
--              actually here: the per-call closure measured 2251.2 bytes/burst over three runs
--              before it was removed, so 1024 trips at under half its return. The floor under the
--              ceiling is measured too — one empty table added to this scenario's body moves the
--              figure 0.0 -> 64.0, so 1024 is sixteen tables of room for the ONE tail rebuild a
--              burst legitimately performs, and that rebuild growing is not what this line is
--              about.
--
-- The count above still leads: it states the defect directly, where a byte figure only implies it.
local REFRESH_BURST_BYTES_CEILING = 1024
assert_(refreshBurst.bytesPerIter <= REFRESH_BURST_BYTES_CEILING,
    ("a %d-call burst allocated %.1f bytes, over the %d-byte ceiling — something in the debounce is "
     .. "allocating per call again"):format(REFRESH_BURST_CALLS, refreshBurst.bytesPerIter,
        REFRESH_BURST_BYTES_CEILING))

-- And the probe has to actually be there. Without this the two arms above could both be measuring
-- a build where core/PerfSetup.lua returned early, which reads as a perfect zero-overhead result.
KCM.Perf.on = true
local notedBefore = 0
local realNote = KCM.Perf.Note
KCM.Perf.Note = function(...) notedBefore = notedBefore + 1; return realNote(...) end
KCM.MacroBar.RefreshCooldowns()
KCM.Pipeline.Recompute("perf")
KCM.Perf.Note = realNote
KCM.Perf.on = false
assert_(notedBefore == 2,
    ("an armed capture recorded %d bucket notes over the two bracketed paths, expected 2 — "
     .. "a bracket is missing or is not gated on Perf.on"):format(notedBefore))

-- 5. FRAME BUDGETS (performance-§13; 01_AUDIT.md of the 2026-12-19 perf run, fix-list item 8).
--
--    This addon opens no standalone window of its own: the debug console, the icon browser behind
--    Empty macro icon and the skin picker are the library's, and the Profiles page is
--    AceConfigDialog's. What it builds itself is the macro bar (above: its first build) and four
--    settings pages, all drawn here through the real page code on the kit's mock AceGUI, so `ms`
--    is the Lua alone and the widget and row counts are what carry the in-client cost:
--      * Macros: the first open (on its first tab), every tab switch, a structural repaint (what
--        a mutation, a recompute's PANEL_REFRESH or an item-info burst runs) and the in-place
--        re-sync;
--      * Stat Priority: the first open and a change of the viewed spec in the banner;
--      * General and Macro Bar: the first open and every tab (the Macro Bar page's Buttons tab is
--        its host-built slot list);
--      * the macro bar again: a later Update, the in-place Refresh and the unlock (the addon's
--        preview; it has no test or sim mode);
--      * the report verbs that walk SavedVariables or the whole category list, in report lines.
--    A tab switch is the tab button's own OnClick, which is the strip's onSelect, as a click is.
--
--    The Macros tabs the audit measured over budget (rank 2: about twenty rows and more; Stat Food on
--    Retail, Elixir, Stat Food, Scroll, Poison and Combat Potion on Forever) are checked like the rest
--    since fix-list item 7: a tab draws its first screenful in the click's frame and the rest a step a
--    frame, so the transition is the first frame and each longer tab gets a `macrosStep<TAB>` check,
--    one step of its build. Since FU-CM-LISTS each tab's list is the library's ReorderPool, built
--    once: a transition's worst iteration is the tab's first visit (its first screenful of rows
--    built), every later one binds the rows already built, and a step check's worst is one step of
--    the first build (its setup's click parks the list, and the next click takes the build up again).

local UI      = KCM.Settings.Helpers.instance
local H       = KCM.Settings.Helpers
local O       = KCM.Options
local yes, no = function() return true end, function() return false end

-- Build every page the addon draws itself (registration runs at login in game, not at the open),
-- each hidden until a check shows it. Only the page on screen is rebuilt by a refresh.
local PAGE_KEYS = { "macros", "statpriority", "general", "macrobar" }
local pages = {}
for _, key in ipairs(PAGE_KEYS) do
    KCM.Settings.builders[key]({})
    local ctx = UI.__panelFor(key)
    assert(ctx and ctx.panel, "perf: the " .. key .. " page did not build")
    ctx.panel.IsShown = no
    pages[key] = ctx
end
local function onScreen(key)
    for k, ctx in pairs(pages) do ctx.panel.IsShown = (k == key) and yes or no end
end
local function firstOpen(key)
    onScreen(key)
    local panel = pages[key].panel
    panel:GetScript("OnShow")(panel)
end
-- Click the strip's tab `i` of a page, as the player does. The OnClick pcalls onSelect, so a raise
-- there would be silent: each caller checks the selection moved.
local function clickTab(key, i)
    local layout = pages[key].__tabLayout
    local button = layout and layout.buttons[i]
    assert(button, ("perf: the %s page has no tab %d"):format(key, i))
    button:GetScript("OnClick")(button)
end
local function tabCount(key)
    local layout = pages[key].__tabLayout
    return layout and #layout.buttons or 0
end
local function tabName(prefix, key)
    return prefix .. tostring(key):gsub("%W", "")
end

-- ── the Macros page ─────────────────────────────────────────────────────────────────────────
-- The client's timers wait for a later frame; the harness's run before the call returns, which
-- would put a whole stepped build (fix-list item 7) inside the frame that started it. Around the
-- Macros checks a step waits in a queue instead, so each check is the one frame it names, and a
-- step check runs exactly one queued step.
local stepQueue, inlineNewTimer = {}, _G.C_Timer.NewTimer
local function queueSteps()
    _G.C_Timer.NewTimer = function(_, fn)
        local handle = { Cancel = function(me) me.dead = true end }
        stepQueue[#stepQueue + 1] = { handle = handle, fn = fn }
        return handle
    end
end
local function runStep()
    local now = stepQueue
    stepQueue = {}
    for _, e in ipairs(now) do if not e.handle.dead then e.fn() end end
    return #now
end
local function drainSteps() for _ = 1, 100 do if runStep() == 0 then return end end end
do
    local ctx = pages.macros
    queueSteps()
    B:open("macrosFirstOpen", function() firstOpen("macros") end, { ceilings = ceil("macrosFirstOpen") })
    local tabs = O.MacroTabs()
    assert(tabCount("macros") == #tabs, "perf: the Macros strip has one button a tab")
    assert(ctx.activeTab == tabs[1].key, "perf: the Macros page opens on its first tab")
    for i, tab in ipairs(tabs) do
        local from = (i == 1) and 2 or 1
        local name = tabName("macrosTab", tab.key)
        local function setup() clickTab("macros", from); stepQueue = {} end
        B:transition(name, function() clickTab("macros", i) end, {
            iters = 10, setup = setup, ceilings = ceil(name),
        })
        assert(ctx.activeTab == tab.key, "perf: the click selected " .. tab.key)
        -- A tab longer than a screenful left its first build in flight: one step of it, from a
        -- fresh click each time.
        local rl = ctx.kcmPools and ctx.kcmPools["prio:" .. tab.key]
        local st = rl and rl:Stats()
        if st and st.laid < st.count then
            local stepName = tabName("macrosStep", tab.key)
            B:frame(stepName, runStep, {
                iters    = 10,
                setup    = function() setup(); clickTab("macros", i) end,
                ceilings = ceil(stepName),
            })
        end
    end
    clickTab("macros", 2)
    clickTab("macros", 1)
    B:repaint("macrosRepaint", function() H.RefreshAllPanels() end,
        { iters = 10, setup = function() stepQueue = {} end, ceilings = ceil("macrosRepaint") })
    -- The list whole again, and the harness's own timers back for the debounce below.
    drainSteps()
    _G.C_Timer.NewTimer = inlineNewTimer
    B:frame("macrosScalars", function() H.RefreshScalars() end,
        { iters = 20, ceilings = ceil("macrosScalars") })
    -- The pipeline's refresh of an unchanged list (PANEL_REFRESH after a pass: a loot, a bag move,
    -- an item-info arrival), through the debounce the bus message lands on. It re-dresses the drawn
    -- rows in place (fix-list item 3): no widget, no frame.
    B:repaint("macrosRepaintPipeline", function() O.RequestRefresh() end,
        { iters = 10, ceilings = ceil("macrosRepaintPipeline") })
end

-- ── the Stat Priority page ──────────────────────────────────────────────────────────────────
do
    B:open("statPriorityFirstOpen", function() firstOpen("statpriority") end,
        { ceilings = ceil("statPriorityFirstOpen") })
    -- The banner's onSelect, for two specs of the player's class in turn (Forever: the class's
    -- General and first tree). The Retail mock knows one spec of the class, so there the pick is
    -- of that spec again, which runs the same onSelect and the same rebuild.
    local _, _, classID = UnitClass("player")
    local mine = {}
    for _, spec in ipairs(KCM.SpecHelper.AllSpecs()) do
        if spec.classID == classID then mine[#mine + 1] = spec.specKey end
    end
    assert(#mine >= 1, "perf: the player's class has a spec to view")
    mine[2] = mine[2] or mine[1]
    local flip = false
    B:transition("statPrioritySpecSwitch", function()
        flip = not flip
        O._viewedSpec, O._viewedSpecAuto = flip and mine[2] or mine[1], false
        H.RefreshAllPanels()
    end, { iters = 10, ceilings = ceil("statPrioritySpecSwitch") })
    O._viewedSpec, O._viewedSpecAuto = nil, true
end

-- ── the General and Macro Bar pages ─────────────────────────────────────────────────────────
for _, key in ipairs({ "general", "macrobar" }) do
    local label = (key == "general") and "general" or "macroBarPage"
    B:open(label .. "FirstOpen", function() firstOpen(key) end, { ceilings = ceil(label .. "FirstOpen") })
    local n = tabCount(key)
    assert(n >= 2, "perf: the " .. key .. " page has a tab strip")
    local tabLabels = {}   -- read off the strip as first drawn: the library keeps each tab's label
    for i = 1, n do tabLabels[i] = pages[key].__tabLayout.buttons[i].__ka0sTabTipLabel or i end
    for i = 1, n do
        local name = tabName(label .. "Tab", tabLabels[i])
        local before
        B:transition(name, function() clickTab(key, i) end, {
            iters    = 10,
            setup    = function() clickTab(key, (i == 1) and 2 or 1); before = pages[key].activeTab end,
            ceilings = ceil(name),
        })
        assert(pages[key].activeTab ~= before, "perf: tab " .. i .. " of " .. key .. " was selected")
    end
end
onScreen(nil)

-- ── the macro bar after its first build ─────────────────────────────────────────────────────
B:frame("macroBarUpdate", function() KCM.MacroBar.Update() end,
    { iters = 10, ceilings = ceil("macroBarUpdate") })
B:frame("macroBarRefresh", function() KCM.MacroBar.Refresh() end,
    { iters = 10, ceilings = ceil("macroBarRefresh") })
-- The unlock, the bar's preview (preview-mode's unlock exception): `/cm unlock` on a locked bar.
B:frame("macroBarUnlock", function() KCM.SlashCommands.Verbs.RunLock(false) end, {
    iters    = 10,
    setup    = function() KCM.SlashCommands.Verbs.RunLock(true) end,
    ceilings = ceil("macroBarUnlock"),
})

-- ── report verbs ────────────────────────────────────────────────────────────────────────────
-- Each writes its body in one frame; `lines` is what it wrote to the debug console, header
-- included (the library's REPORT_SYNC_LINES is the line past which a report should step), and
-- `chat` the chat lines (the pointer line, or `/cm list`'s whole answer).
do
    local console = KCM.DebugLog.instance
    local lines = function() return #console.buffer end
    local chat  = function() return #mock.output end   -- `/cm list` answers in chat
    local REPORTS = {
        { "reportDumpCategories",   "dump categories" },
        { "reportDumpStatPriority", "dump statpriority" },
        { "reportDumpBags",         "dump bags" },
        { "reportDumpPick",         "dump pick stat_food" },
        { "reportDumpEvents",       "dump events" },
        { "reportPriorityList",     "priority stat_food list" },
        { "reportAIOList",          "aio hp_aio list" },
        { "reportList",             "list" },
        { "reportDiagnostics",      "diagnostics" },
    }
    -- The console writes a long report (past REPORT_SYNC_LINES) a step a frame (stepReports, the
    -- 2026-12-19 perf run), so the steps wait in the queue here: each check is the verb's frame, and
    -- a report that left steps gets a `<name>Step` check of one of them.
    queueSteps()
    for _, r in ipairs(REPORTS) do
        local function setup() KCM.DebugLog.Clear(); stepQueue = {} end
        B:frame(r[1], function() KCM:OnSlashCommand(r[2]) end, {
            iters    = 5,
            setup    = setup,
            counters = { lines = lines, chat = chat },
            ceilings = ceil(r[1]),
        })
        if #stepQueue > 0 then
            B:frame(r[1] .. "Step", runStep, {
                iters    = 5,
                setup    = function() setup(); KCM:OnSlashCommand(r[2]) end,
                counters = { lines = lines, chat = chat },
                ceilings = ceil(r[1] .. "Step"),
            })
        end
    end
    drainSteps()
    _G.C_Timer.NewTimer = inlineNewTimer
    KCM.DebugLog.Clear()
end

-- ── report ──────────────────────────────────────────────────────────────────────────────────

realprint(("Ka0s Consumable Master \226\128\148 offline perf  (v%s, label '%s')")
    :format(tostring(KCM.VERSION), opts.label))
realprint()
realprint(("%-20s %10s %12s %12s %12s")
    :format("scenario", "iters", "ms/iter", "total ms", "bytes/iter"))
for _, r in ipairs(results) do
    realprint(("%-20s %10d %12.5f %12.3f %12.1f")
        :format(r.name, r.iterations, r.msPerIter, r.totalMs, r.bytesPerIter))
end
realprint()
realprint("timings are for orientation only \226\128\148 compare scenarios within a run, "
    .. "never across machines")

if #failures > 0 then
    realprint()
    realprint(("%d assertion%s FAILED:"):format(#failures, #failures == 1 and "" or "s"))
    for _, f in ipairs(failures) do realprint("  - " .. f) end
end

-- ── record ──────────────────────────────────────────────────────────────────────────────────

if opts.out then
    local buckets = {}
    for _, r in ipairs(results) do
        -- Map the scenario table onto the shared bucket shape: `calls` is the iteration count and
        -- `totalMs` / `maxMs` carry the same meaning as in-game, so one reader handles both
        -- sources. No `within`, deliberately: these scenarios are entry points driven one at a
        -- time, each timing only its own loop, so no scenario's total is contained in another's.
        buckets[r.name] = {
            calls        = r.iterations,
            totalMs      = r.totalMs,
            maxMs        = r.msPerIter,
            bytesPerIter = r.bytesPerIter,
        }
    end

    local record = {
        schema    = KCM.Perf.SCHEMA,
        addon     = "ConsumableMaster",
        source    = "offline",
        version   = KCM.VERSION,
        interface = 0,          -- no client involved
        timestamp = os.time(),
        label     = opts.label,
        buckets   = buckets,
        fps       = {           -- fixed shape; an offline run has no frames to sample
            active    = { seconds = 0, frames = 0, avgFps = 0, msPerFrame = 0 },
            suspended = { seconds = 0, frames = 0, avgFps = 0, msPerFrame = 0 },
            deltaMsPerFrame = 0,
        },
        failures  = failures,
    }

    local fh, err = io.open(opts.out, "w")
    if not fh then
        io.stderr:write("cannot write " .. opts.out .. ": " .. tostring(err) .. "\n")
        os.exit(2)
    end
    fh:write(KCM.Perf.EncodeJSON(record), "\n")
    fh:close()
    realprint("wrote " .. opts.out)
end

-- The budget summary last, so its line ends the output; on any breach the kit names each on stderr.
local budgetOver = B:finish(true)
if budgetOver > 0 then
    for _, rec in ipairs(B:results()) do
        if not rec.ok then
            io.stderr:write(("perf: %s (%s) over its budget: %s\n"):format(rec.name, rec.kind,
                table.concat(rec.over, ", ")))
        end
    end
end
os.exit((#failures == 0 and budgetOver == 0) and 0 or 1)
