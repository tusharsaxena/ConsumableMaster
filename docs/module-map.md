# Module map

Per-module roles + public APIs. Pair this with [data-flow.md](./data-flow.md) for how the modules talk to each other.

```
core/Namespace.lua ── Loads first. Names the private namespace (NS.name) and
                   KCM.VERSION; every other file picks the table up via
                   `local _, NS = ...`.

core/LifecycleSetup.lua ── The addon's half of LibKa0s-Lifecycle-1.0: ONE
                   latch, two named holds (`disabled` from the stored enable
                   path, `perf` from the capture harness), one standDown and
                   one standUp. Loads right after core/Namespace.lua in
                   # Core, ahead of PerfSetup,
                   which requires the instance as descriptor.lifecycle.
                   Publishes KCM.Lifecycle, KCM.IsStoodDown,
                   KCM.IsAddonDisabled, KCM.OnEnabledChanged and
                   KCM.ReevaluateEnabled. standDown unregisters every event
                   and every bus message the addon owns, disarms the
                   coalescer, and lets the bar's own show ladder hide it;
                   standUp re-runs KCM:OnEnable, runs login's discovery
                   pass and stale sweep (Pipeline.DiscoverAndSweep) and
                   rebuilds from the settings AS THEY ARE NOW. Absent major -> absent feature
                   and no stub. See ARCHITECTURE.md, "The disabled state is
                   total".

core/PerfSetup.lua  The addon's half of LibKa0s-Perf-1.0 + its panel.
                   Publishes KCM.Perf — the instance ITSELF, not a facade,
                   because the brackets read .on / .run / .suspended as plain
                   boolean fields the library writes. Supplies /cm as the
                   taught command, ConsumableMasterPerfDB as the capture ring,
                   the run-log sink (DebugLog.AddLine, the UNGATED append) and
                   the LATCH (descriptor.lifecycle; the suspend/resume pair it
                   used to carry is core/LifecycleSetup.lua's standDown /
                   standUp now, reached by the disabled arm too).
                   Two buckets instrumented:
                   `cooldown` (MacroBar.RefreshCooldowns) and `recompute`
                   (Pipeline.Recompute). Absent major -> absent feature and
                   no stub; the two bracket sites take their upvalue
                   nil-tolerantly. Loads in # Core after
                   core/LifecycleSetup.lua (performance-§1: ahead of every
                   load-time `local Perf = NS.Perf`).

core/ConsumableMaster.lua ── AceAddon entry (AceAddon:NewAddon(NS, ...)).
                   OnInitialize creates the DB; Pipeline.Recompute /
                   RequestRecompute orchestrate every recompute; event
                   handlers publish RECOMPUTE onto the bus. Also houses
                   KCM.ID sentinel helpers (AsSpell / IsSpell / IsItem /
                   SpellID / ItemID) and KCM.ResetAllToDefaults.
                   KCM.dbDefaults is NOT here — it is defaults/Profile.lua's.

core/Bus.lua ───── Closed message bus. KCM.bus (AceEvent embed),
                   KCM.NewBusTarget(), KCM.MSG.{RECOMPUTE, PANEL_REFRESH,
                   SPEC_CHANGED, MACROBAR_REFRESH, PROFILE_CHANGED}. Each
                   receiver owns its own target, tracked by the
                   LibKa0s-Bus-1.0 stand-down record (KCM.busRecord);
                   KCM.MSG is the major's strict Catalog.

core/Constants.lua  KCM.PREFIX (cyan [CM] tag). Single source of truth for
                   chat output styling; read live, never captured.

core/CoreSetup.lua  The addon's half of LibKa0s-Core-1.0. Binds
                   KCM.SafeToString / KCM.IsConcatSafe to the library
                   (secret-safe stringify backing both KCM.Say and the debug
                   sink; detection probes table.concat, not tostring/..) and
                   builds KCM.Say(fmt, ...) — the single secret-safe chat seam
                   (plain-string or format-string form) — over a prefix
                   function and a print sink. Degrades to short built-ins,
                   announced once, when the library is missing. Loads after
                   Constants.lua, before SlashCommands.lua.

core/SkinSetup.lua  The LibKa0s-Skin-1.0 seam. Registers the skin owner
                   "ConsumableMaster" at FILE LOAD (the EllesmereUI provider
                   has to offer it before EllesmereUI dispatches), with the
                   schema seam's read and write and four owner tokens
                   (cm.iconHover, cm.warn, cm.tipNote, cm.tipSummary).
                   Publishes KCM.Skin, the Skin tab's option lists, the
                   apply / paint helpers and the first-run picker. TOC
                   position is load-bearing: after CoreSetup, before
                   every file that builds a frame. Degraded facade of
                   Ka0s Default's values when the library is absent.

core/Compat.lua ── Spec, spell and item API seam. GetSpecialization /
                   GetSpecializationInfo / GetSpellName / IsSecret are
                   LibKa0s-Compat-1.0's members, bound onto KCM.Compat;
                   GetNumSpecializationsForClassID /
                   GetSpecializationInfoForClassID / GetItemInfo stay host
                   code (see compat-layer.md). IsSecret
                   lets a gate over client data ask before it compares.

core/State.lua ─── Session-only runtime flags. KCM.State.debug (default off,
                   never persisted, resets each login).

core/Database.lua  RunMigrations() — runs right after AceDB:New and again on
                   every profile switch; owns both schemaVersion stamps
                   (db.global's, and each profile's own). Publishes
                   KCM.SCHEMA_VERSION (D.CURRENT_SCHEMA is its alias) and walks
                   the D.STEPS table, whose last `to` it equals.

core/Debug.lua ─── KCM.Debug(tag, fmt, ...) callable sink + KCM.Debug.IsOn() —
                   routes gated diagnostics to the on-screen console (chat
                   fallback only if the console is absent). Read side only:
                   the flag's single write path is DebugLog.SetEnabled.

defaults/         Seed data only. Evaluated at load; writes to
├── Categories.lua        KCM.Categories.LIST + KCM.Categories.BY_KEY
│                         + Get(key) (the accessor everything uses; callers
│                         that want every row iterate LIST directly)
├── Defaults_StatPriority.lua    → KCM.SEED.STAT_PRIORITY
└── Defaults_*.lua         → KCM.SEED.<CATKEY>
                           Entries can be itemIDs or KCM.ID.AsSpell(sid)
                           sentinels (e.g. Recuperate in FOOD).

core/MacroDisplay.lua  Read-only "what does KCM_FOO resolve to right now":
                   PickID / Texture / Count / Cooldown / SetTooltip /
                   MacroIndex. Shared by the macro bar's slots and the
                   settings panel's drag icon. Writes no macro; its one
                   protected call is Pickup, which refuses in combat.

core/MacroBarModel.lua  Pure slot bookkeeping for the macro bar. AllKeys /
                   NormalizeOrder / ResolveVisibility / IndexOf / Swap /
                   VisibleKeys, plus the db-backed Config / IsEnabled / Order /
                   Visible / MacroName / KeyForMacroName wrappers.
                   ResolveVisibility intersects the addon-wide General
                   visibility with the bar's own Combat visibility, and
                   shows an unlocked bar (the test mode) out of combat.

core/MacroBarLayout.lua  Pure geometry. Grid(count, cfg) -> positions +
                   width/height/cols/rows; Dimensions(count, cfg);
                   LabelAnchor(cfg) -> point/relPoint/x/y/justifyH over the
                   LABEL_POINTS 9-way grid; LabelFontSize(size, scalePct).
                   No frames, no db reads.

core/SpecHelper.lua  Class/spec identity. Spec keys are "<classID>_<specID>" on
                   Retail; WoW Forever keys by the talent tree with the most
                   points, "<classID>_t<index>" (t0 = class-wide), read through
                   LibKa0s-Role-1.0's Groups() and kept until a talent event (CM-51).
                   GetStatPriority merges user override → seed → class fallback.
                   STATS: the per-client stat model (Retail primary +
                   secondaries; Forever one ranked list), picked once.

core/TooltipCache.lua  C_TooltipInfo.GetItemByID(id) → parsed struct cached per
                   session. Invalidate(id) on GET_ITEM_INFO_RECEIVED.
                   Parser handles NBSP + |4singular:plural; grammar escapes,
                   captures healOverSec / manaOverSec so the Ranker can
                   tell immediate pots from heal-over-time pots.

core/WeaponSlots.lua  equipped main-hand (16) / off-hand (17) weapon subClassID
                   (gated on classID == Weapon) → "bladed" (whetstone) /
                   "blunt" (weightstone) / "other" (a weapon that takes no
                   stone: bow, gun, wand — oils only) / nil (no weapon in
                   the slot). Numeric =
                   locale-independent. Drives the per-hand Weapon Enchant picks.

core/BagScanner.lua  C_Container.GetContainerItemInfo sweep → { [id] = count }.
                   Stateless per-call.

core/Classifier.lua  (itemID) → which single-pick category, if any. Reads
                   the numeric classID/subClassID (locale-independent) + parsed
                   tooltip. FLASK is subclass-only (tooltip-free) so first-bag-
                   scan discovery is deterministic for already-cached flasks.

core/MediaSetup.lua  The LibKa0s-Media-1.0 seam. Publishes KCM.Icon and
                   KCM.MediaFont over the vendored payload's art and face, and
                   makes the one LibSharedMedia registration. TOC position is
                   load-bearing: DebugLogSetup resolves its font at load.

core/EnvSetup.lua  The LibKa0s-Env-1.0 seam. Publishes KCM.Meta(field) and
                   KCM.Version() over the addon's own TOC manifest, binding
                   addonName so no caller types the folder name again. TOC
                   position is conventional -- nothing resolves at load.

core/ItemSetup.lua  The LibKa0s-Item-1.0 seam. Publishes KCM.Item, whose
                   ItemIDFromLink serves the Add-by-ID box's pasted-link path,
                   and KCM.HydrateItem, the stood-down panel's one-shot LoadItem
                   per uncached row (#40). Degrades to the same primitive in
                   three lines, so a link never resolves on one install and not
                   another; HydrateItem is inert there.

core/DebugLogSetup.lua  The addon's half of LibKa0s-DebugLog-1.0: resolves the
                   console's font through KCM.MediaFont (Blizzard ARIALN
                   fallback), passes addonName so the title bars draw the
                   collection's marks, and builds ONE console instance
                   (ConsumableMasterDebugWindow)
                   over the KCM.State.debug flag, the KCM.Say printer, the
                   [Init] summary and the options repaint. Publishes the flat
                   DL.SetEnabled / IsEnabled / Toggle / AddLine / Show / Hide /
                   Toggle_Window / ShowCopy / RunDiagnostics forwarders,
                   DL.Report (every /cm report: console + one chat
                   pointer line; chat on the stub) and DL.Serialize (the
                   dumps' table serializer), both the library's D:Report /
                   D:Serialize (LibKa0s#79) + DL.FormatPlain /
                   FormatColored (the library's) + DL.instance. Windowless stub
                   when the library is absent.

modules/Ranker.lua  Pure scorers per category. Spec-aware scorers weight stats
                   against { primary, secondary[] } (Retail) or { ranked[] }
                   (Forever: RANK_BASE^(N-k) x amount; WPN_ENCH weighs no
                   stat there) from SpecHelper. Spell entries short-circuit
                   to a fixed SPELL_SCORE, and SortCandidates sorts them above
                   every item and breaks a ranked score tie on ilvl + quality. HP_POT / MP_POT apply an immediate-pot bonus that
                   HOT candidates only earn when their amount beats the
                   best-immediate in the set by >20%.

modules/Selector.lua  Owns the candidate set ((seed ∪ added ∪ discovered) − blocked),
                   drives Ranker, merges pins (user overrides), returns the
                   effective priority list. PickBestForCategory returns the
                   first entry the player actually owns — bag-count for
                   items, IsPlayerSpell for spell sentinels. MoveTo and
                   MoveCompositeRef are the two move-to mutators the panel's
                   drags call, each one splice and one re-render.

modules/Poison.lua  The rogue poison category (issue #47): one key, POISON,
                   and the two models KCM.POISON_MODEL picks per client.
                   Forever (hands): PickForHand(16/17), the best owned rank
                   of each hand's family, else any owned poison. Retail
                   (spells): Wanted / NextCast, the first wanted poison
                   whose buff is missing, out of combat only. Recompute is
                   the pipeline's entry; AuraChanged gates the UNIT_AURA
                   and regen rebuilds.

modules/MacroManager.lua  The ONLY module that calls CreateMacro / EditMacro.
                   SetMacro for single picks, SetWeaponEnchantMacro for the
                   per-hand WPN_ENCH body (and Forever's poisons),
                   SetPoisonMacro for Retail's poison cast or idle body,
                   SetCompositeMacro for HP_AIO and MP_AIO. Combat-deferral queue, fingerprint cache,
                   bounded flush retry, action-bar icon convention.
                   Detail in macro-manager.md.

settings/         Settings UI framework + one module per page.
├── Panel.lua            The addon's half of LibKa0s-Options-1.0. The chrome
│                        is the library's — panel factory + header/breadcrumb,
│                        the lazy Defaults button, the scroll container and the
│                        always-visible scrollbar gutter, plus tooltip / spacer
│                        / section / session-checkbox — reached through thin
│                        Helpers.* forwarders onto Helpers.instance. The schema
│                        half stays here: Settings.Schema, the SetAndRefresh
│                        → Helpers.schema write seam, Grid / Button / ButtonPair /
│                        Label, EnumValues, the page order and
│                        KCM.Options.Register. RenderField, the four row widget
│                        MAKERS, SetRenderer and both refresh tiers are the
│                        library's, since [LIBKA0S-04](https://github.com/tusharsaxena/ConsumableMaster/issues/22)/-05 were fixed upstream
│                        and adopted. CreatePanel also stamps the Blizzard
│                        canvas callbacks (OnCommit / OnRefresh / OnDefault),
│                        which is what makes the Settings window's own FOOTER
│                        Defaults control work. With LibKa0s absent no panel is
│                        registered at all.
├── PanelRows.lua        The schema's TYPE_RULES, the stamp that puts a rule on
│                        a row and Helpers.AddRows / AddRow, peeled off
│                        Panel.lua on 2026-10-31. After Panel.lua, whose write
│                        seam it reads at load; before every page.
├── About.lua            The parent canvas (Helpers.BuildAboutContent): logo,
│                        notes and command rows already formatted by the
│                        Slash major (LIBKA0S-13), peeled off Panel.lua (#42).
├── OptionsShim.lua      The RUN-time half of the KCM.Options shim, peeled off
│                        Panel.lua at the 1500-line cap: Refresh,
│                        RequestRefresh, Open, the trailing-edge refresh
│                        debounce behind RequestRefresh, and the three bus
│                        receivers (PANEL_REFRESH, PROFILE_CHANGED,
│                        SPEC_CHANGED) that drive them. Loads immediately after
│                        Panel.lua, whose Helpers, optionsUI instance and two
│                        notice functions it takes as file-scope locals.
├── General.lua          A 4-tab strip: Master controls (the canonical eight,
│                        COMPOSED, options-ui-§15), Window (the three fade
│                        rows, and Tool window scale, O.FadeRows, options-ui-§24),
│                        Maintenance (resync, rewrite, reset-all-priorities)
│                        and Skin (the library's O.AppearanceTab over the
│                        seven skip-render skin.* rows, last).
├── MacroBar.lua         The Macro Bar page: a 7-tab strip over the 80
│                        macroBar.* schema rows. Its border, background and
│                        font blocks are composed, the border and font blocks
│                        with their follow-the-skin companions.
├── MacroBarSlots.lua    The Buttons tab's one draggable list over the
│                        whole-value order and shown rows, peeled off
│                        MacroBar.lua on 2026-10-31. Publishes
│                        KCM.Settings.MacroBarSlots; the page calls its Render
│                        and Cancel at render time.
├── StatPriority.lua     The viewed-spec picker as the page BANNER
│                        (options-ui-§14), then a ONE-TAB strip over the primary
│                        stat and the four secondaries as a draggable list
│                        (Retail), or one ranked list over Forever's stats.
├── Category.lua         The Macros page: a 16-tab strip GENERATED from
│                        Categories.LIST in KCM.Settings.macroOrder, one tab per
│                        category. Dispatches to single (Add-by-ID + Priority
│                        list) rendering, or to CategoryComposite.lua. It was
│                        one sub-page per category until the strip replaced
│                        them.
├── CategoryReset.lua    The Macros page's two resets and their popups
│                        (KCM_RESET_CATEGORY, KCM_RESET_MACROS_PAGE), peeled
│                        off Category.lua (CM-111). Takes afterMutation off
│                        KCM.Settings.MacrosPage; publishes
│                        PromptResetCategory back on it.
├── CategoryPools.lua    The Macros page's pooled reorder lists (FU-CM-LISTS):
│                        the one W.ReorderPool call, the "hold" that keeps a
│                        row's AceGUI widgets on a pooled row, the page's list
│                        registry (ctx.kcmPools, parked before each render) and
│                        the toggle rows a composite section and Retail Poison
│                        draw. Takes Category.lua's helpers; publishes its own
│                        on KCM.Settings.MacrosPage, O.CancelListBuild, and
│                        KCM.Settings.ListDebug(name, tag), the change-gated
│                        debug sink every pooled list uses ([Prio]; the Buttons
│                        tab passes [Bar]).
├── CategoryAddByID.lua  The single tab's "Add an item or spell" section,
│                        peeled off Category.lua at the 1500-line cap: the Type
│                        dropdown, the two ID KINDS behind it, this addon's
│                        resolver over LibKa0s-Options-1.0's IdInput, the
│                        candidate set, the Selector.AddItem writer and
│                        O.AddByIDBusy. Borrows Category.lua's newRow and
│                        afterMutation off KCM.Settings.MacrosPage; publishes
│                        KCM.Settings.AddByID.Render, which Category.lua calls
│                        while it renders a tab.
├── CategoryComposite.lua  The composite tabs (HP_AIO, MP_AIO), peeled off
│                        Category.lua (#43): the legend, the two combat-state
│                        sections and their rows. Takes the page's helpers off
│                        KCM.Settings.MacrosPage; publishes
│                        KCM.Settings.CategoryComposite.Render.
└── Profiles.lua         The Profiles page: AceDBOptions' own table, drawn by
                         AceConfigDialog (the one AceConfig use, options-ui-§3).
                         No rows, no strip, no Defaults button; last in the
                         sidebar and the TOC. The tree is painted for the
                         skin after every Open. See profiles.md.

core/SlashDump.lua  The /cm dump <target> diagnostics namespace: DUMP_TARGETS,
                   DUMP_ORDER, an adapter onto KCM.DebugLog.Serialize and the dump dispatcher,
                   which runs each target as a KCM.DebugLog.Report. A leaf —
                   it reads only KCM.Say, the report seam and addon state, no
                   slash parsing helpers — so it loads FIRST of the three.
                   Published as KCM.SlashDump, with EventStates() for the
                   diagnostics report.

core/SlashCommands.lua  The slash VERB BODIES: the priority / stat / aio / bar
                   namespaces and their *_COMMANDS tables, the shared parsing
                   helpers, KCM.FormatSchemaValue, and the KCM_CONFIRM_RESET
                   popup raised by /cm resetall. Publishes six entry points on
                   KCM.SlashCommands.Verbs and knows nothing about how they are
                   dispatched. The file-local say is an alias of the shared seam
                   (local say = KCM.Say), so every slash line inherits the [CM]
                   tag and secret-safe stringification.

core/Diagnostics.lua  The diagnostics report's sections (debug-logging-§14,
                   DX-CM): state, settings, spec, tooltip cache (read before
                   any ranking touches it), categories, weapon enchant, macros,
                   macro bar, bags, events. Read-only;
                   KCM.Diagnostics.Sections() is handed to LibKa0s-DebugLog-1.0
                   at run time by core/DebugLogSetup.lua's descriptor.

core/SeedProbeStore.lua  The seed probe's store, db.global.probe (account-wide, never
                   a profile), and one record per item: SP.Store /
                   InitStore / Count,
                   SP.Capture(id, link) -> record, complete, and
                   SP.MergeSource(record, kind, key, data). No events, no timers.

core/SeedProbe.lua  `/cm probe seed mouseover|vendor|auction|status|purge`
                   (SP.Run). The capture queue (FILL_BATCH a frame), the
                   auction-house walk (WALK_BATCH a frame), the load-and-retry
                   path behind GET_ITEM_INFO_RECEIVED, the window flags behind
                   KCM:OnProbeEvent, and SP.StandDown for the stand-down. See
                   seed-probe.md.

settings/Slash.lua  The DISPATCHER (CM-47 — slash-commands-§1 names this file).
                   The addon's half of LibKa0s-Slash-1.0: routing, the help
                   header and rows, the version verb, the schema CLI
                   (list / get / set / reset) and the profile verb are the
                   library's, driven by this file's ordered COMMANDS table,
                   which is PASSED IN, not owned.
                   Holds the instance, addonVersion(), the schema helpers()
                   accessor, GetLandingRows() and KCM:OnSlashCommand.
                   GetLandingRows() hands the About panel the SAME rendered rows
                   /cm help prints, so the two cannot drift apart. Detail in
                   debug.md.

modules/KCM*.lua  AceGUI custom widgets. Loaded before settings/ so that
                  AceGUI:Create("KCM…") works at panel render time.
                  Detail in the File index section below.
```

