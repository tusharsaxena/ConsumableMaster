# Slash dispatch

`/cm` and `/consumablemaster` reach one dispatcher: the **LibKa0s-Slash-1.0** instance built in
`settings/Slash.lua`. The library owns the parse, the help renderer, the row and value formatters and
the schema CLI. This addon owns twenty-six verbs, six sub-command tables with three different handler
arities, the dump targets and the codecs that keep a `/cm set` round-trip in this addon's own shape.

Both halves of `documentation-§3`'s trigger fire here — twenty-six verbs is over eight, and six verbs
carry a subcommand tree — which is why this page exists rather than a table in `ARCHITECTURE.md`.

## Where the pieces live

Three files, and the split is deliberate:

| File | Owns |
|---|---|
| `settings/Slash.lua` | The **dispatch** — the ordered `COMMANDS` table, the library descriptor and instance, the degraded arm, and the two entry points the rest of the addon calls. It publishes the sub-command vocabulary as `KCM.SlashCommands.SplitVerb` / `FindCommand` / `CommandRows` on both arms: the library's own functions live, and on the degraded arm a minimal split, an exact lookup and plain `cmd  desc` rows. |
| `core/SlashCommands.lua` | The **verb bodies** — the `priority`, `stat`, `aio` and `bar` namespaces and their sub-command tables. It publishes six entry points on `KCM.SlashCommands.Verbs` and knows nothing about how they are dispatched. |
| `core/SeedProbe.lua` | The `probe` verb's body, `KCM.SeedProbe.Run`, and its `SEED_COMMANDS` table (`mouseover`, `vendor`, `auction`, `status`, `purge`), read through the same sub-command vocabulary. Bound in `COMMANDS` through a call-time thunk. See [seed-probe.md](./seed-probe.md). |
| `core/SlashDump.lua` | The `dump` targets and their own dispatcher, published as `KCM.SlashDump.Dispatch`, plus `EventStates()`, the rows `/cm dump events` and the diagnostics report's events section both print. |

`layout-§1` puts `settings/` after `core/`, so `KCM.SlashCommands.Verbs` is already populated when
`COMMANDS` is built. That is why `settings/Slash.lua` resolves it once at load (`local V = KCM.SlashCommands.Verbs`) rather than per
call: a missing key there would be a load-order bug worth failing loudly on, not a condition to
tiptoe around.

## The `COMMANDS` table

`COMMANDS` (`settings/Slash.lua`) is an ordered list of positional triples
`{name, description, fn(rest)}`, published as `KCM.COMMANDS` so the verb set has one source
of truth (`slash-commands-§4`). Nothing reads that table directly to render anything — the About page
asks `KCM.SlashCommands.GetLandingRows()`, which delegates to the library instance built from the
same table — so `KCM.COMMANDS` is the identity handle the suite asserts against rather than a second
renderer's input.

The twenty-six verbs, in declaration order, which is also the order `/cm help` and the About page
print them:

