# 04 Execution plan

Nothing was adopted (`03_DECISIONS.md`), so there are no candidate commits. The only commit is the re-vendor itself:
both payloads copied whole from `git -C ../LibKa0s archive v1.130.1`, the media prune by the tag's
`tools/prune-icons.lua` against the kept `LibKa0s icons:` line, the `CLAUDE.md` provenance roll to v1.130.1,
`docs/testing.md:165`'s kit revision (73 -> 74), and this bundle. Gate before it: `luacheck .` 0/0, `lua tests/run.lua`
green under Retail and `KA0S_KIT_CLIENT=forever`, `pytest tools/seeds`, the 1500-line cap, `docs/test-cases.md` and the
README `[Tests]` badge if the count moves, CRLF per `git check-attr eol`.
