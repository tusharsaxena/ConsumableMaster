-- tests/prose_waivers.lua — what the kit's US-English gate MUST NOT correct here.
--
-- Read by `tests/_kit/test_prose.lua` (localization-§5). Per FILE and per WORD, never per file
-- alone: a whole-file waiver hides every OTHER British spelling in a file this repository edits
-- often. Every file below is waived for one word and nothing else, so a `colour` that lands in
-- any of them still reddens.
--
-- This addon owns no `minimize` spelling of its own. What is left below is a library's name.

return {
    waived = {
        -- A LIBRARY'S FIELD NAME. LibKa0s-Media-1.0 ships the debug console's minimize mark as
        -- `libs/LibKa0s/media/icons/minimise.tga` and catalogs it under `minimise`; the console
        -- (DebugLogWindow minor 6, LibKa0s v1.133.0) draws it from this addon's copy, and a
        -- respelling answers a path to nothing. CLAUDE.md's `LibKa0s icons:` declaration lists the
        -- key so the prune keeps the file; the two suites check that it resolves.
        ["CLAUDE.md"] = { minimis = true },
        ["tests/test_debuglog.lua"] = { minimis = true },
        ["tests/test_mediasetup.lua"] = { minimis = true },
    },
}