| Verb | Backed by | Behavior |
|---|---|---|
| `help` | library | Header plus one row per `COMMANDS` entry. |
| `config` | host | `KCM.Options.Open()`, and says so plainly when the panel is not registered. |
| `skin` | library | The reserved verb (LibKa0s v1.82.0, ruling D-16): `KCM.RunSkinVerb` hands `O.SkinVerb` the first-run picker's spec, so it opens the skin picker a new profile shows whatever `skin.pickerSeen` says. In combat the library prints a gray line on every call and shows nothing. A feature verb, so it refuses while disabled; with the library absent it prints the one library-absent line. |
| `version` | host | `v<version>` from the TOC metadata through `core/EnvSetup.lua`. |
| `enable` | host | Writes `enabled = true` through `Helpers.SetAndRefresh` — the Master controls checkbox's own path and seam — then echoes the stored value through the library's shared `path = value` formatter. |
| `disable` | host | The same write with `false`. Neither verb holds state of its own (`slash-commands-§2`); with `libs/LibKa0s/` absent there is no `enabled` row to write and both say so rather than going inert. |
| `perf` | LibKa0s-Perf | Resolves `KCM.Perf` at **call** time, prints the lines it returns. |
| `debug` | host | Bare toggles the console window; `on`/`off` set logging through `DebugLog.SetEnabled`; `diagnostics`, tested first in any case, writes the diagnostics report. Any other word, `diag` included, toggles the window. |
| `diagnostics` | LibKa0s-DebugLog | Writes the diagnostics report (`debug-logging-§14`) into the debug console through `DebugLog.RunDiagnostics`, after whatever trace is there, turning logging on for the session first when it is off. The sections are `core/Diagnostics.lua`'s. On the live set, so it answers while the addon is disabled. With the library absent the stub prints the one library-absent line. |
| `resync` | host | Invalidate the tooltip cache and the item rows' crafting-quality memo, run auto-discovery, recompute every category. |
| `gc` (alias `sweep`) | host | The login sweep of the discovered set, on demand (issue #15): `Pipeline.SweepNow` runs auto-discovery, `Selector.SweepStaleDiscovered` (the 30-day rule, this client's categories only), then a recompute, and prints one `swept N stale discovered item(s) across M categories.` line. Destructive, so a verb of its own rather than a change to `resync`. Refuses while disabled. |
| `rewritemacros` (alias `rewrite`) | host | Invalidate macro state and rewrite every body and icon. |
| `reset <path>` | library | Reset **one** schema row to its default. |
| `resetall` | host | The confirm-gated whole-profile reset, via `StaticPopup_Show("KCM_CONFIRM_RESET")` — the same popup the General page's *Reset all settings* raises. |
| `list` | library | Every schema row and its value, grouped by the row's `panel`. |
| `get <path>` | library | One row's value. |
| `set <path> <value>` | library | Type-aware parse, then `Helpers.SetAndRefresh`. |
| `profile [<name>]` | library | The shared profile verb (`LibKa0s-Slash-1.0` minor 17, `Sl:CliProfile`). Bare lists the profiles with the active one marked; a name (one pair of quotes stripped, case and inner spaces kept) switches to that **existing** profile, and an unknown name is refused with the list and never created. Refused in combat. The descriptor's `profiles` thunk hands the library `KCM.db`; what a switch sets off, and its one `[Profile]` log line, are the profile handler's ([profiles.md](./profiles.md#switching-from-chat-cm-profile)). Live while disabled. |
| `bar` | host | The macro-bar tree. |
| `lock` / `unlock` | host | The macro bar's lock, through `V.RunLock` — the canonical spelling of what `bar lock` / `bar unlock` also do. |
| `priority` | host | The per-category priority tree. |
| `stat` | host | The per-spec stat tree. |
| `aio` | host | The composite-category tree. |
| `dump` | host | The dump targets. |
| `probe` | host | The seed probe: `/cm probe seed mouseover`, `vendor`, `auction`, `status` and `purge` ([seed-probe.md](./seed-probe.md)). `status` is a report; the rest acknowledge or refuse in chat. |

`config`, `resync`, `gc` and `rewritemacros` all say something when they cannot do the thing: `resync`,
`gc` and `rewritemacros` announce that the picks and the macro writes will run when combat ends (PF-CM-01
defers an in-combat recompute to regen), rather than appearing to have worked: `resync` and `rewritemacros`
then skip their completion line, and `gc` still reports its sweep count, because the sweep itself runs now.

## `reset` takes a path; `resetall` is the wipe

A **breaking** change made 2026-08-01 ([LIBKA0S-12](https://github.com/tusharsaxena/ConsumableMaster/issues/27)).
`reset` used to be the confirm-gated global wipe. It is now the library's path-scoped reset, matching
`/at reset <path>` and `/kcd reset <path>`, and the wipe moved down one row to `resetall` with its
popup intact.

A bare `/cm reset` must not silently do the smaller thing, so `USAGE_RESET` is overridden in
`SLASH_STRINGS` to name `resetall` explicitly. The library's stock line is a bare
`Usage: %s reset <path>`, which would let somebody with `/cm reset` in a macro watch a global wipe
quietly become a one-row reset and never learn the verb changed meaning.

`resetall` stays **host-owned** rather than binding `Sl:CliResetAll`, and that is not an oversight:
the library's `resetall` walks the schema rows, and this addon's global reset is
`KCM.ResetAllToDefaults`, which also wipes the priority lists and the stat overrides — data the
schema does not describe.

**One act, one popup, both doors.** `KCM_CONFIRM_RESET` (`core/SlashCommands.lua`) is the only
global-reset confirmation: `/cm resetall` and the General page's *Reset all settings* both raise it
by name. Everything a door used to add on its own is inside `KCM.ResetAllToDefaults` now — it refuses
under `InCombatLockdown` before any write (`false, "combat"`), answers `false, "db"` before the
database exists, and repaints every open panel on success. The popup's `OnAccept` switches on that
second return: *Reset complete — defaults restored.*, *in combat — reset not run.* (the
General page's own combat wording), or *Reset failed (DB not ready).*

## The sub-command trees

Six verbs dispatch a sub-verb of their own, from six ordered tables in three files. Every one of them
is a table plus a lookup through the library's `FindCommand` (read as `KCM.SlashCommands.FindCommand`)
— never an `if` ladder — and the four in `core/SlashCommands.lua` and `probe`'s in `core/SeedProbe.lua` render their help rows through
`lib.CommandRows`, the formatter `/cm help` uses, so the help output and the dispatch read the same
rows and cannot drift (ConsumableMaster#44). `dump` keeps its own keyed table and padded rows.

| Verb | Table | Shape | Sub-verbs |
|---|---|---|---|
| `priority` | `PRIORITY_COMMANDS` (`core/SlashCommands.lua`) | `<cat> <sub> [args]` | `list`, `add`, `remove`, `up`, `down`, `reset` |
| `stat` | `STAT_COMMANDS` (same file; filtered at load from `STAT_COMMAND_ROWS` by each row's `clients`) | `<sub> [args]` | `list`, `primary`, `secondary`, `reset` on Retail; `list`, `order`, `reset` on WoW Forever |
| `aio` | `AIO_COMMANDS` (same file) | `<key> <sub> [args]` | `list`, `toggle`, `up`, `down`, `reset` |
| `bar` | `BAR_COMMANDS` (same file) | `<sub>` | `on`, `off`, `lock`, `unlock`, `reset` |
| `dump` | `DUMP_TARGETS` / `DUMP_ORDER` (`core/SlashDump.lua`) | `<target> [args]` | `categories`, `statpriority`, `bags`, `item`, `pick`, `events` |
| `probe` | `SEED_COMMANDS` (`core/SeedProbe.lua`) | `seed <sub>` | `mouseover`, `vendor`, `auction`, `status`, `purge` |

**Three handler arities, and each one is forced by its grammar.** `priority` and `aio` resolve a
category before dispatching, so their handlers take `(cat, rest)` — the resolve happens once, in the
verb, and a sub-verb never re-derives it. `stat` takes `(rest)`, because its optional `specKey`
trails the sub-verb rather than preceding it. `bar` takes `()`: its five sub-verbs are complete
sentences with nothing left to parse, and so do `probe seed`'s five.

**A bare tree prints its own help, and each help is generated from the table it dispatches on** —
`priorityHelp` and `aioHelp` append the known category keys, `statHelp` explains the `specKey`
grammar, `barHelp` prints the bar's current on/off and locked state first. An unknown sub-verb prints
`unknown <verb> subcommand '<name>'` and then that same help, so a typo lands on the list of what was
meant.

**Two of them have a bare-form default rather than help.** `/cm priority <cat>` with no sub-verb
lists that category, and `/cm aio <key>` with no sub-verb lists that composite, because a naked
category name reads as "show me this one". `/cm bar` with no sub-verb **toggles**, matching how
`/cm debug` reads as a switch. `/cm dump <itemID>` is the same instinct spelled with a number: a
numeric head routes to the `item` target rather than failing as an unknown target name.

**The list sub-verbs and every dump target are reports** (the owner's ruling of 2026-11-08).
`/cm priority <cat> list`, `/cm aio <key> list` (and their bare forms) and every `/cm dump <target>`
write their body to the debug console through `KCM.DebugLog.Report` and print one chat pointer line,
`<title>: <N> lines written to the debug console. Use Copy to share it.`. Their usage and refusal
lines stay in chat and write no report, and so does every help listing, the bare `/cm dump` list
included. `/cm stat list` is three fixed lines answering one question, so it stays in chat, as does
`/cm list`. Which output goes where, and the seam: [debug.md](./debug.md#reports-chat-or-console).

**`lock` / `unlock` are top-level verbs, and `bar lock` / `bar unlock` are kept beside them**
(`slash-commands-§8`). Both are reserved verbs across the collection and both mean *lock the addon's
frames*; whether an addon registers them at all is a **MAY**, and this addon now takes it. All four
spellings share one body — `runLock` in `core/SlashCommands.lua`, published as `V.RunLock` — which
writes `macroBar.locked` through `KCM.MacroBar.SetLocked`, the same `KCM.Schema:Set` seam the *Lock
frame* checkbox and the launcher menu's *Locked* entry take. So there is one value, one `apply` and one
confirmation line, never a `KCM.locked` local beside them and never a second implementation hiding
behind the second spelling.

**This reverses an earlier decision, and the reasoning is worth keeping.** The top-level pair was
declined on the grounds that it bought the addon one fewer spelling of the same act at a cost of two
words to the player. That traded the wrong way round in practice. `/cm unlock` is what the rest of
the collection answers to (`/pfe lock`, `/pfe unlock`); it is what the bar's own tooltip sends a
player off to type; and the lookup matches EXACTLY, so the guess every other addon rewards landed
on `unknown command` here — a player who typed it got no bar movement and no clue why. The sub-tree
stays because it is the Macro Bar page's CLI parity and `/cm bar help` should still list everything
the bar can be told to do. A MAY taken is no more a deviation than a MAY declined, and neither owes
the register a row.

The top-level form is the **canonical** one: it is what the bar's tooltips (`modules/MacroBar.lua`),
the launcher's unlock reply and the README all name. Both are **feature verbs**, so they refuse while
the addon is disabled: unlocking a frame that is not drawn is not a coherent request, and the refusal
names the step the player actually needs.

Adding a sub-verb is one row in the relevant table. Adding a dump target is one `DUMP_TARGETS` entry
plus one `DUMP_ORDER` name — the order table exists so help output is stable rather than hash-ordered.

## Case-preserving parse

The library lowercases the verb and leaves the remainder alone, and every tree below applies the same
rule by calling the library's own split, `lib.SplitVerb` (read as `KCM.SlashCommands.SplitVerb`,
at call time, because `settings/Slash.lua` loads after `core/`): the sub-verb folds, its arguments do
not. Schema paths are case-sensitive
(`/cm set macroBar.buttonSize 32`), a stat `specKey` may arrive as `SHAMAN:ENHANCEMENT`, and a color is
several tokens whose internal spacing has to survive.

A bare `/cm`, empty or only whitespace, is not a verb. Since LibKa0s-Slash-1.0 minor 11 (LibKa0s
v1.38.0) the library runs the `config` row's body with an empty argument, so the settings panel opens
on its About landing page (`slash-commands-§4`). `/cm help` prints the index. Before minor 11 a bare
`/cm` printed the index, and a host with no `config` row still gets that.

## Help output convention

```
Ka0s Consumable Master v2.3.0 — slash commands (alias: /consumablemaster)
  /cm help — Show this help
  /cm config — Open the settings panel
```

The header, the alias clause, the two usage lines and the three parse refusals this addon overrides are `SLASH_STRINGS`
(`settings/Slash.lua`) — a **plain** table, deliberately not `KCM.L`. `Sl:Text` resolves an
override with `rawget` precisely so a key-echoing locale table falls through to the library's own
wording, which also means `KCM.L` could never supply these. Two of the overrides are there for a
reason worth keeping in view:

- `HELP_ALIAS` takes `(alias, slash)` from the library and this addon has only ever named the alias,
  so the second argument is dropped. Harmless — `string.format` ignores a surplus argument.
- `USAGE_GET` carries **one** `%s`, not two. `Sl:CliGet` formats it with `d.slash` alone, so a second
  placeholder is not an unused argument but a **missing** one, and `string.format` raises. A bare
  `/cm get` threw a Lua error in game for exactly as long as that line had two.

The three parse refusals, `ERR_BOOL`, `ERR_ALLOWED` and `ERR_COLOR`, keep the wording this addon
shipped before it took the library's parser: `expected true/false/on/off/1/0` with no `/yes/no`, and a
capitalized `Allowed values:`. The parsers are lib-level (`SlashParse.lua`), so these reach chat only
because `LibKa0s-Slash-1.0` minor 19 (LibKa0s v1.66.0) hands the instance's resolver to the
descriptor's `parse`, and `parseValue` passes it on. Through minor 18 they were dead strings
([#16](https://github.com/tusharsaxena/ConsumableMaster/issues/16)). SLASH-15 in
[smoke-tests.md](./smoke-tests.md) checks all three in a client.

Every line goes out through `KCM.Say` (`core/CoreSetup.lua`, over `KCM.PREFIX` from `core/Constants.lua`), the secret-safe sink: the `[CM]` tag is
unconditional and a combat secret can never raise mid-line. The printer crosses to the library as a
thunk rather than bare, because the library snapshots it at `:New`.

## While the addon is disabled, the slash surface is UNCHANGED

The addon itself is not — it stands down completely, and what that means is
[the disabled state](./ARCHITECTURE.md#the-disabled-state-is-total). The command surface is a
separate question, and the answer is that it keeps working: **the dispatcher and the settings
registration are SETUP, not features** (`slash-commands-§7`), so keeping them live costs nothing the
stand-down was trying to reclaim. The addon is inert; its command surface is not the addon.

Every reserved verb answers, and **the bare `/cm` opens the settings panel** exactly as it does when
the addon is running. That last case is the one that settled it: the standard narrowed this surface
to `enable` and `help` at v2.56.0, the owner hit `/cm` on a disabled addon expecting the panel — the
one surface from which it can be switched back on by hand — got a refusal, and v2.57.0 reversed the
narrowing. A rule that makes the off switch harder to find has misunderstood which half of the pair
it protects.

**Only this addon's own FEATURE verbs refuse**, which is `slash-commands-§2`'s SHOULD and survived
the reversal unchanged: a verb that **drives the addon's features** answers, while `enabled` is
false, on **one** tagged line naming `/cm enable`, and does nothing else. Acting is the wrong answer
twice over — the player asked for something the addon is standing down from doing, and a silent
no-op leaves them no clue why nothing happened. This addon's no-op really was silent:
`macrosEnabled()` gated the macro write pass and nothing else, so `/cm resync` while disabled ran the
pipeline and then announced *recomputed all categories.* over a pass that wrote no macro at all.

**The gate is the dispatcher library's** (`LibKa0s-Slash-1.0` minor 13), not this addon's. The host's
half is four descriptor fields in `settings/Slash.lua` — `isEnabled`, `isPerfHeld`, `brandName` and
`liveVerbs` — and nothing else. `isEnabled` is asked at dispatch time and never cached, so the command after an
`/cm enable` works. The table-level wrap this addon carried before minor 12 is gone: a second gate
beside the library's would have to agree with it about which verbs are live and about how the
refusal is worded, which is the drift the shared dispatcher exists to end.

**A perf capture's suspended arm refuses in its own words** (`slash-commands-§7`, *Which refusal, by
hold*). The perf hold stands the addon down as surely as the disabled one, while the stored `enabled`
path still says on. Since LibKa0s v1.129.0 (Slash minor 24, LIB-ABT-6) the library's gate reads both
holds: the descriptor's `isPerfHeld` (the latch's `IsHeld("perf")`) is asked at dispatch time, and
with the perf hold alone a verb off `LIVE_VERBS` answers `lib.PERF_HELD_LINE`, `Not available during
a performance capture.`, one line and nothing else, with one `[Cmd] refused <verb>: perf` line
through the descriptor's `debug` seam; with both holds taken the disabled line wins. Until that minor
this file wrapped every feature row in a refusal of its own (`holdRefusal`, CM-5), because the
library's gate knew only the disabled line; the rows now hold the bare verb bodies.
`tests/test_disabled.lua` 7h pins the string against `PERF_HELD_LINE`, and 7i that no row carries a
wrap.

**The live set is `liveVerbs`, named once as data**, and it **WIDENS** the library's thirteen by two —
it must never be used to narrow them. The thirteen are `slash-commands-§2`'s, and the reasoning is that
a player must be able to read and repair settings, and to reach the panel, while the addon is off —
which is precisely when they are most likely to need to — and `enable` above all, or the pair is
one-way:

| Live while disabled | Refuses while disabled |
|---|---|
| `help`, `config`, `version`, `enable`, `disable`, `debug`, `perf`, `diagnostics`, `get`, `set`, `list`, `reset`, `resetall`, **`dump`**, **`profile`** | `skin`, `resync`, `gc`, `rewritemacros`, `bar`, `lock`, `unlock`, `priority`, `stat`, `aio`, `probe` |

`diagnostics` joined the reserved set with `LibKa0s-Slash-1.0` minor 16 (LibKa0s v1.60.0,
`debug-logging-§14`). A literal `liveVerbs` array does not inherit the library's default, so the
word is in this addon's array by hand. It is live for the same reason `debug` is: the report reads
state and writes nothing, and a disabled addon is exactly when a maintainer needs to see its state.
Both forms answer while disabled. `/cm diagnostics` passes the gate because the word is on the list,
and `/cm debug diagnostics` passes because `debug` is. `tests/test_disabled.lua` step 7e dispatches
both. What the report prints is in [debug.md](./debug.md#the-diagnostics-report-cm-diagnostics).

`dump` is this addon's fourteenth and it is a judgment rather than a quote from the rule.
`core/SlashDump.lua`'s targets write what they find to the debug console and write nothing else,
recompute nothing and invalidate nothing, so `dump` does not drive a feature — it reports on one, which is exactly what
`debug` and `perf` are live for. Refusing it would take the diagnostic away at the one moment
somebody is asking why the addon has gone quiet.

`profile` is the fifteenth, and it is live for a different reason: it writes, but a switch is a way
back on. `profile` is not a reserved verb, so the library's `lib.LIVE_VERBS` does not carry it
(`LibKa0s-Slash-1.0` minor 17) and this addon adds it by hand. The AceDB profile callbacks survive
the disabled state on purpose, and `KCM.RegisterProfileCallbacks` re-reads the stand-down latch
before anything else, so switching into a profile whose `enabled` is true stands the addon up.
Refusing the verb would leave that route open on the Profiles page and closed from the keyboard.
`tests/test_disabled.lua` step 7f pins it.

The refusal reads `Ka0s Consumable Master is disabled — enable it with /cm enable`, with the command
gold. **The wording is the collection's, not this addon's**: `slash-commands-§7` fixes one shape for
every addon in the collection, `cli:DisabledLine()` builds it, and it MUST NOT be re-spelled per addon, per verb
or per call site — which is why it no longer goes through `KCM.L`. (The launcher no longer prints it
at all: since LibKa0s v1.58.0 its left click opens the panel in either state and its menu grays the
feature entries rather than refusing, `launcher-§2`.) It is **one line and nothing else**: no
partial work, no side effect, no second line. The rule stays a **SHOULD** in the standard — a
courtesy rather than a correctness property — and this addon takes it.

`/cm help` prints that same line immediately under its header and then the whole index. That is not
a refusal *of* `help`: the index answers in full, because the player has to be able to SEE `enable`
in the list. A **typo** is a different case again and gets `unknown command '<verb>'` plus the index
— the gate sits after the `COMMANDS` lookup, so a verb the addon ships and is standing down from is
refused, while a word it does not ship means the addon genuinely did not understand.

The cases (`tests/test_slash_store.lua`) assert **both halves**, that the verb said so *and* that it did
not act, because a case reading only the chat line passes over a verb that printed the refusal and
then did the thing anyway — which, given the silent no-op above, would look exactly like the bug. One
of them sweeps every entry in `KCM.COMMANDS`, so a verb added tomorrow is covered on the day it is
declared. `tests/test_disabled.lua` is where the surface as a whole is pinned — all thirteen reserved
verbs, the bare `/cm`, `profile`, the shape of the refusal line itself, and (step 7g) a walk of every
`KCM.COMMANDS` row, each answering or refusing as the suite's pin of the live set says.

## When the library is absent

LibKa0s is vendored, so a missing `LibKa0s-Slash-1.0` is a tampered install rather than a supported
state. It still has to behave.

`LIB_BACKED_VERBS` (`settings/Slash.lua`) names the nine verbs that actually route through the
library — `help`, `list`, `get`, `set`, `reset`, `perf`, `diagnostics`, `profile` and `skin`. Everything else is the host's own and
keeps working. The degraded notice is **computed from `COMMANDS`** rather than hand-written, so a new
verb cannot silently fall out of the "these still work" list. The line the addon used to print said
`/cm is unavailable`, which was untrue of thirteen of the nineteen verbs and told the player to stop
typing commands that worked.

The notice is not latched. A degraded install that explains itself once and then goes silent is worse
than one that answers every time — this line only ever fires because the user typed.

`degradedDispatch` (`settings/Slash.lua`) is deliberately **not** a second dispatcher: no help
renderer, no sub-command tables, no landing rows. It trims, splits, lowercases the verb, applies the
alias table and looks the verb up in `COMMANDS`, through the same split and exact lookup the degraded
arm publishes for the sub levels (`stubSplitVerb`, `stubFindCommand`) — the same five steps the library's own `OnSlash`
takes, because doing fewer would change what the same typed line means depending on whether the
library loaded. The aliases, `rewrite` → `rewritemacros` and `sweep` → `gc`, are one file-local `ALIASES` table read by both arms, because
two alias tables for one addon is the drift the convergence collapsed. A bare line runs `config` here
too, as the library's `OnSlash` does, and on this path `config` answers that the panel is unavailable. The host's sub levels still dispatch on
this arm, and their help prints plain `cmd  desc` rows — no color escape, no em dash between command
and description — because a degraded row that copied `lib.FormatRow` would be a second formatter kept
alive "just in case" (the Slash doc's degradation stub; smoke DEGRADED-8).

**No feature verb refuses on this arm, and that is a decision rather than a gap.** The gate is the
library's from minor 13 and so is the refusal line; with `libs/LibKa0s/` absent there is no builder
to call and no format string to read, so the only way to refuse here would be to hand-copy the
sentence — which is precisely the one-place rule's whole subject, for a copy that would only ever run
on a tampered install. Nothing is owed: the feature-verb refusal is a **SHOULD**, an addon that
declines it is not deviating and owes no register row, and this build has already told the player on
its own line that half the surface is missing. The **stand-down** is a MUST and is not what is
skipped here — that arm has no `LibKa0s-Lifecycle-1.0` either, so a build with no library keeps the
old stored-flag behavior in full, which is the tampered install's problem and not a supported state.

**The composed-row verbs refuse on one library-absent line** (`options-ui-§1` route (b), CM-18).
`enable`, `disable`, `lock`, `unlock`, `bar lock` and `bar unlock` write rows the library's composers
build (`enabled`, `macroBar.locked`), and on this build those rows do not exist and there is no
stand-down latch to honor a stored switch. Each one prints
`/cm <verb> is unavailable: the LibKa0s library did not load.`, the standard's sentence through the
locale (`KCM.SlashCommands.SayLibraryAbsent`, `core/SlashCommands.lua`), writes nothing and raises
nothing. Taking route (b) for `enable`/`disable` is a recorded deviation
([ARCHITECTURE.md](./ARCHITECTURE.md#documented-deviations)). `bar`, `bar on` and `bar off` write the
hand-declared `macroBar.enabled` row, so they keep working here; like every macro-bar verb they print
their success line only when `KCM.MacroBar.SetEnabled` / `SetLocked` answered true, so no write the
seam refused is ever reported as done. `profile` takes route (b) as well: with no store adapter to
trust it prints the library-absent line for `/cm profile`, whatever followed the verb, and switches
nothing, and the published `KCM.SlashCommands.CliProfile` and `ProfileSwitch` do the same.
`tests/test_slash_degraded.lua` pins all of it.

`GetLandingRows` returns an **empty** list in that state rather than a host-formatted fallback: with
LibKa0s missing the settings panel is never registered, so there is no About page to render into, and
a second formatter kept alive just in case is the divergence coming straight back.

## Adding a verb

One row in `COMMANDS`. If it needs a body of any size, the body goes in `core/SlashCommands.lua` and
is published on `KCM.SlashCommands.Verbs`; `settings/Slash.lua` stays "how `/cm` is parsed" and never
grows a second opinion about it. If it is library-backed, add its name to `LIB_BACKED_VERBS` so the
degraded notice stays true. It is **gated by default**: a new verb refuses while the addon is
disabled unless its name goes in `LIVE_VERBS` (`settings/Slash.lua`, handed to the library as
`liveVerbs`) too, which is the safe direction for an omission and is why the gate is the library
dispatcher's rather than living in each body.

## See also

- [ARCHITECTURE.md](./ARCHITECTURE.md#slash-commands) — the summary and the file split in context.
- [debug.md](./debug.md) — what `/cm debug` and `/cm dump` reach, and which output is a report.
- [schema.md](./schema.md) — the rows `/cm list`, `/cm get` and `/cm set` walk.
- [settings-panel.md](./settings-panel.md) — the panel affordances these verbs share a seam with.
- [macro-bar.md](./macro-bar.md) — what `/cm bar` is driving.
