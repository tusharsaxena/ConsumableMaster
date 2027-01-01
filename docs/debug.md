# Debug & diagnostics

The debug console, the diagnostics report, the dump targets, and the schema-driven slash CLI. All chat output is prefixed with the cyan `|cff00ffff[CM]|r` tag (`KCM.PREFIX`) — no raw `print(...)` calls.

## Toggle the debug console

`/cm debug on|off` drives `KCM.State.debug` (declared in `core/State.lua`) through the single `KCM.DebugLog.SetEnabled(on)` seam; **bare `/cm debug` toggles the console window only, leaving the flag untouched** (so capture can be armed independently of whether the window is open). The flag is **session-only** — default off, **never persisted**, and it resets to off on every login — so a session left with debug on doesn't leak into the next one. There is no `db.profile.debug`, no `debug` schema row, and no `Settings.Helpers.SetAndRefresh("debug")` path. Calls to `KCM.Debug(tag, fmt, ...)` early-return when the flag is off, so unconditional calls are safe.

The console window is drawn by **`LibKa0s-DebugLog-1.0`** (`libs/LibKa0s/DebugLog.lua`); `core/DebugLogSetup.lua` is the addon's half of it, supplying the font, the flag's home, the `[Init]` content, the printer and the panel repaints, and publishing the flat `KCM.DebugLog.*` surface. What lands on screen is a `ScrollingMessageFrame` inside `ConsumableMasterDebugWindow`, rendered in JetBrains Mono — which ships inside the vendored LibKa0s payload now and is registered with LibSharedMedia by the library, reached through the `KCM.MediaFont` seam in `core/MediaSetup.lua` — wearing the shared **Ka0s window edge** the library owns (`Core.SKIN`, applied through `Core.ApplySkin`): a flat 1px black outer border with a 1px light-gray highlight synthesized just inside it, a gold title with no line under the title bar (the gray divider that once sat there went with the LibKa0s v1.85.0 round 4 re-cut, R4-SEP: no Ka0s window draws a line under its title), a near-black fill and flat text buttons. That edge is **not** this addon's own look and is not overridden here — `core/DebugLogSetup.lua` deliberately passes no `skin`, so the console draws whatever the vendored library draws, which is what makes two Ka0s consoles sitting side by side read as one suite of addons rather than two. The Ka0s Standard specifies those values normatively (`standalone-windows`), so a change to them is a re-vendor, never an edit here. The bundled JetBrains Mono default is **standard-compliant, not a deviation**: the Ka0s Standard's `debug-logging-§2` *requires* a shipped monospace font for the debug console and names JetBrains Mono (Regular, OFL) as the reference font — a fixed-width font is needed for the aligned `<HH:MM:SS> | [tag] …` columns and Blizzard ships no monospace font object, so the standard marks the shipped console font a **sanctioned styling exception** an audit MUST NOT flag. It is not user-configurable and there is intentionally no LSM picker; the fallback, taken when LibKa0s is absent entirely, is Blizzard's `Fonts\ARIALN.TTF` — a **real client font**, deliberately, because `SetFont` accepts a path to a file that is not there, fails to load it, and the text simply does not draw. See [scope.md → Resolved decisions](./scope.md#resolved-decisions). The title bar carries a left-aligned **Debug: ON/OFF** state toggle (green ON / red OFF), the orange **Diagnostics** link just right of it, which runs the report below exactly as `/cm diagnostics` does ([The diagnostics report](#the-diagnostics-report-cm-diagnostics)), plus copy / clear / close, drawn as the collection's shared **marks** rather than as the words `Copy` and `Clear` and a `×`: `core/DebugLogSetup.lua` passes `addonName` beside `name` in the `lib:New` descriptor, which is the only thing that lets a vendored library work out which addon folder to build a texture path from. A `×` on the close, or the words back on the other two, means that field stopped arriving. From LibKa0s v1.133.0 (DebugLogWindow minor 6, LK-139) the right end reads copy, clear, a minimize mark, settings and close: the minimize mark folds the console to its title bar for the session and expands it back to the height it had, nothing saved; its expanded and folded arts are declared on the `LibKa0s icons:` line in `CLAUDE.md` because the library draws them from this addon's copy. **Copy** opens a separate read-through window for `Ctrl+C`, and its close wears the same mark for the same reason. `core/Debug.lua` routes diagnostics into it:

```lua
KCM.Debug.IsOn()      -- bool; reads the flag (DebugLog.IsEnabled, else State.debug)
KCM.Debug(tag, fmt, ...)        -- callable sink: gated, secret-safe line to the console
KCM.DebugOnce(key, tag, fmt, ...)     -- the console's log-once gate; false with no console
KCM.DebugChanged(key, tag, fmt, ...)  -- the console's log-on-change gate (whole line compared)
KCM.DebugForget(key)                  -- re-arm one key in both gates
KCM.DebugAtEnable(tag, fmt, ...)      -- a state line held until logging is turned on
                                -- read side only: core/Debug.lua publishes no Toggle,
                                -- because SetEnabled below is the single write path (debug-logging-§5)

KCM.DebugLog.SetEnabled(on) / IsEnabled() / Toggle()   -- Toggle flips the flag
KCM.DebugLog.AddLine(tag, msg) / Clear()
KCM.DebugLog.Show() / Hide() / Toggle_Window() / IsWindowShown() / ShowCopy()
KCM.DebugLog.RefreshHeader() / UpdateScrollBar() / UpdateStatus()   -- header + scrollbar + line counter (debug-logging-§11)
KCM.DebugLog.RunDiagnostics(spec) -> n                -- the debug-logging-§14 report; the stub prints one line, returns 0
KCM.DebugLog.FormatPlain(ts, tag, msg) / FormatColored(ts, tag, msg)   -- pure formatters (the library's)
KCM.DebugLog.instance                                                  -- the library instance itself
```

Every `KCM.DebugLog.*` name above is a thin forwarder onto that instance. The copy
window's frame globals are the library's — `ConsumableMasterDebugCopyWindow` and
`ConsumableMasterDebugCopyScroll` (they used to be `…DebugWindowCopy` /
`…DebugWindowCopyScroll`); the main window's global is unchanged.

`KCM.Debug` is gated on `KCM.State.debug` as its first, zero-alloc statement, and every vararg is passed through `KCM.SafeToString` before formatting — so it's safe to call unconditionally and format placeholders are always `%s` (never `%d`/`%f`, since a combat "secret" value must never hit a numeric formatter). It writes to the **console**; chat is a fallback only when the console frame is unavailable.