## Per-client features

What differs between Retail and WoW Forever, and where each difference is decided: clients-§4's
per-client feature table, spilled with the rest of
[ARCHITECTURE.md → Module Map](./ARCHITECTURE.md#module-map) (`documentation-§3`'s ~60-line spill
rule); the hub keeps a summary and a link here.

The addon serves Retail and WoW Forever from one codebase (Interface 120107, 16001; clients-§1, the
roster's Clients value flips to `Retail · Forever` with this port). The client is asked in one place,
`core/Compat.lua`, through `LibKa0s-Compat-1.0`'s `ClientKey` and `ForClient` (clients-§3); without
the library both answer as Retail, the build a degraded install was already running.

**The categories are the per-client features** (owner ruling 2026-11-08). Each row in
`defaults/Categories.lua` declares `clients`, and `KCM.Categories.LIST` / `BY_KEY` are filtered once,
at load, to the rows the running client admits (clients-§4). Every reader works off those two, so an
absent category has no macro, no Macros tab, no macro-bar slot, no slash name, no profile bucket
(`defaults/Profile.lua` builds the buckets, `perRow` and the slot order from `BY_KEY`) and no schema
row: it is never registered and then hidden.

| Category | Client | Gated in |
|---|---|---|
| FOOD, DRINK, HP_POT, MP_POT, HS, FLASK, CMBT_POT, STAT_FOOD, WPN_ENCH, POISON, HP_AIO, MP_AIO | both | — (no declaration) |
| POISON's model: items per weapon hand (Forever), spells by missing buff (Retail) | per client | `defaults/Defaults_Poison.lua` (`KCM.POISON_MODEL`, a per-client table picked by `KCM.PerClient`) |
| POISON's schema rows: `mainHand` / `offHand` (Forever), `lethal` / `nonLethal` / `enabled` (Retail) | per client | `settings/CategoryPoison.lua` (declared for the running model only) |
| `TRAIT_CONFIG_UPDATED` (the poison macro's talent rebuild) | Retail | `core/ConsumableMaster.lua` (`KCM.EVENTS`' `clients` field, gated by `KCM.ClientEvents`) |
| `TRAIT_CONFIG_UPDATED`, `PLAYER_TALENT_UPDATE`, `CHARACTER_POINTS_CHANGED` (the talent-tree re-read, `OnTalentTreeChanged`, CM-51) | WoW Forever | `core/ConsumableMaster.lua` (`KCM.EVENTS`' `clients` field, gated by `KCM.ClientEvents`) |
| `UNIT_AURA` for the player (the poison macro's aura rebuild) | Retail, rogues only | `core/ConsumableMaster.lua` (`KCM.AuraFilterUp`: a private unit-filter frame, `RegisterUnitEvent("UNIT_AURA", "player")`, raised by `OnEnable` and lowered by `standDown`; events-frames-taint-§1's unit-filter carve-out) |
| VANTUS, AUG_RUNE, BLOODLUST, BATTLE_REZ (and BATTLE_REZ's `mouseover` row) | Retail | `defaults/Categories.lua` (`clients = { "retail" }`) |
| ELIXIR, SCROLL, BANDAGE, PROT_POT | WoW Forever | `defaults/Categories.lua` (`clients = { "forever" }`) |
| The Macros strip's tab order | per client | `settings/Panel.lua` (`KCM.Settings.macroOrder`, filtered by `BY_KEY`) |
| The macro bar's default slot order | per client | `defaults/Profile.lua` (`SLOT_ORDER`, filtered by `BY_KEY`) |
| `/cm stat primary`, `/cm stat secondary` | Retail | `core/SlashCommands.lua` (`STAT_COMMAND_ROWS`, `clients = { "retail" }`, through `Compat.ForClient`) |
| `/cm stat order` | WoW Forever | `core/SlashCommands.lua` (`STAT_COMMAND_ROWS`, `clients = { "forever" }`) |
| The Stat Priority page's shape (Retail: primary dropdown + four secondaries; Forever: one ranked list) | per client | `core/SpecHelper.lua` (`SpecHelper.STATS`, picked once by `KCM.PerClient`); `settings/StatPriority.lua` reads it |

**The stat priority is per client** (issue #48, owner ruling 2026-11-27). `SpecHelper.STATS` is the
running client's stat model, picked once by `KCM.PerClient`: Retail's `{ primary, secondary }` shape over
Crit/Haste/Mastery/Versatility, unchanged, or Forever's `{ ranked }` shape, one ordered list over
STR, AGI, INT, STA, SPI, AP, SP, FIRE_SP, FROST_SP, SHADOW_SP, HEAL, HIT, CRIT, ARMOR, HEALTH, MANA and
MANA_REGEN. The Ranker scores a ranked stat `RANK_BASE^(N - k) × amount` (`RANK_BASE` 1e4, above any
vanilla amount, so one place up outweighs any amount) and, on Stat Food, Flask and Combat Potion, adds
the stat tier so a ranked stat beats item level. Near the top of a long list a ranked score passes
`SPELL_SCORE` and the precision a double has left for an ilvl, so `Ranker.SortCandidates` sorts spells
first and breaks an equal score on ilvl + quality itself (Retail, whose scores stay below both, sorts
exactly as before). Weapon Enhancement is outside the ruling and weighs no stat under a ranked
priority: Forever's stones and oils keep ranking by their own value. Retail's weights, scores and
explanations do not move.
`core/TooltipCache.lua` picks its stat parser the same way: Retail's tokens, or Forever's vanilla-wording
reader. A Retail-shaped override stored on Forever before #48 reads as no override (the spec takes its
shipped Forever order) and is dropped by the row's normalizer on the next write, never on read.

Every other module, page, verb, launcher entry and event registration serves both clients.

**POISON is one category with a model per client** (issue #47, owner rulings 2026-11-27). Two keys
were the alternative, and were not taken: the macro, the tab, the slot and the slash name are one
thing a player meets on either client, and only how the pick is made differs. So the row carries no
`clients` and the *model* is data, `KCM.POISON_MODEL`, chosen once at load like the seed lists
(clients-§5), with the profile bucket picked the same way (`defaults/Profile.lua`). `modules/Poison.lua`
reads the model's `kind` and never asks which client it is on (clients-§3's per-client table, not a
client branch). WoW Forever's `hands` model picks a family per weapon hand and writes the Weapon
Enchant body; Retail's `spells` model casts the first wanted poison whose buff is missing, reading
auras out of combat only and through `pcall` and `KCM.Compat.IsSecret`. A non-rogue's macro is the
empty-state line on both: there is no class gate.

**Seed data is two lists per file** (clients-§5). Each `defaults/Defaults_*.lua` hands a
`{ retail = …, forever = … }` pair to `KCM.PerClient` (`core/Compat.lua`), which answers the running
client's list once at load; nothing that reads `KCM.SEED` asks which client it is on. Forever's item
lists seed the **top tier per ~10-level band** (per stat, school or weapon kind), built from Forever's
own DB2 and offline stores (owner ruling 2026-11-27, issue #46, which lifted the 2026-11-08 "empty by
decision" ruling; [defaults/README.md](../defaults/README.md#wow-forevers-lists)); the bag scan finds
every other tier, and the POISON lists ship every rank of vanilla's five families (issue #47). Its
`STAT_PRIORITY` is its own since issue #48, keyed by talent tree since issue #51 (CM-51): a ranked
order for each class's three trees, `<classID>_t1` to `_t3`, plus a class-wide `<classID>_t0`
(General) for no points spent or a tie, with the rationale per tree in the file's header and the tree
names in `KCM.SEED.STAT_TREES`; a tree with no seed of its own takes its class's `t0` order, and a
class with neither ranks by its primary stat alone. The Healthstone whitelist in `core/Classifier.lua` (`HEALTHSTONE_IDS`) is one list
per client: Retail's two stones, and every vanilla rank on Forever. The Ranker's healthstone preference
follows (`modules/Ranker.lua`, `HEALTHSTONE_PREFERENCE`): Retail's modern-over-legacy table names
5512, which is vanilla's Minor rank, so Forever has none and its ranks sort by ilvl alone.

**Per-client tables in the Classifier.** `core/Classifier.lua` picks two subclass lists the same way:
the subclasses that read as a Potion (Retail: 1; Forever: 1 and Draught 13) and the ones that are a
weapon enchant on their own (Retail: none; Forever: ItemenhancementTemporary 15 only, since Forever
reports Item Enhancement 6 as "Permanent", the Light Armor Kit in the owner's dump of 2026-11-08). A third table, `WEAPON_ENHANCE_RULES`, holds WPN_ENCH's two Forever rules: the subclass-8 stones and oils match through their own tooltip flag (`isVanillaWeaponEnhance`, poisons left out), and subclass 6 never matches, even with Retail's "your … weapon" flag set (the Steel Weapon Chain, 6041). Retail's table is empty. Retail's lists are exactly what it matched before the port. Vanilla's tooltip wording is read
into fields only the Forever paths use ([forever-quirks.md](./forever-quirks.md#wow-forevers-consumable-subclasses)).

The headless suite runs under both kit profiles (clients-§6). A case that pins Retail's content runs
as Retail under both (`h.retailTest`), `tests/test_forever.lua` pins each client's set on both,
`tests/test_statpriority.lua` pins each client's stat priority (shape, seeds, scoring, parser, page, verbs), and the
kit's `test_client_globals` suite checks the tracked source against both clients' API sets.

## Public APIs

### Core (`core/ConsumableMaster.lua`)

```lua
-- Lifecycle
KCM:OnInitialize()                           -- AceDB + slash registration; panel registration is driven by the bootstrap listener in settings/Panel.lua
KCM:OnEnable()                               -- event subscriptions

-- Pipeline (also see data-flow.md)
KCM.Pipeline.RequestRecompute(reason)        -- frame-coalesced entry point
KCM.Pipeline.Recompute(reason)               -- iterates categories, with pcall + score cache
KCM.Pipeline.RecomputeOne(catKey, scoreCache, reason)  -- single category
KCM.Pipeline.RunAutoDiscovery(reason) -> n   -- bag scan + classifier + MarkDiscovered;
                                             --   one summary debug line per pass
                                             --   (per-id retry is the internal `discoverOne` local)
KCM.Pipeline.DiscoverAndSweep(reason)        -- RunAutoDiscovery, then Selector.SweepStaleDiscovered;
                                             --   login (PEW) and the stand-up both run it
KCM.Pipeline.SweepNow(reason) -> swept, cats -- /cm gc: RunAutoDiscovery, Selector.SweepStaleDiscovered,
                                             --   then Recompute (issue #15)

-- The pass a fight deferred (PF-CM-01; see data-flow.md → Combat deferral)
KCM.Pipeline.TakeDeferred() -> reason | nil  -- "regen_deferred:a+b", clearing the hold (OnRegenEnabled)
KCM.Pipeline.DropDeferred()                  -- drop the hold (a regen while stood down)
KCM.Pipeline.DeferredSummary() -> string     -- the held reasons, or "none" (/cm diagnostics)

-- Pure debug-summary formatter (frame-free, unit-tested; see debug.md)
KCM.Pipeline.CalcSummary(reason, rewrote, total, skipped, held, failed) -> string -- [Calc] line

-- Sentinel helpers (also see schema.md)
KCM.ID.AsSpell(spellID)  -> negative
KCM.ID.IsSpell(id)       -> bool
KCM.ID.IsItem(id)        -> bool
KCM.ID.SpellID(id)       -> spellID | nil

-- Centralized reset
KCM.ResetAllToDefaults(reason) -> true | false, "combat" | "db"
                                             -- session sweep + db:ResetProfile() + panel
                                             --   repaint; refused in combat before any write
```

### Bus (`core/Bus.lua`)

```lua
KCM.bus                          -- AceEvent-3.0 embed (SendMessage / RegisterMessage)
KCM.NewBusTarget([subscribe]) -> target -- a tracked AceEvent-embed table; one per receiver
KCM.Bus.StandDown() / StandUp()  -- the latch's bus half, delegating to KCM.busRecord (LibKa0s-Bus-1.0)
KCM.MSG.RECOMPUTE                -- event/UI → pipeline (→ RequestRecompute, coalesced)
KCM.MSG.PANEL_REFRESH            -- pipeline → options panel (debounced rebuild)
KCM.MSG.SPEC_CHANGED             -- spec change → options panel (retracks Stat Priority)
KCM.MSG.MACROBAR_REFRESH         -- pipeline → macro bar (undebounced icon/count repaint)
KCM.MSG.PROFILE_CHANGED          -- profile handler → macro bar (Update), options panel, Profiles page
```

Event handlers publish `RECOMPUTE`; the pipeline owns the only subscriber and forwards to `RequestRecompute`. `Pipeline.Recompute` publishes `PANEL_REFRESH`; `OnSpecChanged` publishes `SPEC_CHANGED`. Each receiver subscribes on its own `NewBusTarget()`.

### MacroManager — see [macro-manager.md](./macro-manager.md)

### Selector (`modules/Selector.lua`)

```lua
-- Read
KCM.Selector.GetBucket(catKey, specKey?)               -> { added, blocked, pins, discovered }
KCM.Selector.BuildCandidateSet(catKey, specKey?)       -> array of ids
KCM.Selector.GetEffectivePriority(catKey, specKey?, scoreCache?) -> array of ids (sorted + pinned)
KCM.Selector.PickBestForCategory(catKey, specKey?, scoreCache?)  -> id | nil
KCM.Selector.PickBestForSlot(catKey, slot, scoreCache?)          -> id | nil   -- perHand cats; slot 16/17

-- Write (mutators)
KCM.Selector.AddItem(catKey, id, specKey?)             -> changed:bool   -- accepts items + spells
KCM.Selector.Block(catKey, id, specKey?)               -> changed:bool
KCM.Selector.MoveUp(catKey, id, specKey?)              -> changed:bool
KCM.Selector.MoveDown(catKey, id, specKey?)            -> changed:bool
KCM.Selector.ResetBucket(catKey, specKey?)             -> reset:bool     -- added/blocked/pins; keeps discovered
KCM.Selector.ResetAllBuckets()                         -> reset:bool     -- every bucket, bySpec included
KCM.Selector.MarkDiscovered(catKey, id, specKey?, nowUnix) -> changed:bool   -- items only
KCM.Selector.SweepStaleDiscovered(nowUnix) -> swept, touchedCats  -- 30-day TTL, PEW and stand-up only
```

`PickBestForSlot` is the per-hand entry point used for `perHand` categories (today only `WPN_ENCH`). It filters the effective priority list to entries whose parsed `tt.weaponAffinity` (`"bladed"` / `"blunt"` / `"any"`) matches `WeaponSlots.SlotAffinity(slot)` for the currently equipped weapon, then picks the first owned entry in that filtered set. Returns nil when the hand is empty or nothing matches.

`IsAvailable(id)` is the one owned-and-usable (item) or castable (spell) rule, published for `modules/Poison.lua`. A `poison` category's `ListAvailable` is `KCM.Poison.ListAvailable`: Forever's owned poisons with a weapon equipped, or Retail's known, included poison spells in list order.

`AddItem` also unblocks: if the id is in `blocked`, it's removed from there *and* added to `added`, so `changed = true` even when `added[id]` was already set. There is no `Unblock` verb — Block + AddItem cover the two transitions users actually take.

### Ranker (`modules/Ranker.lua`)

```lua
KCM.Ranker.Score(catKey, id, ctx, scoreCache?)         -> number
KCM.Ranker.SortCandidates(catKey, ids, ctx, scoreCache?, wantRows?) -> sorted ids, rows?
KCM.Ranker.BuildContext(catKey, itemIDs, existing, scoreCache?) -> ctx
KCM.Ranker.Explain(catKey, id, ctx) -> { {label, value, note?}, ... }
```

`ctx` carries spec priority for spec-aware scorers and per-set signals (e.g. `bestImmediateAmount` for HP_POT / MP_POT's 20% HOT rule). `SortCandidates` returns a fresh ids array; its parallel `{ id, score, base, spell }` rows come back only when `wantRows` is true (no production caller asks). It sorts an index permutation over module-level scratch arrays, so it builds no table per candidate and is not reentrant: nothing a scorer reaches may call it (ConsumableMaster#50).

### Classifier (`core/Classifier.lua`)

```lua
KCM.Classifier.Match(catKey, id) -> bool
KCM.Classifier.MatchAny(id) -> { catKeys }   -- used by auto-discovery
KCM.Classifier.IsReusableAugRune(id) -> bool -- REUSABLE_AUG_IDS membership; Ranker tie-break
```

`IsReusableAugRune` backs the AUG_RUNE scorer's `REUSABLE_BONUS`: a reusable rune (Ethereal, Dreambound, Eternal, Lightning-Forged, Lightforged) only wins when it *ties* the best rune on primary-stat amount — the bonus is smaller than one stat step, so a higher-stat consumable rune still beats it. Keep the ID set in sync with the `(reusable)` annotations in `defaults/Defaults_AugRune.lua`.

Per-category predicates key on the numeric `classID`/`subClassID` (locale-independent — Consumable=0; Potion=1, Flask/Phial=3, Food & Drink=5; on WoW Forever also Elixir=2, Scroll=4, Bandage=7, Draught=13 read as a Potion, and the temporary Item Enhancement 15) plus parsed `tt`, never the localized subType display string (localization-§4; see scope.md). The per-client tables are in [Per-client features](#per-client-features). Weapon-enchant / augment-rune predicates key on `tt` flags. The remaining English dependency is TooltipCache's tooltip-text parsing.

### BagScanner (`core/BagScanner.lua`)

```lua
KCM.BagScanner.Scan() -> { [itemID] = count }     -- one pass; counts locked items
KCM.BagScanner.HasItem(itemID) -> bool, count     -- single C_Item.GetItemCount call
```

`HasItem` does not fall back to a full `Scan`. `C_Item.GetItemCount(id, false, false, true)` is trusted.

### TooltipCache (`core/TooltipCache.lua`)

```lua
KCM.TooltipCache.Get(itemID) -> { healValue, healValueAvg, healOverSec,
                                  manaValue, manaValueAvg, manaOverSec,
                                  healPct, manaPct, isPctPerSecond, pctOverDurationSec,
                                  isConjured, hasStatBuff, isFeast, buffDurationSec,
                                  isWeaponEnhance, weaponAffinity,   -- "bladed"|"blunt"|"any"
                                  isAugmentRune,
                                  statBuffs = { {stat, amount}, ... },
                                  -- vanilla wording, read by the WoW Forever paths:
                                  absorbValue, absorbSchool, effectValue,
                                  weaponWordAffinity, isVanillaWeaponEnhance, weaponEnhanceValue,
                                  minLevel, maxLevel, itemName, pending, unsupported }
KCM.TooltipCache.Invalidate(itemID)
KCM.TooltipCache.InvalidateAll()
KCM.TooltipCache.IsUsableByPlayer(itemID) -> bool
KCM.TooltipCache.Snapshot() -> { total, pending, unsupported, pendingIds }  -- read-only, fetches nothing
```

`pending` also covers the partial-tooltip case: a Consumable whose parse yields no recognizable effect (no heal/mana/stat/duration, not a weapon enhance, not an augment rune) stays pending rather than caching as final, because `GET_ITEM_INFO_RECEIVED` does not re-fire for an item whose basic info was already cached. That hold is bounded once the body has arrived (more than the name line): such a stub is re-fetched at most once per moment (`GetTime()`, so once per frame) and, after `TC.BODY_TRIES` (3) distinct moments that still parse no effect, cached as final with `effectless = true` (review F-002; it was re-fetched about nine times per discovery pass, forever). A name-only tooltip stays pending without a bound; `Invalidate` resets the count. The seed probe records an `effectless` entry as `noEffect`, exactly like a pending one. `unsupported` marks the build where `C_TooltipInfo.GetItemByID` is missing entirely.

If `C_TooltipInfo.GetItemByID` returns nil or empty, the cache marks the id `pending`. The first `GET_ITEM_INFO_RECEIVED` for that id invalidates the entry and triggers a recompute (for bag items only — see [data-flow.md GIIR split](./data-flow.md#giir-bagnon-bag-split)).

### WeaponSlots (`core/WeaponSlots.lua`)

```lua
KCM.WeaponSlots.SlotAffinity(slot) -> "bladed" | "blunt" | "other" | nil  -- slot 16 (main) / 17 (off)
                                   -- "other" = a weapon that takes no stone (bow, gun, wand):
                                   -- oils apply, stones do not. nil = no weapon in the slot.
```

Reads the equipped weapon's numeric `subClassID`, gated on `classID == Weapon` so a shield or an off-hand frill never reads as enhanceable. Numeric = locale-independent. **`nil` means one thing only: no weapon in that slot.** A weapon in neither stone table answers `"other"` — a bow, gun, crossbow or wand takes no whetstone and no weightstone, but an oil (`weaponAffinity == "any"`) applies to it exactly as it does to a sword. Until 2026-09-11 those two answers were the same `nil` and `PickBestForSlot` read it as the first, so every hunter got the empty-state macro while holding a picked oil. Consumed by `Selector.PickBestForSlot` and by `settings/Category.lua`'s WPN_ENCH page header.

### SpecHelper (`core/SpecHelper.lua`)

```lua
KCM.SpecHelper.GetCurrent() -> classID, specID, specKey, specName
KCM.SpecHelper.MakeKey(classID, specID) -> "<classID>_<specID>"
KCM.SpecHelper.TreeKey(classID, index) -> "<classID>_t<index>"   -- WoW Forever; t0 = class-wide (CM-51)
KCM.SpecHelper.IsSpecKey(key) / ParseTreeKey(key) -> classID, index / TreeName(classID, index)
KCM.SpecHelper.LeadingTree(groups) -> index   -- 0 for no points or a tie
KCM.SpecHelper.InvalidateTree()                -- drop the kept tree reading (KCM:OnTalentTreeChanged)
KCM.SpecHelper.AllSpecs() -> { { classID, specID, specKey, specName }, ... }
KCM.SpecHelper.GetStatPriority(specKey) -> { primary, secondary = { ... } } (Retail) | { ranked = { ... } } (Forever)
KCM.SpecHelper.STATS -> { ranked, primaries?, stats } -- this client's stat model (KCM.PerClient)
KCM.SpecHelper.CleanRanked(list) / IsOverride(entry) / DescribePriority(p)
KCM.SpecHelper.WithStatPriority(specKey, entry|nil) -> the whole statPriority map, one spec replaced (pure)
```

`GetStatPriority` merges in this order: user override (`db.profile.statPriority[specKey]`) → seed default (`KCM.SEED.STAT_PRIORITY[specKey]`) → class-primary fallback. `statPriority` is a whole-value schema row, so it is never written in place. `WithStatPriority(specKey, entry)` answers the whole map with one spec's override replaced (or dropped, for a nil entry) and writes nothing. Every writer hands that map to `KCM.Schema:Set("statPriority", …)`: the Stat Priority page's `writeStatPriority` and Defaults, `/cm stat primary|secondary|reset` (`/cm stat order|reset` on WoW Forever), and Reset all priorities. Spec + spell lookups route through `KCM.Compat`.

### Settings panel (`settings/Panel.lua` + `settings/PanelRows.lua` + `settings/OptionsShim.lua` + per-page modules)

```lua
-- Lifecycle (preserved API; called by Core / Debug / SlashCommands / Pipeline)
KCM.Settings.Register()      -- = the file-local registerPanel; the PLAYER_LOGIN /
                             --   ADDON_LOADED bootstrap calls registerPanel directly,
                             --   so this is the named alias, not the live call path
-- Everything on KCM.Options below Register is settings/OptionsShim.lua's; the
-- schema, the chrome and Register itself are settings/Panel.lua's.
KCM.Options.Open(pageKey?)   -- UI.OpenOptionsPanel(pageKey): the parent About canvas, or
                             --   the page with that panelKey ("macrobar" from the bar's
                             --   drag strip), sub-pages force-expanded; false in combat
KCM.Options.MacroTabs()      -- the Macros strip: { { key, label, tooltip }, ... }
KCM.Options.SetMacroTab(key) -> bool  -- select a category tab from outside the strip

-- Refresh
KCM.Options.Refresh()        -- immediate: re-render every shown panel
KCM.Options.RequestRefresh() -- trailing-edge debounced (1.0s quiet, 3.0s hard cap; one timer per burst)

-- Schema layer
KCM.Settings.Schema          -- ordered list of {panel, section, group, path, type, label, default, apply?}
KCM.Settings.RegisterTab(key, builder)            -- per-page module entry point
KCM.Settings.order           -- { "general", "macros", "statpriority", "macrobar", "profiles" }
KCM.Settings.macroOrder      -- the Macros strip's tab order: { "food", ..., "battle_rez" }
KCM.Settings.MACROBAR_TABS   -- the Macro Bar strip: { { group, label, draw }, ... }
KCM.Schema:Set(path, value) -> bool               -- unified validate → normalize → store → apply → refresh seam
KCM.Settings.Helpers.schema  -- the LibKa0s-Schema-1.0 instance (KCM.SchemaStub's when the library is absent)
KCM.Settings.Helpers.Get(path) -> value           -- schema.Get
KCM.Settings.Helpers.Set(path, value) -> true | false, err, why  -- schema.Set, prints nothing
KCM.Settings.Helpers.AddRows(list) / AddRow(row)  -- stamp the type rules and index the rows
KCM.Settings.Helpers.FindSchema(path) -> row | nil
KCM.Settings.Helpers.ValidateSchema() -> errorCount
KCM.Settings.Helpers.ValidateSchemaValue(def, value) -> coerced | nil, reason  -- a read of TYPE_RULES, no write
KCM.Settings.Helpers.SetAndRefresh(path, value) -> bool  -- the mutation seam KCM.Schema:Set wraps
KCM.Settings.Helpers.RefreshAllPanels()   -- structural: re-render the shown page, flag the rest dirty
KCM.Settings.Helpers.RefreshScalars()     -- scalar: re-sync widgets in place, no rebuild (options-ui-§11)

-- Panel-build helpers (called by per-page modules). AttachTooltip / AddSpacer /
-- CustomCheckbox / EnsureScroll / PatchAlwaysShowScrollbar / ResetScroll /
-- RenderField / SetRenderer / RefreshAllPanels / RefreshScalars are
-- forwarders onto Helpers.instance, the LibKa0s-Options-1.0 instance; Section
-- and CreatePanel are wrappers that add what the library has no model for
-- (the section tracker, the ctx's render state, the Defaults combat guard).
-- RefreshAllPanels used to be a same-name-opposite-meaning trap; the library
-- grew the two-tier split in Options minor 3 ([LIBKA0S-05](https://github.com/tusharsaxena/ConsumableMaster/issues/24)) and the semantics
-- now match, which is why both are plain forwarders.
KCM.Settings.Helpers.instance                        -- the library instance
KCM.Settings.Helpers.CreatePanel(name, title, opts) -> ctx
KCM.Settings.Helpers.SetRenderer(ctx, fn)
KCM.Settings.Helpers.ResetScroll(ctx)
KCM.Settings.Helpers.EnsureScroll(ctx) -> AceGUI ScrollFrame
KCM.Settings.Helpers.PatchAlwaysShowScrollbar(scrollWidget)
KCM.Settings.Helpers.Section(ctx, label)
KCM.Settings.Helpers.RenderField(ctx, def, parent?, relativeWidth?)
KCM.Settings.Helpers.Button(ctx, spec)
KCM.Settings.Helpers.ButtonPair(ctx, leftSpec, rightSpec)
KCM.Settings.Helpers.Grid(ctx, items)
KCM.Settings.Helpers.CustomCheckbox(ctx, parent, relWidth, spec)   -- non-schema-backed checkbox
KCM.Settings.Helpers.Label(ctx, text, fontSize?)              -- "medium" sets GameFontHighlight through the widget, which the skin hooks
KCM.Settings.Helpers.AddSpacer(scroll, height)
KCM.Settings.Helpers.AttachTooltip(widget, label, tooltip)
KCM.Settings.Helpers.BuildAboutContent(ctx)             -- parent canvas content, via the library's BuildLandingPage
```

`RequestRefresh` is the panel-side equivalent of pipeline coalescing — it collapses a burst of `GET_ITEM_INFO_RECEIVED`-driven `Pipeline.Recompute` runs into one panel rebuild. It is driven by the `PANEL_REFRESH` bus message. User-driven mutations (add / remove / move buttons) call `Refresh` directly via `afterMutation` for snappy click response. Detail in [data-flow.md GIIR split](./data-flow.md#giir-bagnon-bag-split).

It arms **one timer per burst**, not one per call: the first request schedules `onRefreshDue`, every request after it only stamps the clock, and the one live timer re-arms itself for whatever quiet is still owed. `REFRESH_MAX_WAIT_SEC` is a hard bound on the whole wait rather than on any single timer's delay, so a storm that never goes quiet still rebuilds at three seconds. `tests/perf.lua`'s `refreshBurst` scenario measures the 150-call burst — one timer, zero bytes — and `tests/test_settingsui.lua` pins the behavior.

While the Macros page's Add-by-ID box has focus or holds text (`O.AddByIDBusy`, `settings/CategoryAddByID.lua`), `onRefreshDue` holds the rebuild and asks again a quiet second later as a fresh window. The line's own pre-warm and name lookup produce the very `GET_ITEM_INFO_RECEIVED` events this path rebuilds on, and a rebuild releases the box: the library's `OnRelease` drops a pending name lookup and clears the text, with no word on the status line. A stalled timer (the harness's inline `C_Timer`) is not held. `tests/test_addbyid.lua` pins the hold.

`RefreshAllPanels` iterates every previously-shown panel ctx and re-runs its `_renderFn`. Renderers call `ResetScroll(ctx)` before re-adding children so a re-render after a mutation starts on a clean slate.

### Macro bar (`core/MacroBar*.lua`, `core/MacroDisplay.lua`, `modules/MacroBar*.lua`)

```lua
-- Pure (headless-tested)
KCM.MacroBarLayout.Grid(count, cfg)      -> { positions, width, height, cols, rows }
KCM.MacroBarLayout.Dimensions(count, cfg)-> cols, rows
KCM.MacroBarModel.NormalizeOrder(order, allKeys?) -> order, changed
KCM.MacroBarModel.Swap(order, a, b)      -> bool          -- drag-to-swap primitive
KCM.MacroBarModel.VisibleKeys(order, shown) -> array
KCM.MacroBarModel.Order() / Visible() / Config() / IsEnabled()
KCM.MacroBarModel.VisibilityResult()     -> state, why, driver   -- words, for the debug log and diagnostics
KCM.MacroBarModel.MacroName(catKey) / KeyForMacroName(name)
KCM.MacroBarModel.Labels(catKey)         -> fullName, shortName
KCM.MacroBarLayout.LabelAnchor(cfg)      -> point, relPoint, x, y, justifyH
KCM.MacroBarLayout.CountAnchor(cfg)      -> point, relPoint, x, y, justifyH   -- the stack count, inside pairs only
KCM.MacroBarLayout.LabelFontSize(size, scalePct) -> points (6-24)
KCM.MacroBarLayout.Flyout(count, cfg)    -> { positions, size, width, height, point, relPoint, axis }
KCM.MacroBarLayout.IndicatorThickness(cfg) -> px (flyoutIndicatorScale % of button)
KCM.MacroBarLayout.IndicatorAnchor(cfg)  -> point, relPoint, x, y, rotation, w, h, glyph
KCM.MacroBarLayout.IndicatorClearance(cfg) -> dx, dy   (label vs indicator)
KCM.MacroDisplay.PickID / Texture / Count / Cooldown / SetTooltip / MacroIndex
KCM.MacroDisplay.TextureForID / CountForID / CooldownForID / SetTooltipForID
                                         -- same, keyed by opaque KCM ID (flyout)
KCM.MacroDisplay.SetTooltip(owner, macroName, place?)
                                         -- place = PlaceBody on the bar; none keeps ANCHOR_RIGHT (Settings canvas)
KCM.MacroDisplay.PlaceBody(tip, element) -> side   -- beside the bar's window group (Tooltip PlaceOr), then FollowGrowth
KCM.MacroDisplay.HideTooltip(owner)      -- every OnLeave's hide: only a tooltip `owner` owns (Tooltip HideFor)
KCM.MacroDisplay.IsEmpty(macroName, inCombat?) -> bool   -- nothing to use: no pick, no composite step in that half
KCM.MacroDisplay.Cooldown(macroName)     -> active, durationObject, start, duration
                                         -- start/duration withheld when secret

-- Frames
KCM.MacroBar.Update()                    -- the single apply seam; self-defers in combat
KCM.MacroBar.FlushPending()              -- called from KCM:OnRegenEnabled
KCM.MacroBar.SetEnabled(on) / SetLocked(locked) / ResetPosition()
KCM.MacroBar.SwapSlots(fromKey, toKey)   -- blocked in combat
KCM.MacroBar.Refresh() / RefreshCooldowns()
KCM.MacroBar.RefreshEmpty(fighting)      -- both edges of a fight: ask each button again whether it is empty
KCM.MacroBarButton.Create(parent, catKey, index) / Refresh / RefreshIcon
KCM.MacroBarButton.RefreshCooldown / ApplyStyle(btn, cfg)
KCM.MacroBarButton.ApplyCooldown(cd, active, durationObject, start, duration)
                                         -- shared with the flyout's entries;
                                         -- duration object first (combat-safe)
KCM.MacroBarButton.ApplyBorder(frame, anchorTo, cfg) / ApplyIconZoom(icon, cfg)
KCM.MacroBarButton.ApplyBackdropTex(tex, cfg)
                                         -- the chrome appliers ApplyStyle drives;
                                         -- the flyout's entries call the same three,
                                         -- and ApplyBorder owns the buttonBorder==false
                                         -- hide, so no caller repeats that test
KCM.MacroBarButton.ApplyCount(owner, cfg)          -- the count's face, color, size and place (slots and entries)
KCM.MacroBarButton.FadeEmpty(btn, cfg, inCombat?)  -- Empty button opacity, on the icon texture alone
KCM.MacroBarFlyout.Create(button, catKey, index)   -- indicator + secure container
KCM.MacroBarFlyout.Apply(button, cfg, scoreCache?) -- content; no-op in combat
KCM.MacroBarFlyout.Candidates(catKey, cfg, scoreCache?) -- capped + inverted list
KCM.MacroBarFlyout.RefreshCooldowns(button) / RefreshCooldown(entry)
KCM.MacroBarFlyout.ApplyBackdrop(flyout, cfg)      -- paints flyout.bg, not the handler
KCM.MacroBarFlyout.Close(flyout)                   -- click path; declines in combat
KCM.MacroBarFlyout.IdleTick(flyout, elapsed, delay)-- hover-aware idle countdown
KCM.MacroBarFlyout.StandDown() / StandUp()         -- kcmCombat drivers off / on (MB.Update)
KCM.MacroBarFlyout.MAX_ENTRIES                     -- pool ceiling
```

On by default (and unlocked, so the drag handle shows) — schema v2 brings
upgrading profiles to the same state, once. Slots are
`SecureActionButtonTemplate` buttons whose `macro` attribute is stamped once and
never rewritten, so reordering moves anchors only. Full design + combat contract
in [macro-bar.md](./macro-bar.md).

### Debug (`core/Debug.lua` + `core/DebugLogSetup.lua`)

```lua
KCM.Debug.IsOn() -> bool                      -- reads the flag (DebugLog.IsEnabled, else State.debug)
KCM.Debug(tag, fmt, ...)                      -- callable sink; gated, secret-safe; early-returns when off
                                              --   Read side only — there is no KCM.Debug.Toggle;
                                              --   DebugLog.SetEnabled is the single write path (debug-logging-§5)

KCM.DebugLog.SetEnabled(on) / IsEnabled() / Toggle()   -- Toggle flips the flag
KCM.DebugLog.AddLine(tag, msg) / Clear()
KCM.DebugLog.Show() / Hide() / Toggle_Window() / IsWindowShown() / ShowCopy()
KCM.DebugLog.RefreshHeader() / UpdateScrollBar() / UpdateStatus()   -- header, scrollbar + line counter (debug-logging-§11)
KCM.DebugLog.RunDiagnostics(spec) -> n                -- the debug-logging-§14 report; the stub prints one line, returns 0
KCM.DebugLog.Report(tag, title, fn) -> n              -- a /cm report (owner's ruling 2026-11-08): fn(out) writes the body;
                                              --   ungated to the console, shown if hidden, one chat pointer line;
                                              --   the stub prints the body to chat with no pointer (the library's D:Report)
KCM.DebugLog.Serialize(value, opts) -> lines, truncated   -- the library's D:Serialize; the stub answers one line
KCM.DebugLog.FormatPlain(ts, tag, msg) / FormatColored(ts, tag, msg)   -- pure formatters (the library's)
KCM.DebugLog.instance                         -- the LibKa0s-DebugLog-1.0 instance itself
```

Every `KCM.DebugLog.*` above is a thin forwarder onto that instance. Two names are
host names on purpose: `Toggle` flips the **flag**, while the library spells its
**window** toggle `Toggle` — so ours is `Toggle_Window`, and aliasing them name for
name would invert `/cm debug`.

Diagnostics route to the on-screen console (`ConsumableMasterDebugWindow`); chat is a fallback only when the console is unavailable. See [debug.md](./debug.md).

### Skin (`core/SkinSetup.lua`)

```lua
KCM.Skin                                      -- the owner's facade, Skin:For("ConsumableMaster"): the painting
                                              --   vocabulary plus Token / Color / Resolve / OnLooksChanged
KCM.SkinChoice() -> source, skin              -- the stored pair through the schema seam; "ka0s", "ka0s" before AceDB
KCM.WriteSkinChoice(source, skin, ignore, media)   -- the write seam: every half through KCM.Schema:Set
KCM.SkinOverride() -> font, texture           -- the stored overrides, false for the skin's own
KCM.ApplySkinChoice(source?, skin?)           -- Skin:SetChoice; no argument applies the whole stored choice
KCM.ApplySkinIgnore(panel?, fonts?) / KCM.ApplySkinOverride(font?, texture?) / KCM.ApplySkinOutline(mode?)
KCM.SkinColor(name) / KCM.SkinEscape(name)    -- a token at the call site's arity, or as a |cff escape
KCM.SkinPanelOn() / SkinPanelColor(name) / SkinPanelEscape(name)
KCM.SkinPanelText(fs, role)                   -- the settings surfaces' reads: the skin, or the stock look
                                              --   while the Scope's Ignore settings panel is on
KCM.SkinPanelMark(tex, art, icon, token) / SkinPanelMarkOpts(art, icon, token)
KCM.SkinPanelGlyph(button, art, icon, token) / SkinPanelMarkText(markup, icon, size, token)
KCM.SkinPanelGhost(art, icon, token)          -- a reorder row's carried mark: ghostIcon, ghostIconColor
KCM.SkinPanelHoverArt(tex)                    -- the settings marks (cause L6): S.Mark, S.MarkText, or stock
KCM.SkinAcquire(ace, type) / SkinPaintAce(w) / SkinPaintAceTree(c) / SkinOnRelease(w, fn)
KCM.MaybeShowSkinPicker() / HideSkinPicker() / SkinPickerSpec()   -- the first-run picker (O3)
KCM.RunSkinVerb()                             -- the reserved `/cm skin` verb's act (O.SkinVerb)
KCM.SKIN_TOKENS / SKIN_FALLBACK / SKIN_OPTIONS / SKIN_SOURCE_OPTIONS / SKIN_OUTLINE_OPTIONS
```

The four owner tokens, the repaint flow and what follows the skin are
[skins.md](./skins.md).

## Module publishing pattern

Every module uses the same idiom:

```lua
local _, NS = ...
local KCM = NS
KCM.Foo = KCM.Foo or {}
local F = KCM.Foo
```

- Every file receives the same private namespace table as its second vararg; `core/Namespace.lua` loads first and names it. There is **no `_G.KCM`** — `local KCM = NS` is a per-file transition alias.
- Never overwrite an existing `KCM.Foo` without `or {}` — another file may have reached it first.
- Never make the local shadow the namespace (`local KCM = {}` would break everything downstream).
- Expose the public API on `F` (or `KCM.Foo` directly). Keep helpers `local` to the file.

## LibKa0s adoption

Moved here from [ARCHITECTURE.md](./ARCHITECTURE.md#libka0s-adoption), which keeps the summary.

Each major is adopted by the same shape: one host **setup file** resolves what only the addon can
know, builds ONE instance via `lib:New(descriptor)`, publishes the addon's existing **flat,
dot-callable** names as thin forwarders onto that instance, publishes the instance itself as
`.instance` for identity assertions, and carries a degradation stub for a missing library.

| Major | Host half | What the addon keeps |
|---|---|---|
| `Core-1.0` | `core/CoreSetup.lua` | `KCM.PREFIX` (read live via a prefix *function*, never captured), the `print` sink the harness listens on, and `KCM.SwatchColor` — the one wrapper over `lib.RGBA` + `lib.ResolveColor` that teaches the library this addon's positional `{ r, g, b, a }` shape and each surface's own four-channel fallback (`options-ui-§17`) |
| `DebugLog-1.0` | `core/DebugLogSetup.lua` | the shipped font, `KCM.State.debug` as the flag's single home, the `[Init]` content, the panel repaints |
| `Slash-1.0` | `settings/Slash.lua` | the `COMMANDS` table and the `STRINGS` overrides that keep this addon's shipped wording (both passed in, never owned), and the descriptor's `profiles` thunk (`KCM.db`) behind `/cm profile` (minor 17). The verb bodies and their `*_COMMANDS` namespaces stay in `core/SlashCommands.lua`, the `/cm dump` targets in `core/SlashDump.lua`, and the `KCM_CONFIRM_RESET` popup with the verbs (CM-47). |
| `Options-1.0` | `settings/OptionsSetup.lua` (the seam) + `settings/Panel.lua` (the addon's half) | the schema rows and the `SetAndRefresh` / `SetManyAndRefresh` doors (the write seam behind them is `Schema-1.0`'s, the next row), `Grid` / `Button` / `ButtonPair` / `Label`, `EnumValues` (`LSMValues` was host-owned beside it until `M4-C1`; it is the library's outright now), `RegisterRows` (which stamps `panel`, `section` and this addon's `apply` onto a composed block, then the type rules), the page order (`KCM.Settings.order`, five pages, Profiles last) and the Macros strip's tab order (`KCM.Settings.macroOrder`, sixteen categories per client), the `KCM.Options` shim — `Register` here, and the run-time `Refresh` / `RequestRefresh` / `Open` plus the refresh debounce in `settings/OptionsShim.lua`, peeled off at the 1500-line cap; `Register` and `Open` delegate to the library's `CreateOptionsPanel` (fed through `RegisterOptionsPage` in the page order, with the descriptor's `buildMain` and `validate`) and `OpenOptionsPanel`, which own the category, its combat park and replay, the open's combat refusal and the sidebar expand — and the two reset vetoes `KCM.Settings.VetoedFromResetAll` — which the seam publishes and hands to the library as its descriptor's `skipRestoreAll` (`options-ui-§3`) — and `KCM.Settings.VetoedFromEveryReset`, the one-row carve-out `launcher-§3` requires: it reads a row's `neverReset` stamp, the global veto asks it first, and `settings/General.lua`'s page `Defaults` walk asks it too, so a player's minimap-button choice survives **both** resets. The tab strip (`options-ui-§13`) and the tabbed page `RenderTabbedSchema` behind the General page (its descriptor `rowsForPage` answers the rows whose `panel` is the page key), the page banner (`options-ui-§14`), the row engine `RenderRows`, the id line `IdInput` behind a category tab's Add-by-ID (minor 16; this addon hands it a host kind whose `resolve` calls the library's `ResolveId` for names, the category's `Selector.BuildCandidateSet` IDs, plus the items in the bags under Type=Item, as `candidates` for those names and the as-you-type suggestions, and names its ids' library kind as `base` — `"item"` or `"spell"` per Type — so the rows wear the tier icon, quality color or subtext while this addon's resolver still decides what is added; it keeps its own rows) and the four **composers** — `MasterControls`, `ColorPair`, `BorderGroup`, `FontGroup` (`options-ui-§15`–`options-ui-§17`) — are the library's, called by the page files, as is `O.IconChooser` (with `fileIdOnly`, `db = KCM.db`), the Empty macro icon row the Macros page draws once, in its page band through `O.PageHeader` (`settings/Category.lua`'s `renderEmptyIconBand`, IC-CM, v1.124.0; in the band since the 2026-12-09 settings rework), which opens `IconBrowser`. `Helpers.CreatePanel` forwards each page's `defaultsTooltip`, the Defaults button's tooltip body (`options-ui-§13`) |
| `Schema-1.0` | `settings/Panel.lua` (the instance, published as `Helpers.schema`) + `settings/SchemaStub.lua` (the degradation stub, `KCM.SchemaStub`) | the rows and their `TYPE_RULES` (each type split into `validate` and `normalize`, stamped onto the row by `AddRows` / `RegisterRows`), the descriptor's `resolveRoot` (`db.profile`), `announce` / `announceBatch` (a row's host `apply` run through the `onChange for <path> failed` reporter, then one refresh; a batch runs the caller's reactor or each distinct `apply` once), the `[Set]` formatter, `resetExempt` built from the `neverReset` rows, and the two rows with a store of their own (`state.debugConsole`, `global.minimap.shown`, stamped in `settings/General.lua`; the minimap row's path says *shown* while its store key is still LibDBIcon's `db.global.minimap.hide`, which its get/set invert onto, anti-pattern #81). The library owns the path walk, the index, the pipeline, `SetMany`, the bulk bracket and the profile reset's count. Adopted at v1.56.0 ([#39](https://github.com/tusharsaxena/ConsumableMaster/issues/39)): an unknown path is refused rather than stored, a table value is copied into the store, and the `[Set]` line is written before the reaction ([schema.md](./schema.md#the-write-seam)) |
| `Lifecycle-1.0` | `core/LifecycleSetup.lua` | what "inert" MEANS for this addon — the `standDown` / `standUp` pair — and nothing else. The library owns no frames, no events, no settings and no storage; what it knows is whether the hold set is empty. The two holds are `disabled` (from the stored `enabled` path) and `perf` (taken by `Perf-1.0` itself, never by the host). There is no `:StandUp()` member and its absence is the point |
| `Perf-1.0` | `core/PerfSetup.lua` | `/cm` as the taught command, `ConsumableMasterPerfDB` as the capture ring, and the three sinks. The `suspend`/`resume` pair it used to carry moved to `Lifecycle-1.0`'s latch at Perf minor 12, which requires `descriptor.lifecycle` — a second teardown path beside the disable arm is the anti-pattern, not an implementation detail |
| `Media-1.0` | `core/MediaSetup.lua` | this addon's folder name (a vendored library cannot work out which folder it was copied into) and the one `Media.RegisterLSM` call, made at file load. Publishes `KCM.Icon` / `KCM.MediaFont`; its TOC position is load-bearing, because `core/DebugLogSetup.lua` resolves the console font eagerly |
| `Env-1.0` | `core/EnvSetup.lua` | `addonName` again, and the degradation path — an install without LibKa0s repeats the two `C_AddOns` ladders this seam replaced. Publishes `KCM.Meta(field)` and `KCM.Version()` (`/cm version`, the About page's notes) |
| `Compat-1.0` | `core/Compat.lua` | the call surface `KCM.Compat.X`, which did not move: six members are the library's (`GetSpecialization`, `GetSpecializationInfo`, `GetSpellName`, `IsSecret`, and the client helpers `ClientKey` and `ForClient`, wired by the WoW Forever port) and four stay host code because the major does not carry them (`GetNumSpecializationsForClassID`, `GetSpecializationInfoForClassID`, `ClassIDs`, `GetItemInfo`), documented in [compat-layer.md](./compat-layer.md). No instance: the major is stateless. With it absent each wired reader answers `nil` (the API document's *reader arm*) and `IsSecret` re-implements its one-rung body (the *guard arm*, a commented, deliberate duplication, `options-ui-§1`). Adopted at v1.55.0 |
| `Bus-1.0` | `core/Bus.lua` | the publisher `KCM.bus`, the seam names `KCM.NewBusTarget(subscribe)` / `KCM.Bus.StandDown` / `KCM.Bus.StandUp` / `KCM.MSG` (their bodies delegate to one record, `KCM.busRecord`, whose `isDown` asks `KCM.IsStoodDown` through a closure), the position of the bus in the latch's sequence (first on the way down, first on the way up, `core/LifecycleSetup.lua`), and the one debug line naming any registration the replay rejected. Degrades to the untracked-target stub (`options-ui-§1`). Adopted at v1.55.0 |
| `Skin-1.0` | `core/SkinSetup.lua` | the owner's name (the folder) and label (`Ka0s Consumable Master`), the read and write seams over the `skin.*` rows (`KCM.Schema:Set`, never a raw store), the four owner tokens and their Ka0s Default pixels, the host copy of the Ka0s Default values the degraded facade answers (`KCM.SKIN_FALLBACK`), what each surface paints (the custom widgets, the raw reorder rows, the macro bar's three companions through `BB.Follow`), the v4 reset and v5 flags steps in `core/Database.lua`, the Font outline (`skin.outline`, `KCM.ApplySkinOutline`), the reserved `/cm skin` verb (`KCM.RunSkinVerb`), and when the first-run picker shows. The library owns the skins, the Skin tab, the picker window, the EllesmereUI provider and every library-drawn surface's paint. Adopted at v1.80.0 (the 2026-10-29 skinning rollout) |
| `Widgets-1.0` | none — `settings/CategoryPools.lua`, `settings/MacroBarSlots.lua`, `settings/StatPriority.lua`, `modules/MacroBar.lua` and `core/ConsumableMaster.lua` each resolve the major at the call site | three members. The fader (WidgetsFade, since the v1.134.0 re-vendor, FF-2): `core/ConsumableMaster.lua`'s `OnInitialize` registers this addon's config (`RegisterFade(addonName, fn -> db.profile.general)`), and `modules/MacroBar.lua` routes the bar through `Fader` / `FadeShow` / `FadeHide` / `FadeIsFading`. The library's own windows (the debug console, its copy window, the perf panel, the icon browser, the skin picker) fade by that config with no host call. `DragHandle` is the macro bar's unlocked strip (`modules/MacroBar.lua`'s `buildBar`), with its place spec, `place = { extent = bar, grow = macroBar.growthV }` and no `onDrop`, since the v1.124.0 re-vendor (PS-CM, LibKa0s#120): the library puts the strip on the edge the bar grows away from and flips it at the screen's edge, while `savePosition` still saves the bar's own point and every host move path calls `handle:Place()` ([macro-bar.md](./macro-bar.md#the-drag-handle)). `ReorderPool` (LibKa0s#161, since the v1.138.0 re-vendor; minor 2 since v1.139.0) is behind every list: the Stat Priority page's secondary or ranked stats, and since FU-CM-LISTS a single category's priority rows (one list a tab, stepped first build), each of a composite's two combat-state sections, Retail Poison's two sections and the Macro Bar page's Buttons tab (slot rows and a fixed rule row), each built once and kept on its page's ctx; `ReorderList` is behind none ([ARCHITECTURE.md → Reorder lists](./ARCHITECTURE.md#reorder-lists)). There is no setup file and no instance: the widget is a plain constructor with no addon-wide state to teach it, so a page asks `LibStub` in silent mode on each render. With the major absent no handle and no row box are drawn and the lists lose their in-panel reordering entirely — `/cm priority <cat> up\|down` is what still moves a priority row. Each page parks every list it keeps at the TOP of its render, before the scroll is cleared (`options-ui-§18`); the Macros page keeps them by name because a composite page draws two |
| `Tooltip-1.0` | none — `core/MacroDisplay.lua` and `modules/MacroBar.lua` each resolve the major at call time, in silent mode | the macro bar's tooltip placement (AD-92-CM, LibKa0s#92): `modules/MacroBar.lua`'s `buildBar` registers the bar as a window group (`SetGroup`) whose companions, re-read on each hover, are the drag strip and every built flyout; `core/MacroDisplay.lua` owns a placed tooltip at `ANCHOR_NONE` (`Own`, from `MD.SetTooltip` with a placer and `MD.SetTooltipForID`) and `MD.PlaceBody` puts a slot's or flyout entry's tooltip beside that group (`PlaceOr`, whose body kind is `PlaceBeside`) and follows its growth (`FollowGrowth`); `MD.HideTooltip` hides only a tooltip its own element owns (`HideFor`). Minor 2's three members arrived with the v1.124.0 re-vendor (RV124A-CM), feature-detected on `PlaceOr`. No setup file and no instance. With the major absent no group is registered and a body tooltip attaches centered above its element (`TIP_GAP`, 2 px). See [macro-bar.md → Tooltip placement](./macro-bar.md#tooltip-placement). Adopted at the v1.105.0 adoption |
| `Role-1.0` | none — `core/SpecHelper.lua` resolves the major at call time, in silent mode | one member, `Groups()`, on WoW Forever only (`SpecHelper.STATS.treeKeyed`): the talent trees in display order with the points spent in each, from which `SpecHelper.LeadingTree` picks the stat priority's tree (CM-51, issue #51). No setup file and no instance. With the major absent, or before the talent data arrives, `Groups()` answers nothing and the spec is the class-wide `t0`; that reading is not kept, so the next read tries again |
| `Item-1.0` | `core/ItemSetup.lua` | two of the major's members: `ItemIDFromLink`, behind the Add-by-ID line's pasted-link path (`settings/CategoryAddByID.lua`, its `fromLink`), and `LoadItem`, behind `KCM.HydrateItem`, only while the addon is stood down (#40). `QualityFromLink` / `QualityLabel` / `BonusIDsFromLink` are pointedly not taken, and `core/TooltipCache.lua` stays this addon's own policy. The degradation stub is the same primitive in three lines, so a pasted link never works on one install and not another |
| `Launcher-1.0` | `core/LauncherSetup.lua` | the addon's FOLDER name (used for BOTH registrations — LibDBIcon keys the button's saved position by it), the 128 logo path built from that name, the broker **label** — `Ka0s Consumable Master`, the brand name in plain text, deliberately neither the TOC `## Title` (a Title may carry color escapes and one in the collection does) nor the folder name, and wired to neither (`launcher-§1`) — a THUNK answering `db.global.minimap` (never the table itself — a table captured at file load is one AceDB later replaces), `openSettings` → `KCM.Options.Open` (the left click, always — minor 4; the menu's *Open settings* too), `openSkinPicker` → `KCM.RunSkinVerb` (the menu's *Open skin selector*), `version` (`KCM.Version()`, TOC first) for the minor-3 status tooltip, and the minor-4 options menu's two pairs: *Enabled* — `isEnabled` (the DISABLED hold only) + `setEnabled`, which runs `/cm enable` / `/cm disable`'s own body, `KCM.SlashCommands.Verbs.SetEnabled` (published by `settings/Slash.lua`) — and *Locked* — `isLocked` (`macroBar.locked`, the *Lock frame* row's value) + `toggleLock`, which runs `/cm lock` / `/cm unlock`'s own body, `KCM.SlashCommands.Verbs.RunLock(not cfg.locked)`, so the write goes through `KCM.MacroBar.SetLocked`, i.e. the same `KCM.Schema:Set("macroBar.locked", …)` seam the Master controls checkbox and `/cm bar lock` take, and the confirmation line is the verb's, including its "the bar is off" wording for a switched-off bar. Deliberately no `isTestMode` / `toggleTestMode` (no test mode: the unlocked bar is the preview), no `isWindowShown` / `toggleWindow` (no standalone window) and no `onTooltipShow` (the library draws the whole block); the minor-4 retirees `onClick`, `leftClickLabel`, `disabledLine` and `slash` are not passed. The library owns the click dispatch, the menu and its gray while disabled, so both buttons are satisfied on both surfaces by construction. No degradation stub — `core/PerfSetup.lua`'s convention: an absent major is an absent feature, and both callers (`KCM:OnInitialize`'s `Register`, the schema row's `set`) branch on nil |

Three rules here are load-bearing rather than stylistic:

1. **Never bind a printer or a prefix by value.** Every `lib:New` snapshots its descriptor once, so a
   captured `KCM.Say` freezes the load-time function object and every later swap — including the
   suite's — goes unseen. Pass a thunk.
2. **A degradation stub's OMISSIONS are its contract.** `core/DebugLogSetup.lua` publishes no
   `instance` precisely because that absence re-arms `core/Debug.lua`'s chat fallback — the emitter
   in `core/Debug.lua` (`KCM.Debug`'s `__call`) probes `DL and DL.instance`, not any named method. It publishes no
   `AddLine` either, so a stub can never silently swallow `core/PerfSetup.lua`'s ungated perf log. `settings/Panel.lua` registers no Blizzard
   category at all, because one opening onto an empty canvas would leave the user unable to tell a
   broken install from a broken addon. `KCM.LIBKA0S_MISSING` (set in `core/CoreSetup.lua`) is the one
   shared cause clause; each seam appends only its own "so *what* is unavailable".
3. **Adoption is per-part, and declining is normal.** Where the library disagrees with the addon it is
   recorded as a `LIBKA0S-*` issue in this repo's GitHub issues rather than worked around
   or silently taken. The three long-running declines — the slash dispatcher ([LIBKA0S-01](https://github.com/tusharsaxena/ConsumableMaster/issues/20)), the options
   row makers ([LIBKA0S-04](https://github.com/tusharsaxena/ConsumableMaster/issues/22)) and the options page registry ([LIBKA0S-05](https://github.com/tusharsaxena/ConsumableMaster/issues/24)) — have all since been adopted,
   two of them only after the blockers were fixed upstream and re-vendored; what is still declined is
   `Sl:CliResetAll` ([LIBKA0S-12](https://github.com/tusharsaxena/ConsumableMaster/issues/27)), because this addon's global reset also wipes `categories`,
   the item-list registry, which no row describes. Never patch the vendored copy: a fix belongs
   upstream, then re-vendored. `core/LSMPatch.lua` used to be cited here as the precedent for
   third-party fixups living in `core/` rather than in `libs/`; it was the wrong precedent and it is
   gone. A fixup that writes to a **process-global** registry — AceGUI's widget types — is a LibKa0s
   concern, because a per-addon copy of it is one registration per addon and only the last one
   counts. That one ended with the widget it fixed: `Ka0sMedia_*` is the only media picker now. A fixup with no reach beyond this addon would still
   belong in `core/`.

## Peel history

Moved here from [ARCHITECTURE.md → Files over the 1500-line cap](./ARCHITECTURE.md#files-over-the-1500-line-cap), which keeps the census and the band on notice. The two test-suite peels are the cuts issues [#32](https://github.com/tusharsaxena/ConsumableMaster/issues/32) and [#33](https://github.com/tusharsaxena/ConsumableMaster/issues/33) named. The line counts below are the figures on the day of each cut, not today's.

**What the peel did**, for the next reader who wonders where a case went. Both were test suites, and
both moved cases WHOLE — not one assertion changed, and the harness registers exactly the same
cases it did before — the total did not move by one. (It has moved since, for unrelated reasons;
`docs/test-cases.md` is the live count.)

| Was | Is now |
|---|---|
| `tests/test_macrobar.lua` (2229) | `tests/test_macrobar.lua` (1425) — model, display, cooldowns, schema rows, click gating, the flyout's candidate list, master controls, the Defaults button |
| | `tests/test_macrobar_layout.lua` (432) — the four pure-geometry sections: grid, label geometry, flyout placement, indicator clearance |
| | `tests/test_macrobar_chrome.lua` (536) — the chrome appliers (`MacroBarButton.ApplyStyle`), the flyout's bind/apply pass, the `options-ui-§15/options-ui-§16/options-ui-§17` rows they honor, and the drag handle's three tooltips, their placement (beside the strip through `MB.PlaceTooltipBeside` at the peel; attached above the strip by the library since AD-92-CM, which retired that function) and the mark tint |
| | `tests/skin_switch_facts.lua` — not a suite: `Kit.skinSwitch`, the painted surfaces the kit's switch test flips, one setter per surface |
| | `tests/skin_widget_support.lua` — not a suite: one custom widget built under the kit's paint recorder, read by `tests/test_skin_surfaces.lua`, `tests/test_icon_rule.lua` and the switch facts |
| | `tests/macrobar_support.lua` — not a suite: the fixtures (`fcfg`, `buildBar`) read on both sides of a seam, SHARED through a `rawget` guard rather than copied |
| `tests/test_settingsui.lua` (2028) | `tests/test_settingsui.lua` (1255) — this addon's own settings wiring |
| | `tests/test_settingsui_optionsui.lua` (800) — the three `options-ui` conformance blocks (options-ui-§13 strips, options-ui-§18 reorder lists, options-ui-§13 wrapped-strip geometry) |

**The three band-leading suites were peeled on 2026-09-26** (CM-ATS-02, the automated-tests sweep's
ATS-14), each below 1000 on sections the file already drew, and again every case moved whole: the
harness registered 1112 cases before and 1112 after, with the same names.

| Was | Is now |
|---|---|
| `tests/test_slash.lua` (1426, 113 cases) | `tests/test_slash.lua` (940, 88) — the dispatcher and each namespace's parsing and replies |
| | `tests/test_slash_store.lua` (525, 25) — the verbs held to the store they leave: the #35 `/cm stat` and `/cm aio` characterization, the list-shaped rows, `/cm lock`/`unlock`, `/cm enable`/`disable` and the disabled refusal |
| `tests/test_macrobar.lua` (1425, 85 cases) | `tests/test_macrobar.lua` (713, 35) — model, schema rows, master controls, the Defaults button, the #35 slot-order writers |
| | `tests/test_macrobar_display.lua` (418, 31) — display resolution and the slot tooltip, Pickup, cooldown application and GCD-swipe suppression |
| | `tests/test_macrobar_flyout.lua` (331, 19) — the flyout's candidate list, click gating and its hover, idle-clock and combat hand-offs |
| `tests/test_settingsui.lua` (1440, 42 cases) | `tests/test_settingsui.lua` (972, 28) — this addon's own settings wiring, the page strips and the refresh debounce |
| | `tests/test_settingsui_category.lua` (488, 14) — the category reset popup, the Add-by-ID line and the #35 Stat Priority and composite writers |

Two of the #32/#33 cuts moved off the line numbers the issues recorded, because both files grew after the
issues were written. The macro bar's chrome block also had to take the three `options-ui-§15/options-ui-§16/options-ui-§17`
cases that arrived after it, which use its `styleButton`/`firstCall` fixtures; the settings suite's
cut is a middle slice rather than a tail, because two later blocks (the refresh debounce and the #35
characterization cases) now sit below the conformance blocks. The seams themselves are the ones the
issues named.

**`settings/Panel.lua` was peeled on 2026-09-16 at 1488 lines**, twelve under the cap — close enough
that the next ordinary edit would have breached it, and `docs/automated-tests/RESULTS.md` had carried
it as *Accepted* across three consecutive releases, which `automated-tests-§4` refuses a fourth time.
The cut is the seam the file's own section heading already drew: the schema-and-chrome half a page
module calls while it BUILDS stayed, and the run-time `KCM.Options` shim — `Refresh`,
`RequestRefresh`, `Open`, the refresh debounce and the three bus subscriptions that drive them — moved
whole to `settings/OptionsShim.lua` (266), which the TOC loads immediately after it. Panel.lua is 1308.
No behavior moved with it: not a comparison, a constant or a comment changed in the cut, and the two
notice functions the shim still needs are published on `KCM.Settings` rather than copied, because one
of them holds a said-once flag.

**`settings/Category.lua` was peeled on the same day, at 1400 lines**, and for the same reason: three
consecutive releases carrying it as *Accepted*, which `automated-tests-§4` refuses a fourth time. Its
seam is the one the page actually has — everything else on the Macros page draws a list the addon
already holds, and one block draws the control that puts something NEW into it. The Add-by-ID line,
whole (the Type dropdown, the two ID kinds, this addon's resolver over `LibKa0s-Options-1.0`'s
`IdInput`, the candidate set, the writer and `O.AddByIDBusy`), is `settings/CategoryAddByID.lua` (362)
now; Category.lua is 1121. `makeDropdown` and `spellNameByID` went with it because the block was their
only caller. The cut is two-way and deliberately thin: the new file takes exactly two of the page's
helpers — `newRow` and `afterMutation` — off `KCM.Settings.MacrosPage`, published at load by
Category.lua, and publishes one entry point back, `KCM.Settings.AddByID.Render`, which Category.lua
calls at RENDER time, so neither file has a load-time dependency in the other direction.

**The 2026-10-31 pass took the watch list's flagged rows out by the same kind of cut** (every line whole,
reach-backs through a published table, entry points called at render time and guarded):

| File | Before | After | Went to |
|---|---|---|---|
| `settings/Panel.lua` | 1143 | 929 | `settings/PanelRows.lua` (184, the follow-on seam #42 named), `settings/About.lua` (60, #42) |
| `settings/MacroBar.lua` | 1231 | 845 | `settings/MacroBarSlots.lua` (416, the Buttons tab's list) |
| `settings/Category.lua` | 1186 | 1034 | `settings/CategoryComposite.lua` (228, #43) |
| `tests/test_schema.lua` | 1176 | 768 | `tests/test_schema_tabs.lua` (414): where a row is drawn, apart from what it does |
| `tests/test_selector.lua` | 1049 | 835 | `tests/test_selector_discovery.lua` (155), and the pin merge cases into `tests/test_selector_pins.lua` |

Category.lua stayed 34 lines into the band, because #43's estimate predated the file's growth, and
named the reset popup block as its next seam.

**That seam was cut on 2026-12-31 (CM-111), at 1340 lines**, past the file's own 1300-line re-check and
accepted by three releases. The two resets and the popups that confirm them (`KCM_RESET_CATEGORY`,
`KCM_RESET_MACROS_PAGE`, `promptResetCategory`) are `settings/CategoryReset.lua` (184) now, with every line
whole; Category.lua is 1183. The new file takes `AfterMutation` off `KCM.Settings.MacrosPage` at load and
publishes `PromptResetCategory` there, which `CategoryComposite.lua` and `CategoryPoison.lua` take at load
and Category.lua calls when the button is clicked.

## Load order

`ConsumableMaster.toc` is the source of truth. It is sectioned `# Libraries / Locales / Core / Defaults / Modules / Settings`, and order within a section is dependency order, not alphabetical:

1. **Libraries** — LibStub → CallbackHandler-1.0 → LibSharedMedia → every Ace3 sub-library (AceDBOptions beside AceDB; AceConfig after AceGUI, because AceConfigDialog resolves AceGUI non-silently at load) → LibDataBroker-1.1 → LibDBIcon-1.0 (LibDBIcon `error()`s at load without LibDataBroker) → LibKa0s last, through its own `LibKa0s.xml`, all listed directly in the TOC (no `embeds.xml` wrapper).
2. **Locales** — `locales/enUS.lua` (publishes `KCM.L`).
3. **Core** — `core/Namespace.lua` (names `NS`, `KCM.VERSION`) → `LifecycleSetup` (load-bearing: `PerfSetup` takes the latch as `descriptor.lifecycle` at load) → `PerfSetup` (`performance-§1`: ahead of every load-time `local Perf = NS.Perf`) → `MediaSetup` (load-bearing: `DebugLogSetup` resolves the console font at load) → `core/ConsumableMaster.lua` (AceAddon promotion via `AceAddon:NewAddon(NS, addonName, ...)`, DB, pipeline) → `Bus` → `Constants` → `CoreSetup` → `SkinSetup` (load-bearing: it registers the skin owner at file load, and every frame builder and `settings/General.lua` come after it) → `Compat` → `EnvSetup` → `ItemSetup` → `LauncherSetup` → `State` → `DebugLogSetup` → `Database` → `Debug` → `SpecHelper` → `TooltipCache` → `WeaponSlots` → `BagScanner` → `Classifier` → `MacroDisplay` → `MacroBarModel` → `MacroBarLayout` → `SlashDump` → `SlashCommands` → `Diagnostics` → `SeedProbeStore` → `SeedProbe` (after `CoreSetup`, because `SeedProbe.lua` takes the printer at load; `SeedProbeStore.lua` first, because it opens `KCM.SeedProbe`). **Every other file assumes the private `NS` (aliased `KCM`) already exists** — `core/Namespace.lua` guarantees that.
4. **Defaults** — `defaults/Categories.lua` (filtered to this client's rows) → `defaults/Profile.lua` (`KCM.dbDefaults`, whose buckets, `perRow` and slot order it builds from `BY_KEY`) → each `defaults/Defaults_*.lua`.
5. **Modules** — `Ranker` → `Selector` → `Poison` → `MacroManager` → `MacroBarFlyout` → `MacroBarButton` → `MacroBar`, then the AceGUI widgets `KCMIconButton` → `KCMScoreButton` → `KCMMacroDragIcon` → `KCMItemRow`.
6. **Settings** — `settings/SchemaStub.lua` → `settings/OptionsSetup.lua` → `settings/Panel.lua` → `settings/PanelRows.lua` → `settings/About.lua` → `settings/OptionsShim.lua` → `settings/General.lua` → `settings/MacroBar.lua` → `settings/MacroBarSlots.lua` → `settings/StatPriority.lua` → `settings/Category.lua` → `settings/CategoryReset.lua` → `settings/CategoryPools.lua` → `settings/CategoryAddByID.lua` → `settings/CategoryComposite.lua` → `settings/CategoryPoison.lua` → `settings/Slash.lua` (it consumes `core/SlashCommands.lua`'s verb table and nothing in `settings/` reads it) → `settings/Profiles.lua` (last, as the Profiles page is last in the sidebar).

`settings/SchemaStub.lua` (the `LibKa0s-Schema-1.0` degradation stub, `KCM.SchemaStub`) only has to precede `settings/Panel.lua`, which takes it at file load when the library is absent. `settings/OptionsSetup.lua` must come before `settings/Panel.lua` because it is the `LibKa0s-Options-1.0` seam: it creates `KCM.Settings.Helpers` and publishes the instance as `KCM.Settings.optionsUI`, which `settings/Panel.lua` takes as a file-scope local. `settings/Panel.lua` comes next because it publishes `KCM.Settings.RegisterTab`, which the per-page modules call at file-bottom. `settings/OptionsShim.lua` follows it and nothing else may come between the two: it takes `KCM.Settings.Helpers`, the `optionsUI` instance and Panel.lua's panel-unavailable notice as file-scope locals, which is the whole of its load-order constraint — every page file reaches `KCM.Options` through call-time thunks, so none of them cares where it sits. Widgets load before `settings/` so `AceGUI:Create("KCM…")` works at panel-render time. Event handlers and `Pipeline` functions are *defined* in `core/ConsumableMaster.lua` but only *called* from `OnEnable` / Ace event dispatch, which runs after every file has loaded — so the bodies can freely reference modules that load later.

If you add a new runtime file, put it in the right section of `ConsumableMaster.toc`.

## File index

Every non-vendored file, by directory. Folded in from the retired `module-map.md` (standard v2.23.0), which duplicated this map at a different granularity.

Where each responsibility lives in the source tree. Match this map to the actual files before editing — the TOC at `ConsumableMaster.toc` is the source of truth for load order. Layout is modular: `core/` + `modules/` + `defaults/` + `settings/` + `locales/`.

### core/

| File | Responsibility |
|------|----------------|
| `core/Namespace.lua` | Loads first. Names the private namespace (`NS.name`), and owns `KCM.After(delay, fn, onCancel?)` / `KCM.CancelTimers()`, the one-shot timer every site arms through (`C_Timer.NewTimer`, handles kept) and the cancel the stand-down calls (`slash-commands-§7`). Every other file picks the same table up via `local _, NS = ...`. There is **no `_G.KCM`** — `local KCM = NS` is a per-file transition alias. |
| `core/LifecycleSetup.lua` | The addon's half of `LibKa0s-Lifecycle-1.0` — **one latch, two named holds**, which is what makes the disabled state total rather than a draw gate (`slash-commands-§7`, anti-pattern #85). `disabled` is taken from the stored `enabled` path, `perf` by the capture harness; the addon is stood down whenever at least one is taken and stood up only when the last is released, so releasing one cannot resurrect an addon the other still holds down. `standDown` unregisters every client event (`KCM:UnregisterAllEvents`) and every bus message (`KCM.Bus.StandDown`), disarms the recompute coalescer, cancels every live `KCM.After` one-shot (`KCM.CancelTimers`), lets the bar's own show ladder hide it, and — in combat — keeps `PLAYER_REGEN_ENABLED` alone as the pending completion. `standUp` re-runs `KCM:OnEnable`, replays the bus subscriptions, runs login's discovery pass and stale sweep (`KCM.Pipeline.DiscoverAndSweep`) and rebuilds from the settings AS THEY ARE NOW. Publishes `KCM.Lifecycle`, `KCM.IsStoodDown`, `KCM.IsAddonDisabled`, `KCM.OnEnabledChanged`, `KCM.ReevaluateEnabled`. Loaded right after `core/Namespace.lua` in `# Core`, ahead of `core/PerfSetup.lua`, which takes the instance as `descriptor.lifecycle`. Hands the latch the gated sink as `debug`, so each stand-down and stand-up edge is the library's one `[Lifecycle]` line; the only line of its own is the held-teardown `[State]` line after a mid-fight stand-down. No degradation stub. |
| `core/ConsumableMaster.lua` | AceAddon entry (`AceAddon:NewAddon(NS, addonName, ...)`, stores `NS.addon`). `OnInitialize` (DB + `Database.RunMigrations` + the profile's skin, `KCM.ApplySkinChoice` + slash registration; panel registration is driven by the `PLAYER_LOGIN` / `ADDON_LOADED` bootstrap in `settings/Panel.lua`), `OnEnable` (walks `KCM.EVENTS`, the nineteen `{ event, handler }` pairs, four of them the seed probe's window events on `KCM:OnProbeEvent` and four for one client alone through a `clients` field and `KCM.ClientEvents`: Retail's `TRAIT_CONFIG_UPDATED` and WoW Forever's three talent events, so Retail registers sixteen and Forever eighteen; then `KCM.AuraFilterUp`, a Retail rogue's private unit-filter frame for `UNIT_AURA` on the player, which `standDown` lowers with `KCM.AuraFilterDown`; through `KCM.SafeRegisterEvent` into `KCM.RejectedEvents`; the handlers publish `RECOMPUTE`). Houses `Pipeline.Recompute` / `RequestRecompute` / `RecomputeOne` / `RunAutoDiscovery` / `DiscoverAndSweep` / `SweepNow` / `CalcSummary`, the combat-deferral hold (`TakeDeferred` / `DropDeferred` / `DeferredSummary`), the event handlers, `KCM.ID` sentinel helpers (positive = item, negative = spell), and `KCM.ResetAllToDefaults`. `KCM.dbDefaults` is **not** here — it is `defaults/Profile.lua`'s. |
| `core/Bus.lua` | Closed message bus, and the addon's half of `LibKa0s-Bus-1.0`. `KCM.bus` (AceEvent embed, the publisher), `KCM.NewBusTarget([subscribe])`, `KCM.Bus.StandDown` / `StandUp`, `KCM.MSG.{RECOMPUTE, PANEL_REFRESH, SPEC_CHANGED, MACROBAR_REFRESH, PROFILE_CHANGED}`. Each receiver owns its own target; every target is tracked by the one record `KCM.busRecord`, so a stand-down takes all of it down and a stand-up replays it as it is now. `KCM.MSG` comes from the major's `Catalog` and raises on an undeclared key. Library-absent: the untracked-target stub, published as `KCM._BusLib` for the parity suite. |
| `core/Constants.lua` | `KCM.PREFIX` (cyan `[CM]` tag) — the single source of truth for chat-output styling, read live by `core/CoreSetup.lua`, the category `emptyText` and the generated macro bodies. |
| `core/CoreSetup.lua` | The addon's half of `LibKa0s-Core-1.0`. Binds `KCM.SafeToString` / `KCM.IsConcatSafe` to the library (secret-safe stringifier; detection probes `table.concat`, not `tostring`/`..`) and builds `KCM.Say(fmt, ...)` — the single secret-safe chat seam, plain-string or format-string form — from `lib:New{ prefix = <function reading KCM.PREFIX>, sink = print }`. Also publishes `KCM.ColorDecode(stored, dr, dg, db, da)` — the addon's ONE reader of the stored positional `{ r, g, b, a }` shape, which answers **nil** for a channel the table does not carry and takes each fallback from its caller — and `KCM.SwatchColor(stored, useClass, dr, dg, db, da)`, the addon's ONE class-color resolver (`options-ui-§17`): it decodes with that surface's own fallback (`lib.RGBA` on the live arm, `KCM.ColorDecode` on the degraded one) and hands the result to the library's `ResolveColor` with a nil unit, because every swatch here is chrome the player owns. `ColorDecode` sits ABOVE the library branch — it is the addon's storage contract, not the library's — and the two settings surfaces plus `KCM.FormatSchemaValue` all read the stored shape through it, so a channel that is not stored cannot read white on one surface and black on another (`CONSUMABLEMASTER-R-05`). Binds `KCM.SafeRegisterEvent` to the library's (events-frames-taint-§1: `IsEventValid` front gate, `pcall`, a refused name appended once to the caller's list); the degraded stub keeps the one-rung `pcall` body. If the library is absent it installs short built-in fallbacks and says so once, on the first line printed (`KCM.LIBKA0S_MISSING`). Must load after `Constants.lua` and before `SlashCommands.lua`. |
| `core/SkinSetup.lua` | The addon's half of `LibKa0s-Skin-1.0` (skinning-§1, skinning-§3). Registers the owner `"ConsumableMaster"` at **file load**, labeled `Ka0s Consumable Master`, with `KCM.SkinChoice` / `KCM.WriteSkinChoice` as its read and write seams (every half through `KCM.Schema:Set`) and the four owner tokens `KCM.SKIN_TOKENS` (`cm.iconHover`, `cm.warn`, `cm.tipNote`, `cm.tipSummary`, each Ka0s Default's exact pixel). Publishes `KCM.Skin` (the owner's facade), `KCM.SkinColor` / `KCM.SkinEscape`, the settings-surface helpers `KCM.SkinPanelOn` / `SkinPanelColor` / `SkinPanelEscape` / `SkinPanelText` (the stock look while *Ignore settings panel* is on: `SkinPanelText` through `S.Text`'s `panel` flag plus the role's stock color, the two color helpers gated on `Skin:GetIgnore`), `KCM.ApplySkinChoice` / `ApplySkinIgnore` / `ApplySkinOverride` / `ApplySkinOutline`, `KCM.SkinAcquire` / `SkinPaintAce` / `SkinPaintAceTree` / `SkinOnRelease`, the Skin tab's `KCM.SKIN_SOURCE_OPTIONS` / `KCM.SKIN_OPTIONS` / `KCM.SKIN_OUTLINE_OPTIONS`, the first-run picker (`KCM.MaybeShowSkinPicker`, `KCM.HideSkinPicker`, `KCM.SkinPickerSpec`: `preview` in unlock mode through `KCM.MacroBar.SetLocked`, no `onPreview`, page `general`, tab `Appearance`), and the `/cm skin` verb's act (`KCM.RunSkinVerb`). Its TOC position is load-bearing: after `core/CoreSetup.lua` (its reload line prints through `KCM.Say`) and before every file that builds a frame. Library-absent: a degraded facade answering every vocabulary name and Ka0s Default's values from `KCM.SKIN_FALLBACK`, which `tests/test_skin.lua` holds to the live facade. See [skins.md](./skins.md). |
| `core/Compat.lua` | Spec, spell and item API seam, and the addon's half of `LibKa0s-Compat-1.0`. `KCM.Compat.GetSpecialization / GetSpecializationInfo / GetSpellName / IsSecret` are the major's members bound onto the table (v1.55.0), so every caller still names `KCM.Compat.X`; `GetNumSpecializationsForClassID` (answers `0` when no API does, because its callers loop `1..n`) and `GetSpecializationInfoForClassID` stay host code, this addon being their only consumer, and so do `ClassIDs` (the playable class ids: Forever's `GetAllClassIDs`, else `1..GetNumClasses`, CM-51) and `GetItemInfo` (`C_Item.GetItemInfo` first, the global as a guarded fallback, `nil` with neither), the one item-info read the Ranker, the tooltip cache, the Classifier and WeaponSlots fallbacks, and KCMItemRow make. The four are documented in [compat-layer.md](./compat-layer.md). `GetSpellName` answers `nil` on a miss so each call site picks its own placeholder: `modules/KCMItemRow.lua` (`spellDisplayName`) shows `[Loading]`, and `modules/MacroBarFlyout.lua` writes `""` into a secure `spell` attribute, where `nil` would leave the previous binding in place. `IsSecret(value)` wraps the client's `issecretvalue` (false on a pre-Midnight client) so a gate over client data can ask before it compares — see [midnight-quirks.md](./midnight-quirks.md#secret-values). With the major absent the readers answer `nil` and `IsSecret` keeps its one-rung body (`options-ui-§1`). SpecHelper / SlashCommands / MacroManager / MacroDisplay / Ranker / TooltipCache / Classifier / WeaponSlots / settings / KCMItemRow all route through it. |
| `core/State.lua` | Session-only runtime flags. `KCM.State.debug` — default off, **never persisted**, resets each login. |
| `core/Database.lua` | `RunMigrations()` — runs immediately after `AceDB:New`, and again from the profile hooks in `core/ConsumableMaster.lua`; owns both `schemaVersion` stamps and publishes the target, `KCM.SCHEMA_VERSION` (`D.CURRENT_SCHEMA` is its alias), which equals the last `to` in `D.STEPS`, the profile steps as data in run order (each `{ to, fn }`, `fn` looked up on `D` at call time; v6 `ungated`). Account-wide steps gate on `db.global.schemaVersion`; every step that writes the profile gates on `db.profile.schemaVersion`, so a profile switched to for the first time under this build is walked forward on arrival. `FollowSkinV6` is the one step onto the skin, gated on the profile's own `skin.fullSkinReset`, not the stamp. The v4 step `MigrateHudSkinV4` is the one-time reset of the macro bar's border styles and label face to the skin (the rollout's O2), through `Skin.ResetToSkin`; the v5 step `MigrateLabelFlagsV5` moves a stored label flag of `"OUTLINE"`, the old default, to From skin (`"@skin"`, LibKa0s v1.82.0, D-07). |
| `core/Debug.lua` | `KCM.Debug.IsOn()` plus the callable sink `KCM.Debug(tag, fmt, ...)`. Read side only — it reads the session-only `KCM.State.debug` (via `DebugLog.IsEnabled` once the console has loaded) and deliberately publishes **no** toggle of its own, because `DebugLog.SetEnabled` is the flag's single write path (debug-logging-§5). Diagnostics go to the on-screen console (`LibKa0s-DebugLog-1.0`'s, via `core/DebugLogSetup.lua`); chat is a fallback only when the console is absent — including a whole install where LibKa0s is missing. It also publishes the console's change gates and at-enable queue under the addon's name, `KCM.DebugOnce` / `KCM.DebugChanged` / `KCM.DebugForget` / `KCM.DebugAtEnable` (`DebugLogGates.lua`, LibKa0s v1.65.0), resolved through the same probe; with no console they answer false and write nothing, never the chat fallback. |
| `core/MediaSetup.lua` | The addon's half of `LibKa0s-Media-1.0`, and the only place the library is told this addon's FOLDER name — a vendored library cannot work out which folder it was copied into, and a texture path is absolute from `Interface\AddOns\`. Publishes `KCM.Icon(name)` and `KCM.MediaFont(name)` over the payload's icon catalog and JetBrains Mono, both answering **nil** when the library is absent or the name is not one it ships (`KCM.Icon` answers a path for any catalog name, but only the names declared on the `LibKa0s icons:` line in [../CLAUDE.md](../CLAUDE.md) have art in this build; a pruned one draws blank), and makes the one `Media.RegisterLSM` call **at file load** rather than at `PLAYER_LOGIN`. Its TOC position is load-bearing rather than conventional: `core/DebugLogSetup.lua` resolves the console's font eagerly at load, so a `MediaSetup` loading after it would hand the library nil. |
| `core/EnvSetup.lua` | The addon's half of `LibKa0s-Env-1.0`, and the second place the library is told this addon's FOLDER name (`core/MediaSetup.lua` is the first) — `addonName`, the first vararg, because a vendored library cannot work out which folder it was copied into. Publishes `KCM.Meta(field)` — one TOC key, **nil** when the library is absent *and* the client exposes no reader, or when the manifest has no such key — and `KCM.Version()`, which prefers the TOC over `KCM.VERSION` and is never nil. It replaced two inline `C_AddOns` ladders that lived at their call sites rather than in `core/Compat.lua`: `settings/Slash.lua`'s version read (behind `/cm version` and the help header) and `settings/Panel.lua`'s About-page notes read, which asked for the folder as the hardcoded string `"ConsumableMaster"`. Its TOC position is conventional, not load-bearing: nothing resolves at load beyond the `LibStub` lookup and both callers are in `settings/`. Degrades by repeating each deleted ladder in full, so an install without LibKa0s reads its own TOC exactly as before. |
| `core/ItemSetup.lua` | The addon's half of `LibKa0s-Item-1.0`, and the whole of it: this addon consumes two of the major's members. `ItemIDFromLink` sits behind the Add-by-ID line's pasted-link path (`settings/CategoryAddByID.lua`, its `fromLink`). `LoadItem` sits behind `KCM.HydrateItem`, which `modules/KCMItemRow.lua`'s `[Loading]` fallback calls: only while `KCM.IsStoodDown()`, once per uncached id per session, with a callback that asks for the panel's debounced repaint and no event or message registered (#40; [ARCHITECTURE.md](./ARCHITECTURE.md#the-disabled-state-is-total)). While the addon runs it does nothing, because hydration already runs through `GetItemInfo` plus a `GET_ITEM_INFO_RECEIVED` handler tuned for the ~150-item burst on first panel open. `QualityFromLink` / `QualityLabel` are pointedly declined rather than forgotten, because this addon has no rarity concept (its "quality" is the crafting-tier atlas out of `C_TradeSkillUI`), and so is `BonusIDsFromLink`. `core/TooltipCache.lua` deliberately did **not** move: the major carries no resolver and no cache by written design. Degrades to the same `item:<id>` match in three lines, so a pasted link never works on one install and not another. |
| `core/LauncherSetup.lua` | The addon's half of `LibKa0s-Launcher-1.0` — the minimap button and the broker plugin as ONE LibDataBroker object registered twice (`launcher-§1`). Supplies the four things only the addon knows: the FOLDER name (used for BOTH registrations — LibDBIcon keys the button's saved position by it, so it is not cosmetic), the 128 logo path built from that same name, a THUNK answering `db.global.minimap` (never the table — AceDB replaces it after this file loads), and the options menu's toggles. **Left-click opens the settings panel; right-click opens the options menu** (`launcher-§2`, minor 4) with two toggles, then the library's *Open settings* and *Open skin selector* (`openSkinPicker`, `/cm skin`'s act): *Enabled* (`isEnabled` + `setEnabled` → `KCM.SlashCommands.Verbs.SetEnabled`, `/cm enable` / `/cm disable`'s own body) and *Locked* (`isLocked` + `toggleLock` → `KCM.SlashCommands.Verbs.RunLock`, `/cm lock` / `/cm unlock`'s own body, so the write — `KCM.MacroBar.SetLocked`, the same `KCM.Schema:Set` seam the Master controls checkbox takes — and the wording are one copy). It holds no copy of either flag. While disabled the library grays *Locked* and *Open skin selector* and a click on either reaches nothing; *Enabled* and *Open settings* stay live. The hover tooltip is the library's too (minor 3, drawn while disabled as well); the host answers `version` and passes no test mode, no window and no lines of its own. `Register()` is called from `KCM:OnInitialize` after AceDB has built the db, while logging is still off, so its state lines go to the descriptor's `debugAtEnable` (the console's at-enable queue, `KCM.DebugAtEnable`) and land the first time logging is turned on; its events go to `debug`. No degradation stub (`core/PerfSetup.lua`'s convention): with LibKa0s absent `KCM.Launcher` is nil and both callers branch on it. |
| `core/DebugLogSetup.lua` | The addon's half of `LibKa0s-DebugLog-1.0`. Resolves the console's font through `KCM.MediaFont` (Blizzard `Fonts\ARIALN.TTF` fallback — a real client font, because `SetFont` on a missing file draws nothing and raises nothing; the library has no fallback of its own), and builds ONE console instance via `lib:New` — supplying the frame name (`ConsumableMasterDebugWindow`), `addonName` beside it so both console windows draw the shared copy / clear / close marks instead of two words and a `×`, the title, the `KCM.State.debug` read/write pair, the `KCM.Say` printer, the `[Init]` summary content, the `KCM.Options.Refresh` repaint on show/hide, and the diagnostics report's `brandName` (`Ka0s Consumable Master`) and `diagnostics` (the sections of `core/Diagnostics.lua`, asked for at run time). Publishes the flat dot-callable surface the addon calls: `SetEnabled / IsEnabled / Toggle / AddLine / Clear / Show / Hide / Toggle_Window / IsWindowShown / ShowCopy / RefreshHeader / UpdateScrollBar / UpdateStatus / RunDiagnostics` + `FormatPlain / FormatColored` (the library's function objects) + `instance`. `Toggle` flips the FLAG and is deliberately not the library's `Toggle`, which flips the window. Degrades to a windowless stub — publishing no `AddLine`, which is what re-arms `core/Debug.lua`'s chat fallback — when the library is absent. |
| `core/SpecHelper.lua` | Class/spec identity. `GetCurrent()` returns `(classID, specID, specKey, specName)`. `GetStatPriority(specKey)` merges user override → seed default → class fallback. `MakeKey(classID, specID)` produces the canonical `<classID>_<specID>` string on Retail; on WoW Forever the spec is the talent tree with the most points (`LibKa0s-Role-1.0`'s `Groups()`, `LeadingTree`), keyed `<classID>_t<index>` by `TreeKey`, with `t0` the class-wide order, kept until `InvalidateTree` and never cached from a combat read (CM-51). `AllSpecs()` walks `KCM.Compat.ClassIDs()`. Spec/spell lookups route through `KCM.Compat`. |
| `core/TooltipCache.lua` | `C_TooltipInfo.GetItemByID(id)` parser + per-session cache. Captures heal/mana values (incl. HOT amounts), stat buffs, conjured/feast flags, durations. `Get(id) / Invalidate(id) / InvalidateAll() / IsUsableByPlayer(id) / LevelReason(id)` (why the player's level rules an item out, for the debug log and diagnostics only), plus `Snapshot()`, the read-only counts and pending ids for the diagnostics report. Handles NBSP and `\|4singular:plural;` escapes. |
| `core/WeaponSlots.lua` | Equipped-weapon affinity for the Weapon Enchant category. Maps the main-hand (16) / off-hand (17) weapon's numeric `subClassID` (gated on `classID == Weapon`, so it's locale-independent) to `bladed` (whetstone) / `blunt` (weightstone) / `other` (a weapon that takes no stone — oils only) / `nil` (no weapon in the slot). |
| `core/BagScanner.lua` | `Scan() -> {[itemID] = count}` (one pass over `C_Container`). `HasItem(itemID) -> ownsBool, count` via a single `C_Item.GetItemCount` call (no full-Scan fallback). Stateless. |
| `core/Classifier.lua` | `(itemID) → categories`. `Match(catKey, id)`, `MatchAny(id) -> { catKeys }`, and `IsReusableAugRune(id) -> bool` (the `REUSABLE_AUG_IDS` set the AUG_RUNE scorer uses as a stat tie-break). Keys on the locale-independent numeric `classID`/`subClassID` from `GetItemInfoInstant` (plus tooltip flags for weapon-enchant / augment-rune); no subType-string matching. Tooltip-TEXT parsing stays English (tracked deviation, see scope.md). |
| `core/MacroDisplay.lua` | Read-only display resolution. Keyed by macro name — `PickID / Texture / Count / Cooldown / SetTooltip / MacroIndex` — or by opaque KCM ID for the flyout's specific candidates — `TextureForID / CountForID / CooldownForID / SetTooltipForID` — plus `IsEmpty(macroName, inCombat?)`, whether a macro has nothing to use (the bar's *Empty button opacity*), `PlaceBody(tip, element)`, the bar's body tooltip placement (beside the bar's window group through `LibKa0s-Tooltip-1.0`'s `PlaceOr`, whose body kind is `PlaceBeside`, else attached above the element, then `FollowGrowth` so a tooltip that refills after `Show` is placed again; `SetTooltip`'s optional third argument and `SetTooltipForID`'s placement, AD-92-CM, RV124A-CM), `HideTooltip(owner)`, the library's `HideFor` behind every `OnLeave` that hides `GameTooltip` (the slot, the flyout entry and four Settings canvas rows; a bare hide only without a Tooltip minor-2 copy), `FALLBACK_ICON` and `Pickup(macroName)`, the one combat-guarded protected call (`PickupMacro`), shared by both drag surfaces so neither can forget the guard. `Cooldown` / `CooldownForID` return `active, durationObject, start, duration` rather than a raw triple: mid-fight the spell cooldown API goes secret, so the boolean comes from the NeverSecret `isActive`/`isEnabled` and the raw pair is withheld unless the client says it's plain ([midnight-quirks.md](./midnight-quirks.md#secret-values)). Reads the pick MacroManager recorded in `db.profile.macroState`; writes no macro. A composite (AIO) macro records no pick, so `SetTooltip` alone asks `MacroManager.CompositeDisplayPick` for the step `#showtooltip` is showing (the first in-combat pick while fighting, the first out-of-combat one otherwise) instead of printing the macro text. That lookup ranks sub-categories, so it happens on hover only; `Count` and `Cooldown` still come back empty for an AIO slot. Shared by the macro bar's slots and `modules/KCMMacroDragIcon.lua` so icon/tooltip resolution can't drift between them. |
| `core/MacroBarModel.lua` | Pure slot bookkeeping for the macro bar. `AllKeys / NormalizeOrder / ResolveVisibility / IndexOf / Swap / VisibleKeys` (data-in/data-out) plus the db-backed `Config / IsEnabled / Order / Visible / VisibilityResult / MacroName / KeyForMacroName`. `ResolveVisibility(master, combatMode)` is the truth table that INTERSECTS the addon-wide General visibility with this bar's own Combat visibility and answers a secure-driver string, `"show"` or `"hide"`. `NormalizeOrder` is the repair seam for a saved order that predates a newly-shipped category. See [macro-bar.md](./macro-bar.md). |
| `core/MacroBarLayout.lua` | Pure geometry for the macro bar. `Grid(count, cfg) -> { positions, width, height, cols, rows }` (TOPLEFT offsets in WoW's coordinate space) + `Dimensions(count, cfg)`, handling `orientation` (which axis fills first) and `growthH` / `growthV` (which corner the first slot anchors to). Also the button-label geometry: `LabelAnchor(cfg) -> point, relPoint, x, y, justifyH` over the 9-way `LABEL_POINTS` grid × inside/outside placement, `CountAnchor(cfg)`, the stack count's (always inside), and `LabelFontSize(buttonSize, labelScale)` (percentage of button size, clamped to 6-24pt). No frames, no db reads. |
| `core/PerfSetup.lua` | The addon's half of `LibKa0s-Perf-1.0` + its panel. Builds one A/B capture harness and publishes it as `KCM.Perf` — the instance ITSELF, not a facade, because the brackets read `on` / `run` / `suspended` as plain boolean fields the library writes. Supplies the frame naming, `/cm` as the taught command, `ConsumableMasterPerfDB` as the capture ring's own SavedVariables global, the three sinks (run log → `DebugLog.AddLine`, which is the ungated append; chat → `KCM.Say`), and the **latch** (`descriptor.lifecycle`, required from Perf minor 12). The `suspend`/`resume` pair it used to carry is `core/LifecycleSetup.lua`'s `standDown` / `standUp` now, where the *disabled* arm reaches the same code: `P.Suspend()` takes the `perf` hold and `P.Resume()` gives it back, and the latch decides whether anything happens. Absent major → absent feature and no stub: the two bracket sites take their upvalue nil-tolerantly, so nothing errors on that build. Loaded in `# Core` after `core/LifecycleSetup.lua`, whose latch it takes at load — `performance-§1` puts it ahead of every file taking `local Perf = NS.Perf` as a load-time upvalue. |
| `core/SlashDump.lua` | The `/cm dump <target>` diagnostics namespace: `DUMP_TARGETS`, `DUMP_ORDER`, `printDumpLines`, `dumpHelp`, `dumpDispatch` and `eventStates`, the rows the `events` target and the diagnostics report both print. Peeled out of `SlashCommands.lua` for **CM-54** — it uses none of the slash parsing helpers, only `KCM.Say` and addon state, so it lifted whole. Loads **before** `SlashCommands.lua`, which is the dependency direction: the `priority` verb renders a composite category through the `pick` target, never the reverse. Published as `KCM.SlashDump` (`Dispatch` / `Help` / `TARGETS` / `EventStates` / `Serialize`). Every target is a report (the owner's ruling of 2026-11-08): `run(arg, out)` writes its body through `out` into `KCM.DebugLog.Report`, and its whole-table targets render through LibKa0s's `D:Serialize` (`KCM.DebugLog.Serialize`, LibKa0s#79) rather than Blizzard's `DevTools_Dump`, which printed to chat ([debug.md](./debug.md#reports-chat-or-console)). |
| `core/Diagnostics.lua` | The diagnostics report's sections (`debug-logging-§14`, DX-CM), published as `KCM.Diagnostics.Sections()`: state (stored switch, stood down, holds, schema, perf), settings (`out:nonDefaults` over the schema rows, with `enabled`, `macroBar.enabled`, `macroBar.locked` and `global.minimap.shown` always printed), spec and stat priority, the tooltip cache (read before the categories, whose ranking goes through `TooltipCache.Get` and can resolve a pending entry), per category the stored edits, the top five of the effective priority with score and owned flag, up to ten more owned entries below them, what rules an owned entry out (`skipped=`) and the pick the macro carries (for a composite, its `picks now`), the weapon-enchant slots, every managed macro and the combat queue, the macro bar, the bags and the client events. Read-only: it never calls `Selector.PickBestForCategory` (whose level gate asks `IsUsableByPlayer` of pending entries) or `GetBucket` on a spec bucket that does not exist yet. `core/DebugLogSetup.lua`'s descriptor asks for the sections at run time, and the library writes the markers, the identity header, the per-section pcall and the cap. |
| `core/SeedProbeStore.lua` | The seed probe's store and record ([seed-probe.md](./seed-probe.md)). `SP.Store()` builds `db.global.probe` (`schemaVersion`, `items`, `lastAuctionScan`) defensively (a session-only table before AceDB exists), `SP.InitStore` makes that call from `KCM:OnInitialize`, `SP.Capture(id, link)` refreshes one item's identity, instant, use-effect, tooltip (raw lines, a copy of `TooltipCache.Get`'s parse, the usability verdict) and classifier fields plus who saw it, and answers whether the record is complete (a name and tooltip lines; a loaded tooltip that parses to nothing is complete, with `noEffect = true`), and `SP.MergeSource` merges a `mouseover`, `vendor` or `auctionhouse` source (the `auction` verb's data key). Every client value goes through `KCM.Compat.IsSecret` first. |
| `core/SeedProbe.lua` | The `/cm probe seed` subcommands (`SP.Run`, `SEED_COMMANDS`) and their pacing: one capture queue that fills `FILL_BATCH` records a frame, the auction-house walk at `WALK_BATCH` listings a frame, both on `KCM.After(0, ...)` (a cancelable `C_Timer.NewTimer`) with no OnUpdate; the item-load path (`C_Item.RequestLoadItemDataByID`, `SP.OnItemInfoReceived` from `KCM:OnItemInfoReceived`, a bounded re-read sweep); the window flags behind `SP.OnEvent` (`MERCHANT_SHOW` / `_CLOSED`, `AUCTION_HOUSE_SHOW` / `_CLOSED`) and `REPLICATE_ITEM_LIST_UPDATE`, registered only while a scan waits; the 15-minute scan throttle; and `SP.StandDown`, which the stand-down calls. `status` is a report through `KCM.DebugLog.Report`. |
| `core/SlashCommands.lua` | The slash **verb bodies**, and nothing about dispatch (**CM-47**). Owns the `priority` / `stat` / `aio` / `bar` namespaces and their `PRIORITY_COMMANDS` / `STAT_COMMANDS` / `AIO_COMMANDS` / `BAR_COMMANDS` tables, the shared parsing helpers (`trim`, `tokenize`, `afterMutation`, the spec and priority-ID resolvers); the sub levels split, look up and render their help through `SplitVerb` / `FindCommand` / `CommandRows`, read through `KCM.SlashCommands` at call time because `settings/Slash.lua` loads later (ConsumableMaster#44), and the `KCM_CONFIRM_RESET` StaticPopup raised by `/cm resetall`. `KCM.FormatSchemaValue` stays a published export here (the addon's own value renderer outside the CLI); the key=value formatter went to the library with the CLI. Publishes six entry points on `KCM.SlashCommands.Verbs` (`RunBar` / `RunLock` / `RunPriority` / `RunStat` / `RunAIO` / `Dump`) for `settings/Slash.lua` to assemble. The file-local `say` is an alias of the shared `KCM.Say` seam, so every slash line inherits the cyan `[CM]` prefix and secret-safe stringification with no per-site tag. |
| `settings/Slash.lua` | The **dispatcher** — `slash-commands-§1` names this file, which is what **CM-47** was (`core/SlashCommands.lua` was also the repo's largest file at 1408 LOC, advisory **CM-54**). Holds the ordered `COMMANDS` table, the `SLASH_STRINGS` wording overrides, the `LibKa0s-Slash-1.0` descriptor and instance (`KCM.SlashCommands.instance`), `addonVersion()`, the schema `helpers()` accessor, `GetLandingRows()` and `KCM:OnSlashCommand`. Routing, the help header and rows, the version verb, the schema CLI (`Sl:CliList` / `CliGet` / `CliSet` / `CliReset`) and the `profile` verb (`Sl:CliProfile`, minor 17) are the library's; `Sl:CliResetAll` is deliberately declined, because this addon's global wipe also clears `categories` and `statPriority`, which the schema does not describe ([LIBKA0S-12](https://github.com/tusharsaxena/ConsumableMaster/issues/27)). `COMMANDS` is **passed in**, never owned. `GetLandingRows()` returns the About panel's rows **already rendered** by `lib.FormatRow` — the same output `/cm help` prints, so the two lists cannot drift (LIBKA0S-13); the unrendered `GetCommandSummary()` went with that convergence. It publishes one verb body of its own, `setEnabled` (the `enable` / `disable` handler), as `KCM.SlashCommands.Verbs.SetEnabled`, for the launcher menu's *Enabled* entry (`core/LauncherSetup.lua`), and publishes `KCM.SlashCommands.CliProfile` / `ProfileSwitch` on both arms (the library-absent line when LibKa0s is missing), because the live instance has both. It also publishes `KCM.SlashCommands.SplitVerb` / `FindCommand` / `CommandRows` on both arms: the library's functions by identity live, and a minimal split, an exact lookup and plain `cmd  desc` rows degraded. Loads last in `# Settings`: nothing else reads it at load, and AceConsole resolves `"OnSlashCommand"` by name when a command is typed. |

### modules/

| File | Responsibility |
|------|----------------|
| `modules/Ranker.lua` | Per-category scorers. `Score(catKey, id, ctx, scoreCache) / SortCandidates(catKey, ids, ctx, scoreCache, wantRows?) / BuildContext(catKey, itemIDs, existing, scoreCache) / Explain(catKey, id, ctx)`. Spell entries short-circuit to a fixed score above every item. HP_POT / MP_POT apply the immediate-vs-HOT 20% rule. Spec-aware scorers weight by `ctx.specPriority`. |
| `modules/Selector.lua` | Candidate set + pin merge + ownership walk. Public surface: `BuildCandidateSet / GetEffectivePriority / PickBestForCategory / PickBestForSlot / ListAvailable / GetBucket / SpliceOrder / SkipReason / PassedOver` (read; the last two name what rules an entry out, for the debug log and diagnostics), `AddItem / Block / MoveTo / MoveUp / MoveDown / ResetBucket / ResetAllBuckets / MoveCompositeRef / MarkDiscovered / SweepStaleDiscovered` (write). It is the `architecture-§5` registry writer for the per-category item lists (named in [schema.md → Settings schema](./schema.md#settings-schema)), and the only runtime one: `ResetBucket` and `ResetAllBuckets` are the registry reset verbs that `/cm priority <cat> reset`, the Macros page's per-category reset, the Macros page's header Defaults and Reset all priorities call; `MoveCompositeRef` moves a composite section, which is not a registry but a whole-value schema row, so it splices a copy with the pure `SpliceOrder` and writes it through `KCM.Schema:Set`. `MoveCompositeRef(catKey, orderField, from, to)` is the composite sections' move-to mutator — a splice to index, never a run of adjacent swaps — and it never moves a ref between the two sections. `PickBestForSlot(catKey, slot, scoreCache?)` is the per-hand entry point (`perHand` cats; slot 16/17), affinity-filtered via `WeaponSlots`. Owns the `(seed ∪ added ∪ discovered) − blocked` math and the 30-day discovered GC. |
| `modules/Poison.lua` | The rogue poison category, `POISON` (issue #47), and its two models, picked once per client as data (`KCM.POISON_MODEL`, `defaults/Defaults_Poison.lua`), so the file never asks which client it is on. `Model()` answers `"hands"` (WoW Forever) or `"spells"` (Retail). **hands:** `HandFamily(slot)` (the stored `mainHand` / `offHand` or the default), `FamilyOf(id)` (the seed's `POISON_FAMILY`, else the item name), `PickForHand(slot, scoreCache?)` (the first owned, usable entry of the effective priority in the hand's family, else the first owned poison, nil with no weapon), `HandPicks()`. **spells:** `SpellOf(token)`, `IsSwitchedOff(id)` (unticked on the Poison tab), `Wanted()` (the first known, included lethal and non-lethal, two of each with Dragon-Tempered Blades, 381801), `NextCast()` (`id, "cast"` / `nil, "idle"` / `nil, "none"` / `nil, "unknown"`; aura reads out of combat, through `pcall` and `Compat.IsSecret`), `AuraChanged()` (whether the next cast moved since the last build; the UNIT_AURA and regen gate). `Recompute(cat, scoreCache)` is the pipeline's entry, `ListAvailable` the flyout's, `DumpLines` `/cm dump pick poison`'s. |
| `modules/MacroManager.lua` | The **only** module that calls `CreateMacro` / `EditMacro`. `SetPoisonMacro(cat, pick, idle)` writes Retail's poison body: the spell pick through `SetMacro`, else the category's `idleText` (every wanted poison up) or its empty-state line. `SetMacro(macroName, id, catKey)` for single picks; `SetWeaponEnchantMacro(cat, mhPick, ohPick)` for the per-hand WPN_ENCH body; `SetCompositeMacro(cat, scoreCache)` for HP_AIO / MP_AIO. All three share the `commitMacro` tail (size limit → fingerprint early-out → combat deferral → `doEdit`). Combat-deferral queue (`pendingUpdates`), bounded retry on flush, DYNAMIC_ICON / DEFAULT_ICON convention, 255-byte body limit fallback. `EmptyIcon()` is the icon every empty-state body stores: the profile's `emptyMacroIcon` (the Macros page's Empty macro icon row, IC-CM) when it is a plain FileDataID (`IsFileId`), else the client's `KCM.EMPTY_ICON`. `InvalidateState()` clears caches for `/cm rewritemacros`. `MarkAllStale()` owes every stored macro one write past the fingerprint early-out, keeping the fingerprints; `KCM:OnRestrictionChanged` calls it when a non-combat restriction lifts. `PendingSnapshot()` and `WriteTracking()` hand the diagnostics report read-only copies of the queue, the oversize gate and the give-up record. `CompositeDisplayPick(cat, inCombat, pickFor)` answers the step a composite's `#showtooltip` is showing, which is what the bar's AIO tooltip reads, since a composite stores no pick of its own. See [macro-manager.md](./macro-manager.md). |
| `modules/MacroBarButton.lua` | One macro-bar slot: a `SecureActionButtonTemplate` button whose `macro` attribute is stamped **once** at creation (a slot belongs to its category for life) and which registers for `"AnyUp"` with `useOnKeyDown = false` pinned beside it (without the pin, the `ActionButtonUseKeyDown` cvar drops every mouse click), plus icon / count / cooldown / tooltip refresh, the shared `ApplyCooldown(cd, active, durationObject, start, duration)` applier (prefers `SetCooldownFromDurationObject` — the only setter that survives a restricted cooldown — and falls back to the raw pair on a client without duration objects; the flyout's entries paint through the same seam), chrome (`ApplyStyle`, which is a sequencer over three exported appliers — `ApplyBorder(frame, anchorTo, cfg)` paints the LSM border on its own `BackdropTemplate` child so `buttonBorderOffset` can push it clear of the icon and owns the `buttonBorder == false` hide itself, `ApplyIconZoom(icon, cfg)` is the clamped `SetTexCoord` crop, `ApplyBackdropTex(tex, cfg)` is the fill — plus the auto-shortening label on a dedicated overlay child; the flyout's entries call the same three, so entry chrome cannot drift from slot chrome), the stack count's `ApplyCount(owner, cfg)` and the empty-button fade `FadeEmpty(btn, cfg, inCombat?)`, and the drag handlers — `MacroDisplay.Pickup` (combat-guarded) out to a Blizzard bar, swap-on-drop within our own bar, silent rejection of anything that isn't a `KCM_*` macro. |
| `modules/MacroBarFlyout.lua` | Per-slot hover flyout. `Create(button, catKey, index)` builds the indicator + container as `SecureHandlerEnterLeaveTemplate` frames whose `_onenter` / `_onleave` snippets open and close the strip **inside the secure environment** — the only way that works mid-combat, since flyout entries are `SecureActionButton`s and therefore protected. `Apply(button, cfg, scoreCache?)` rebuilds content (out of combat only: binding an entry writes a secure attribute), `Candidates(catKey, cfg, scoreCache?)` caps + inverts `Selector.ListAvailable`, `RefreshCooldowns(button)` repaints swipes (unprotected, so live in combat). `MAX_ENTRIES` bounds the pool, and every pooled entry carries the slot's `"AnyUp"` + `useOnKeyDown = false` pin. Closing has three paths, all funnelling through `Close(flyout)`: the secure `_onleave` (the only combat-safe one), a `PostClick` hook on the slot and on every entry, and an idle `C_Timer` (`flyoutAutoClose`). The last two are insecure Lua and stand down in combat. `Built()` answers every flyout `Create` built, the list `MacroBar`'s tooltip window group reads for its companions (AD-92-CM). An entry's tooltip goes through `MacroDisplay.SetTooltipForID`, placed beside the bar's group. See [macro-bar.md](./macro-bar.md). |
| `modules/MacroBar.lua` | The optional CM-only bar container. `Update()` is the single apply seam (defers wholesale to `PLAYER_REGEN_ENABLED` via `FlushPending`, since slots are protected frames); `SetEnabled / SetLocked / ResetPosition / SwapSlots / Refresh / RefreshCooldowns / RefreshEmpty / ApplyEnabled / ApplyLock / FlushPending`, the read-only `IsUpdatePending()` for the diagnostics report. `buildBar` registers the bar as a `LibKa0s-Tooltip-1.0` window group (`SetGroup`) whose companions, re-read on each hover, are the drag strip and every flyout (`MacroBarFlyout.Built()`), so a slot's or entry's tooltip opens beside the whole display; the strip's own four tooltips are the widget's, attached above the strip (no `tooltipPlace`, AD-92-CM). See [macro-bar.md → Tooltip placement](./macro-bar.md#tooltip-placement). Combat-conditional visibility goes to `RegisterStateDriver`, never `Show`/`Hide`. Every other show and hide of the bar goes through `LibKa0s-Widgets-1.0`'s fader (`showBar` / `hideBar`; FF-2, LibKa0s#98, standalone-windows *Fading in and out*): `buildBar` builds the bar hidden and attaches `W.Fader(bar, { owner = addonName, secure = true, alpha = targetAlpha })`, so it fades in by the General page's Window tab, hides at once (secure: it parents SecureAction buttons), and every fade-in ends at `targetAlpha` (Bar opacity, or Faded opacity off-hover, times Master opacity). The hover poll and `applyAlpha` leave a running fade-in alone. The flyouts are secure popups the snippet opens and are not routed; the slots never fade (C8). Owns the sole `MACROBAR_REFRESH` receiver, and on the same target receives `PROFILE_CHANGED` to run `Update()` — the whole re-apply a profile switch, copy or reset needs, since a repaint re-reads icons and counts only. See [macro-bar.md](./macro-bar.md). |

### AceGUI custom widgets

Also under `modules/`. Loaded between `MacroManager` / `DebugLog` and `settings/`. Each file calls `AceGUI:RegisterWidgetType` at the bottom; the tab builders acquire instances via `AceGUI:Create("KCM…")` at render time.

| File | Purpose |
|------|---------|
| `modules/KCMItemRow.lua` | Priority-list row: status glyphs (green check / red / yellow star) + item icon + name + quality tier. The tier atlas is memoized per item ID for the session; `KCM.ResetQualityAtlasMemo()` drops it, called by `/cm resync` and the Force resync button (#12). Hover renders the real in-game item or spell tooltip (forks on `KCM.ID.IsSpell`). Spell name via `KCM.Compat`. |
| `modules/KCMIconButton.lua` | Icon button used for ↑ / ↓ / ×, with the owner token `cm.iconHover`'s hover wash (Ka0s Default's gold). Paints its label and disabled art from `KCM.Skin`, as the other three widgets do. |
| `modules/KCMScoreButton.lua` | The blue "i" info button. Hover renders the per-item `Ranker.Explain` breakdown. No-op `SetLabel` so the caller can pass an arbitrary tooltip-title string without rendering a text label under the icon. |
| `modules/KCMMacroDragIcon.lua` | Pickable macro icon at the top of each category tab on the Macros page. Icon + tooltip come from `core/MacroDisplay.lua` — pick-first, because the stored `?` sentinel is meaningless on a static UI widget. |

### settings/

Each PAGE module registers a builder via `KCM.Settings.RegisterTab(key, builder)`; `settings/Panel.lua`'s bootstrap iterates `KCM.Settings.order` and calls each builder once Blizzard_Settings is ready. There are five: **General**, **Macros**, **Stat Priority**, **Macro Bar** and **Profiles**. **The first four each carry a pinned tab strip** (`options-ui-§13`) — General 3, Macros 16, Stat Priority 1 and Macro Bar 7 — and Stat Priority carries a page banner (`options-ui-§14`) above its strip. Their bodies are hand-built AceGUI widget trees inside a `Helpers.CreatePanel` canvas, except that General hands its strip and rows to the library's `RenderTabbedSchema` ([#41](https://github.com/tusharsaxena/ConsumableMaster/issues/41) records why the other three do not). AceConfigDialog draws only the fifth, **Profiles**, which carries no rows and is exempt from the strip.

| File | Responsibility |
|------|----------------|
| `settings/SchemaStub.lua` | The `LibKa0s-Schema-1.0` degradation stub (`KCM.SchemaStub`): the library's documented write-completing, log-silent stub, copied from LibKa0s' `tests/test_schema.lua` `referenceStub`. `settings/Panel.lua` builds the write seam from it when the library is absent, so `/cm bar on\|off`, `/cm enable` and the global reset keep writing. Carries the whole instance surface and the lib-level primitives; `tests/test_surface_parity.lua` pins both. |
| `settings/OptionsSetup.lua` | The `LibKa0s-Options-1.0` seam, and the only place the library is constructed (`options-ui-§1`). Resolves the major in silent mode, builds the instance with this addon's conventions taught to it (positional `{r,g,b,a}` color codec — `Helpers.ColorDecode`, which is `KCM.ColorDecode` plus the four numbers an AceGUI swatch has to be given because it cannot draw an absent channel, `sliderCommit = "change"` for the Macro Bar's live drag preview, a call-time LibSharedMedia thunk, a `print` thunk onto `KCM.Say`, `get`/`set` thunks onto `Helpers.Get` / `Helpers.SetAndRefresh`, and `rowsForPage`, which answers the schema rows whose `panel` is the page key, for the General page's `RenderTabbedSchema`), installs it as `KCM.Settings.Helpers`' `__index` and publishes it as `Helpers.instance` + `KCM.Settings.optionsUI`. Creates `KCM.Settings.Helpers`. Names the global-reset veto `KCM.Settings.VetoedFromResetAll` once, above the library branch so both arms carry it, and passes it to the library as the descriptor's `skipRestoreAll` (`options-ui-§3`); `KCM.ResetAllToDefaults`' session sweep asks the same function. Declares `resetProfile` (the same `db:ResetProfile()`, read off `KCM.db` at call time) and `profilesPage = true`, which the library reads only to word the *Reset all settings* tooltip (`options-ui-§12`). With the major (or AceGUI) absent it builds nothing and installs the two unconditional refresh tiers, `RefreshAllPanels` / `RefreshScalars`, as real no-ops — both are called on paths a degraded install still reaches. |
| `settings/Panel.lua` | Framework, and the addon's half of `LibKa0s-Options-1.0`. The seam itself lives in `settings/OptionsSetup.lua`, which loads immediately before this file; what is read back here is `KCM.Settings.optionsUI`, `ensureScroll` and `libAbsent`. The chrome is the library's — the lazy AceGUI ScrollFrame and the always-visible scrollbar gutter (`Helpers.EnsureScroll` / `PatchAlwaysShowScrollbar` are forwarders onto `Helpers.instance`) — while the schema half stays here. `Helpers.CreatePanel` (gold title + atlas divider + body), `Section` / `Button` / `ButtonPair` / `Label` builders. The row widget makers, `RenderField`, `SetRenderer` and both refresh tiers are the library's too, once [LIBKA0S-04](https://github.com/tusharsaxena/ConsumableMaster/issues/22)/-05 were fixed upstream; what stays here is the schema itself, the `LibKa0s-Schema-1.0` write seam (`Helpers.schema`, or `settings/SchemaStub.lua`'s stub without the library) behind `SetAndRefresh`, `Grid`, the buttons, `EnumValues` (the host `LSMValues` wrapper beside it came out at `M4-C1`, its last caller having gone with `M3-04`; the name resolves through `__index` to the library's deferred reader now), the page registry order and the `KCM.Options` shim. `CreatePanel` also carries the Blizzard canvas contract the library stamps as of Options minor 5 — `OnCommit` / `OnRefresh` / `OnDefault`, which is what makes the Settings window's own **footer** Defaults control work (a different widget from this addon's header Defaults button, and not per-page). With LibKa0s absent no panel is registered at all and `KCM.Options.Open()` answers `false`; the schema half above the seam survives, but the CLI that reads it is the library's too, so `/cm list|get|set` is unavailable in that state as well. Owns the `KCM.Settings.Schema` array, `Helpers.SetAndRefresh` (the seam's door that reports a refusal, published as `KCM.Schema:Set`), `Helpers.Get / Set / FindSchema / Bulk / MuteSetLog / ValidateSchema`, and the two refresh paths — `RefreshAllPanels` (structural rebuild) and `RefreshScalars` (in-place widget re-sync, options-ui-§11). `AddRows` and `ValidateSchemaValue` are `settings/PanelRows.lua`'s and `BuildAboutContent` is `settings/About.lua`'s. Publishes `KCM.Options.Register` and CREATES the `KCM.Options` table; `Refresh` / `RequestRefresh` / `Open` are filled in by `settings/OptionsShim.lua`, which was this file's closing block until the 2026-09-16 peel at the 1500-line cap. |
| `settings/PanelRows.lua` | The schema's per-type `TYPE_RULES` (`validate` / `normalize`), the stamp that puts a rule on a row, and `Helpers.AddRows` / `AddRow` / `ValidateSchemaValue`. Peeled whole off `settings/Panel.lua` on 2026-10-31, the follow-on seam #42 named. Reads `Helpers.schema`, `Helpers.EnumValues` and `KCM.Settings.ResetExempt` at load, so it comes straight after that file and before every page. |
| `settings/About.lua` | The parent (About) canvas, `Helpers.BuildAboutContent`, which hands the logo, notes and slash listing to the library's `BuildLandingPage` (a private copy drew the logo on a pooled AceGUI frame and leaked it into a later widget), and whose command rows come back already rendered from `KCM.SlashCommands.GetLandingRows()` rather than being formatted here (LIBKA0S-13). Peeled whole off `settings/Panel.lua` on 2026-10-31 (#42). |
| `settings/OptionsShim.lua` | The run-time `KCM.Options` surface, peeled whole off `settings/Panel.lua` on 2026-09-16 (1488 lines, twelve under `layout-§1`'s cap, and *Accepted* on the watch list for three releases). `O.Refresh` (immediate, every shown panel), `O.RequestRefresh` (trailing-edge debounce: 1.0s quiet, 3.0s hard cap, one timer per burst, held while the Macros page's Add-by-ID box is in use) and `O.Open` (refuses on a degraded install, otherwise delegates to the library's `OpenOptionsPanel`, which refuses in combat and expands the parent in the AddOns tree after opening). Also the options layer's three bus receivers — `PANEL_REFRESH` (debounced), `PROFILE_CHANGED` (immediate, because a page drawn from the outgoing profile holds controls that write it) and `SPEC_CHANGED` (retracks the Stat Priority page). Borrows `sayPanelUnavailable` from `settings/Panel.lua` rather than copying it: it holds a said-once flag, and a second copy would be a second flag. |
| `settings/General.lua` | General page, FOUR tabs on a pinned strip (`options-ui-§13`) drawn by the library's `RenderTabbedSchema`: the page's schema rows are two groups, Master controls and **Window** (the fade, `options-ui-§24`: the library's `H.FadeRows{ base = "general", toolScale = TOOL_SCALE }` at `general.fade`, `general.fadeIn`, `general.fadeOut`, and Tool window scale at `general.toolScale`, LibKa0s#167, registered through `H.RegisterRows`, walked by the page's Defaults, no apply because the fader reads the profile at every show and hide), and Maintenance and the library's Skin tab (`O.AppearanceTab`, last, over the seven `skipRender` `skin.*` rows this file declares) are host tabs in `opts.tabs`. **Master controls**, the canonical eight (`options-ui-§15`) COMPOSED by `H.MasterControls` — `enabled`, `visibility`, `scale`, `alpha`, `macroBar.locked`, `state.debugConsole`, closed by the `[Reset position \| Reset all settings]` button pair. `visibility` / `scale` / `alpha` are NEW addon-wide settings and compose with the bar's own; `macroBar.locked` and Reset position MOVED here from the Macro Bar page and were deleted there. Beside it, a **Maintenance** tab carries `[Force resync \| Force rewrite]` plus a full-width `[Reset all priorities…]` — a targeted verb (`KCM.ResetAllPriorities`, confirmed by `KCM_RESET_PRIORITIES`) and NOT the profile reset *Reset all settings* runs through `KCM_CONFIRM_RESET`, the same popup `/cm resetall` raises. Those three were a subsection under the canonical block from 2026-09-03 until 2026-09-09, when 1.6.0 put the tab back; `options-ui-§15` permits it because it forbids splitting only the *canonical set*, which these three were never part of, and Master controls stays first. None of the three is a setting, so nothing moved in storage. |
| `settings/MacroBar.lua` | Macro Bar page. Registers every `macroBar.*` schema row (defaults sourced from `KCM.dbDefaults`, so each is simultaneously a widget here and a `/cm set macroBar.<field>` path) across seven TABS on a pinned strip — General (6: the bar's enable, alone, then the Visibility block, which ends with Show tooltips), Layout (8), Bar appearance (11), Button appearance (15), Text (15; it read *Labels* until the 2026-12-09 settings rework), Flyout (18) and Buttons (2 whole-value rows, `macroBar.order` and `macroBar.shown`, drawn by `settings/MacroBarSlots.lua`; it read *Contents* for one release, and *Buttons* names the things on screen). A tab IS a row `group`, so the strip cannot drift from the rows it partitions; `KCM.Settings.MACROBAR_TABS` publishes it. The two border blocks and the label font block are COMPOSED (`H.BorderGroup` / `H.FontGroup`, `options-ui-§16`) and every swatch is composed with its class-color companion (`H.ColorPair`, `options-ui-§17`); the bar chrome is a BACKGROUND group and takes no texture picker. Every schema-drawn tab carries `subgroup` headings (`options-ui-§7`; General's first line is the one unheaded lead), and each schema-backed tab draws through the library's `RenderRows`, so declaration order IS the layout. Buttons: Reset slot order (under the Buttons tab's list), and a page Defaults action that writes every row on the page back to its default through `H.SetManyAndRefresh` (one batch: one bar re-apply, one page rebuild, and one `[Set] reset Macro Bar page: N rows` log line through its `opts.bulk`), puts the position back through `MacroBar.ResetPosition`, and leaves `locked` alone because it is the General page's row now; its tooltip says so. A composed row's tooltip is the composer's, except where the canonical words misdescribe the wiring: the bar's Border block, which also draws the flyout panel's edge, and the Text tab's Font size, a percentage of the button, pass the composers' `tooltips` field with the reason beside each (`options-ui-§16`). |
| `settings/MacroBarSlots.lua` | The Buttons tab's one draggable list, in MultiMeters' Columns shape, peeled whole off `settings/MacroBar.lua` on 2026-10-31. Shown slots come first with a drag handle, then a rule, then the hidden ones, dimmed and handle-less (`boundary` = the shown count). A drag splices `order` in one write. A tick moves the slot across the rule and writes `shown` then `order` as one batch. Both are refused in combat. The list is one `ReorderPool` (minor 2, since FU-CM-LISTS) with `slot` rows and a fixed `rule` row, built once on the page's ctx and parked at the top of every render. Publishes `KCM.Settings.MacroBarSlots`: the pure moves for the suite, and `Render` and `Cancel` for the page. |
| `settings/StatPriority.lua` | Stat Priority page, and the declaration site of the `statPriority` whole-value row (one map keyed by spec, written only through `KCM.Schema:Set`): the spec picker as the page BANNER (`options-ui-§14`, class+spec icon markup, pinned above the scroll), then a ONE-TAB strip (`options-ui-§13` — a single section still draws one, and it is drawn before the no-spec empty state rather than skipped for it), the Primary stat spanning both columns, and the four secondary stats as ONE draggable list (order-only, with a dimmed undraggable tail for the excluded, `boundary = #included`). The row is a POOLED RAW FRAME, MultiMeters-shaped (`options-ui-§8`, `options-ui-§18`): `[handle gutter] [tick/cross] … [stat name, right-aligned]`, the library's bounded box behind the WHOLE row (no `spec.parent` override — naming the handle's slot boxed the 30px gutter and left the row bare) and a stride 4px wider than the box so rows do not touch. The tick/cross replaced an `Include` checkbox and wears the same two textures MultiMeters' column blocks do; it is pooled and released on `cancelReorder` for the same reason ColumnBlocks pools its blocks, and every script reads the stat off the frame at fire time. Owns `KCM.Options._viewedSpec` + `O.ResolveViewedSpec` + `O.FormatSpec` + `O.SplitSecondaries`. |
| `settings/Category.lua` | The **Macros** page (single + composite categories): ONE page, with one tab per row in `KCM.Categories.LIST`, generated in `KCM.Settings.macroOrder` — 16 tabs, each labeled with its category's `displayName`. It was one sub-page per category until the strip replaced them. **The Add-by-ID line below is `settings/CategoryAddByID.lua`'s** since the 2026-09-16 peel at `layout-§1`'s 1500-line cap; it is described here because it is still that page's, and the two files share exactly two helpers (`newRow`, `afterMutation`, off `KCM.Settings.MacrosPage`) in one direction and one entry point (`KCM.Settings.AddByID.Render`) in the other. Single dispatch: Macro section (drag icon, the spec line on spec-aware tabs, Cast on mouseover on targeted ones) → Add an item or spell (Add-by-ID: the Type dropdown, then `LibKa0s-Options-1.0`'s `IdInput` line: an ID, a link or a name \| Add, over a status line; a host resolver keeps this addon's link parsers and existence checks; `candidates` are the category's `Selector.BuildCandidateSet` IDs plus, under Type=Item, the items in the bags, so a name resolves beyond the bags and the suggestions list every rank the tab knows or the bags carry (a rank that is neither is not listed); the kind declares `base = "item"` / `"spell"` per Type, so its rows wear the library kind's tier icon and quality color (or spell subtext) and a picked row goes through the host resolver first; `onAdd`, which a picked suggestion reaches too, re-checks existence, stores through `Selector.AddItem` and defers the rebuild a frame; a Type change redraws and carries the typed text across; `O.AddByIDBusy` answers whether the box on screen has focus or holds text, for `settings/OptionsShim.lua`'s refresh hold) → the glyph legend → Priority list rows (LibKa0s drag handle + KCMItemRow + KCMScoreButton + ×) → inline Reset. Above the strip, the page band holds the Empty macro icon row once (`renderEmptyIconBand`, `O.PageHeader`, `options-ui-§14`). The header Defaults raises `KCM_RESET_MACROS_PAGE` and resets every tab: every `panel == "macros"` row as one batch, then `Selector.ResetAllBuckets`; discovered items and stat priorities are kept, and the accept is refused in combat (`options-ui-§13`; the 2026-12-09 settings rework). Composite dispatch: `settings/CategoryComposite.lua`, peeled whole on 2026-10-31 (#43), which takes the page's helpers off `KCM.Settings.MacrosPage` and publishes `KCM.Settings.CategoryComposite.Render`: Macro section (drag icon → the description → the glyph legend (two swatches, not three: a composite row draws no pick star)) → In combat / Out of combat sections, EACH ITS OWN flat pooled `ReorderPool` list (`aio:<orderField>`, `settings/CategoryPools.lua`; drag handle + KCMItemRow + In macro checkbox; the ↑/↓ arrows are gone, anti-patterns #75) → inline Reset. **Both row flavors are boxed the way every other draggable row in the collection is** (`options-ui-§8`, `options-ui-§18`): no `spec.parent` override, so the library's fill and 1px edge sit behind the WHOLE row rather than around the handle's 30px gutter, and `ROW_STRIDE = ROW_H + ROW_GAP` with the gap drawn as a spacer after each row — a taller row would be a taller box, not a space between two. `cancelReorder` parks every pooled list the page keeps (`ctx.kcmPools`, by name, since FU-CM-LISTS) and runs before the first widget of a render exists. The shared `KCM_RESET_CATEGORY` StaticPopup is `settings/CategoryReset.lua`'s. Declares, generated from `KCM.Categories.LIST`, the whole-value rows behind the composite controls (`categories.<KEY>.enabled`, `.orderInCombat`, `.orderOutOfCombat`) and a `mouseover` bool row for each targeted category. The In macro checkbox, the drag, the composite reset (one `H.SetManyAndRefresh` batch, logged as one `[Set] reset category <KEY>: N rows` line) and the mouseover checkbox all write through the helper. |
| `settings/CategoryReset.lua` | The Macros page's two resets, peeled off `Category.lua` on 2026-12-31 (CM-111) and loaded right after it. `KCM.Settings.MacrosPage.PromptResetCategory(cat)` opens `KCM_RESET_CATEGORY` for a tab's **Reset category…**; its accept resets a composite's rows as one batch, the Poison tab through `CategoryPoison.Reset`, or a single category's bucket through `Selector.ResetBucket`. `KCM_RESET_MACROS_PAGE` is the page **Defaults**: every `panel == "macros"` row as one batch, then `Selector.ResetAllBuckets`. Both the prompt and each accept refuse in combat. |
| `settings/CategoryPoison.lua` | The Poison tab's per-client half (issue #47), peeled out like `CategoryComposite.lua` and loaded after it. Declares the running model's schema rows only (Forever's `categories.POISON.mainHand` / `offHand`, Retail's `lethal` / `nonLethal` / `enabled`), and publishes `KCM.Settings.CategoryPoison`: `RenderHands` (Forever's two family dropdowns, drawn by `Category.lua`'s `renderSingle` under **Macro**), `OwnsTab` / `Render` (Retail's whole tab: the Lethal and Non-lethal draggable lists, moved with `Selector.MoveCompositeRef`), and `Reset` (the model's rows as one batch, plus the item list's own edits on Forever). |
| `settings/Profiles.lua` | The **Profiles** page ([profiles.md](./profiles.md)). AceDBOptions' options table over `KCM.db`, registered with AceConfig as `ConsumableMaster-Profiles` and drawn by AceConfigDialog into an AceGUI SimpleGroup parented to the page body. It is the one place AceConfig is used (`options-ui-§3`). The tree AceConfigDialog draws is painted for the skin after every Open (`KCM.SkinPaintAceTree`), and the page redraws on `KCM.Skin.OnLooksChanged` as well as on a profile event. The container's frame is shown explicitly, because a SimpleGroup AceGUI hands back from its pool arrives hidden. No `defaultsAction`, so no Defaults button; no schema rows; no tab strip (`options-ui-§13` exemption). Its SetRenderer body re-opens the dialog only after a `PROFILE_CHANGED` it counted on a private bus target, so the pipeline's debounced structural refresh never tears the tree down under an open dropdown. With any of its four libraries missing the builder answers nil and the page is absent. Last in `KCM.Settings.order` and last in the TOC. |

### defaults/

| File | Populates | Purpose |
|------|-----------|---------|
| `defaults/Profile.lua` | `KCM.dbDefaults` | The AceDB defaults tree, and THE declaration site for every shipped default value (`savedvariables-§2`): the `global.schemaVersion` seed, `profile.enabled`, the per-category buckets, `statPriority` / `macroState`, and the whole `macroBar` table. Schema rows, page fallbacks and migrations all read through it rather than restating a literal. Second in the TOC's `# Defaults` block, after `Categories.lua`: every bucket is declared here once, and the profile gets the ones `KCM.Categories.BY_KEY` holds, so a category absent on this client has no bucket and no slot. |
| `defaults/Categories.lua` | `KCM.Categories.LIST` + `KCM.Categories.BY_KEY` + `Get(key)` + `ALL` | Category metadata: macro name, displayName, shortName (abbreviation for macro-bar button labels), specAware, classifier/ranker keys, and `clients` (clients-§4). LIST and BY_KEY are filtered once at load through `KCM.Compat.ForClient` to the rows this client is declared for; `ALL` keeps the twenty for the docs and the tests. Composite rows carry `composite=true` + `components = { inCombat={...}, outOfCombat={...} }`. First in the TOC's `# Defaults` block. |
| `defaults/Defaults_StatPriority.lua` | `KCM.SEED.STAT_PRIORITY` + `KCM.SEED.STAT_TREES` | Primary + ordered secondary stats per `<classID>_<specID>` (Retail); one `ranked` list per Forever talent tree, `<classID>_t<index>`, with `t0` the class-wide order (CM-51), and `STAT_TREES` naming each class's three trees (empty on Retail). |
| `defaults/Defaults_<CAT>.lua` | `KCM.SEED.<CATKEY>` | Seed item / spell IDs per category, as two lists, `retail` and `forever`, handed to `KCM.PerClient` (`core/Compat.lua`), which answers this client's once at load (clients-§5). Forever's carry the top tier per ~10-level band, written by `tools/seeds/seeds.py apply` from the `docs/seed-research/*-forever/` bundles (issue #46); the four Forever-only categories (`Defaults_Bandage.lua`, `Defaults_Elixir.lua`, `Defaults_ProtPot.lua`, `Defaults_Scroll.lua`) seed Forever alone. Spell entries use `KCM.ID.AsSpell(spellID)`. Composite categories have no seed file. |
| `defaults/Defaults_Poison.lua` | `KCM.SEED.POISON` + `KCM.SEED.POISON_FAMILY` + `KCM.POISON_MODEL` | The rogue poisons (issue #47). Forever: every rank of the five vanilla families (20 items) and each one's family. Retail: the seven poison spells and each one's token. `KCM.POISON_MODEL` is the per-client model (`hands` with its `families`, or `spells` with its `lethal` / `nonLethal` tokens and `doubleTalent`), not a `KCM.SEED` list, so `tools/seeds/seeds.py` does not read it. |
| `defaults/README.md` | — | Seed file map + category scope decisions + refresh procedure. See [../defaults/README.md](../defaults/README.md). |

### locales/

| File | Responsibility |
|------|----------------|
| `locales/enUS.lua` | Publishes `KCM.L`, a key-returning metatable, and carries the notes a first translator needs. The **settings surface** — `settings/` and the `modules/KCM*` widgets — routes its user-facing strings through `L[...]`, and `tests/test_locale.lua` gates that: a bare prose literal added there is red until it is wrapped or given a class in that file's residue register. Outside it, `/cm` command output (`core/SlashCommands.lua`, `core/SlashDump.lua`) and the seeded category display names (`defaults/Categories.lua`) are still bare English — a known gap, not a claim. English is the only shipped locale; this is a shell, not localization plumbing. |

### tools/

| File | Responsibility |
|------|----------------|
| `tools/seeds/seeds.py` | The seed validator (Python 3.8+, standard library only; never loaded by the client, ignored by `.pkgmeta`). `status`, `derive`, `rule`, `check`, `report` and `apply` check every `defaults/Defaults_*.lua` list and the `core/Classifier.lua` whitelists against one pinned wago.tools build of the client's own product (`wow`, `wowf`), propose candidates where a list has a mechanical rule (`RULES`), and write accepted ids back. Contract and procedure: [validate-seeds.md](./validate-seeds.md). |
| `tools/seeds/test_seeds.py` | Its offline tests, over fixture CSV rows and seed files ([testing.md](./testing.md#the-seed-validators-tests)). |
| `tools/seeds/retail_rulings.json`, `tools/seeds/forever_rulings.json` | The rulings, one per candidate or flag key, written only by `seeds.py rule`. |

### Shared infrastructure

- `libs/` — vendored Ace3 (including AceConfig-3.0 and AceDBOptions-3.0, for the Profiles page alone) + LibStub + CallbackHandler-1.0 + LibSharedMedia + LibKa0s, tracked in git (standard WoW addon practice). Loaded before any addon source by the `# Libraries` block of `ConsumableMaster.toc`, which lists each library file directly (no `embeds.xml` wrapper — toc-file-§4).
- `ConsumableMaster.toc` — Interface line (`120107, 16001`: Retail, then WoW Forever), version, SavedVariables, file load order. Sectioned `# Libraries / Locales / Core / Defaults / Modules / Settings`; order within a section is dependency order, not alphabetical.
- `tests/` — headless harness (`lua5.1 tests/run.lua`; suite inventory in [test-cases.md](./test-cases.md)) over the addon's logic layer; `wow_mock.lua` stubs the WoW API + bus; `mock_menu.lua` is LibKa0s v1.58.0's own context-menu fake (`MenuUtil`), copied for the launcher-menu cases because the kit does not ship one.

### Top-level docs

- `README.md` — user-facing. Its `## Version History` table is this addon's only release history (`documentation-§1` forbids a root `CHANGELOG.md`).
- `CLAUDE.md` — stub (standard link + hard rules + gate + pointer into `docs/`).
- `DEPENDENCIES.md` — what to install to build, run, test or release this addon, with a verification command per tool (`documentation-§7`). Answers *what to install*; `docs/testing.md` answers *how to verify*.
- `docs/ARCHITECTURE.md` — design overview + invariants + message-bus catalog + LibKa0s adoption summary + doc index + deviation register.
- `docs/*.md` — topic chunks (this file is one of them). `docs/test-cases.md` and `docs/automated-tests/RESULTS.md` are **generated** — never hand-edit either.
