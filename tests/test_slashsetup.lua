-- test_slashsetup.lua — the addon's half of LibKa0s-Slash-1.0.
--
-- tests/test_slash.lua (with tests/test_slash_store.lua, peeled from it) drives
-- all 15 verbs through KCM:OnSlashCommand and reads
-- the emitted chat, and every one of those cases is deliberately left alone:
-- they were written against the host dispatcher and they are the oracle for the
-- swap. What this suite adds is the part they cannot see — that the dispatch is
-- coming from the library rather than from a host copy that happens to agree.

local h = _G.KCM_TEST
local test = h.test

local function load()
    local KCM = h.loader.loadFullAddon()
    return KCM, h.loader.mock
end

test("Slash: the dispatcher IS the library's instance, not a host lookalike", function(t)
    local KCM = load()
    local lib = LibStub("LibKa0s-Slash-1.0")
    t.truthy(lib, "LibKa0s-Slash-1.0 registered")
    local Sl = KCM.SlashCommands.instance
    t.truthy(Sl and Sl.OnSlash and Sl.PrintHelp and Sl.HelpRows,
        "the instance is published for the suite to reach")
end)

test("Slash: /cm routes through the instance rather than a parallel path", function(t)
    local KCM = load()
    local Sl = KCM.SlashCommands.instance
    -- The identity case with teeth. Asserting on help TEXT would pass just as
    -- happily against a host dispatcher left in place, which is exactly what
    -- "the swap silently no-opped" looks like from the outside.
    local fired = 0
    local real = Sl.PrintHelp
    Sl.PrintHelp = function(self) fired = fired + 1; return real(self) end
    KCM:OnSlashCommand("help")
    Sl.PrintHelp = real
    t.eq(fired, 1, "/cm help reaches the library's own help")

    -- A bare /cm is the library's too: it goes through Sl:OnSlash, which runs
    -- `config` (Slash minor 11) rather than the help above.
    local seen, onSlash = {}, Sl.OnSlash
    Sl.OnSlash = function(self, msg) seen[#seen + 1] = msg; return onSlash(self, msg) end
    KCM.Options.Open = function() return true end
    fired = 0
    Sl.PrintHelp = function(self) fired = fired + 1; return real(self) end
    KCM:OnSlashCommand("")
    Sl.PrintHelp, Sl.OnSlash = real, onSlash
    t.eq(#seen, 1, "a bare /cm reaches the library's OnSlash")
    t.eq(fired, 0, "…and does not print the help index")
end)

test("Slash: the library reads the addon's live COMMANDS table, not a copy", function(t)
    local KCM = load()
    -- The library's contract is that the verb table is PASSED IN, not owned —
    -- which is what lets the About panel render the same table without that
    -- page depending on the slash library. Appending after load proves it, and
    -- would catch a future refactor that copied the table into the descriptor.
    local ran = 0
    KCM.COMMANDS[#KCM.COMMANDS + 1] = { "zzztest", "probe", function() ran = ran + 1 end }
    KCM:OnSlashCommand("zzztest")
    KCM.COMMANDS[#KCM.COMMANDS] = nil
    t.eq(ran, 1, "a verb added after load still dispatches")
end)

test("Slash: help rows are rendered by the library's own formatter", function(t)
    local KCM = load()
    local lib = LibStub("LibKa0s-Slash-1.0")
    local first = KCM.COMMANDS[1]
    t.eq(KCM.SlashCommands.instance:HelpRows()[1],
        "  " .. lib.FormatRow("/cm " .. first[1], first[2]),
        "the first help row is lib.FormatRow's output, indented")
end)

test("Slash: the About panel's rows go through the SAME formatter, un-indented", function(t)
    -- Convergence #2 (LIBKA0S-13). The case above pinned the chat half from the
    -- day of the adoption; the panel half kept its own format string for
    -- another release, because settings/Panel.lua reaches these rows through
    -- GetLandingRows rather than by naming COMMANDS, so nothing that grepped
    -- for the obvious name ever saw the second formatter. This is the other
    -- half of that pin: two formatters for one table cannot come back without
    -- a red case.
    local KCM = load()
    local lib = LibStub("LibKa0s-Slash-1.0")
    local rows = KCM.SlashCommands.GetLandingRows()
    t.eq(#rows, #KCM.COMMANDS, "one rendered row per command")
    local first = KCM.COMMANDS[1]
    t.eq(rows[1], lib.FormatRow("/cm " .. first[1], first[2]),
        "the panel row is lib.FormatRow's output with no indent")
    -- ...and the two halves differ ONLY by the chat indent, which is exactly
    -- what the convergence claims.
    t.eq("  " .. rows[1], KCM.SlashCommands.instance:HelpRows()[1],
        "chat and panel render one string, differing only by the leading indent")
end)

test("Slash: the addon's own shipped wording survives the library's strings", function(t)
    local KCM, mock = load()
    -- The regression guard on the L override. Drop that table and three
    -- user-visible strings silently change wording: the library's own header
    -- is a bare "v%s — slash commands" with no brand, its alias clause reads
    -- "(X is an alias for Y)", and its unknown-verb line is lowercase
    -- "unknown command 'x'".
    mock.output = {}
    KCM:OnSlashCommand("help")
    local header = mock.output[1] or ""
    t.truthy(header:find("|cffffd100Ka0s Consumable Master|r", 1, true),
        "the header still carries the addon's gold brand")
    t.truthy(header:find(" (alias: |cffffff00/consumablemaster|r)", 1, true),
        "…and names the alias the way it always has")

    mock.output = {}
    KCM:OnSlashCommand("frobnicate")
    t.truthy((mock.output[1] or ""):find("Unknown command: |cffffff00frobnicate|r", 1, true),
        "the unknown-verb line keeps its capital U and its gold verb")
end)

test("Slash: every rendered string resolves to prose, not to its own key", function(t)
    local KCM = load()
    local Sl = KCM.SlashCommands.instance
    -- The L trap. `L = SLASH_STRINGS` in core/SlashCommands.lua is a plain
    -- table of literals; hand that field KCM.L -- or, the form the current
    -- library cannot defend against, a plain table whose values were read OUT
    -- of KCM.L by library key -- and every string here renders as its own
    -- SCREAMING_SNAKE key. It fails for all of them at once and only in game.
    --
    -- Asserted on what the instance actually rendered, and deliberately NOT
    -- guarded on `if header then`: a renamed accessor has to fail here rather
    -- than pass with nothing checked.
    local header = Sl:HelpHeader()
    t.falsy(header:match("^[A-Z][A-Z0-9_]+$"),
        "the help header resolved to prose, not to its own key: " .. header)

    -- The other side of the same seam. LIST_HEADER is the library's own
    -- string, which SLASH_STRINGS deliberately does not override, so this one
    -- still fires when the override table itself is intact and the resolver
    -- behind it is not.
    local listHeader = Sl:BuildListLines()[1]
    t.falsy(listHeader:match("^[A-Z][A-Z0-9_]+$"),
        "the settings-list header resolved to prose, not to its own key: " .. listHeader)
end)

test("Slash: a bare /cm get answers with its usage line rather than raising", function(t)
    local KCM, mock = load()
    -- Sl:CliGet formats USAGE_GET with (d.slash) alone. This addon's override
    -- carried two %s for one argument, and string.format RAISES on the second
    -- -- so the one verb a user reaches for when they do not know the path
    -- threw a Lua error. Nothing else in the suite calls the verb with no
    -- argument, which is why it shipped.
    mock.output = {}
    local ok, err = pcall(function() KCM:OnSlashCommand("get") end)
    t.truthy(ok, "the verb answers instead of erroring: " .. tostring(err))
    local text = table.concat(mock.output, "\n")
    t.truthy(text:find("Usage: /cm get <path>", 1, true),
        "…and names the command it is the usage for: " .. text)
end)

test("Slash: a bare /cm reset points at /cm resetall rather than wiping", function(t)
    local KCM, mock = load()
    -- The break notice for LIBKA0S-12 (issue #27). Anyone with `/cm reset` in a macro was
    -- triggering a confirm-gated global wipe; the same keystrokes now reset one
    -- schema row, and bare they must say where the old behavior went. The
    -- library's stock USAGE_RESET is "Usage: %s reset <path>" and says nothing
    -- about resetall, so an override dropped here regresses silently.
    mock.output = {}
    local shown
    local saved = _G.StaticPopup_Show
    _G.StaticPopup_Show = function(which) shown = which end
    local ok, err = pcall(function() KCM:OnSlashCommand("reset") end)
    _G.StaticPopup_Show = saved
    t.truthy(ok, "the verb answers instead of erroring: " .. tostring(err))
    t.eq(shown, nil, "a bare /cm reset no longer reaches the destructive popup")

    local text = table.concat(mock.output, "\n")
    t.truthy(text:find("/cm reset <path>", 1, true),
        "it states the new, path-scoped shape: " .. text)
    t.truthy(text:find("/cm resetall", 1, true),
        "…and names the verb that kept the global wipe: " .. text)
end)

test("Slash: the schema CLI reads the addon's shapes through the library", function(t)
    local KCM, mock = load()
    -- The two shapes that blocked this adoption until LIBKA0S-02 (issue #25) fixed them upstream.
    -- Both would ship GREEN if they regressed — the color one because nothing else
    -- asserts a rendered color's value, the enum one by quietly restoring the clamp
    -- that commit 6a92e63 removed.
    mock.output = {}
    KCM:OnSlashCommand("set macroBar.orientation sideways")
    local text = table.concat(mock.output, "\n")
    -- Case-sensitive on the shipped wording: through Slash minor 18 the host's
    -- "Allowed values: %s" never reached this line and the library's lowercase
    -- "allowed values: %s" did, which a lowercased match could not tell apart
    -- (ConsumableMaster#16).
    t.truthy(text:find("Allowed values: HORIZONTAL, VERTICAL", 1, true),
        "an ordered-array enum lists its real values, not the array's 1, 2 keys: " .. text)

    -- Round-trip a color: written through the codec into the addon's positional
    -- shape, and read back out of it for the echo.
    mock.output = {}
    KCM:OnSlashCommand("set macroBar.barBackdropColor 0.25 0.5 0.75 1")
    local stored = KCM.Settings.Helpers.Get("macroBar.barBackdropColor")
    t.truthy(type(stored) == "table" and stored[1], "stored positionally, as the widget writes it")
    t.eq(stored.r, nil, "and not in the library's named-key form")
    t.truthy(table.concat(mock.output, "\n"):find("{0.25, 0.50, 0.75, 1.00}", 1, true),
        "the echo renders it back through the same codec")
end)

-- ConsumableMaster#16 (LibKa0s#40): the three parse refusals this addon words in its
-- Slash `L` -- ERR_BOOL, ERR_ALLOWED, ERR_COLOR -- reach chat. Through Slash minor 18
-- the library's file-level parsers read lib.STRINGS and never the host's table; from
-- minor 19 the instance hands its resolver to the descriptor's `parse`, and this
-- addon's parseValue passes it on to lib.ParseValue.
--
-- red under: a parseValue that calls slashLib.ParseValue(row, text) with no resolver.
local function refusal(KCM, mock, line)
    mock.output = {}
    KCM:OnSlashCommand(line)
    return table.concat(mock.output, "\n")
end

test("Slash: a bad boolean is refused in this addon's ERR_BOOL wording", function(t)
    local KCM, mock = load()
    local text = refusal(KCM, mock, "set macroBar.showCount maybe")
    -- The host's line is a prefix of the library's ("...1/0/yes/no"), so the
    -- library's tail is what tells the two apart.
    t.truthy(text:find("expected true/false/on/off/1/0", 1, true), "the refusal names the forms: " .. text)
    t.falsy(text:find("/yes/no", 1, true), "in the host's wording, not the library's: " .. text)
end)

test("Slash: a value outside an enum is refused in this addon's ERR_ALLOWED wording", function(t)
    local KCM, mock = load()
    local text = refusal(KCM, mock, "set macroBar.orientation sideways")
    t.truthy(text:find("Allowed values: ", 1, true), "capitalized, as the host words it: " .. text)
    t.falsy(text:find("allowed values: ", 1, true), "not the library's lowercase line: " .. text)
end)

test("Slash: a bad color is refused through this addon's ERR_COLOR", function(t)
    local KCM, mock = load()
    local text = refusal(KCM, mock, "set macroBar.barBackdropColor red")
    t.truthy(text:find("expected: r g b [a] (each 0-1 or 0-255)", 1, true),
        "the refusal states the tuple: " .. text)
    -- The host's ERR_COLOR is word for word the library's, so the text alone cannot
    -- show which table it came from. Route the key through the instance's resolver
    -- instead: a line that changes with Sl:Text is a line the host's `L` reaches.
    local Sl = KCM.SlashCommands.instance
    local realText = Sl.Text
    Sl.Text = function(self, key)
        if key == "ERR_COLOR" then return "ERR_COLOR via the instance" end
        return realText(self, key)
    end
    local routed = refusal(KCM, mock, "set macroBar.barBackdropColor red")
    Sl.Text = realText
    t.truthy(routed:find("ERR_COLOR via the instance", 1, true),
        "the color parser reads the instance's resolver: " .. routed)
end)

-- Slash minor 10 (LibKa0s v1.34.0): a `string` row takes the WHOLE value after
-- the path, trimmed, and a row with `values` matches that whole string. Through
-- minor 9 the value was cut at the first space, so an LSM face with a space in its
-- name could not be set from /cm set at all: `JetBrains` is not an allowed value.
-- `macroBar.labelFont` is the row a player reaches for; the two Border style rows
-- are the same shape. This addon has no free-text string row -- every one
-- declares `values` -- so an LSM name is the whole of what the change reaches.
--
-- red under: LibKa0s-Slash-1.0 minor 9, which refuses `JetBrains` and leaves the
-- stored face at its default.
test("Slash: /cm set keeps a multi-word font name whole", function(t)
    local KCM, mock = load()
    local H = KCM.Settings.Helpers
    t.eq(H.Get("macroBar.labelFont"), "Ka0s Prototype", "the shipped face, going in")

    mock.output = {}
    KCM:OnSlashCommand("set macroBar.labelFont JetBrains Mono")
    t.eq(H.Get("macroBar.labelFont"), "JetBrains Mono",
        "every word is stored, not the first: " .. table.concat(mock.output, "\n"))

    KCM:OnSlashCommand("set macroBar.labelFont   Friz Quadrata TT  ")
    t.eq(H.Get("macroBar.labelFont"), "Friz Quadrata TT",
        "trimmed at both ends, with the internal spaces kept")
end)

-- ── the degraded path (CM-A-32, CM-R-03) ──────────────────────────────────
--
-- KCM:OnSlashCommand used to read `if not Sl then return printHelp() end`, so
-- with libs/LibKa0s/ absent all seventeen verbs collapsed into one
-- "/cm is unavailable" line — including the eleven that never touched the
-- library at all. Loaded for real with the libs omitted, so settings/Slash.lua
-- takes its own degraded arm rather than a hand-written stub (testing-§8).

local function loadDegraded()
    local KCM = h.loader.loadFullAddon(true)
    return KCM, h.loader.mock
end

-- The verbs slash-commands-§1 calls host-owned: they are implemented in this
-- addon and reach nothing in LibKa0s, so a degraded install must keep them.
local HOST_VERBS = {
    "config", "version", "debug", "resync", "gc", "rewritemacros", "resetall",
    "bar", "priority", "stat", "aio", "dump",
}

test("Slash: with the library absent every host-owned verb still dispatches", function(t)
    local KCM, mock = loadDegraded()
    t.falsy(LibStub("LibKa0s-Slash-1.0", true), "the major really is absent")

    -- Dispatch is proved by the verb BODY running, not by what it prints: two
    -- of these twelve print nothing on a fresh profile, and asserting on chat
    -- would let "it printed the unavailable line instead" hide behind that.
    --
    -- red under: restoring `if not Sl then return printHelp() end` — all twelve
    -- report fired = 0.
    for _, verb in ipairs(HOST_VERBS) do
        local entry
        for _, c in ipairs(KCM.COMMANDS) do
            if c[1] == verb then entry = c end
        end
        t.truthy(entry, verb .. " is in COMMANDS")

        local fired, real = 0, entry[3]
        entry[3] = function(rest) fired = fired + 1; return real(rest) end
        mock.output = {}
        local ok, err = pcall(function() KCM:OnSlashCommand(verb) end)
        entry[3] = real

        t.truthy(ok, "/cm " .. verb .. " does not raise: " .. tostring(err))
        t.eq(fired, 1, "/cm " .. verb .. " reaches its host body")
        t.falsy(table.concat(mock.output, "\n"):find("are unavailable", 1, true),
            "/cm " .. verb .. " is not answered with the degraded notice")
    end
end)

test("Slash: with the library absent only the five library-backed verbs degrade", function(t)
    local KCM, mock = loadDegraded()
    -- help/list/get/set/reset are the schema CLI plus the help renderer, and
    -- all five live in LibKa0s-Slash-1.0. They are the ones that must say so.
    --
    -- red under: dispatching them to a host re-implementation, or restoring the
    -- blanket printHelp (which takes the host verbs down with them).
    for _, verb in ipairs({ "help", "list", "get enabled", "set enabled false", "reset enabled" }) do
        mock.output = {}
        KCM:OnSlashCommand(verb)
        local text = table.concat(mock.output, "\n")
        t.truthy(text:find("help, list, get, set and reset are unavailable", 1, true),
            "/cm " .. verb .. " says which verbs are gone: " .. text)
    end

    -- And the same line names what survived, read off COMMANDS rather than
    -- hand-listed, so a new verb cannot fall out of it.
    mock.output = {}
    KCM:OnSlashCommand("list")
    local text = table.concat(mock.output, "\n")
    for _, verb in ipairs(HOST_VERBS) do
        t.truthy(text:find(verb, 1, true), "the notice names " .. verb .. ": " .. text)
    end
    t.falsy(text:find("perf", 1, true),
        "…and not perf, which needs LibKa0s-Perf to answer: " .. text)
    -- Nor diagnostics: the report is written by LibKa0s-DebugLog-1.0, so like perf it
    -- dispatches and says it cannot run, and is kept off the "still work" half.
    t.falsy(text:find("diagnostics", 1, true),
        "…and not diagnostics, which needs LibKa0s-DebugLog to write: " .. text)
    -- Nor profile: the verb is LibKa0s-Slash-1.0's (minor 17), and degraded it
    -- answers the library-absent line for itself (tests/test_slash_degraded.lua).
    t.falsy(text:find("profile", 1, true),
        "…and not profile, which needs LibKa0s-Slash to switch: " .. text)
end)

test("Slash: with the library absent /cm diagnostics says the one line and floods nothing", function(t)
    local KCM, mock = loadDegraded()
    -- The stub in core/DebugLogSetup.lua answers for the report (debug-logging-§14):
    -- the collection's library-absent line, once, and no report taken through the
    -- chat fallback a debug line uses.
    --
    -- red under: routing the verb to a host report that prints its lines to chat.
    -- (The first line the addon prints on a library-absent build also carries
    -- core/CoreSetup.lua's once-only install notice; it is not counted.)
    for _, form in ipairs({ "diagnostics", "debug diagnostics" }) do
        mock.output = {}
        KCM:OnSlashCommand(form)
        local said, report = 0, 0
        for _, line in ipairs(mock.output) do
            if line:find("/cm diagnostics is unavailable: the LibKa0s library did not load.", 1, true) then
                said = said + 1
            end
            if line:find("diagnostics begin", 1, true) then report = report + 1 end
        end
        t.eq(said, 1, "/cm " .. form .. " said the library-absent line once: "
            .. table.concat(mock.output, " | "))
        t.eq(report, 0, "and no report reached chat")
    end
end)

test("Slash: /cm help degrades without latching, and an unknown verb still reports", function(t)
    local KCM, mock = loadDegraded()
    -- A degraded install that explains itself once and then goes silent is
    -- worse than an error, so this must answer every time.
    --
    -- red under: guarding sayDegraded with an `announced` latch.
    for i = 1, 3 do
        mock.output = {}
        KCM:OnSlashCommand("help")
        t.truthy(table.concat(mock.output, "\n"):find("are unavailable", 1, true),
            "/cm help answers on invocation " .. i)
    end

    mock.output = {}
    KCM:OnSlashCommand("frobnicate")
    local text = table.concat(mock.output, "\n")
    t.truthy(text:lower():find("unknown command", 1, true),
        "an unknown verb is still named: " .. text)
end)

test("Slash: with the library absent a bare /cm still runs config, every time", function(t)
    local KCM, mock = loadDegraded()
    -- The stub mirrors Slash minor 11: bare /cm runs `config`, whitespace-only
    -- included. `config` is a host verb, so it answers here, and what it says is
    -- that the panel is unavailable. It must say so on every invocation.
    --
    -- red under: restoring `if raw == "" then return printHelp() end` in
    -- degradedDispatch, which prints the degraded notice and never runs config.
    local entry
    for _, c in ipairs(KCM.COMMANDS) do
        if c[1] == "config" then entry = c end
    end
    local fired, real = 0, entry[3]
    entry[3] = function(rest) fired = fired + 1; return real(rest) end
    for i, line in ipairs({ "", "   ", "" }) do
        mock.output = {}
        KCM:OnSlashCommand(line)
        t.eq(fired, i, "bare /cm reaches config on invocation " .. i)
        t.truthy(table.concat(mock.output, "\n"):lower():find("unavailable", 1, true),
            "…and answers on invocation " .. i .. ": " .. table.concat(mock.output, "\n"))
    end
    entry[3] = real
end)

test("Slash: the degraded path keeps the library's parse — verb only is lowercased", function(t)
    local KCM = loadDegraded()
    -- The same typed line must mean the same thing either way, so the degraded
    -- split matches Sl:OnSlash's: lowercase the verb, leave `rest` alone.
    --
    -- red under: lowercasing the whole message, or dropping the alias map.
    local seen
    for _, c in ipairs(KCM.COMMANDS) do
        if c[1] == "dump" then
            local real = c[3]
            c[3] = function(rest) seen = rest; return real(rest) end
            KCM:OnSlashCommand("DuMp Item 241304")
            c[3] = real
        end
    end
    t.eq(seen, "Item 241304", "the verb is lowercased and the rest is not")

    local ran = 0
    for _, c in ipairs(KCM.COMMANDS) do
        if c[1] == "rewritemacros" then
            local real = c[3]
            c[3] = function(rest) ran = ran + 1; return real(rest) end
            KCM:OnSlashCommand("rewrite")
            c[3] = real
        end
    end
    t.eq(ran, 1, "/cm rewrite is still the back-compat alias for rewritemacros")
end)

test("Slash: the panel's degraded advice agrees with what /cm actually answers", function(t)
    -- CM-R-03. settings/Panel.lua used to end its notice with "every setting is
    -- still reachable with /cm list, /cm get and /cm set" — the three verbs
    -- that answer "unavailable" on exactly the path that notice fires on.
    --
    -- red under: restoring that sentence.
    local KCM, mock = loadDegraded()
    mock.output = {}
    KCM.Settings.Register()
    local advice = table.concat(mock.output, "\n")
    t.truthy(advice:find("settings panel is unavailable", 1, true),
        "the panel still says it is unavailable: " .. advice)

    for _, verb in ipairs({ "/cm list", "/cm get", "/cm set" }) do
        mock.output = {}
        KCM:OnSlashCommand(verb:sub(5))
        local answer = table.concat(mock.output, "\n")
        t.truthy(answer:find("are unavailable", 1, true),
            verb .. " answers unavailable")
        -- So the advice must not send the user at it as a way to reach a
        -- setting. Naming it as ALSO unavailable is what it does instead.
        t.truthy(advice:find("and so are /cm list, /cm get and /cm set", 1, true),
            "the advice names " .. verb .. " as unavailable rather than recommending it")
    end
end)

test("Slash: `/cm get` and the settings panel decode one stored color the same way",
function(t)
    -- M4-18 / CONSUMABLEMASTER-R-05. The two settings surfaces each carried a
    -- hand-written codec and they disagreed about a channel the stored table
    -- does not carry: settings/OptionsSetup.lua answered `c[1] or 1`,
    -- settings/Slash.lua answered `c[1] or 0`. A color missing its blue read
    -- WHITE in the panel and BLACK from `/cm get`, from one stored value, and
    -- nothing was red because neither codec was reachable by name.
    --
    -- red under: giving either surface a fallback of its own again. The panel's
    -- decode is published (KCM.Settings.Helpers.ColorDecode) for exactly this
    -- comparison — the CLI half cannot be reached at all, it lives on a
    -- descriptor the library keeps private, so it is driven end to end instead.
    local KCM, mock = load()
    local path = "macroBar.barBackdropColor"

    -- A stored color with its blue and its alpha missing. It is not a state
    -- the picker or `/cm set` can produce — both write four channels — which is
    -- the point: it is a hand-edited SavedVariables, and the two surfaces have
    -- to answer it identically rather than each guessing.
    local H = KCM.Settings.Helpers
    local previous = H.Get(path)
    H.Set(path, { 1, 0.5 })

    mock.output = {}
    KCM:OnSlashCommand("get " .. path)
    local cli = table.concat(mock.output, "\n")

    local r, g, b, a = H.ColorDecode({ 1, 0.5 })
    H.Set(path, previous)

    t.truthy(cli:find(("{%.2f, %.2f, %.2f, %.2f}"):format(r, g, b, a), 1, true),
        "the panel's channels are not what `/cm get` printed: " .. cli)
    t.eq(b, 0, "the panel must not read an absent blue as white")

    -- AceGUI's ColorPicker passes SetColor's four arguments straight into
    -- Texture:SetVertexColor (libs/AceGUI-3.0/widgets/AceGUIWidget-ColorPicker.lua:149),
    -- which raises on a nil. The shared decoder answers nil for an absent
    -- channel on purpose; this seam is the one that cannot draw that answer, so
    -- it is the one that supplies numbers — and they are the same numbers
    -- LibKa0s-Slash-1.0's own COLOR_KEYS fills in (in libs/LibKa0s/Slash.lua),
    -- which is why the two surfaces agree rather than merely both being green.
    local nr, ng, nb, na = H.ColorDecode(nil)
    t.eq(type(nr) .. type(ng) .. type(nb) .. type(na), "numbernumbernumbernumber",
        "the panel's decode must never hand the color picker a nil channel")
end)

-- ── The sub-command vocabulary (ConsumableMaster#44) ───────────────────────
--
-- `/cm priority`, `/cm stat`, `/cm aio` and `/cm bar` each own a sub-command
-- table. Their help rows are meant to read exactly like `/cm help`'s, and their
-- verb split and lookup to answer exactly like the library's. These cases pin
-- what a player sees and types; the identity case below pins where it comes from.
local SUB_HELP = {
    { line = "priority", prefix = "/cm priority <cat>",
      verbs = { "list", "add", "remove", "up", "down", "reset" } },
    { line = "stat",     prefix = "/cm stat",
      verbs = { "list", "primary", "secondary", "reset" } },
    { line = "aio",      prefix = "/cm aio <key>",
      verbs = { "list", "toggle", "up", "down", "reset" } },
    { line = "bar help", prefix = "/cm bar",
      verbs = { "on", "off", "lock", "unlock", "reset" } },
}

-- The printed rows that are command rows: the tagged, two-space-indented lines
-- that open on a color escape. Headers and the trailing known-cats / specKey /
-- composites / layout lines do not.
local function subHelpRows(KCM, mock, line)
    mock.output = {}
    KCM:OnSlashCommand(line)
    local rows, lead = {}, KCM.PREFIX .. " " .. "  |c"
    for _, out in ipairs(mock.output) do
        if out:sub(1, #lead) == lead then rows[#rows + 1] = out end
    end
    return rows
end

local ROW_PATTERN = "^  |c%x%x%x%x%x%x%x%x(.-)|r \226\128\148 |c%x%x%x%x%x%x%x%x(.*)|r$"

h.retailTest("Slash: every sub-help row has the one row shape (priority/stat/aio/bar)", function(t)
    local KCM, mock = load()
    local lib = LibStub("LibKa0s-Slash-1.0")
    for _, spec in ipairs(SUB_HELP) do
        local rows = subHelpRows(KCM, mock, spec.line)
        t.eq(#rows, #spec.verbs, "/cm " .. spec.line .. ": one row per sub-verb")
        for i, row in ipairs(rows) do
            local body = row:sub(#KCM.PREFIX + 2)
            local command, desc = body:match(ROW_PATTERN)
            t.eq(command, spec.prefix .. " " .. tostring(spec.verbs[i]),
                "/cm " .. spec.line .. " row " .. i .. " names its verb, in table order")
            t.eq(row, KCM.PREFIX .. " " .. "  " .. lib.FormatRow(tostring(command), tostring(desc)),
                "/cm " .. spec.line .. " row " .. i .. " is lib.FormatRow's output, indented")
        end
    end
end)

h.retailTest("Slash: sub-verbs fold case and tolerate extra spaces, arguments keep theirs", function(t)
    local KCM, mock = load()
    -- Chat and the console together: the list verbs are reports (the owner's
    -- ruling of 2026-11-08), so their body lands in the debug console.
    local function text(line)
        local D = KCM.DebugLog.instance
        local from = #D.buffer
        mock.output = {}
        KCM:OnSlashCommand(line)
        local out = { table.concat(mock.output, "\n") }
        for i = from + 1, #D.buffer do out[#out + 1] = D.buffer[i] end
        return table.concat(out, "\n")
    end
    for _, line in ipairs({ "priority FOOD LiSt", "priority   food    list" }) do
        t.truthy(text(line):find("FOOD: ", 1, true), "/cm " .. line .. " prints the FOOD list")
    end
    local stat = text("stat LIST")
    t.truthy(stat:find("primary:", 1, true), "/cm stat LIST prints the stat list")
    t.falsy(stat:find("unknown stat subcommand", 1, true), "…and is not refused")
    t.truthy(text("aio HP_AIO List"):find("HP_AIO", 1, true), "/cm aio HP_AIO List prints the composite")
    KCM.db.profile.macroBar.enabled = false
    text("bar ON")
    t.eq(KCM.db.profile.macroBar.enabled, true, "/cm bar ON shows the bar")
    text("bar   ")
    t.eq(KCM.db.profile.macroBar.enabled, false, "a bare /cm bar with trailing spaces toggles")
end)

test("Slash: an unknown sub-verb still names itself in lowercase", function(t)
    local KCM, mock = load()
    mock.output = {}
    KCM:OnSlashCommand("stat FROB")
    local out = table.concat(mock.output, "\n")
    t.truthy(out:find("unknown stat subcommand 'frob'", 1, true), "the refusal names the folded verb: " .. out)
    t.truthy(out:find("stat subcommands", 1, true), "…and prints the stat help")
end)

-- Identity, not lookalike, mirroring `instance`: the sub levels read the
-- library's own functions through the one Slash seam (settings/Slash.lua).
-- red under: a host copy of the split, the lookup or the row renderer.
test("Slash: the sub-command vocabulary IS the library's, published at the seam", function(t)
    local KCM = load()
    local lib = LibStub("LibKa0s-Slash-1.0")
    for _, name in ipairs({ "SplitVerb", "FindCommand", "CommandRows" }) do
        t.truthy(KCM.SlashCommands[name] == lib[name], "KCM.SlashCommands." .. name .. " is lib." .. name)
    end
end)