### Tags

The tag set is open (debug-logging-§3): `Init`, `DB`, `State`, `Event`, `Scan`, `Calc`, `Macro`, `GC`, `Set`, `Profile`, `Prio`, `Bar`, `Bus`, `Skin`, `Cmd`, plus the library's own `Debug`, `Diag`, `Launcher`, `Lifecycle`, `Cfg` and `Perf`, and the library's `[Cmd] refused …` lines. What emits each one, and when, is the [Coverage](#coverage) table below.

Every settings change logs once as `[Set] <path> = <value>` at the write seam (`LibKa0s-Schema-1.0`'s `Set`, before the row's `apply` runs); repeating passes (auto-discovery, recompute) coalesce to one `[Scan]` / `[Calc]` summary line per pass instead of one line per item.

A **bulk reset** is one line, not one per row (`debug-logging-§10`). Inside `Helpers.Bulk(act, scope, fn)` (or `Helpers.SetManyAndRefresh(entries, { bulk = { act, scope } })`), every write still validates, stores and runs each row's `apply`, but the seam only tallies the rows whose value changed. When the act closes it logs `[Set] <act> <scope>: N rows`. A nested bracket folds into the outer one. A raising act still logs its one line, ending ` (stopped by an error)`, before the error propagates: `[Set] reset Macro Bar page: N rows (stopped by an error)`. A profile handler's line silences any bracket open around it (the seam's `ConsumeResetCount`), so a profile reset or copy run inside one is still one line in total. The acts:

| Act | Line |
|---|---|
| Macro Bar page **Defaults** | `[Set] reset Macro Bar page: N rows` |
| General page **Defaults** | `[Set] reset General page: N rows` |
| Macros page **Defaults** (every tab, after its confirm popup) | `[Set] reset Macros page: N rows` |
| Macros page **Reset category…** on a composite, and `/cm aio <key> reset` | `[Set] reset category <KEY>: N rows` |
| **Reset all settings** / `/cm resetall` (`KCM.ResetAllToDefaults`) | `[Set] reset profile '<name>' to defaults: N rows`, from the `OnProfileReset` handler, N counted by the seam's `ResetCounted` before the reset; the session sweep runs under `Helpers.MuteSetLog` |
| An AceDB profile copy | `[Set] copied profile 'A' → 'B'`, from the `OnProfileCopied` handler |
| An AceDB profile switch | `[Profile] switched to '<name>'`, from the `OnProfileChanged` handler. It is not a `[Set]` line, but it silences an open bracket the same way |

N counts only rows whose stored value changed, so a Defaults press on a page already at defaults logs `0 rows`. Single-row resets (`/cm reset <path>`, Reset slot order, the Stat Priority page's Defaults) keep their one `[Set] <path> = <value>` line, and the registry resets keep their `[Prio]` line.

The `DebugLog.SetEnabled` seam prints a **color-coded** chat ack through `KCM.Say` — `debug logging |cff40ff40ON|r` (green) / `|cffff4040OFF|r` (red) — matching the title-bar `Debug: ON/OFF` toggle so the flag reads identically in chat and on the console (debug-logging-§5).

Don't introduce raw `print(...)` calls. Three sanctioned output paths:

- `KCM.Say(fmt, ...)` (`core/CoreSetup.lua`, built on `LibKa0s-Core-1.0`) — the single secret-safe chat seam for all one-shot output: slash acknowledgments and refusals, help, a report's one pointer line, and one-shot warnings (oversized macro body, give-up notice on flush failure, etc.). Always prepends `[CM]`; pass a finished string or a format string + args that each get secret-stringified. `core/SlashCommands.lua`'s `say` is just `local say = KCM.Say`.
- `KCM.Debug(tag, ...)` — gated diagnostics into the console.
- `KCM.DebugLog.Report(tag, title, fn)` — an ungated report into the console, with one chat pointer line ([below](#reports-chat-or-console)). The library's `D:Report`.
- `KCM.DebugLog.Serialize(value, opts)` — a value as report lines, `lines, truncated`, written nowhere. The library's `D:Serialize`; the stub answers one line.
- The only literal `print(...)` in the addon is `KCM.PREFIX` embedded in generated macro-body `/run print(...)` strings (`modules/MacroManager.lua`, `defaults/Categories.lua`) — that runs in the player's macro, not the addon.

## Coverage

What the log carries, by tag, so a pasted log can be read back into what happened (debug-logging-§8), and what it deliberately holds back (debug-logging-§9). Every line below is one gated `KCM.Debug` call with its string-building behind the gate, except the library's own ungated lines, which are marked. Logging is off after every `/reload`, so login's own event lines (the first `PLAYER_ENTERING_WORLD`, a stand-down taken at login) never render; `[Init]` on enable reports the state they left. Two login lines are kept because nothing else says them: a schema upgrade (`[DB]`) and the stale sweep (`[GC]`) go through `KCM.DebugAtEnable`, so they wait and land once, the first time logging is turned on.

**Which lines are the library's.** From LibKa0s v1.65.0 four modules write their own decisions into this log, through the gated sink each descriptor is handed as `debug` (debug-logging-§4, *The library's own lines*): the slash dispatcher's refusals (`[Cmd] refused …`, `settings/Slash.lua`), the stand-down latch's edges (`[Lifecycle]`, `core/LifecycleSetup.lua`), the options panel's combat lock (`[Cfg]`, `settings/OptionsSetup.lua`) and the launcher (`[Launcher]`, `core/LauncherSetup.lua`). The addon writes **none** of those lines itself, and no host line restates one: each refusal or edge is one line. The `Emitted by` column names the library where the line is its; `tests/test_librarylines.lua` pins each one landing here once, and the host's old copy not at all.

| Tag | Emitted by | When |
|---|---|---|
| `Debug` | the library (`LibKa0s-DebugLog-1.0`) | `logging enabled` / `logging disabled` at each `/cm debug on\|off` or header-toggle edge. The disable line is ungated. |
| `Init` | `core/DebugLogSetup.lua`'s `initSummary`, emitted by the library | Once per debug-enable, straight after the `[Debug]` bracket: addon + version, schema version, active profile; then, only when there are any, `rejected events: …`, `stood down (holds: disabled, perf)` and `missing libraries: …` (the optional LibKa0s majors and third-party libraries the addon degrades without). The two last clauses are debug-logging-§8's stand-down and dependency lines: a stand-down taken before logging was on has no `[Lifecycle]` line to show it. |
| `DB` | `core/Database.lua` `reportMigrations` | A schema migration that actually ran (account, and the named profile). Nothing when no version moved, and nothing for a profile just made (a first login, a new or reset profile), whose steps had nothing old to upgrade. A login's line waits for logging to be turned on (`KCM.DebugAtEnable`). |
| `Lifecycle` | the library (`LibKa0s-Lifecycle-1.0` minor 3) through `core/LifecycleSetup.lua`'s `debug` | The addon's stand-down edges, one line each, written before the callback runs: `stood down: added <hold> (holds: <set>)` when the first hold is taken (`disabled` for `/cm disable`, the Enable checkbox or a profile switch into a disabled profile; `perf` for a perf capture's arm B), `stood up: released <hold> (holds: none)` when the last one goes. A call that fires no edge (a second hold, a profile that agrees) writes nothing. |
| `State` | `core/LifecycleSetup.lua` `traceTeardownHeld` | `stood down: bar teardown held for combat`, after the `[Lifecycle]` edge of a stand-down taken mid-fight: the one thing about the edge the latch cannot know. Its finish is the `[Event] PLAYER_REGEN_ENABLED … stood down: held bar teardown finished` line. |
| `Event` | `core/ConsumableMaster.lua` `traceEvent` | One line per client event that changes what the addon writes, `[Event] <EVENT> lockdown=<bool>` then the event's fields: `ADDON_RESTRICTION_STATE_CHANGED … type=<n> active=<0\|1\|2> rewrite=yes\|no`; `PLAYER_ENTERING_WORLD … login=<bool> reload=<bool>` (a zone-in, a portal, an instance); `PLAYER_REGEN_ENABLED … flushed=<n> held=<m>` (held macro writes applied, and still held: a non-zero `held` after a fight is a hold that did not flush), or `… stood down: held bar teardown finished` when a mid-fight stand-down completes; `PLAYER_SPECIALIZATION_CHANGED`; `PLAYER_EQUIPMENT_CHANGED … slot=16\|17` (other slots change no pick and log nothing). The bag, item-info, learned-spell and cooldown events log nothing here: `[Scan]` and `[Calc]` name their reason, and the cooldown pair only repaints swipes. Combat's start has no line: writes defer lazily, and all it does is repaint the opacity of empty buttons; the first held write says so. |
| `Scan` | `core/ConsumableMaster.lua` `traceScan` | One summary per discovery pass, `reason=<r> scanned N items, M new. Scanned=[…]. New=[…]` (world entry, bag update, stand-up, resync, a reset). On a **repeating** reason (`bag_update_delayed`, `item_info_received`) it is change-gated: a pass whose item set and finds match the last line logged writes nothing, and the next one that differs ends `(after N unchanged passes)` (`(after 1 unchanged pass)` for one). A single bag item whose info arrived late logs `discovered <CAT> id=<id> (reason=item_info_received)`. |
| `Calc` | `core/ConsumableMaster.lua` `traceCalc` | One summary per recompute pass, `reason=<r> rewrote W/T (skipped S[, held H][, failed F])`, `held` being writes queued for combat's end and `failed` writes the client refused (a full macro quota), neither counted as rewritten. A pass that wrote something always logs, and so does every pass on an edge reason (a spec change, a command, a profile act). A **no-write** pass on a repeating reason is change-gated like `[Scan]`, with one gate per reason, so bag updates and item-info events taking turns are one line each. `<CAT> passed over: <id> (<reason>), …` after a pass names what is in the bags and cannot be picked, and why: `level 80 < 90`, `blocked`, `fits blade weapons only`, `no weapon equipped`; change-gated per category, ten items and then `(+N more)`. `skipped writes (disabled): reason=<r>` while the addon is stood down. A pass asked for in combat writes `deferred to regen: reason=<r>` instead (change-gated on a repeating reason, PF-CM-01), and the one pass at regen names them all, `reason=regen_deferred:<r1>+<r2>`. |
| `Macro` | `modules/MacroManager.lua`, `core/ConsumableMaster.lua` | Every write that lands, `<name> created\|edited item=<pick> icon=<fileID>` (`item=nil` is the empty-state body; a macro with no one item says `picks=` instead: a combined macro `picks=HS:5512 FOOD:900003`, or `picks=none`, and the weapon macro `picks=16:<item> 17:<item>`; icon `134400` lets `#showtooltip` draw, and the empty icon is `KCM.EMPTY_ICON`: `7704166`, the cooking pot, on Retail and `134328`, `inv_misc_note_02`, on WoW Forever); an oversized body, `<CAT> body exceeds 255 bytes: <body>`, **change-gated per category on the body** (the check runs before the unchanged early-out, so it would otherwise repeat on every pass the oversized pick stays picked; it logs again once the body changes or has fit); a refused write, `<name> failed — <err>` (an `EditMacro` / `CreateMacro` failure or a full account quota), **once per distinct (macro, error)**, since a refused write stores no fingerprint and every pass retries it; `held N write(s) for combat: KCM_…` after a pass, **once per change of the queue** (never one line per macro: a forced rewrite in combat used to print fifteen `deferred … (combat)` lines per pass); a queued write failing on replay, `flush of <name> failed (attempt n of 3): <err>`, and a category's recompute raising, `<CAT> recompute failed: <err>`, each once per distinct error; `dropped <name> after N attempts`; `forced rewrite: cleared …` from `InvalidateState`; `marked N macro(s) stale for one forced rewrite` from `MarkAllStale`; and on Retail `KCM_POISON left as it was: applied poisons unreadable` (`modules/Poison.lua`), once until they can be read again. |
| `GC` | `modules/Selector.lua` `reportSweep` | The stale-discovered sweep, only when it removed something. Login's sweep waits for logging to be turned on, like `[DB]`. |
| `Set` | `LibKa0s-Schema-1.0` at `Helpers.Set`; the profile handler | Every settings write, `<path> = <value>`; a bulk act's one `<act> <scope>: N rows`; `reset profile '<name>' to defaults: N rows`; `copied profile 'A' → 'B'`; `deleted profile 'A'`. Only writes: a refused write is a `[Cmd]` line. |
| `Profile` | the profile handler | `switched to '<name>'`. A switch rewrites no rows, so it is not a `[Set]` line ([profiles.md](./profiles.md)). |
| `Prio` | `modules/Selector.lua`; the priority pages | Registry mutations (`add` / `block` / `move` / `reset`); the drag handle's grab and drop; the library's `bound N rows, M built, boundary=B` for a list, change-gated per list (`KCM.Settings.ListDebug`); `paint <CAT> rows=N spec=<key>` when a Macros page draws its list, change-gated (an open page repaints after every pass, and an unchanged list says so once). |
| `Bar` | `modules/MacroBar.lua`, `modules/MacroBarFlyout.lua`, `settings/MacroBarSlots.lua` | `update held for combat` / `flyout rebuild held for combat` / `position reset held for combat` on the not-held → held edge only, and `flushed the held update` at regen; whether the bar shows and why, when that moves: `hidden: visibility never`, `hidden: macroBar.enabled is off`, `hidden: the addon is stood down`, `shown: always, 16 slots`, `by combat: show in combat, 16 slots` (`MacroBarModel.VisibilityResult`; `unlocked` is added where the unlocked bar changes the answer); `<CAT> flyout capped at N of M available`, once per change of that slot's cap or count; the slot drag handle's grab and drop; the library's `bound N rows, M built, boundary=B` for the Buttons tab's slot list, change-gated like the priority lists' (`KCM.Settings.ListDebug`). |
| `TIMING` | the library (`DebugLogTiming`, `LibKa0s-Stepper-1.0`) through `settings/Category.lua` | `macros:<TAB> (first): <n> ms …` for the Macros page's first draw (against the 50 ms budget) and one line per tab change (against 16 ms), `(first)` only on that tab's first of the session; none for a redraw of the tab on screen. `macros-list …` when a long tab's stepped rows finish building, and one for any step well over its budget. [performance.md](./performance.md) has the budgets. |
| `Bus` | `core/Bus.lua` | A bus registration the client refused on stand-up. |
| `Skin` | `core/SkinSetup.lua` | `picker held: in combat`, once when the first-run skin picker waits for a fight to end. |
| `Cmd` | `settings/Slash.lua`, `settings/Panel.lua`, the pages; the library (`LibKa0s-Slash-1.0` minor 18) for `refused …` | Every slash command as typed, `/cm <line>`. **The dispatcher's refusals are the library's**, one line after the command, `refused <verb>[ <arg>]: <guard>`: a feature verb while stood down (`refused bar: disabled`), an unknown verb (`unknown verb`), `get` / `set` / `reset` usage and not-found, a value `/cm set` cannot parse (`parse (…)`), a write the schema refused (`write refused (…)`), a reset with no default, and the `profile` verb's unavailable, already-current, in-combat and unknown-profile refusals. **The addon's own refusals, naming the guard**: `refused <verb>: <guard>` for what `priority`, `stat`, `aio` and `bar` decide themselves in `core/SlashCommands.lua` (`refused priority food add: not an item or spell id`, `refused stat reset: no override`); `<what> refused: in combat` for the global reset, the General page's maintenance buttons, a macro-bar slot move or hide, a bar reorder and a macro drag to the action bar; `<path> refused: <rule>` for a write the schema rejected from the panel; `refused <verb>: perf` for a feature verb typed during a perf capture's suspended arm (the library's since `LibKa0s-Slash-1.0` minor 24, through the descriptor's `isPerfHeld`). **Errors caught** by the settings layer's `pcall`s (a row's `apply`, a page's Defaults, a button, an icon button), `<site> failed: <err>`, once per distinct error. |
| `Cfg` | the library (`LibKa0s-Options-1.0` minor 27) through `settings/OptionsSetup.lua`'s `debug` | The options panel's combat lock: `<what> refused (in combat)` for a write, a page's Defaults, a button, a toggle, a tab or rail switch and the other acts it covers, **once per text per combat** (a slider dragged in combat is one line); `register parked (in combat)` and `register flushed (combat ended)` for the settings category's combat park; `opened` and `open refused (in combat)` for the panel itself. A refusal the lock makes never reaches the page's own handler, so it has no host `[Cmd]` line beside it. |
| `Launcher` | the library (`LibKa0s-Launcher-1.0` minor 5) through `core/LauncherSetup.lua`'s `debug` and `debugAtEnable` | The launcher's own diagnostics. Its four **state** lines, written by `Register` at login while logging is still off (`LibDataBroker-1.1 absent; no launcher`, `LibDBIcon-1.0 absent; broker plugin only`, `descriptor.minimap answered no table; no minimap button`, `registered`), go to `debugAtEnable`, which holds them on the console's at-enable queue (`KCM.DebugAtEnable`) and writes them **once**, the first time logging is turned on, after the `[Init]` summary. Its event lines go to `debug`. |
| `Perf` | `LibKa0s-Perf-1.0` through `core/PerfSetup.lua` | The capture's lifecycle, ungated (a run the player started reports itself). |
| `Diag` | the library's diagnostics report | The report's markers, ungated ([below](#the-diagnostics-report-cm-diagnostics)). |

**The quiet steady state.** Three kinds of repeating path, and how each is kept quiet: the per-view lines (`[Prio] paint`, a list's `bound N rows` under `[Prio]` or `[Bar]`, `[Bar] … capped`) and the combat queue's `[Macro] held …` are **change-gated** through the console's own gate, `KCM.DebugChanged` (`core/Debug.lua` over `LibKa0s-DebugLog-1.0`'s `DebugChanged`, from LibKa0s v1.65.0); the pass summaries on a repeating reason (`[Scan]`, no-write `[Calc]`) and the oversize line (`[Macro] <CAT> body exceeds …`) go through the same gate, which since LibKa0s v1.129.0 **counts** the calls it held back: `core/DebugLogSetup.lua` passes `unchangedSuffix = true` (DebugLogGates minor 2), so the line that finally writes ends `(after N unchanged passes)`, on these lines and on every other `DebugChanged` line above. The addon keeps no gate of its own (its counted `KCM.DebugQuiet` was retired at that re-vendor, CM-17); the bar's holds (`[Bar] … held`) log on their **edge**; and an error a repeating path catches is logged **once per distinct error**, through `KCM.DebugOnce`. Every one of them is re-armed on each debug-enable and on each **Clear** of the console (the library re-arms its gates and their held count itself), so a new logging window or a cleared console starts by showing the current state. The console's `(xN)` repeat folding is not relied on for any of this. The Macros page's `[TIMING]` line is held by the tab it last timed (`ctx.__timedTab`), not by a gate, so AIO Health, AIO Mana and Poison, which redraw whole on every pass, stay quiet while open; a **Clear** does not bring the line back, a tab change does. A color or slider drag stores, applies and logs at most every 50 ms: `settings/OptionsSetup.lua` hands the library `scheduleTimer`, through `KCM.After`. `tests/test_debugcoverage.lua` pins each rule with a repeat-N-times case.

## Not traced on purpose

These repeat for as long as the bar is on screen, change nothing the addon stores or writes, and would bury the lines above:

- The cooldown repaint (`SPELL_UPDATE_COOLDOWN` / `BAG_UPDATE_COOLDOWN`).
- The bar's fade tick.
- The flyout's idle poll.

## Reports: chat or console

The owner's ruling of 2026-11-08, since built collection-wide as LibKa0s's `D:Report` and `D:Serialize` (DebugLog minor 23, LibKa0s#79); this addon's own seam was the reference for it.

| Output | Goes to | Verbs |
|---|---|---|
| Acknowledgment or short answer (one or two lines confirming an action or answering one question) | chat | `set`, `get`, `version`, `resync`, `priority <cat> add`, `stat list`, … |
| Refusal or error: combat, unknown verb, usage line, disabled, library missing | chat | every verb, including a report verb's own usage and refusal lines |
| Help | chat | `/cm`, `/cm help`, the bare `/cm dump` target list, `/cm priority`, `/cm stat`, `/cm aio`, `/cm bar help` |
| `/cm list` | chat | the owner's choice |
| **Report**: a multi-line read-out the player asks for to inspect or share | **debug console** | every `/cm dump <target>`, `/cm priority <cat> list` (and bare `/cm priority <cat>`), `/cm aio <key> list` (and bare `/cm aio <key>`), `/cm probe seed status` ([seed-probe.md](./seed-probe.md)) |
| The diagnostics report | debug console | `/cm diagnostics`, through the library (unchanged) |

**The seam.** Every report goes through `KCM.DebugLog.Report(tag, title, fn)` in `core/DebugLogSetup.lua`, a forwarder onto LibKa0s's `D:Report` (DebugLog minor 23, LibKa0s#79). `fn(out)` writes the body through `out`, one call per line; a refusal says itself through `KCM.Say` and writes nothing through `out`, and a run that wrote nothing writes no report and no pointer. Otherwise the seam writes a header line naming the command (`/cm dump bags`), then the body, under the report's tag (`Dump`, `Priority`, `AIO`, `Probe`; debug-logging-§3), through `D:Add`, the console's **ungated** append: a report is not a trace, so it lands whether or not logging is on. Then it shows the console if it is hidden, and prints exactly one chat line, `<title>: <N> lines written to the debug console. Use Copy to share it.`, where N counts the header. A body that raises keeps the lines it wrote, adds one `<title> failed: <err>` line and still points; a report is capped at the library's diagnostics cap (1200 lines) with a `<title> truncated: N line(s) omitted` line. Without LibKa0s (the degraded stub) the same seam prints the body to chat as before, with no pointer line. The color codes a report row carries (`[owned]`, `[on]`, the `<-- pick` marker) are kept, so the console draws the rows as chat did.

**The table serializer.** `/cm dump categories`, `statpriority`, `bags` and the `item` report's cached entry render a whole table. They used to call Blizzard's `DevTools_Dump`, which prints to the chat frame (the bare `[7005]=1,` lines), and fell back to a hand-written row when `Blizzard_DebugTools` was not loaded. They render through LibKa0s's `D:Serialize` (`KCM.DebugLog.Serialize`), ported from this addon's own serializer, through a four-line adapter in `core/SlashDump.lua` (`KCM.SlashDump.Serialize(out, value, indent)`, published for the suite) that writes its lines into the report: sorted keys (numbers, then strings), nested tables indented two spaces per level, `key = value` one per line, strings quoted, secrets as `<secret>`, functions as `<function>`. It stops at 400 lines and 6 levels and marks a cycle `<cycle>`. Without LibKa0s the stub answers one line, `<table>` for a table, so a degraded `/cm dump bags` prints `<table>` in chat where its rows would be.

**The lift (done, AD-79-CM).** The library took the header's slash from the descriptor, the pointer line from its strings (`REPORT_WRITTEN`) and the serializer whole, so `DL.Report` is `return D:Report(tag, title, fn)` and the local walker is gone. The degraded arm stays: with no library there is no `D`, and it is the library-absent arm the library's docs prescribe (the body in chat, no pointer). `tests/test_slash_report.lua` pins the routing and the forwarding.

## Dump internals

`/cm dump <target>` — inspect runtime state. Every target is a report ([above](#reports-chat-or-console)): its body goes to the debug console. `DUMP_TARGETS` in `core/SlashDump.lua` is the single source of truth; adding a row (plus its `DUMP_ORDER` name) makes it appear in `/cm dump` help automatically.

| Target | What it shows |
|--------|---------------|
| `categories` | The full `KCM.Categories.LIST`, serialized: each row's key, macro name, display name, spec-awareness flag and the rest of its fields. |
| `statpriority` | Current spec's stat priority (primary + ordered secondary on Retail, the `ranked` list on WoW Forever), with classID / specID / specKey. On WoW Forever the spec is the talent tree: `specID` is the tree index and the key reads `<classID>_t<tree>` (CM-51). |
| `bags` | `BagScanner.Scan()` output as `[itemID] = count`. |
| `item <id>` | The header, instant info and classification, usability, the cached parse (serialized) and the raw tooltip lines (pattern-debugging view). Shows `pending: tooltip data not yet loaded` if the data hasn't hydrated yet. |
| `events` | Every client event in `KCM.EVENTS` with its handler and its state: `registered`, `rejected` (the client refused the name; it is in `KCM.RejectedEvents`), or `off (addon disabled)` while a hold has the addon stood down. |
| `pick <catKey>` | The effective priority list with per-entry Ranker scores, an `[owned]` tag for entries you actually have, and a `<-- pick` marker on the winner. Composite catKeys (`hp_aio` / `mp_aio`) print the configured order, per-sub-cat picks, and the assembled macro body. |

`<catKey>` is case-insensitive (`flask`, `FLASK`, `hp_aio` all work).

## The diagnostics report (`/cm diagnostics`)

A trace says what the addon did; the report says what it was working with. `debug-logging-§14` makes it a MUST, and the point is that one Copy carries both: turn logging on, reproduce the problem, run the report, press **Copy**. The README's `## Reporting a bug` gives players the same steps.

**Two forms, and no third.** `/cm diagnostics` (a `COMMANDS` row, right after `debug`) and `/cm debug diagnostics` (a word of the `debug` verb) run the same report, and so does the long alias, `/consumablemaster diagnostics`. The `debug` handler in `settings/Slash.lua` tests `diagnostics` **first**, in any case, before `on` / `off` and before the window toggle. Nothing else runs it: `/cm debug diag`, `/cm debug dump` and every other `debug` word just toggle the window, as any unknown word always has, and there is no `diag` or `dx` row. `/cm dump` is the separate `dump <target>` namespace above and does not run the report. `diagnostics` is on the live set, so both forms answer while the addon is disabled ([slash-dispatch.md](./slash-dispatch.md#while-the-addon-is-disabled-the-slash-surface-is-unchanged)).

**It appends, and it turns logging on for the session.** The report goes through `KCM.DebugLog.RunDiagnostics`. When logging is off, the run first turns it on through the one seam, `SetEnabled(true)`, before it writes a line: the header goes green `Debug: ON`, and `[Debug] logging enabled` and the `[Init]` summary land above the begin marker. It never turns logging off, so a second run adds no second enable line, and the flag stays session-only, so a `/reload` turns it off again. `core/DebugLogSetup.lua` does not set the descriptor's `diagnosticsEnablesLogging = false` opt-out. The report itself still writes with the library's ungated `Add`, and its sections only read state: none of them touches `KCM.State.debug`. Nothing it reaches calls `Clear()`: the trace you just reproduced stays above the begin marker. If the console is hidden the report opens it, and then prints one chat line with the line count that tells you to press Copy.

**Who writes what.** The library (`libs/LibKa0s/DebugLogDiagnostics.lua`) writes the two markers, `[Diag] ==== Ka0s Consumable Master diagnostics begin ====` and `... diagnostics end: N line(s) ====`, with N counting both markers. It also writes the identity header: the `[Init]` summary, the client build, the locale, the logging flag, `InCombatLockdown()` and `UnitAffectingCombat("player")`, and every LibKa0s file running in the client with its minor. Beyond that it owns the per-section `pcall`, the cap and the escape strip. `core/DebugLogSetup.lua` hands it `brandName` and a `diagnostics` function, which asks `core/Diagnostics.lua` for its sections when the report runs, not at load. What follows is this addon's half, in this order:

| Section | Tag | What it prints |
|---|---|---|
| `state` | `State` | Stored `enabled`, whether the addon is stood down, the Lifecycle holds; the schema version (global, profile, code) and the active profile; the perf harness flags; rejected client events. |
| `settings` | `Set` | The schema row count, then every row that differs from its default as `path = value (default)`. Four rows print even at their defaults: `enabled`, `macroBar.enabled`, `macroBar.locked`, `global.minimap.shown`. |
| `spec` | `Spec` | Class, spec, spec key and name; how many specs have a stored stat-priority override; the active spec's primary and secondary order, and whether it is an override. |
| `tooltip cache` | `Tip` | Entry, pending and unsupported counts, and the pending ids. It comes before `categories` on purpose: ranking goes through `TooltipCache.Get`, which can resolve a pending entry, so this is the cache as the session left it. |
| `categories` | `Cat` | One nested block per category in `KCM.Categories.LIST`: macro name, spec-aware and composite flags; the stored edits as counts plus the added, blocked and pinned ids; the effective priority's size and its **top five** with score and owned flag, then up to ten more entries that are owned; an owned entry the pick cannot use ends `skipped=<reason>` (`skipped=level 80 < 90`); a composite's in-combat and out-of-combat refs, `(off)` where a ref is switched off, and `picks now: HS=… FOOD=…`, what each part would use; for the rest, the pick **as the macro wrote it**. |
| `weapon enchant` | `Wpn` | Each hand's weapon and slot affinity, and the `item -> slot` uses the written weapon-enchant body carries. |
| `macros` | `Macro` | Account macro slots used; one row per managed macro (exists, index, item, icon, category, body size in bytes); the combat queue, one row per pending write; the oversized-warning gate; the give-up record; the recompute debounce; the recompute a fight deferred to regen (PF-CM-01: its reasons, or `none`). |
| `macro bar` | `Bar` | Why the bar is hidden when it is (stood down, or `macroBar.enabled` off); the saved and live anchor; shown, visible, scale and alpha; whether a combat-deferred apply is pending; `visibility result: hidden (visibility never)`, what the settings add up to; the visibility settings; the slot order and the shown slots. |
| `bags` | `Bags` | Distinct items and the total count from `BagScanner.Scan()`. |
| `events` | `Events` | The `/cm dump events` rows, built by the same `KCM.SlashDump.EventStates()`. |
| `timing` | `TIMING` | The library's timed opens and transitions (`DebugLogTiming`, `performance-§13`), through the console's `TimingSection`: one line a timed label with its count and its first, last and largest time, the Macros page's first draw and its tab changes among them (a redraw of the tab on screen is not timed), or `no timed opens this session`. |

Every section runs under its own `pcall`, and so does each category's block, so a raise costs one line (`section <name> failed: <err>`) and the report carries on. Stored configuration prints the same whether or not the addon is stood down. What the stand-down released says so: the `state` line reads `stood down=yes`, and the bar section reads `bar hidden: the addon is stood down`.

**Caps.** The report never goes over `min(lib.DIAG_MAX_LINES, lib.MAX_BUFFER - 100)` lines, markers included. That is 1200 today, against a 3000-line console, so the report cannot push itself out of the buffer. Each id list stops at 40 entries (`lib.DIAG_MAX_PER_LIST`) and shows the rest as `(+N more)`. A priority list prints its top five and at most ten owned entries below them, then `(+N more owned)`, never the whole list; the entry count is on the line above them. When a cap cuts something, the line before the end marker reads `truncated: N line(s) omitted, per-list caps hit=yes|no`.

**What it deliberately does not read or call.** The report is read-only. `tests/test_diagnostics.lua` pins that with a before-and-after comparison of the stored tree and spies on every write path.

- No write of any kind: no setter, no `EditMacro` / `CreateMacro`, no `Recompute` / `RequestRecompute`, no `MacroBar.Update` / `Refresh` / `SetEnabled`, no `Show` / `Hide`, no Lifecycle hold, no event registration, no timer.
- No `Selector.PickBestForCategory` / `PickBestForSlot`. Their level gate asks `TooltipCache.IsUsableByPlayer` about entries that may still be pending. The pick is read from `macroState`, as the macro wrote it. A combined macro stores none, so its `picks now` walks the same read-only priority, and `Selector.SkipReason` gives the level reason through `TooltipCache.LevelReason`, which answers nothing for a pending entry.
- No `Selector.GetBucket` for a spec that has no bucket yet, because that call creates one in the profile. That category is ranked from its seed list instead, which is what `GetEffectivePriority` returns for an empty bucket.
- No cooldown numbers. They are secret in combat and a bug report does not need them.
- No protected API, so the report is safe in combat. Every value goes through `SafeToString`, every line's format is `%s`-only, and every number that could be secret (the macro counts, the macro index, scores, bag counts) is tested with `out:readable` before any arithmetic or comparison. The one numeric format, a score's `%.1f`, runs only after that test passes. A value it cannot read prints as `unreadable` or `<secret>` instead of raising.

Nothing is redacted, because players send the report to the maintainer privately. Color, texture and hyperlink escapes are stripped so the Copy text is clean. The body is English diagnostic text and does not go through `KCM.L`, like every trace line; only the chat line after it is localizable.

With LibKa0s absent, the stub's `RunDiagnostics` prints one line, `/cm diagnostics is unavailable: the LibKa0s library did not load.`, writes nothing and returns 0. A few hundred report lines printed to chat would be worse than no report.

## Measure what the addon costs (`/cm perf`)

`/cm perf` opens a seven-step panel driving `LibKa0s-Perf-1.0` (`core/PerfSetup.lua`). It is an **A/B capture**, not a profiler: you pull once with the addon live and once with it suspended, and it reports the difference in ms-per-frame.

The protocol, in order: **start** → **measure A** → pull → **measure B** → pull → **finish** → **report** (or **dump** for one line of JSON to paste into an issue). Recording opens automatically when combat starts and closes when it ends; Blizzard's own Stopwatch is driven as the on-screen indicator, so it will appear during a run.

Two things worth knowing before you run one:

- **During arm B the addon is deliberately inert** — every event is unregistered and the macro bar is hidden. `finish` and `cancel` both restore it; nothing else does. If you walk away mid-run the addon stays quiet until you run one of them or `/reload` (the state is session-only).
- **What it can and cannot see.** Recording only accrues in combat, and this addon's most expensive work is deliberately *out* of combat — the flyout rebuild is skipped in combat, `MB.Update` defers wholesale, and macro writes wait for regen. What the capture does catch is the cooldown repaint, which rides `SPELL_UPDATE_COOLDOWN` / `BAG_UPDATE_COOLDOWN` and walks every bar button plus every shown flyout row. That is the `cooldown` bucket, and it is the reason the harness is worth having.

Two buckets are instrumented: `cooldown` (`modules/MacroBar.lua`, `MB.RefreshCooldowns`) and `recompute` (`core/ConsumableMaster.lua`, `Pipeline.Recompute`). Both gate on `KCM.Perf.on` and cost two table lookups when idle. `Note()` records unconditionally, so an ungated bracket would accumulate outside any window and poison the next report — `tests/test_perfsetup.lua` pins the gates.

`recompute` is usually **absent** from a report, and that is correct rather than broken: nothing triggers a recompute in a plain dummy fight. To make it appear, loot something during arm A.

### The buckets and the delta answer different questions

`deltaMsPerFrame` is **not** the sum of the buckets, and it is not meant to be. Reconcile them before drawing a conclusion from either.

The **buckets measure Lua**, bracketed at named call sites. The **delta measures everything** — because `suspend()` unregisters every event *and* hides the macro bar, so arm B is missing the addon's Lua **and its sixteen rendered buttons**. Frame drawing is not Lua, so no bucket can ever see it, yet it lands squarely in the delta. That is a real cost of running the addon; it is just not one you can optimize in code, and it is not attributable to any bracket.

A gap between the two is therefore expected. A *large* gap usually means the environment, not the addon. The first in-game capture (2026-08-01, v1.5.0) is the worked example:

| | |
|---|---|
| reported delta | +0.41 ms/frame (≈ 56 ms/s) |
| `cooldown` bucket | 0.80 ms/s — 0.0059 ms/frame, 502 calls, 0.065 ms mean |
| ratio | ~70× |

Two 40-second fights minutes apart in Silvermoon City, with frame counts 40 apart per second (5529 vs 5951). City population and ambient draw load swing more than the 6% fps difference on their own, so almost all of that delta is venue, not addon.

**So: trust the buckets for "what does this addon's code cost" — the answer is ~0.08% of wall time — and treat the delta as an upper bound that includes rendering and noise.** For a delta worth quoting, capture in an empty zone, back to back, and repeat it; if the number does not fall toward the buckets, the bar's draw cost is the remainder.

Captures persist in their own SavedVariables global, `ConsumableMasterPerfDB` (a ring of the last 10), separate from `ConsumableMasterDB`. They flush on `/reload` or logout like any SavedVariables.

## Force a resync

`/cm resync` — invalidates `TooltipCache`, re-runs auto-discovery against bags, then runs a direct (non-coalesced) `Pipeline.Recompute`. Use after editing a scorer / classifier / tooltip pattern to force a fresh evaluation.

`/cm rewritemacros` (alias `/cm rewrite`) — clears `macroState` + `pendingUpdates` + the oversized-warning gate via `MacroManager.InvalidateState()`, then runs `Pipeline.Recompute` so every macro is re-issued unconditionally. With debug logging on, the clear leaves one `[Macro] forced rewrite: cleared <n> macro fingerprint(s) and <m> queued write(s)` line in the console. Use when an action-bar icon looks stale (some bar frameworks cache `GetActionTexture` results across an `EditMacro`; a `/reload` after the rewrite forces a re-query).

## Schema-driven slash UX (KickCD parity)

Scalar settings live as rows in `KCM.Settings.Schema` (the array is created in `settings/Panel.lua`; the page files append to it). Each row drives both its panel widget (rendered by `Helpers.RenderField`) AND the slash CLI. The four verbs are `LibKa0s-Slash-1.0`'s, reading this addon's rows through the descriptor's `get` / `set` / `findRow` / `allRows` hooks:

| Slash | Effect |
|-------|--------|
| `/cm list` | Every schema row, grouped by panel, with current value. |
| `/cm get <path>` | Single-row read (e.g. `/cm get enabled`). |
| `/cm set <path> <value>` | Type-validated write through `KCM.Schema:Set`; same code path as the panel widget. A whole-value `order` row takes comma-separated keys (`/cm set macroBar.order DRINK,FOOD`): the keys named lead, and every other key keeps its stored order behind them. A flag map takes `KEY=on\|off` pairs (`/cm set macroBar.shown FOOD=off`), merged over the stored map, so a key the pairs do not name keeps its flag. |
| `/cm reset <path>` | ONE row back to its `default`. Not the global wipe — that is `/cm resetall`, which keeps the host body and its confirm popup ([LIBKA0S-12](https://github.com/tusharsaxena/ConsumableMaster/issues/27)). |

`KCM.Schema:Set(path, value)` is the unified validate → normalize → store → apply → refresh seam (`LibKa0s-Schema-1.0`, [schema.md](./schema.md#the-write-seam)) — panel widgets and `/cm set` both route through it. Adding a new scalar = one schema row, appended through `Helpers.AddRow` (which stamps the type rules and indexes it). Row shape:

```lua
H.AddRow({
    panel    = "general", section = "general", group = "Master controls",
    path     = "enabled", type    = "bool",
    label    = "Enable Consumable Master",
    tooltip  = "Master toggle. When off, the recompute pipeline is a no-op.",
    default  = KCM.dbDefaults.profile.enabled,   -- default sourced from dbDefaults
    apply    = function(v) ... end,    -- optional; reported, never raised
})
```

`Helpers.ValidateSchema()` lints rows at register-time and prints malformed entries to chat without blocking registration. **111** rows are wired today on Retail (**109** on WoW Forever): the 80 `macroBar.*` rows registered by `settings/MacroBar.lua` (the slot order and visibility and the eleven follow-the-skin companions among them), the 7 the General page's composed **Master controls** block contributes (`enabled`, `visibility`, `scale`, `alpha`, `macroBar.locked`, `state.debugConsole`, `global.minimap.shown`), the 4 its composed **Window** tab contributes (`general.fade`, `general.fadeIn`, `general.fadeOut`, `general.toolScale`), the 8 `skin.*` rows behind its Skin tab, the 8 `settings/Category.lua` declares (each composite's flags and two section orders, `categories.BATTLE_REZ.mouseover`, Retail only, and `emptyMacroIcon`), the Poison tab's 3 on Retail (`lethal`, `nonLethal`, `enabled`) or 2 on Forever (`mainHand`, `offHand`) from `settings/CategoryPoison.lua`, and `statPriority` from `settings/StatPriority.lua`. `enabled` is the master toggle — off, it stands the addon down, so no recompute runs and the macros keep their last-written bodies (a panel opened then hydrates its own `[Loading]` rows through `KCM.HydrateItem`, #40), and the row's `apply` kicks `RequestRecompute` on the off→on transition so macros refresh immediately. The count is not greppable, because a composed block declares its rows from one call; read it off `#KCM.Settings.Schema`, which is what the suite does. Debug **logging** is still not a schema row — it is the session-only `KCM.State.debug` flag driven by `/cm debug on|off`; the `state.debugConsole` row above is a different thing, the console *window's* visibility, stored by the row's own `get` / `set` (`settings/General.lua`) rather than in the profile.

## List-shaped state — verb namespaces

Three CLI namespaces cover the list-shaped state. The per-category priority lists are the structural registry: no row describes them, and `/cm priority` calls the registry writer, `Selector`. A composite's flags and section orders and the per-spec stat priorities are whole-value schema rows, so `/cm get|list|reset` already reach them. `/cm aio` and `/cm stat` are the readable editors for them, and each of their writes goes through `KCM.Schema:Set` exactly as `/cm set` does:

| Verb namespace | Verbs | Notes |
|----------------|-------|-------|
| `/cm priority <cat>` | `list / add / remove / up / down / reset` | `<id>` accepts `12345` (item) or `s:5512` (spell sentinel via `KCM.ID.AsSpell`). Composite categories rejected — use `/cm aio`. `poison`: `list` reports through `/cm dump pick poison` (each hand's pick, or the next cast); on Retail the edits are refused, since its lists are the `categories.POISON.lethal` / `nonLethal` / `enabled` rows. |
| `/cm stat` | `list / primary / secondary / reset [<specKey>]` on Retail; `list / order / reset [<specKey>]` on WoW Forever | `<specKey>` is canonical `<classID>_<specID>` or friendly `CLASS:SPEC` (e.g. `SHAMAN:ENHANCEMENT`) on Retail, and `<classID>_t<tree>` (e.g. `11_t2`; `t0` is the class-wide order) or `CLASS:TREE` (e.g. `DRUID:FERALCOMBAT`, `DRUID:GENERAL`) on WoW Forever (CM-51); defaults to current spec. |
| `/cm aio <key>` | `list / toggle / up / down / reset` | Sub-categories are locked to their section, so `up` / `down` infer the section from where the ref appears. |

All three namespaces dispatch through the library's `FindCommand` (via `KCM.SlashCommands.FindCommand`) against an ordered `*_COMMANDS` table; help is rendered from the same table by `lib.CommandRows`. Adding a verb = one row.

## Per-category recompute log

Recompute no longer logs per-category — the old per-category `Pipeline.RecomputeOne` block (which fired `N × M` times during login: N categories × M `GET_ITEM_INFO_RECEIVED` events) was deleted. Each recompute pass now emits at most one `[Calc]` summary line (reason + rewrote/total/skipped, and held when there are any), gated on `KCM.State.debug`, and a no-write pass on a repeating reason only when its summary changed ([Coverage](#coverage)).

## Smoke testing

The in-game validation suite lives in [smoke-tests.md](./smoke-tests.md): checks grouped by theme with stable IDs, the quick pass MACRO-1 for post-change validation, every theme walked before a release, and an [Index](./smoke-tests.md#index) that maps "I changed X" to the themes to run. The debug console and the diagnostics report are its [Diagnostics](./smoke-tests.md#diagnostics) theme.
