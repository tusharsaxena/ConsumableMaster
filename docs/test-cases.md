# Test Cases

The full inventory of every headless test case in this repo, grouped by the suite file it
lives in. The `## Totals` table below counts the cases that run: its **Total** is the
authoritative pass count, and the README test badge and any count quoted in the docs must equal
it. A declared skip is listed by name in its group and counted on the `Skipped` row, never in
Total.

**Generated — do not hand-edit.** Regenerate with `lua tests/run.lua --list > docs/test-cases.md`.

### test_addbyid.lua (19)

- Add-by-ID: typing lists the category's candidates, every rank of a shared name its own row
- Add-by-ID: a name the client cannot look up resolves through the category's candidates
- Add-by-ID: picking a suggestion stores through Selector.AddItem exactly once
- Add-by-ID: a shared name lists every rank, and Enter without a pick is refused
- Add-by-ID: the tooltip and the refusals say where a name can come from
- Add-by-ID: a spec-aware tab with no spec suggests nothing
- Add-by-ID: a spec-aware tab with no spec promises no list and no name hint
- Add-by-ID: onAdd re-checks existence, since a pick skips the resolver
- Add-by-ID: the candidates are the Type's own kind, turned back from their stored shape
- Add-by-ID: ranks the player carries are one shared name too, listed to pick from
- Add-by-ID: changing Type keeps what was typed across the redraw
- Add-by-ID: a debounced page rebuild waits while the box is in use
- Add-by-ID: a crafted potion's rows show each rank's tier icon, its name in quality color
- Add-by-ID: a picked row is asked of this addon's resolver, which can refuse it
- Add-by-ID: under Spell the rows show the spell's subtext, and a pick stores the sentinel
- Add-by-ID: changing Type redraws the line, so its list is the new kind's
- Add-by-ID: adding a spell the selector can never pick says so; an item says nothing
- Add-by-ID: a spell the class gate opens goes quiet for that class alone
- Category page: the ready icon reads the selector's rule, class gate and all

### test_bagscanner.lua (12)

- BagScanner.Scan is empty when bags are empty
- BagScanner.Scan aggregates distinct items to itemID -> count
- BagScanner.Scan sums separate stacks of the same item
- BagScanner.HasItem reports ownership and count
- BagScanner.HasItem is false for a nil id
- BagScanner.Scan treats a slot with no stackCount as a single item
- BagScanner.Scan skips empty slots without inventing entries
- BagScanner.Scan returns an empty table when the container API is absent
- BagScanner.Scan walks the reagent bag slot, not just the backpack
- BagScanner.HasItem answers from Blizzard's tally, not a full bag walk
- BagScanner.HasItem counts bank stacks in via the includeBank flag
- BagScanner.HasItem reports not-owned when the item count API is absent

### test_bulklog.lua (14)

- bulk: Helpers.Bulk logs one [Set] line counting the rows it changed, and every apply runs
- bulk: a raising act still logs its line with the rows so far, marked stopped, re-raises, and unmutes
- bulk: a bracket inside a bracket folds into it, with one line for the outer act
- bulk: SetManyAndRefresh's opts.bulk is the same one line, and a refused batch logs nothing
- bulk: the Macro Bar page's Defaults on a page already at defaults logs 0 rows
- bulk: the General page's Defaults is one [Set] line and runs each row's apply
- bulk: the composite category reset is one [Set] line, and its reactor runs
- bulk: /cm aio <key> reset is one [Set] line, and the rows' shared apply runs
- bulk: the global reset is one [Set] line from the profile handler, the session row muted
- bulk: a profile copy is one [Set] line from the handler, and a switch is a [Profile] line
- bulk: MuteSetLog re-raises a raising act, logs no line, and unmutes
- bulk: a Macro Bar Defaults that raises mid-walk logs its one line marked stopped, and re-raises
- bulk: the global reset inside an open bracket is still one line in all
- bulk: a profile handler's line inside an open bracket is the one line, for a reset and a copy

### test_bus.lua (19)

- bus, NewBusTarget, and message catalog are published
- a target hears a message, then goes silent after unregister
- RECOMPUTE routes to Pipeline.RequestRecompute
- bus: every message name is namespaced and distinct
- bus: NewBusTarget hands out a fresh, independently-embedded table
- bus: one message fans out to every subscribed target
- bus: unregistering one target leaves the others subscribed
- bus: a message nobody subscribes to is a silent no-op
- bus: the pipeline subscribes on its own target, never on KCM.bus
- bus: RECOMPUTE with no reason still reaches the pipeline
- bus: RECOMPUTE is inert while the pipeline entry point is missing
- bus: StandDown drops every subscribed message and StandUp restores the same set
- bus: a subscribe function runs once, on the target NewBusTarget returns
- bus: RECOMPUTE still reaches the pipeline after a stand-down round trip
- bus: a target built without a subscribe function is taken down and brought back
- bus: a registration made while down is recorded and goes live only at stand-up
- bus: a bare StandUp is refused while the latch still holds the addon down
- bus: KCM.MSG is strict, so a mistyped key raises instead of going quiet
- bus degraded: receivers still subscribe; the stand-down record is empty

### test_categories.lua (4)

- Categories: VANTUS and WPN_ENCH registered with correct metadata and DB buckets
- Categories: AUG_RUNE registered with metadata, DB bucket, and seed
- Categories: BLOODLUST and BATTLE_REZ registered with metadata, buckets and seeds
- Categories: the Bloodlust seed leads with spells and the class gate names Primal Rage

### test_classifier.lua (16)

- classifier: FOOD matches Food & Drink with heal and no stat buff
- classifier: DRINK matches Food & Drink with mana and no stat buff
- classifier: STAT_FOOD matches stat-buff food and excludes feast
- classifier: HP_POT matches healing potions without a stat buff
- classifier: MP_POT matches mana potions without a stat buff
- classifier: HS matches hard-coded healthstone IDs regardless of item data
- classifier: CMBT_POT matches buff potions with 1..60s duration and no heal/mana
- classifier: FLASK matches on subtype alone
- classifier: MatchAny never yields composite categories
- classifier: unrecognized subtype with empty tt matches nothing
- classifier: WPN_ENCH matches weapon enhancements by the isWeaponEnhance flag
- classifier: a recipe carrying its crafted item's tooltip never matches
- classifier: VANTUS matches whitelisted rune IDs regardless of item data
- classifier: guard and edge cases for nil/unknown inputs
- classifier: AUG_RUNE matches any augment-rune tooltip; reusable helper
- classifier: keys on numeric subclass, not the localized subType

### test_compat.lua (26)

- Compat.GetSpecialization returns the live spec index
- Compat.GetSpecializationInfo maps an index to specID + name
- Compat.GetNumSpecializationsForClassID delegates to the client
- Compat.GetSpecializationInfoForClassID maps (class,index) to a spec
- Compat.GetSpellName resolves known spells and nil otherwise
- Compat.IsSecret defers to the client's own issecretvalue
- Compat.IsSecret reports nothing secret on a pre-Midnight client
- Compat prefers C_SpecializationInfo over the legacy spec globals
- Compat falls back to the flat globals when the namespace is absent
- Compat.GetSpecializationInfo guards a nil index
- Compat.GetNumSpecializationsForClassID reports zero when no API answers
- Compat.GetSpecializationInfoForClassID returns nil for an unknown pair
- Compat.GetSpellName guards a nil spellID before touching the client
- Compat.GetSpellName treats an empty name as unresolved and keeps looking
- Compat.GetSpellName falls back to the C_Spell.GetSpellInfo shape
- Compat.GetSpellName falls back to the deprecated global last
- Compat.GetSpellName returns nil when nothing can resolve the id
- Compat.GetSpellName answers exactly one value on every rung and on a miss
- Compat.GetSpecializationInfo passes the rung's whole multi-return through
- Compat.IsSecret normalizes the client's answer to a real boolean
- Compat.GetSpellName returns a secret name untouched and ends the ladder
- Compat.GetSpellName answers nil for an id outside the client's domain, asking no rung
- Compat degraded: readers answer nil, the guard still asks the client
- Compat.GetItemInfo prefers C_Item
- Compat.GetItemInfo falls back to the global when C_Item.GetItemInfo is absent
- Compat.GetItemInfo answers nil with neither

### test_constants.lua (12)

- Constants: PREFIX is the cyan [CM] tag with no trailing space
- Constants: IsConcatSafe accepts strings and numbers
- Constants: IsConcatSafe rejects a value table.concat would raise on
- Constants: SafeToString renders nil as the literal 'nil'
- Constants: SafeToString passes booleans through, which concat itself rejects
- Constants: SafeToString passes strings and numbers through unchanged
- Constants: SafeToString substitutes <secret> for a concat-hostile value
- Constants: Say prints one prefixed line in the single-string form
- Constants: Say interpolates the format-string call form
- Constants: Say stringifies every format arg through the secret guard
- Constants: Say renders a nil format arg as 'nil' rather than dropping it
- Constants: Say guards the single-string form too

### test_coresetup.lua (12)

- CoreSetup: the addon's stringifier IS the library's, not a lookalike
- CoreSetup: the secret sentinel is the library's, so the docs cannot drift from it
- CoreSetup: the prefix is re-read on every line, not frozen at load
- CoreSetup: chat still lands in the global print, which is where the harness listens
- CoreSetup: with the library absent the addon still prints, and says why once
- CoreSetup: the degraded stringifier answers the same sentinel as the library
- CoreSetup: LibKa0s-Core-1.0 still has no user-visible strings to trap
- CoreSetup: the prefix is the only library-rendered fragment, and it is prose
- CoreSetup: the close-button wrapper hands the library the addon FOLDER name
- CoreSetup: the folder name the wrapper sends resolves to a mark that exists
- CoreSetup: with the library absent there is no wrapper to call, and no error
- CoreSetup: the shared color decoder answers nil for a channel that is not stored

### test_database.lua (29)

- Database.CURRENT_SCHEMA is the version the code understands
- Database: KCM.SCHEMA_VERSION is published, and it is the highest step's target
- Database: a profile stamped 0 runs every profile step, in order, once
- Database.RunMigrations stamps a fresh account at the current schema
- Database.RunMigrations is idempotent across repeated logins
- Database.RunMigrations is a safe no-op when the DB has no global scope
- Database.RunMigrations seeds a missing schemaVersion instead of leaving it nil
- Database.RunMigrations upgrades an older stored version to current
- Database.RunMigrations leaves unrelated global keys untouched
- Database.RunMigrations leaves unrelated profile settings untouched
- Database.RunMigrations stamps the schema in both scopes
- Database: defaults declare global.schemaVersion = 0
- Database: a raising profile step leaves the profile stamp at the last completed version and the account stamp unmoved
- Database: every step is idempotent against a fresh default profile
- Database.RunMigrations is a safe no-op before the DB exists
- Database v2: a profile that predates the macro bar gets it on and unlocked
- Database v2: an off/locked bar from an earlier build of the feature is turned on
- Database v2: the step is one-shot — a later opt-out survives the next login
- Database v2: the migration leaves every other bar setting alone
- Database v2: MigrateMacroBarV2 tolerates a nil profile
- Database v3: an outlined label from an older profile reads back as outlined (From skin)
- Database v3: an un-outlined label from an older profile reads back as no flags
- Database v3: a profile with no retired boolean keeps the flags it chose
- Database v3: a second pass over a converted profile changes nothing
- Database v3: MigrateLabelFlagsV3 tolerates a nil profile and a bar-less one
- Database: switching profile re-runs the migration pass
- Database: a second profile written before v3 is migrated when it is switched to
- Database v2: a second profile pays the one-shot cost once, not on every switch
- Database.RunMigrations v7 moves a stored Ka0s Friz Quadrata TT to Ka0s Ubuntu, Blizzard's Friz kept

### test_debug.lua (14)

- Debug: the sink is published and callable
- Debug: IsOn is false by default (State.debug is never persisted on)
- Debug: IsOn tracks State.debug when no console module has loaded
- Debug: IsOn defers to DebugLog.IsEnabled once the console owns the flag
- Debug: a call while gated off emits nothing
- Debug: a call while gated off never reaches the console either
- Debug: an enabled call is handed to the console instance's own sink
- Debug: with no console loaded an enabled call falls back to tagged chat
- Debug: a message with no format args is emitted verbatim
- Debug: every format arg goes through the secret guard
- Debug: a nil format arg renders as 'nil' rather than shifting later args
- Debug: the chat fallback stringifies a hostile tag safely
- Debug: the sink publishes no Toggle of its own
- Debug: no call site formats through a numeric placeholder

### test_debuglog.lua (23)

- DebugLog: FormatPlain renders the plain line shape with no color codes
- DebugLog: FormatColored colors timestamp/tag and handles nil tag/msg
- DebugLog: SetEnabled/IsEnabled drive State.debug
- DebugLog: Toggle flips State.debug both directions
- DebugLog: SafeToString stringifies safely and catches concat-hostile values
- DebugLog: the Debug sink is gated, and formats into the console buffer
- DebugLog: Pipeline.CalcSummary formats reason + rewrite/skip tally
- DebugLog: enable emits [Debug]+[Init] brackets and colored ON/OFF acks
- DebugLog: [Init] names rejected events only when there are any
- DebugLog: Show/Hide toggle the window without touching the enabled flag
- DebugLog: scrollbar + counter sync run headlessly without error
- DebugLog: neither console window draws a line under its title (R4-SEP)
- DebugLog: the console IS the library's instance, not a host lookalike
- DebugLog: the descriptor reproduces the addon's window identity
- DebugLog: the console's own strings resolve to prose, not to their own keys
- DebugLog: the flag lives in KCM.State, not in the library
- DebugLog: with the library absent the console degrades and chat still answers
- DebugLog: with the library absent RunDiagnostics says one line and floods nothing
- DebugLog: RunDiagnostics forwards to the library instance and answers its count
- DebugLog: /cm diagnostics writes its head in the verb's frame and the rest a step a frame
- DebugLogSetup: the descriptor passes addonName BESIDE name, not instead of it
- DebugLogSetup: the folder name the descriptor carries names art that exists
- DebugLogSetup: the console's font comes out of the payload, with a real client fallback

### test_debugcoverage.lua (38)

- the console's change gate counts what it held back, and the host keeps no gate of its own
- a Clear re-arms both change gates and the count they hold
- the console's gates write nothing, and remember nothing, while logging is off
- without a console the gates answer false and write nothing
- repeated bag-update passes that change nothing log one [Scan] and one [Calc] line
- a pass that writes, or a pass on an edge reason, always logs its [Calc] line
- a gated line logs again after logging is switched off and back on
- writes held in combat are one held line, quiet on repeat, and a flush line at regen
- a category whose recompute raises on every pass is one line per distinct error
- writes refused on every pass log one failed line per macro and one [Calc] line
- an oversized body that stays picked logs its oversize line once
- a stand-down in combat says its bar teardown is held, and regen says it finished
- a stand-down out of combat writes no host [State] line: the edge is the library's
- a reset refused in combat names the guard
- a refused settings write names the rule, under [Cmd] and never [Set]
- every slash command leaves one [Cmd] line as typed
- the macro bar's combat hold is one line however often it is asked, and its flush one more
- a flyout cap is logged once while it holds, and again when it moves
- [Init] names a stand-down and a missing optional library, and neither when all is well
- a recompute deferred in combat logs its reason, quiet on repeat, edges always
- Bus: a stand-up with refused messages joins their names only while logging is on
- a caught settings error builds its site text only while logging is on
- an upgrade at login lands in the log once logging is turned on
- a profile just made is stamped with no migration line
- the login sweep's line lands once logging is turned on, and an empty sweep holds none
- an owned item the pick passed over is named with its reason, once
- the passed-over lines cost nothing while logging is off, and never the pass
- a combined macro's line names its picks, and a two-hand macro's both slots
- the macro bar says whether it shows, and why, when that moves
- a deleted profile is one [Set] line, and nothing while logging is off
- a refused priority, stat, aio or bar command is one [Cmd] refused line naming the guard
- the first-run skin picker held by combat is one [Skin] line
- a list's bound line is written when it changes; a drag's lines always are
- the open Buttons tab logs its list once, and again when a slot is hidden
- the Macros page is timed once a tab change, not once a redraw
- bag updates and item-info events taking turns are one [Calc] line each
- a color drag saves at most once per 50 ms, and ends on the last color
- a stand-down in the middle of a color drag stores it, and the next drag still saves

### test_docmap.lua (1)

- docmap: every Tier 2 row agrees with what docs/ holds

### test_defaults.lua (28)

- Categories: every row has a unique key and BY_KEY resolves it
- Categories: Get returns nil for a key that isn't registered
- Categories: every macro name is unique, KCM_-prefixed, and within 16 chars
- Categories: every row carries a display name and an empty-state body
- Categories: single-pick rows declare both a classifier and a ranker key
- Categories: composite rows carry components and no ranker/classifier hint
- Categories: every composite component names a real single-pick category
- Categories: only the Weapon Enchant row is per-hand, and it is spec-aware
- Defaults: every category has a profile bucket of the right shape
- Defaults: no profile bucket exists for a category that was removed
- Defaults: composite default order matches the category's declared components
- Defaults: every composite sub-category ships enabled
- Defaults: the addon ships enabled with an empty user-override state
- Defaults: every single-pick category ships a non-empty seed list
- Defaults: no seed list ships a duplicate entry
- Defaults: every seed entry is a non-zero integer ID
- Defaults: every seed entry classifies as either an item or a spell sentinel
- Defaults: no seed list is shared by reference between two categories
- Defaults: a seeded itemID is shared only across a health/mana sibling pair
- Defaults: the FOOD seed carries the conjured-food spell as a sentinel
- Defaults: the Healthstone seed is item-only
- Defaults: every reusable augment rune the Classifier knows is in the seed
- Defaults: a consumed augment rune is not flagged reusable
- Defaults: every stat-priority key is a well-formed classID_specID pair
- Defaults: stat priority seeds every playable spec
- Defaults: every seeded spec names a primary stat the Ranker weights
- Defaults: every seeded secondary list is ordered, valid, and duplicate-free
- Defaults: a seeded spec resolves through SpecHelper without falling back

### test_disabled.lua (29)

- Disabled 1: enabled, the addon registers a non-empty set
- Disabled 1b: enabled, the armed-timer set T_on and the shown-frame set F_on
- Disabled 3: the registration set is EMPTY, by count and by name
- Disabled 3c: a Retail rogue's UNIT_AURA unit filter leaves the set, and comes back
- Disabled 3b: /cm disable takes the same route as the checkbox
- Disabled 4: no OnUpdate and no state driver is left armed
- Disabled 4b: no one-shot timer is left armed, whatever its body checks
- Disabled 5: the bar is hidden, and its show ladder answers no
- Disabled 6: firing every event it used to watch reaches nothing
- Disabled 6b: the harness WOULD have caught a survivor
- Disabled 7: every reserved verb still answers normally
- Disabled 7b: the bare /cm opens the settings panel
- Disabled 7c: a feature verb refuses on exactly one line, and reaches no seam
- Disabled 7g: every NS.COMMANDS row answers or refuses as its class says
- Disabled 7h: with the perf hold alone, a feature verb answers the capture line and acts not
- Disabled 7i: the perf refusal is the dispatcher's alone, no host wrap on the COMMANDS rows
- Disabled 7e: both forms of the diagnostics report still write one while disabled
- Disabled 7d: the refusal line is the collection's shape, not a re-spelling
- Disabled 7f: /cm profile answers while disabled, and a switch to an enabled profile stands it up
- Disabled 8: left-click opens the panel; the menu grays Locked and writes nothing
- Disabled 9: re-enabling rebuilds exactly the set it took down
- Disabled 9b: a setting changed while disabled is honored on the way back up
- Disabled 9c: an item looted while disabled is discovered on the way back up
- Disabled 10: releasing perf does not stand up an addon disable still holds
- Disabled 10b: the same, with the holds taken in the other order
- Disabled 10c: the perf harness takes its hold on this very latch
- Disabled 10d: a profile that arrives disabled stands the addon down
- Disabled 11: an uncached panel row hydrates while disabled, and the set stays EMPTY
- Disabled 11b: enabled, a panel row requests nothing on its own

### test_diagnostics.lua (19)

- Diagnostics: the DX-CM sections are supplied in order, and every one runs
- Diagnostics: the descriptor names the brand and the sections
- Diagnostics: the always-print rows print at their defaults
- Diagnostics: a changed setting prints as path = value (default)
- Diagnostics: the report writes nothing and calls no setter, macro write or probe
- Diagnostics: while stood down every section still runs and says so
- Diagnostics: the combat queue, the oversize gate and the give-up record are reported
- Diagnostics: the tooltip cache reports its pending ids from the snapshot
- Diagnostics: the tooltip cache is snapshotted before any category is ranked
- Diagnostics: the macro bar reports an apply deferred by combat, and where it is
- Diagnostics: a category reports its top five of the priority, never the whole list
- Diagnostics: a category reports the stored edits and the pick as written
- Diagnostics: a secret macro count does not raise
- Diagnostics: a raising section costs one line and the next still runs
- Diagnostics: `debug diagnostics` runs the report before the window toggle
- Diagnostics: `diagnostics` is a COMMANDS row right after `debug`
- Diagnostics: an owned item the pick passes over says why, below the top five too
- Diagnostics: at most ten owned items below the top five, and the rest counted
- Diagnostics: the macro bar's section says whether the bar shows, and why

### test_envsetup.lua (6)

- EnvSetup: KCM.Meta reads THIS addon's TOC
- EnvSetup: KCM.Version prefers the TOC over the in-code constant
- EnvSetup: KCM.Version falls back to this addon's own constant
- EnvSetup: the seam still answers with LibKa0s absent
- EnvSetup: Meta never reads the bare GetAddOnMetadata global
- EnvSetup: Notes comes through the seam, not a hardcoded folder name

### test_forever.lua (44)

- Forever: the category list is exactly its sixteen keys
- Forever: an empty macro's icon is the note Forever ships, never Retail's cooking pot
- Retail: an empty macro's icon stays the cooking pot
- Retail: the category list is exactly its sixteen keys
- Degraded: without the library the categories and seeds are Retail's
- Forever: every row declares only known client tokens, and ALL keeps all twenty
- Forever: a Retail-only category has no bucket, slot, tab, schema row, verb or macro
- Retail: a Forever-only category has no bucket, slot, tab, schema row, verb or macro
- Forever: the four new categories have buckets, slots and tabs beside their kin
- Forever: every item category seeds its own list
- Forever: a Retail-only category's list stays empty there
- Forever: every seeded candidate is a Forever seed, never Retail's list
- Forever: the healthstone whitelist is Forever's own, every vanilla rank
- Forever: the healthstone ranks sort by ilvl, Major first, never by Retail's preference
- Retail: the healthstone whitelist is Retail's own
- Forever: an unseeded spec takes its class-wide order, and a class with none its primary stat
- Forever: elixirs, scrolls and bandages classify by their subclass
- Forever: a draught is matched like a potion
- Forever: a protection potion is PROT_POT and never a combat potion
- Forever: a temporary item enhancement is a weapon enchant; a permanent one (6) is not
- Retail: Forever's subclasses classify exactly as before the port
- TooltipCache: vanilla stat wording gives the stat, the hour and the value
- TooltipCache: Forever's well-fed food reads the stat amount, not the buff's minutes (CM-F9)
- TooltipCache: a Well Fed line is flagged whatever its buff
- Forever: a Well Fed food with no stat token is Stat Food, not Food
- Forever: a food discovered into FOOD before the Well Fed rule leaves FOOD on the next sweep (CM-F13)
- Retail: a Well Fed flag with no stat token classifies as before
- TooltipCache: Retail's forward stat wording still reads its amount
- TooltipCache: a no-stat scroll or elixir keeps its value
- TooltipCache: a bandage's heal over time is a flat heal
- TooltipCache: a protection potion's absorb names its school
- TooltipCache: vanilla weapon wording gives the affinity and leaves Retail's flags alone
- Forever: elixirs and scrolls rank a weighed stat first, the rest by their value
- Forever: bandages rank by the heal and protection potions by the absorb
- Forever: a vanilla stone goes to the hand its wording names
- TooltipCache: Forever's stone, weightstone and oil wording sets the Forever flag and its value
- TooltipCache: a poison is never read as a weapon enhancement
- TooltipCache: Retail's weapon wording sets no Forever flag
- Forever: subclass-8 stones and oils are weapon enchants, poisons are POISON, a weapon chain (6) is neither
- Retail: Forever's stone wording is no weapon enchant and the weapon chain still is
- Forever: stones and weightstones rank by their 'by N', oils by their 'up to N'
- Retail: a WPN_ENCH score and its explanation are unchanged without the Forever value
- Forever: a Retail profile's Vantus data loads, is not read, and survives a return to Retail
- Forever: /cm gc leaves a Retail-only category's bucket untouched

### test_poison.lua (30)

- Poison: the category exists on both clients, with its own model on each
- Forever: every seeded rank has a family the dropdowns offer
- Forever: a discovered rank the seed does not name takes its family from its name
- Forever: the poison wording sets the Forever flag and the chance
- Forever: a poison classifies as POISON and never as a weapon enchant
- Retail: no item is ever a poison, whatever its tooltip says
- Forever: the ranks of a family rank by required level
- Forever: each hand takes the best owned, usable rank of its family
- Forever: the macro applies each hand's pick, in Weapon Enchant's shape
- Forever: a character with no poison gets the empty-state macro
- Forever: the bag scan files a poison it was never seeded
- Retail: a non-rogue gets the empty-state macro
- Retail: the macro casts the first missing poison, lethal first, then goes idle
- Retail: Dragon-Tempered Blades keeps two of each kind
- Retail: the order and the In macro flags decide what is wanted
- Retail: no aura is read in combat, and the macro keeps its last answer
- Retail: a secret or raising aura read leaves the macro as it is
- Retail: applied poisons that cannot be read are one [Macro] line until they can
- Retail: the player's aura event rebuilds the macro only when its next cast moved
- Poison: the aura and talent events are Retail's alone
- Poison: a Retail rogue watches UNIT_AURA for the player alone, on a unit filter
- Poison: no other class, and no WoW Forever rogue, watches UNIT_AURA at all
- Poison: each client registers its own model's rows and none of the other's
- Forever: a hand's family is written through its row, and an unknown one is refused
- Retail: a lethal order is normalized to its members
- Poison: the tab draws on both clients
- Retail: a talent change that grants Dragon-Tempered Blades rebuilds toward two of each
- Retail: /cm priority poison refuses the item-list edits the spell model ignores
- Poison: /cm priority poison list reports the model's own picks on both clients
- Forever: /cm priority poison still edits the rank list

### test_itemsetup.lua (11)

- ItemSetup: KCM.Item.ItemIDFromLink reads the id out of a full item link
- ItemSetup: it reads a bare itemString too
- ItemSetup: a non-link string and a non-string both answer nil
- ItemSetup: a SPELL link is not mistaken for an item
- ItemSetup: the degraded stub answers exactly what the library does
- ItemSetup: stood down, an uncached id is requested and the panel repaints on the callback
- ItemSetup: the request is one-shot per id
- ItemSetup: standing, HydrateItem requests nothing (GET_ITEM_INFO_RECEIVED owns it)
- ItemSetup: HydrateItem ignores a nil or non-numeric id
- ItemSetup: with no library, HydrateItem is inert and does not raise
- ItemSetup: an item row with an uncached name asks HydrateItem for it

### test_itemrow_quality.lua (8)

- Quality glyph: the C_TradeSkillUI getters run once per item, however many renders
- Quality glyph: an item with no crafting quality is memoized as none and still draws no glyph
- Quality glyph: a render before the item loads is not memoized; the glyph appears once the link resolves
- Quality glyph: with C_TradeSkillUI absent nothing is memoized
- Quality glyph: KCM.ResetQualityAtlasMemo drops the memo, so the getters run again
- Quality glyph: /cm resync drops the memo
- Quality glyph: the Force resync button drops the memo
- Quality glyph on Forever: no getters, no glyph, one lookup per item

### test_events.lua (33)

- OnEnable registers every client event the addon reacts to
- OnEnable registers no event without a matching handler method
- a retired event name leaves every other one bound
- a retired event name leaves every other one bound on a client with no C_EventUtils
- IsEventValid answering false rejects without calling RegisterEvent
- a stand-down and stand-up does not record a rejected name twice
- the degraded Core stub's SafeRegisterEvent records a raising name
- /cm dump events lists every event and names the rejected one
- /cm dump events adds the UNIT_AURA@player row only when wanted, with its own state
- PLAYER_ENTERING_WORLD discovers, sweeps, then recomputes in that order
- PLAYER_ENTERING_WORLD picks up a bag item that no seed ships
- BAG_UPDATE_DELAYED rediscovers and recomputes with the bag reason
- PLAYER_SPECIALIZATION_CHANGED recomputes and tells the panel to retrack
- PLAYER_SPECIALIZATION_CHANGED ignores a groupmate's respec
- LEARNED_SPELL_IN_SKILL_LINE recomputes so a late-known spell can be picked
- PLAYER_EQUIPMENT_CHANGED recomputes for a main-hand or off-hand swap
- PLAYER_EQUIPMENT_CHANGED ignores every non-weapon slot
- PLAYER_REGEN_ENABLED flushes the macro writes deferred during combat
- a non-combat restriction lifting marks every macro stale and recomputes
- PLAYER_REGEN_ENABLED is safe before the macro layer has loaded
- GET_ITEM_INFO_RECEIVED ignores a failed or id-less delivery
- GET_ITEM_INFO_RECEIVED for a bag item invalidates its cached tooltip
- GET_ITEM_INFO_RECEIVED for a bag item discovers it and recomputes
- GET_ITEM_INFO_RECEIVED for a non-bag item refreshes the panel but never recomputes
- GET_ITEM_INFO_RECEIVED never discovers an item the player does not own
- RequestRecompute keeps the latest reason across a coalesced burst
- RequestRecompute falls back to a placeholder reason when given none
- RequestRecompute re-arms after its frame callback has fired
- RequestRecompute's frame callback is inert if the request was already served
- the state-changing events each leave one [Event] line while logging is on
- a non-weapon equipment change and a quiet session leave no [Event] line
- PLAYER_ENTERING_WORLD scans the bags and builds the bar a frame later, not in its own frame
- PLAYER_REGEN_ENABLED replays the fight's held work a frame later

### test_fade.lua (14)

- fade: the Window tab is the library's rows, per profile, at its defaults
- window tab: Tool window scale is the fourth row, 0.5 to 2, default 1
- window tab: Tool window scale's tooltip names this addon's own tool windows and Master scale
- window tab: a new Tool window scale reaches the open debug console at once
- fade: the config is registered for the addon's folder and follows the profile
- fade: the General page's Defaults puts the Window tab back
- fade: the macro bar fades in on show and rests at its opacity
- fade: the bar's resting alpha is its opacity times the master opacity, hover-aware
- fade: the bar is secure to the fader, hides at once, and a double toggle ends shown
- fade: Fade off, or a 0 s fade-in, shows the bar at once
- fade: the hover poll and the apply pass leave a fade-in's ramp alone
- fade: unlocking the bar under General visibility Never fades it in, and the driver keeps the in-combat half
- fade: unlocking a bar Only in combat hid fades it in, and re-locking hides it at once
- fade: the debug console fades by the Window tab, and its row reads the logical state

### test_harness.lua (11)

- Harness: the addon object is published as _G.KCM and is the namespace
- Harness: AceGUI:Create hands back the permissive widget, logged in creation order
- Harness: GetWidgetVersion answers 0 for an unregistered type
- Harness: LibStub answers nil for an unknown major, silent flag or not
- Harness: LibSharedMedia serves the fonts and borders the settings pages read
- Harness: a string-method bus registration calls the target's method
- Harness: a frame stub returns the same method function on every lookup
- Harness: OnEnable registers every game event without raising
- Harness: AceConsole's Printf reaches the addon object, as in the client
- Harness: perf suspend drops every game event, through the recorded event half
- Harness: AceGUI:Release takes a widget back, and raises on a second release

### test_id.lua (8)

- ID.AsSpell negates the spellID into a sentinel
- ID.IsSpell is true for negatives, false otherwise
- ID.IsItem is true for positives, false for negatives
- ID.SpellID recovers magnitude for spells, nil for items
- ID.AsSpell/SpellID round-trips
- ID predicates reject non-numeric input rather than raising
- ID treats zero as neither an item nor a spell
- ID: item and spell ranges are disjoint for every real id

### test_libka0s.lua (8)

- LibKa0s: the harness load list matches libs/LibKa0s/LibKa0s.xml exactly
- LibKa0s: every vendored library file the loader names exists on disk
- LibKa0s: the TOC loads the library through its own packaged XML
- LibKa0s: every declared major registers, and reports the minor of every one of its files
- LibKa0s: no file registers under a major it does not belong to
- LibKa0s: each attach file is paired to the shell minor it actually attached to
- LibKa0s: library file basenames are unique across every vendored major
- LibKa0s: omitting the vendored files leaves every major absent, not half-wired

### test_librarylines.lua (10)

- Library lines: a feature verb refused while disabled is one [Cmd] refused line
- Library lines: an unknown verb is one [Cmd] refused line
- Library lines: a write the seam refuses under /cm set is the library's line alone
- Library lines: a value /cm set cannot parse is one [Cmd] refused line
- Library lines: disable and enable are one [Lifecycle] line each, and no host edge line
- Library lines: a call that changes no edge writes no [Lifecycle] line
- Library lines: a stand-down in combat is the library's edge, then the host's held line
- Library lines: a page's Defaults refused under the combat lock is one [Cfg] line
- Library lines: the settings panel opened in combat is one [Cfg] open refused line
- Library lines: the launcher's registration lands when logging is first turned on

### test_launcher.lua (28)

- Launcher: KCM:OnInitialize registers ONE object under the folder name
- Launcher: the object is a launcher, wearing this addon's own logo
- Launcher: the broker label is the brand name in plain text
- Launcher: the icon file the object names is on disk, at the TOC's path
- Launcher: Register is idempotent — a second call builds no second button
- Launcher: left-click opens the settings panel, in either state, and nothing else
- Launcher: right-click opens the options menu -- Enabled, then Locked, and no more
- Launcher: each open reads the states afresh
- Launcher: the Locked entry runs /cm lock's handler through the schema seam
- Launcher: Locked on a switched-off bar says what /cm unlock says
- Launcher: the Enabled entry runs /cm disable's and /cm enable's handler
- Launcher: while disabled, Locked is grayed and Enabled switches the addon back on
- Launcher: with no MenuUtil, right-click opens the settings panel
- Launcher: the Minimap button row stores LibDBIcon's own key, globally
- Launcher: the row's get/set invert, and the button follows the checkbox
- Launcher: LibDBIcon writes into the same table the row reads
- Launcher: /cm get global.minimap.shown answers true while hide is false
- Launcher: /cm set global.minimap.shown false writes hide = true
- Launcher: a legacy hide = true store reads as not shown and keeps its angle
- Launcher: the global reset leaves a hidden button hidden
- Launcher: the General page's Defaults button leaves a hidden button hidden
- Launcher: a host with neither broker library does not raise
- Launcher: the write seam owns the inversion, not the library
- Launcher: no LibKa0s means no launcher at all, and no stub
- Launcher: the descriptor answers the tooltip's and the menu's questions and no others
- Launcher: the tooltip, enabled and unlocked, in the collection's one shape
- Launcher: the tooltip reads the lock on every show, never a cached copy
- Launcher: the tooltip still draws while disabled, with the same two hints

### test_launcher_skin_entry.lua (1)

- launcher descriptor passes openSkinPicker, which runs the skin verb

### test_lintconfig.lua (4)

- lintconfig: .luacheckrc sets no top-level ignore
- lintconfig: .luacheckrc switches no warning class off wholesale
- lintconfig: every files[...] ignore is narrowed to a file or a name
- lintconfig: no source file carries a bare inline luacheck ignore

### test_load.lua (1)

- full addon loads in TOC order and publishes core handles

### test_locale.lua (11)

- Locale: KCM.L is published as a table
- Locale: an unknown key falls back to itself verbatim
- Locale: the enUS manifest carries only entries that differ from their key
- Locale: the literal scan reads the settings surface it is meant to guard
- Locale: every user-facing literal in the settings surface is routed or recorded
- Locale: every recorded residue literal is still unrouted in the file that names it
- Locale: every residue entry carries one of the declared classes
- Locale: the join-key exemption only ever covers a string the same file routes
- Locale: the two custom widgets route their labels through L
- Locale: the color escapes on the drag-icon labels stay outside the key
- display strings use only characters every shipped skin face draws

### test_macrobar.lua (38)

- macrobar model: AllKeys covers every managed category
- macrobar model: NormalizeOrder leaves a complete order untouched
- macrobar model: NormalizeOrder drops unknown keys
- macrobar model: NormalizeOrder appends categories missing from a saved order
- macrobar model: NormalizeOrder de-duplicates a repeated key
- macrobar model: Swap exchanges two slots
- macrobar model: Swap refuses an absent or self-referential key
- macrobar model: VisibleKeys hides only slots explicitly set to false
- macrobar model: MacroName and KeyForMacroName round-trip
- macrobar model: the bar ships centered on screen at 36px buttons
- macrobar model: the GCD swipe is suppressed out of the box
- macrobar defaults: perRow tracks the number of managed categories
- macrobar schema: perRow's max slider value is derived from the category count
- macrobar model: the bar ships on and unlocked so it is discoverable
- macrobar model: the shipped default order needs no repair
- macrobar model: Order repairs a damaged saved order on read, and writes nothing
- macrobar model: Visible reflects the shown map over the saved order
- macrobar schema: every macroBar row validates and resolves against the db
- macrobar schema: locking and unlocking reaches the bar frame, whichever surface asked
- macrobar: the drag handle does not move a locked bar
- macrobar schema: a flag written from /cm re-syncs the open Macro Bar page in place
- macrobar schema: enum rows reject a value outside their list
- macrobar schema: number rows clamp to their declared range
- macrobar schema: the default slot order matches the Macros tab order
- macrobar schema: border rows are populated from LibSharedMedia
- macrobar schema: the label font row names the Ka0sMedia picker
- macrobar schema: LSMValues never hands back an empty list
- macrobar schema: the bar publishes its own bus message
- macrobar master: Master scale and Master alpha MULTIPLY the bar's own
- macrobar master: General visibility is INTERSECTED with the bar's combat mode
- macrobar master: an unlocked bar shows out of combat whatever visibility says
- macrobar master: unlocking a bar visibility hides puts it on screen, and locking hides it again
- macrobar master: General visibility = never takes the bar off screen
- macrobar Defaults: every page setting back to its shipped value, the lock kept, one apply pass
- macrobar Defaults: the page reset is one [Set] line, written into the same table
- macrobar Defaults: a batch that fails leaves the position where it was, and says so
- macrobar: dragging one slot onto another stores the swapped order
- Named state: modules/MacroBar.lua is the only runtime writer of the bar's geometry

### test_macrobar_chrome.lua (44)

- macrobar button: ApplyStyle sizes the slot and paints the border child
- macrobar button: ApplyStyle hides the border child when the border is off
- macrobar button: ApplyStyle floors the edge thickness at one pixel
- macrobar button: ApplyStyle clamps the icon zoom to the 8% floor..40 percent
- macrobar button: a stored icon zoom below 8% draws at the floor, one above it stands
- macrobar button: ApplyStyle fills the backdrop and follows its toggle
- macrobar flyout: Apply tears the strip down when the feature is off
- macrobar flyout: Apply binds an owned item entry with its chrome
- macrobar flyout: Apply binds a known spell entry by name
- macrobar flyout: Apply hides everything when nothing is available
- macrobar flyout: Apply declines in combat
- macrobar label: the font FACE, FLAGS and SHADOW reach the FontString
- macrobar label: Auto falls back to the short name only when the full one does not fit inside
- macrobar label: the class-color companion repaints the label, alpha and all
- macrobar button: an unresolvable class falls through to the stored swatch
- macrobar handle: the strip's tooltip is the addon's, attached above the strip
- macrobar handle: the mark's tooltip is the bar's, attached above the strip
- macrobar handle: the strip and the mark draw two distinct tooltips in one place
- macrobar handle: the retired beside-the-strip hook is gone
- macrobar handle: mid-screen, the strip's tooltip sits centered above the strip
- macrobar handle: at the screen's top, the strip's tooltip flips below the strip
- macrobar handle: every mark's tooltip is placed by its strip
- macrobar handle: a scaled strip is placed in screen units
- macrobar handle: a secret strip read places above the bar, its nearest readable ancestor
- macrobar handle: a nil strip read with no readable ancestor hides the tooltip
- macrobar handle: an unreadable strip places above the bar with the same tooltip
- macrobar handle: the mark's lock line is re-read on every hover
- macrobar handle: the mark lights under the cursor and rests gray again on leave
- macrobar handle: a layout pass while unlocked refits the strip at the new scale and width
- macrobar handle: growing down, the strip sits centered on the bar's top edge, 2 px clear
- macrobar handle: growing up, the strip sits under the bar, where the first row is
- macrobar handle: switching Vertical growth moves the strip to the other edge
- macrobar handle: a bar against the screen's top edge flips its strip under the bar
- macrobar handle: every move path places the strip again
- macrobar handle: a drag stop still saves the bar's own point
- macrobar handle: the X hides the bar through macroBar.enabled and says the way back
- macrobar handle: the X's tooltip says what the click does and the way back
- macrobar handle: the X and the settings mark widen the label's reserve by a frame each
- macrobar handle: the strip carries a settings mark left of the X
- macrobar handle: the settings mark's left click opens the Macro Bar settings page
- macrobar handle: the settings mark says so when no settings panel can open
- macrobar handle: a right-click on the strip or any mark opens the Macro Bar page
- macrobar handle: the settings mark's tooltip says what the click does
- macrobar handle: in combat the X stores the flag and the bar hides at combat end

### test_macrobar_buttons.lua (15)

- Buttons: shown slots first in order, then hidden ones dimmed and handle-less, boundary = shown count
- Buttons: a drag splices the shown group and writes the order once; a drop in place writes nothing
- Buttons: untick goes to the top of the hidden group, tick to the end of the shown group
- Buttons: every slot can be hidden, as the checkboxes allowed
- Buttons: one list for the page, parked before the scroll is cleared and placed again
- Buttons: in combat a drag and a tick are refused, write nothing and repaint nothing
- Buttons: each act re-applies the bar once, and the bar carries the new order and set
- macrobar: the slot swap, the list's drag and its tick write through the schema helper
- Buttons: the rule sits between the groups, and only when both have a slot
- Buttons: the pooled rows keep the old pitch, and the rule is inert
- Buttons: the list's options -- stride, boundary, handle icon and tooltip, move, a quiet sink
- Buttons: with logging on the list's sink writes [Bar] lines
- Buttons: with no icon helper the handle carries no icon
- Buttons: without the library's pooled list the rows still draw, with no list
- Buttons: with no bar config the list draws nothing

### test_macrobar_layout.lua (39)

- macrobar layout: one row of 13 reports 13 columns and one row
- macrobar layout: first slot sits at the padding offset
- macrobar layout: slots step by size + spacing along the row
- macrobar layout: 13 slots at 7 per row wrap into two rows
- macrobar layout: growth LEFT mirrors the columns
- macrobar layout: growth UP mirrors the rows
- macrobar layout: VERTICAL orientation fills columns first
- macrobar layout: zero slots still reports a non-zero container
- macrobar layout: missing config falls back to shipped defaults
- macrobar layout: perRow below 1 is clamped rather than dividing by zero
- macrobar label: inside anchors the label's own corner to the button's
- macrobar label: outside flips the anchor across that edge
- macrobar label: offsets pass through and CENTER never flips
- macrobar label: an unknown position falls back to the shipped default
- macrobar label: every declared label position resolves to an anchor
- macrobar label: font size scales with the button and clamps to legible
- macrobar label: every category supplies both a full and a short label
- macrobar label: an unknown category degrades to its key
- macrobar flyout: entry 1 sits one gap off the button
- macrobar flyout: the gap is configurable and can be closed to zero
- macrobar flyout: entries step by size + spacing away from the button
- macrobar flyout: growing downward mirrors the offsets
- macrobar flyout: horizontal sides stack along x instead of y
- macrobar flyout: container is sized to the run of entries
- macrobar flyout: scale shrinks entries independently of the button
- macrobar flyout: an empty flyout still reports a usable frame size
- macrobar flyout: padding insets the strip inside its panel
- macrobar flyout: padding leaves entries centered on the cross axis
- macrobar flyout: the indicator band sits inside the icon's edge
- macrobar flyout: each side rotates the arrow to point away from the button
- macrobar flyout: arrow size scales off the band and never vanishes
- macrobar flyout: a side band swaps its span and thickness
- macrobar flyout: band thickness is a ratio of the button, capped at half
- macrobar flyout: every flyout side resolves geometry
- macrobar flyout: a label sharing the band's edge is pushed clear
- macrobar flyout: clearance follows the band to another edge
- macrobar flyout: a label on a different edge is left alone
- macrobar flyout: no clearance when the flyout is off or the label is outside
- macrobar flyout: clearance scales with the band thickness

### test_macrobar_display.lua (34)

- macrodisplay: an unwritten macro falls back to the cooking-pot icon
- macrodisplay: an item pick resolves to the item's icon and count
- macrodisplay: a spell pick resolves to the spell icon and has no count
- macrodisplay: item and spell cooldowns both report active plus a span
- macrodisplay: an empty-state macro reports no pick, count or cooldown
- macrodisplay: SetTooltip points at the spell a spell pick resolves to
- macrodisplay: SetTooltip points at the item an item pick resolves to
- macrodisplay: SetTooltip falls back to the macro name and body when unresolved
- macrodisplay: SetTooltip with no such macro shows just the name
- macrodisplay: SetTooltip does nothing without an owner
- macrodisplay: an AIO tooltip out of combat shows its out-of-combat spell, not the macro text
- macrodisplay: an AIO tooltip in combat shows the first in-combat step
- macrodisplay: an AIO tooltip skips a disabled or pickless step, as the body does
- macrodisplay: an AIO tooltip with nothing on the current side still falls back to the macro
- macrodisplay: Pickup puts the macro on the cursor out of combat
- macrodisplay: Pickup refuses in combat instead of calling the protected API
- macrodisplay: Pickup on a macro that does not exist is a silent no-op
- macrobar cooldowns: an active cooldown paints from the duration object
- macrobar cooldowns: an inactive cooldown clears the swipe
- macrobar cooldowns: a client without duration objects falls back to numbers
- macrobar cooldowns: restricted cooldowns are never compared or set as numbers
- macrobar cooldowns: a restricted spell still reports whether it is running
- macrobar cooldowns: the test global carries the kit's own secret simulator
- macrobar cooldowns: a secret curve output reaches SetAlphaFromBoolean untouched
- macrobar cooldowns: a kit-secret start and duration never reach SetCooldown
- macrobar cooldowns: showGCD false hides the swipe via the curve-evaluated duration
- macrobar cooldowns: showGCD true never suppresses and always shows the swipe
- macrobar cooldowns: no duration object skips suppression without erroring
- macrobar cooldowns: a missing C_CurveUtil degrades to full alpha without erroring
- macrobar cooldowns: the GCD-suppress curve is built once and reused
- macrobar cooldowns: showGCD false disables the completion bling
- macrobar cooldowns: showGCD true enables the completion bling
- macrobar cooldowns: the inactive path still applies the correct bling state
- macrobar cooldowns: a frame lacking SetDrawBling degrades without error

### test_macrobar_count.lua (13)

- macrobar count: the defaults draw today's count, on a button and on a flyout entry
- macrobar count: size, anchor point and offsets reach the button and the flyout entry
- macrobar count: a picked size draws with the skin's font ignored, and 0 puts the game's back
- macrobar count: a picked size draws when the skin's font cannot be found
- macrobar count: a size below 8 draws at 8, and the stored value stands
- macrobar count: every anchor point resolves, and an unknown one is the shipped corner
- macrobar count: /cm set keeps the four settings inside their bounds
- macrobar empty button: the icon fades while the macro has no pick, and comes back with one
- macrobar empty button: at 100%, the default, no icon's opacity is ever set
- macrobar empty button: an AIO macro is empty when the current half has nothing
- macrobar empty button: the unlocked bar draws the setting, and a fight's edges move an AIO button
- macrobar empty button: entering and leaving combat asks again
- macrobar empty button: /cm set keeps the opacity between 10% and 100%

### test_macrobar_flyout.lua (22)

- macrobar flyout: candidates come back in rank order, best first
- macrobar flyout: invert reverses the order without dropping anything
- macrobar flyout: the list is capped to flyoutMax, keeping the top ranks
- macrobar flyout: the cap is bounded by the pool ceiling, not just the setting
- macrobar flyout: it ships on, opening upward, closing after 3s
- macrobar flyout: auto-close is configurable and 0 means never
- macrobar flyout: Create wires the secure frames without erroring
- macrobar flyout: the arrow is the catalog's chevron-right, Blizzard's art only behind it
- macrobar click: a bar slot fires on mouse-up even with ActionButtonUseKeyDown on
- macrobar click: a flyout entry fires on mouse-up even with ActionButtonUseKeyDown on
- macrobar flyout: ApplyBackdrop paints the panel child, not the container
- macrobar flyout: leaving hands off to the countdown, and says so securely
- macrobar flyout: combat state is driven into the snippet, not polled
- macrobar flyout: an entry's border follows buttonBorder through the bar's own applier
- macrobar flyout: the idle clock resets while the mouse is on the strip
- macrobar flyout: hovering the band alone also holds the flyout open
- macrobar flyout: the idle clock stands down in combat
- macrobar flyout: an auto-close of 0 never closes on idle
- macrobar flyout: Close hides the strip and stands down in combat
- macrobar flyout: Close tolerates a nil flyout
- macrobar flyout: an out-of-combat bar refresh scores each candidate once
- macrobar flyout: an in-combat bar refresh builds no flyout and scores nothing

### test_macrobar_layers.lua (9)

- layers: one table names the strata by the standard's tier keys
- layers: the in-button ladder is ordered fill < indicator < border < overlay < wash
- layers: the bar root states MEDIUM and is clamped
- layers: the unlock wash is a mouse-off child frame over every slot band
- layers: the drag handle ignores the bar's alpha and keeps its default level
- layers: a slot layers cooldown < indicator < border < overlay, each explicit
- layers: the flyout is DIALOG and clamped from construction, set once
- layers: a flyout entry uses the slot's ladder (CON-Z04)
- layers: no strata literal and no unnamed level offset in core, modules or settings

### test_macrobar_tooltips.lua (22)

- bar tooltip: a slot's tooltip opens right of the whole bar, top level with the slot
- bar tooltip: a slot's tooltip flips to the bar's left when the right side has no room
- bar tooltip: an open flyout and the drag strip count as the bar's window group
- bar tooltip: a flyout entry's tooltip opens beside the group, outside the flyout
- bar tooltip: a Left flyout's entry tooltip opens left, beyond the flyout
- bar tooltip: a Right flyout's entry tooltip opens right, beyond the flyout
- bar tooltip: a Left flyout at the screen's left edge opens its entry tooltip right of the bar
- bar tooltip: a built flyout entry's hover places beside the group
- bar tooltip: unreadable geometry attaches above the slot, never the cursor
- bar tooltip: MD.SetTooltip with no placer keeps the Settings canvas's anchor
- bar tooltip: MD.PlaceBody answers the side placed, or attached
- bar tooltip: MD.PlaceBody is the library's PlaceOr, remembered as one call
- bar tooltip: a tooltip that grows after Show is placed again (FollowGrowth)
- bar tooltip: a flyout entry's tooltip follows its growth too
- bar tooltip: another owner taking the tooltip ends the follow
- bar tooltip: the canvas's ANCHOR_RIGHT tooltip is not followed
- bar tooltip: leaving a slot hides its own tooltip
- bar tooltip: leaving a slot leaves another frame's tooltip shown (HideFor)
- bar tooltip: leaving a flyout entry hides only its own tooltip
- bar tooltip guard: no OnLeave hides a tooltip it does not own
- bar tooltip guard: no own file anchors a tooltip at the cursor or a corner of a HUD element
- bar tooltip guard: the check is falsifiable

### test_macromanager.lua (60)

- MacroManager: BuildBody emits #showtooltip + /use item for an owned item pick
- MacroManager: BuildBody emits #showtooltip + /cast <Name> for a spell pick
- MacroManager: a targeted category's spell body carries the conditional
- MacroManager: a targeted category's item body carries the same conditional
- MacroManager: turning mouseover off drops the conditional
- MacroManager: an untargeted category is unaffected
- MacroManager: BuildBody with nil item falls back to category emptyText
- MacroManager: BuildCompositeBody HP_AIO happy path joins in- and out-of-combat picks
- MacroManager: BuildCompositeBody drops a disabled sub-category from the in-combat sequence
- MacroManager: BuildCompositeBody returns nil for no usable picks or invalid inputs
- MacroManager: BuildCompositeBody with only in-combat picks adds the out-of-combat /run fallback
- MacroManager: BuildCompositeBody with only out-of-combat pick adds the in-combat /run fallback
- MacroManager: BuildCompositeBody uses a spell pick's localized name in the /castsequence
- MacroManager: BuildCompositeBody assembles #showtooltip, the /castsequence and every /use line in order
- MacroManager: buildWeaponEnchantBody emits per-slot lines for MH+OH / one / neither
- MacroManager: BuildBody VANTUS uses the default single /use body
- MacroManager.SetMacro creates the macro on the first write
- MacroManager.SetMacro records the body and icon it wrote
- MacroManager.SetMacro reports 'unchanged' and makes no API call on a repeat
- MacroManager.SetMacro rewrites a macro another profile overwrote with its own body
- MacroManager.SetMacro recreates a KCM_ macro the player deleted
- MacroManager.SetMacro queues the rewrite of an overwritten macro in combat
- MacroManager.SetMacro stays 'unchanged' when the live body matches, whatever the live icon
- MacroManager.MarkAllStale forces one write of an identical body, then short-circuits again
- MacroManager.MarkAllStale in combat defers the write and keeps the pick the bar draws
- MacroManager.SetMacro edits in place when the pick changes
- MacroManager.SetMacro falls back to the empty body when nothing is picked
- MacroManager.SetMacro resolves the category from the macro name if not told
- MacroManager.SetMacro rejects an empty macro name
- MacroManager.SetMacro refuses to write before the DB is ready
- MacroManager.SetMacro errors out when the account macro quota is full
- MacroManager.SetMacro surfaces a rejected edit as an error
- MacroManager.SetMacro defers instead of writing while in combat
- MacroManager.FlushPending applies a deferred write once combat ends
- MacroManager.FlushPending refuses to run while still in combat
- MacroManager.FlushPending gives up on a macro after three failed writes
- MacroManager.FlushPending re-queues a write if combat resumes mid-flush
- MacroManager: a queued write that already matches the live macro is dropped
- MacroManager: a re-queued write keeps its retry count for the combat window
- MacroManager.FlushPending replays a per-hand weapon-enchant body
- MacroManager: /cm rewritemacros in combat keeps the WPN_ENCH body
- MacroManager.InvalidateState forces the next pass to rewrite every body
- MacroManager.InvalidateState drops queued combat writes
- MacroManager.InvalidateState traces what it cleared, and only with debug on
- MacroManager falls back to the empty body when a body exceeds 255 bytes
- MacroManager warns about an oversized body only once per category
- MacroManager: the debug gate is a predicate — diagnostic arguments are not evaluated with debug off
- MacroManager.SetWeaponEnchantMacro writes the empty stub when neither hand has a pick
- MacroManager: a hunter with a bow and an oil gets a real body, not the stub
- MacroManager.SetWeaponEnchantMacro takes its icon from the main hand
- MacroManager.SetWeaponEnchantMacro guards a missing category or DB
- MacroManager.SetCompositeMacro stores the dynamic icon and no item id
- MacroManager.SetCompositeMacro falls back to the default icon with no picks
- MacroManager.SetCompositeMacro coalesces an unchanged rewrite
- MacroManager.SetCompositeMacro defers in combat and replays as a composite
- MacroManager.SetCompositeMacro guards a non-composite category and a missing DB
- Named state: modules/MacroManager.lua is the only runtime writer of macroState
- MacroManager.PendingSnapshot copies the combat queue, sorted by macro name
- MacroManager.WriteTracking reports oversized categories and given-up macros
- MacroManager: a landed write leaves one [Macro] line naming what it wrote; an unchanged pass none

### test_empty_macro_icon.lua (16)

- empty macro icon: an empty single macro stores the client's empty icon
- empty macro icon: an active single macro stores the #showtooltip sentinel
- empty macro icon: an empty weapon-enchant and composite macro store the empty icon
- empty macro icon: an unwritten macro's bar slot falls back to the empty icon
- empty macro icon: the profile ships the client's empty icon and a macros-page row
- empty macro icon: a chosen icon reaches every empty-state write and no active one
- empty macro icon: changing the setting rewrites an empty macro already written
- empty macro icon: a stored value that is not a FileDataID reads as the default
- empty macro icon: /cm set takes a FileDataID and refuses anything else
- empty macro icon: a chosen icon is the bar's fallback for an unwritten macro
- empty macro icon: the chooser is drawn once, in the page band, whichever tab is open
- empty macro icon: the band's group is O.PageHeader's own Flow group
- empty macro icon: the Macros page draws the band, then the strip in macroOrder
- empty macro icon: the band's chooser is FileDataID only, on the default
- empty macro icon: the browser's pick is written through the schema and Reset puts the default back
- empty macro icon: the icon browser's title bar reads the bare name, Consumable Master

### test_mediasetup.lua (13)

- MediaSetup: KCM.Icon answers the vendored path, extensionless
- MediaSetup: an icon the library does not ship answers nil
- MediaSetup: KCM.MediaFont answers the vendored face, and only a face it ships
- MediaSetup: the seam is told the addon FOLDER name, not the frame prefix
- MediaSetup: the face the console names is one the library actually carries
- MediaSetup: the console resolves its font through the seam, not a local copy
- MediaSetup: this addon no longer ships its own copy of the face
- MediaSetup: every mark this addon draws is one the library ships
- MediaSetup: every declared icon has its file in the vendored copy, and no undeclared set ships
- MediaSetup: every icon name the source draws is declared in CLAUDE.md
- MediaSetup: the vendored payload carries the face and its license
- MediaSetup: it loads before the file that resolves the console font
- MediaSetup: with no library there is no art and no face, and that is not an error

### test_perfsetup.lua (11)

- Perf: the harness IS the library's instance, not a lookalike
- Perf: the panel half attached to the instance
- Perf: every panel step's label resolves to prose, not to its own key
- Perf: the descriptor answers the fields whose defaults are silently wrong
- Perf: the SavedVariables global the harness writes is actually declared
- Perf: /cm perf is a published verb and reaches the harness
- Perf: the capture flag is the library's alone, with no second home
- Perf: the instrumentation records nothing while no capture is running
- Perf: every declared bucket is reached by a real call path
- Perf: every Note call site sits in a file that gates on the capture flag
- Perf: with the library absent the feature is absent, and /cm perf says so

### test_pipeline.lua (36)

- Pipeline.RequestRecompute coalesces a burst into a single run
- Pipeline.RunAutoDiscovery adds a classifiable bag item to its category
- Pipeline.RunAutoDiscovery keeps a user-blocked item out of candidates
- Pipeline.Recompute writes a macro body pointing at the owned pick
- Pipeline.Recompute skips macro writes when the addon is disabled
- Pipeline.RecomputeOne routes a perHand category through SetWeaponEnchantMacro
- Pipeline.RecomputeOne ignores a category that does not exist
- Pipeline.RecomputeOne routes a composite category to the composite writer
- Pipeline.RecomputeOne asks for a pick per hand on a per-hand category
- Pipeline.Recompute writes one macro per registered category
- Pipeline.Recompute isolates a category whose write raises
- Pipeline.Recompute refreshes the panel even while the addon is disabled
- Pipeline.Recompute is a no-op before the category table has loaded
- Pipeline.CalcSummary renders the reason and the rewrite/skip tally
- Pipeline.RunAutoDiscovery leaves a seeded item out of the discovered set
- Pipeline.RunAutoDiscovery reports zero when nothing new is in bags
- a spec change discovers bag items for the new spec before it recomputes
- discovery reports through the bulk summary, not per item, on a bag pass
- discovery prints a per-item line for a standalone item-info retry
- discovery stays silent for a bag item that matches no category
- ResetAllToDefaults wipes category customizations back to the shipped state
- ResetAllToDefaults clears stat-priority overrides and re-enables the addon
- ResetAllToDefaults empties macro state and the resync rebuilds each macro's fingerprint
- ResetAllToDefaults rediscovers what is still in bags
- ResetAllToDefaults reports whether it mutated anything
- ResetAllToDefaults refuses in combat before any write, and repaints on success
- ResetAllToDefaults keeps the addon on when the defaults have no enabled key
- ResetAllToDefaults runs invalidate then discover then recompute, in that order
- ResetAllToDefaults copies the defaults rather than aliasing them
- ResetAllToDefaults leaves the category buckets structurally valid
- ResetAllToDefaults restores the session-only rows a profile reset cannot reach
- ResetAllToDefaults sweeps the session rows before it resets the profile
- a recompute in combat walks no category and writes nothing, but still repaints
- the deferred pass runs once at regen, with the fight's reasons coalesced
- a recompute out of combat is not deferred
- a regen while stood down drops the deferred pass

### test_profiles.lua (22)

- Profiles: the page is the last in the sidebar and its file loads last
- Profiles: the page hosts AceDBOptions' own table and carries no Defaults button
- Profiles: a pooled, hidden SimpleGroup is shown before AceConfigDialog fills it
- Profiles: a profile event redraws the page; a pipeline refresh does not
- Profiles: with AceConfigDialog absent the page is simply not built
- Profiles: the global-reset veto is named once and is the descriptor's skipRestoreAll
- Profiles: the Options descriptor declares the profile reset and the Profiles page
- Profiles: the reset loop asks the same veto before it sweeps a row
- Profiles: a global reset empties the active profile only and publishes PROFILE_CHANGED
- Profiles: a switch re-applies the whole bar -- anchor, order, shown slots and enabled
- Profiles: a copy re-applies the whole bar
- Profiles: a reset re-applies the whole bar
- Profiles: a switch or copy rewrites a macro whose incoming fingerprint matches a body no longer live
- Profiles: each profile act logs its one handler line, a switch included
- Profiles: the open settings pages rebuild on the switch itself, not after the debounce
- AceDB fake: a profile switch strips at-default values from the outgoing profile
- AceDB fake: the shipped default table survives a switch
- AceDB fake: CopyProfile onto the active profile raises AceDB's own message
- AceDB fake: DeleteProfile of the active profile raises AceDB's own message
- AceDB fake: GetProfiles lists every stored profile and answers the count
- /cm reset: resetting a color row stores a copy, not the dbDefaults table
- /cm reset: a profile switch after a color reset leaves the shipped default intact

### test_ranker.lua (30)

- Ranker: spell sentinel scores SPELL_SCORE for any category
- Ranker: nil/unknown guards score 0
- Ranker: FOOD conjured bonus beats higher flat-value non-conjured
- Ranker: FOOD healPct dominates and healValue+healValueAvg are additive
- Ranker: DRINK conjured bonus beats higher flat-value non-conjured
- Ranker: immediate HP pot outranks similar-amount HOT pot
- Ranker: HOT HP pot earns immediate bonus only past the 20% threshold
- Ranker: immediate MP pot outranks similar-amount HOT pot
- Ranker: HS preference table prefers modern stone and sorts it first
- Ranker: _statWeight ranks stats by spec priority
- Ranker: FLASK stat-aware primary buff outweighs equal-amount secondary
- Ranker: WPN_ENCH stat-aware primary buff outweighs equal-amount secondary
- Ranker: VANTUS prefers higher ilvl (current tier) then quality
- Ranker: SortCandidates orders by score desc, ties by id asc
- Ranker: spell sentinel sorts first and empty input is safe
- Ranker: SortCandidates returns no rows unless asked
- Ranker: rows carry base and spell when asked
- Ranker: a shorter sort after a longer one leaves no stale tail
- Ranker: SortCandidates allocates no per-candidate table
- Ranker: AP weights as primary for STR/AGI specs, 0 for INT; SP mirrors
- Ranker: AUG_RUNE ranks by amount, reusable breaks ties, amount dominates
- Ranker: BLOODLUST prefers a higher affect-cap, and an uncapped drum outranks every capped one
- Ranker: BLOODLUST's cap term is weighted above ilvl (a lower-ilvl higher-cap drum wins)
- Ranker: BLOODLUST Explain reports the actual cap and only notes 'no cap' when uncapped
- Ranker: BATTLE_REZ Explain reports ilvl and quality signals with the scorer's score
- Ranker: BATTLE_REZ ranks the lone seeded item by ilvl and quality
- Ranker: PRIMARY token does not change FLASK score (statWeight stays 0)
- Ranker: three seeded items score the same uncached, cache-cold and cache-warm
- Ranker: the per-pass field cache carries quality, ilvl and tt, and no subType
- Ranker: item fields come through KCM.Compat.GetItemInfo, not the bare global

### test_register.lua (1)

- every deviation id the register cites is assigned by a bundle in docs/audits/

### test_refuse_in_combat.lua (5)

- Combat refusal: the Macros page reset's accept is the library's refusal, and writes nothing
- Combat refusal: Reset category… is refused on the press and on the accept
- Combat refusal: Reset all priorities… is refused on the press and on the accept
- Combat refusal: Force resync and Force rewrite macros say not run, never deferred
- Combat refusal: a build without LibKa0s answers RefuseInCombat false

### test_runner_list.lua (4)

- --list groups cases by suite file with counts
- --list emits a Totals table: Total plus Skipped sums the suite counts
- --list prints the inventory and runs no tests
- --list exits 0 without running the suite

### test_sample_names.lua (2)

- sample names: the matcher sees the convention's names and nothing else
- sample names: no Sample*/Mock* name lives outside tests/ (LibKa0s#104)

### test_schema.lua (42)

- schema: Settings.Helpers and Settings.Schema tables exist
- schema: ValidateSchema reports zero errors and at least one row
- schema: 'enabled' row exists and is a bool
- schema: every row is findable by path and has a valid type
- schema: Get('enabled') mirrors db.profile.enabled
- schema: Set round-trips a bool setting through Helpers
- schema: unknown paths resolve to nil/false
- schema: [Set] logs exactly one line at the write seam, gated by debug
- schema: Get reads a nested path out of db.profile, row or not
- schema: Get answers nil through a non-table, for an empty path, or with no DB
- schema: Set can write a nested path, not just a top-level one
- schema: Set refuses a path no row declares, even one under a real table
- schema: every row declares a panel that exists in the tab order
- schema: every row carries a label and a tooltip for the panel to render
- schema: every row's default matches the seeded profile value
- schema: ValidateSchema counts a row with a bad panel, section, and type
- schema: ValidateSchema flags a row with no path
- schema: ValidateSchemaValue enforces each declared type
- schema: ValidateSchemaValue passes a row with no recognized type straight through
- schema: ValidateSchemaValue clamps a number to its declared range
- schema: SetAndRefresh writes the value and runs the row's apply
- schema: SetAndRefresh refuses a value of the wrong type
- schema: SetAndRefresh refuses an explicit nil rather than deleting the key
- schema: SetAndRefresh refuses a path that is not in the schema
- schema: the published Schema:Set is the same seam as SetAndRefresh
- schema: FormatSchemaValue renders nil as 'nil'
- schema: FormatSchemaValue renders a color as a four-component table
- schema: FormatSchemaValue renders booleans and strings readably
- schema: RefreshAllPanels flags an off-screen page dirty instead of rebuilding it
- schema: RefreshAllPanels rebuilds the page that is on screen
- schema: a render failure is reported instead of breaking the refresh loop
- schema: RefreshScalars re-syncs widgets in place without a rebuild
- schema: RefreshScalars flags a hidden page dirty rather than syncing it
- schema: SetManyAndRefresh writes every row, each distinct apply once, one refresh
- schema: SetManyAndRefresh refuses the whole batch when one value is invalid
- schema: SetManyAndRefresh takes one caller reactor and a structural refresh for a page reset
- schema: stat priority, the composite sections, slot order and visibility, and mouseover are rows
- schema: an order row normalizes to its member set and never stores the caller's table
- schema: a flag map keeps its members' booleans, drops strangers and refuses anything else
- schema: statPriority keeps well-formed overrides and repairs their lists
- schema: no runtime file writes a whole-value row's field around the helper
- schema: the layout pass moved no stored path, default, range or enum value

### test_schema_adoption.lua (13)

- adoption: SetAndRefresh stores a number clamped to its row's range
- adoption: an enum refusal prints the allowed values and stores nothing
- adoption: an unknown path is refused and stores nothing
- adoption: a color, an order and a map are each stored as a copy
- adoption: the Macro Bar page's Defaults applies the bar once and logs one line of N rows
- adoption: a composite category reset logs one line and recomputes once
- adoption: /cm resetall logs the profile handler's line and nothing else
- adoption: the debug console row shows and hides the window and lives outside the profile
- adoption: the minimap row inverts onto its global key and survives both resets
- adoption: a raising reaction is reported and the write persists
- adoption: the degraded build still writes through a host verb and the global reset
- adoption: the [Set] line is written before the row's apply runs
- adoption: a normalize refusal reaches /cm set as one INVALID line

### test_schema_tabs.lua (13)

- schema: the page order lists five pages, each once, Profiles last
- schema: the Macros page carries one tab per category, in macroOrder
- schema: the Macros strip is the designed run of tabs, in order
- schema: a Macros tab is labeled with the category's display name
- schema: the Macro Bar page partitions into its designed tabs
- schema: no page's rows leave a group and come back to it
- schema: the tab strips name only groups their rows declare
- schema: the General page opens on Master controls, carrying the canonical rows
- schema: every session-only row declares a default, so a reset can reach it
- schema: every moved Master controls setting is declared exactly once
- schema: every row on every page carries a group
- schema: every color row is followed by its class-color companion
- schema: every mixed tab breaks its blocks up with subsection headings

### test_selector.lua (39)

- Selector: BuildCandidateSet is seed-first; unknown category is empty
- Selector: AddItem adds to the set and is idempotent
- Selector: Block removes from set, is idempotent, and AddItem unblocks
- Selector: MarkDiscovered promotes once; blocked items are never discovered
- Selector: PickBestForCategory returns the one owned item, nil when nothing owned
- Selector: a known spell entry counts as owned and is picked
- Selector: a class-gated spell resolves for its class when IsPlayerSpell says no
- Selector: the class gate does not override a genuinely known spell
- Selector: MoveUp/MoveDown reorder via pins; moving past an edge is a no-op
- Selector: MoveTo MOVES rather than swaps, which only shows up beyond one step
- Selector: MoveTo refuses an index off the ends, or the one it already holds
- Selector: MoveUp and MoveDown are MoveTo, so a drag and an arrow agree
- Selector: spec-aware FLASK category routes GetBucket/AddItem into the bySpec sub-table
- Selector: PickBestForSlot filters by weapon affinity + ownership
- Selector: a ranged weapon takes an any-affinity oil
- Selector: PickBestForSlot excludes an affinity-eligible item that isn't owned
- Selector: PickBestForSlot on a blunt weapon excludes the bladed whetstone
- Selector: PickBestForSlot skips a level-blocked enhancement
- Selector: ListAvailable returns every owned candidate, not just the best
- Selector: ListAvailable preserves effective-priority order
- Selector: ListAvailable skips unknown spells and includes known ones
- Selector: ListAvailable on a per-hand category only offers what fits the weapons
- Selector: ListAvailable on a per-hand category is empty with no weapon equipped
- Selector: ListAvailable on a composite unions its components, deduped
- Selector: ListAvailable on a composite honors disabled components
- Selector: ListAvailable on a composite walks the default orderings
- Selector: ListAvailable on a composite follows the saved orderings and enable set
- Selector: ListAvailable on a composite with no saved bucket takes MacroManager's answer
- Selector: ListAvailable returns an empty list for an unknown category
- Selector.PickBestForCategory skips an item the player is over the cap for
- Selector.ListAvailable omits an item the player is over the cap for
- Selector.PickBestForCategory keeps an item whose tooltip is still pending
- Selector.SpliceOrder moves one entry to an index rather than swapping neighbors
- Selector.SpliceOrder refuses a move it cannot make
- Selector.MoveCompositeRef writes one section, spliced, through the schema helper
- Registry resets: each of the three doors leaves exactly the stored shape it always did
- Selector.ResetBucket clears one bucket's added/blocked/pins and keeps discovered
- Selector.ResetAllBuckets clears every bucket, spec buckets included, and keeps discovered
- Registry: modules/Selector.lua is the only runtime writer of the bucket fields

### test_selector_discovery.lua (14)

- Selector.MarkDiscovered reports 'new' only on the first sighting
- Selector.MarkDiscovered bumps the stored timestamp on a re-sighting
- Selector.MarkDiscovered does not rewind a timestamp for an out-of-order scan
- Selector.MarkDiscovered upgrades a legacy boolean entry to a timestamp
- Selector.MarkDiscovered refuses spell sentinels and unknown categories
- Selector.SweepStaleDiscovered drops an entry past the 30-day TTL
- Selector.SweepStaleDiscovered keeps an entry that is still inside the TTL
- Selector.SweepStaleDiscovered refreshes an item that is still in bags
- Selector.SweepStaleDiscovered treats a legacy boolean entry as ancient
- Selector.SweepStaleDiscovered evicts a discovered non-consumable still in bags
- Selector.SweepStaleDiscovered keeps a discovered item whose class is unresolvable
- Selector.SweepStaleDiscovered never touches user-intentional entries
- Selector.SweepStaleDiscovered reaches inside per-spec buckets
- Selector.SweepStaleDiscovered is a no-op before the DB exists

### test_selector_pins.lua (14)

- Pins: no pins, or an empty array, answer the auto-ranked list
- Pins: a pin missing its item, its position or its candidate is dropped
- Pins: one pin mid-list lands exactly there, the rest in auto order around it
- Pins: pins listed out of position order are placed by position
- Pins: a pin on the last slot is last
- Pins: overshooting pins follow the list, in position then listing order
- Pins: two pins on one slot -- the first wins it, the second goes to the end
- Pins: a position no slot equals holds every later pin back to the end
- Pins: an item pinned at two slots appears at both
- Selector: a pin at position 1 moves its item to the front
- Selector: a pin for an item outside the candidate set is ignored
- Selector: a pin past the end of the list clamps to last place
- Selector: two pins on the same position keep both items in the list
- Selector.GetEffectivePriority returns an empty list for an unknown category

### test_seedprobe.lua (27)

- Probe store: db.global.probe, built at initialize with schema 1, never a profile or a global
- Probe store: the TOC declares the AceDB store and the perf ring, and no third global
- Probe store: a broken store is rebuilt, not raised on
- Probe mouseover: records every field the item dump shows, and acks in chat
- Probe mouseover: any item class is recorded, because the player pointed at it
- Probe mouseover: a second probe refreshes the record and counts, firstSeen kept
- Probe mouseover: nothing under the mouse is one refusal line and no record
- Probe mouseover: a secret value from the tooltip is never stored or concatenated
- Probe mouseover: a cold item is requested and completes when its data arrives
- Probe mouseover: a body that never arrives is re-read a bounded number of times
- Probe mouseover: a loaded tooltip that parses to no effect is complete, not pending
- Probe mouseover: a cold item stays pending until its name and tooltip arrive
- Probe vendor: refused with no merchant open, before and after a visit
- Probe vendor: every consumable with the vendor's NPC, name, zone, price and supply; the rest counted
- Probe vendor: the fill is time-sliced, FILL_BATCH records a frame
- Probe merge: one item seen by mouseover, two vendors and the auction house keeps every source
- Probe AH: closed, the command arms a scan; opening starts it, the walk is time-sliced
- Probe AH: open, the command scans now; a second command while it runs is refused
- Probe AH: within 15 minutes of the last scan the command is refused and never retried
- Probe AH: a scan whose list never arrives is reported once at the timeout
- Probe AH: an empty list is reported, not retried
- Probe AH: closing the auction house mid-walk keeps what was read
- Probe status: a report in the debug console and one pointer line in chat
- Probe purge: empties the store, says how many, stops a running probe, keeps the throttle
- Probe help: /cm probe and /cm probe seed list the five subcommands; an unknown one is named
- Probe: never touches the profile or the macros
- Probe: a disabled addon refuses the verb on the one line, and the stand-down stops an armed scan

### test_skin.lua (10)

- Skin: the owner is registered at file load under the addon's folder
- Skin: the owner tokens draw today's pixels on Ka0s Default and follow their role elsewhere
- Skin: SkinColor keeps a call site's arity and SkinEscape its bytes
- Skin: the degraded facade answers every name the live facade carries
- Skin: the seam publishes the same KCM members on both paths
- Skin: the degraded facade's Ka0s Default values are the live facade's
- Skin: the skin rows write through the seam and move the applied skin
- Skin: the profile's skin is applied at login and on every profile event
- Skin: every library factory that takes an owner is handed this addon's
- Skin: the TOC loads the seam before every frame and lists EllesmereUI as optional

### test_skin_surfaces.lua (23)

- Skin surfaces: the escapes built from tokens keep Ka0s Default's bytes
- Skin surfaces: the degraded facade answers every token the surfaces read
- Skin surfaces: the icon button's hover wash is cm.iconHover, read at hover time
- Skin surfaces: the item row's name and hand tag take the skin's text
- Skin surfaces: the score button's disabled art is the skin's disabled gray
- Skin marks: a settings mark is the Ka0s icon in its token, and stock under the Scope
- Skin marks: without the library the client's art draws
- Skin marks: the legend's markup follows the Scope
- Skin marks: the remove button's atlas takes the Ka0s mark and comes back under the Scope
- Skin marks: the score button's info mark keeps the skin's tint through enable
- Skin marks: the remove button's mark keeps the skin's tint through enable
- Skin marks: an item row's tick, cross and star are Ka0s marks
- Skin marks: the drag icon's hover flash takes list.hoverArt with the Scope cleared
- Skin marks: a pooled widget's marks and strings leave the skin's record at release
- Skin marks: each page's glyph is the Ka0s mark of its state, both ways
- Skin marks: a reorder row's carried mark matches the row, both ways
- Skin marks: without the library the carried mark is the row's art, with no tint
- Skin marks: a Macros row's buttons and the legend take their marks from the page
- Skin surfaces: the panel helpers answer the stock look while the panel is ignored
- Skin surfaces: the item row stays stock while the panel is ignored
- Skin surfaces: the item row takes the skin back live when the panel is skinned again
- Skin surfaces: the icon and score buttons stay stock while the panel is ignored
- Skin surfaces: the settings surfaces read the skin only through the panel helpers

### test_icon_rule.lua (6)

- Icon rule: a settings page's item and macro icons are cropped by the library's 0.08, skinned or not
- Icon rule: with the panel skinned the icon wears the window outline, on a frame of its own
- Icon rule: with the panel ignored the edge is hidden and the crop stays
- Icon rule: a pooled widget's edge leaves the skin's record at release
- Icon rule: the Stat Priority spec label's icon markup is cropped to 8..92 of 100
- Icon rule: the addon draws game icon crops through the library's calls, never a number of its own

### test_skin_hud.lua (20)

- Skin HUD: the buttons' border follows the skin's icon family while its companion is on
- Skin HUD: a border style of None hides the button edge
- Skin HUD: the flyout panel's edge follows the skin's bar border style
- Skin HUD: the label and count faces are the skin's HUD font
- Skin HUD: Ignore fonts puts the count and label back on their own faces, live
- Skin HUD: another skin's icon border reaches the buttons
- Skin HUD: the flyout arrow takes icon.arrow
- Skin HUD: the unlocked wash is menu.hover and a skin switch repaints the bar
- Skin HUD: the three companions are composed rows, on by default, governing their pickers
- Skin HUD: the v4 step puts the HUD style back on the skin and keeps the picks
- Skin HUD: the reset runs once, and a later pick is kept
- Skin HUD: the reset writes no sentinel into a raw profile
- Skin HUD: the reset runs without the library too
- Skin HUD: without the library the bar draws the player's stored style
- Skin fonts: the label's flags lead with From skin, the default, beside the whole font set
- Skin fonts: From skin flags follow the Font outline, and a picked flag wins
- Skin fonts: the v5 step moves the old default flag to From skin once, and keeps a pick
- Skin fonts: the v5 step runs per profile, on a profile switched to later
- Skin fonts: HUD text in the skin's face draws at S.HudFontSize, the stored size untouched
- Skin fonts: without the library the label draws its stored size and an outline

### test_skin_flip.lua (28)

- Skin flip: every color and shadow companion is a bool row defaulting on, in both places
- Skin flip: the pick's default moved, and the bar family holds the thickness
- Skin flip: the bar ships no border of its own, and the composed rows follow the deferral
- Skin flip: the record is in the AceDB defaults, with no schema row a Defaults could walk
- Skin flip: Ka0s Default keeps this addon's pixels
- Skin flip: a skin switch changes what each flipped surface draws
- Skin flip: the button edge is the skin's icon.border under Ka0s Default and Obsidian (SF1-CM)
- Skin flip: under another skin each surface draws the token its owner token follows
- Skin flip: the bar's fill and edge draw the skin's tokens, and a skin switch repaints them
- Skin flip: a companion off draws the stored color, under any skin
- Skin flip: a class color comes first, whatever the companion says
- Skin flip: the bar's thickness is the skin's while the border's companion is on
- Skin flip: a skin's None defers to Show border and the stored style, a real style wins
- Skin flip: the label's shadow lands on a font object, the skin's while the companion is on
- Skin flip: the stack count wears a font object: its own shadow, or the skin's
- Skin flip: without the library the stored colors draw and the label keeps its face
- Skin flip: without the library the stored bar border draws, and Show border holds
- Skin flip: the step moves every listed key, byte-identical picks and colors
- Skin flip: the step lists no size, class toggle, Scope key or bare color
- Skin flip: a second run writes nothing, and a companion turned off afterwards stays off
- Skin flip: a missing sub-table is skipped and the record's table created
- Skin flip: the step is the same write with the library absent
- Skin flip: past the stamp the runner still moves an active profile with no record
- Skin flip: the page Defaults leaves the record alone, so a later run keeps a turned-off companion
- Skin flip: a profile reset re-runs the step against defaults, moving nothing a player sees
- Skin flip: a profile switched to later moves on arrival
- Skin flip: the player's own None draws no edge once the companion is off
- flip: the bar border swatch keeps its stored default, so a picked color's untouched channel stays

### test_skin_outline.lua (10)

- Skin outline: a fresh profile stores HUD text only, the library's default
- Skin outline: the schema row offers the library's three modes, on the Skin tab
- Skin outline: the write seam stores media.outline, and leaves it alone when it is nil
- Skin outline: another addon's copy reaches the store through WriteChoice
- Skin outline: the row's write applies the mode live
- Skin outline: /cm set refuses a mode the library does not know
- Skin outline: the whole-choice apply (the load's) applies the stored mode
- Skin outline: a stored All text stays under the new default
- Skin outline: a profile switch applies the incoming profile's mode, and back
- Skin outline: without the skin engine the apply is a quiet no-op

### test_skin_picker.lua (21)

- Skin picker: skin.pickerSeen defaults to false, a skip-render row no page reset reaches
- Skin picker: the spec names this owner, its seams, the General page's Skin tab and the unlock eye
- Skin picker: an unseen profile shows it; a seen one does not
- Skin picker: it is offered once per session, two seconds after the first entering-world
- Skin picker: in combat a start waits for PLAYER_REGEN_ENABLED, once
- Skin picker: the notice's combat retry repeats until combat ends
- Skin picker: the notice's combat retry is the library's O.SkinNoticeArm, built once
- Skin picker: a retry the stand-down canceled arms again after stand-up
- Skin picker: a stood-down addon shows nothing and drops a held start
- Skin picker: a profile event takes it down first and shows it for a profile that has not seen it
- Skin picker: the player's close marks it seen; this addon's own take-down does not
- Skin picker: a close with no choice leaves the client's default skin, stored and applied
- Skin picker: the stand-down takes a shown picker down, unseen
- Skin picker preview: a locked bar unlocks when the picker shows, through the lock seam
- Skin picker preview: the eye toggles the lock and the close control puts it back
- Skin picker preview: Apply, Escape, the gear and the take-down each restore the lock
- Skin picker preview: an unlocked bar is left alone, and the eye's lock is undone on close
- Skin picker preview: over a bar visibility hides, the unlock puts the bar on screen
- Skin picker preview: a profile switch while the picker is up leaves the new profile's lock alone
- Skin picker preview: a profile switch in combat stays refused when combat ends
- Skin picker: degraded, every member answers and nothing shows

### test_skin_verb.lua (6)

- Skin verb: the row sits right after config, with the library's help words
- Skin verb: /cm skin shows the picker on a profile that has closed it
- Skin verb: KCM.RunSkinVerb hands O.SkinVerb this addon's first-run spec
- Skin verb: in combat every call prints the library's gray line and shows nothing
- Skin verb: refused while the addon is disabled, and no picker shows
- Skin verb: without LibKa0s the verb prints the library-absent line

### test_skin_settings.lua (11)

- Skin settings: a medium description takes its font through the widget, which the skin hooks
- Skin settings: a small description sets no font of its own
- Skin settings: every AceGUI widget a settings file acquires goes through KCM.SkinAcquire
- Skin settings: under a non-default skin an acquired widget is painted, past the proxy
- Skin settings: under Ka0s Default the acquired widgets paint like every skin's
- Skin settings: with Ignore settings panel on, the default, nothing is painted
- Skin settings: a rendered page's own widgets are painted for this owner
- Skin settings: the Profiles page paints the tree AceConfigDialog drew, and redraws on a skin change
- Skin settings: the debug console and the perf panel are handed the folder as their owner
- Skin settings: the live debug console is painted for this owner
- Skin settings: degraded, SkinAcquire paints nothing and a host release still runs

### test_settingsui.lua (34)

- Settings UI: the scrollbar patch IS the library's, not a lookalike
- Settings UI: an LSM30_Border another addon registered changes no media row
- Settings UI: the published instance carries all three of the major's files
- Settings UI: LibKa0s-Options tripwire — Options reads no descriptor L
- Settings UI: the canvas frame carries OnCommit, OnDefault and OnRefresh
- Settings UI: OnDefault reaches a defaultsOnClick parked after the panel is built
- Settings UI: a page with no defaults action still has a callable, inert OnDefault
- Settings UI: the scroll container comes from the library
- Settings UI: the render helpers are the instance's, not host copies
- Settings UI: a panel comes from the library's registry, breadcrumb and all
- Settings UI: the About logo path follows the folder name
- Settings UI: the About page is drawn by the library's BuildLandingPage, logo and commands
- Settings UI: the Options descriptor passes addonName, and it is the first vararg
- Settings UI: the info art the descriptor's addonName reaches is declared and shipped
- Settings UI: the library's user-visible strings resolve to prose, not to their own keys
- Settings UI: ResetScroll reassigns the refresher list rather than wiping it
- Settings UI: with the library absent no panel is registered, and it says why once
- Settings UI: with the library absent Helpers still reaches both refresh tiers
- Settings UI: with the library absent a schema WRITE completes and reports success
- Settings UI: the degraded stub completes every page-file load, composed rows aside
- Settings UI: Helpers reads the library's members off the instance, not off a copy
- Settings: the General page's strip is Master controls, Window, Maintenance, then the Skin tab
- Settings: the Skin tab is the library's Appearance rows, and no schema row
- Settings: the Master controls tab draws the page's canonical rows and their tail
- Settings: the Maintenance tab draws its three verbs and no schema row
- Settings: the Macro Bar page keeps its seven tabs in order
- Settings: every Macro Bar tab draws exactly its group's schema rows
- Settings: the Macro Bar rows sit where the layout pass put them
- Settings: Reset slot order is drawn under the Buttons list, not on General
- Settings: a targeted category tab offers the mouseover toggle, bound to bucket.mouseover
- Settings UI: a first-open refresh burst arms one timer, not one per call
- Settings UI: the rebuild waits out the quiet window before it lands
- Settings UI: a storm that never goes quiet still rebuilds at the max wait
- Settings UI: a timer that fires early rebuilds instead of re-arming forever

### test_settingsui_category.lua (17)

- Settings: the category reset popup restores a composite's AIO fields from defaults
- Settings: the category reset popup clears added/blocked/pins but keeps discovered
- Settings: the category reset popup is inert with no payload and on an unknown category
- Settings: add-by-ID is the library's id line — an edit box, an Add button, a status line
- Settings: add-by-ID takes an ID or a shift-clicked link, of the kind the Type dropdown names
- Settings: add-by-ID takes a name, through the client's own lookup
- Settings: add-by-ID adds nothing it cannot resolve, says why on its line and keeps the text
- Settings: add-by-ID stores through Selector.AddItem in the shape it always had
- Settings: add-by-ID rebuilds the page only after the id line has finished with its widgets
- Settings: a priority row's Remove button still calls Selector.Block
- Settings: add-by-ID refuses a spec-aware category with no resolvable spec, on its line
- Settings: the Stat Priority Defaults button drops only the viewed spec's override
- Settings: a composite's Enabled checkbox stores a real boolean for its sub-category
- Settings: every Stat Priority, composite and mouseover control writes through the schema helper
- Settings: the Macros page's Defaults resets every tab, not the one on screen
- Settings: the Macros page reset is refused in combat
- Settings: every page's Defaults button says what it resets

### test_macros_list.lua (13)

- Macros list: the pipeline's refresh re-syncs an unchanged list in place
- Macros list: a changed list is still redrawn by the pipeline's refresh
- Macros list: a refresh that is not the pipeline's stays structural
- Macros list: a Remove rebuilds the tab once, and the pipeline's paint after it is in place
- Macros list: every row's Remove shares one handler and removes its own row
- Macros list: a long list draws its first screenful at once and the rest a step a frame
- Macros list: a tab switch cancels a build still in flight
- Macros list: the pipeline's refresh during a build re-dresses the rows built, and the build goes on
- Macros list: the first open and a tab switch are each timed
- Macros list: a build the stand-down cut short is drawn whole by the next pipeline refresh
- Macros list: a name that resolves after the draw reaches the row's drag ghost
- Macros list: the pipeline's in-place refresh re-resolves the macro drag icon
- Macros list: without the library's pooled list the rows draw plain, with no handle

### test_settingsui_optionsui.lua (25)

- Settings: every page draws a tab strip, and General opens on Master controls
- Settings: the Stat Priority page draws its strip with no spec resolvable
- Settings: the Macros page reaches its strip with no categories to tab
- Settings: an AIO tab explains its own in-bags / not-in-bags glyphs
- Settings: a composite tab builds one reorder list per combat section
- Settings: re-rendering a composite tab parks EVERY list and builds none
- Settings: every reorder list takes the library's handle gutter
- Settings: the Retail Poison tab is two pooled lists, this addon's, on the library's gutter
- Settings: the Stat Priority secondaries are one bounded reorder list
- Settings: a secondary stat row is boxed full-width and spaced from the next
- Settings: every draggable row on the Macros page is boxed full-width and spaced
- Settings: clicking a secondary stat's glyph toggles whether it is ranked
- Settings: the secondary split is stored order first, then the rest
- Settings: the Master controls tab closes with the two reset buttons
- Settings: the Reset all settings tooltip names Profiles → Reset Profile
- Settings: the panel's Reset all settings raises the same popup as /cm resetall
- Settings: the three maintenance verbs draw on their own tab
- Settings: registering the category in combat is refused and parked
- Settings: leaving combat replays the parked registration, and only then
- Settings: a registration parked while the addon is stood down still registers on regen
- Settings: a registration parked by a stand-down in combat still registers on regen
- Settings: Options.Open hands a page key to the library's opener
- Settings: /cm config in combat answers false and prints the library's refusal once
- Settings: the font preload and the skin picker's warm wait for the idle queue
- Settings: a composed row's tooltip says its default once

### test_settings_gaps.lua (2)

- Settings gaps: the Buttons tab's note and the stat lists' notes sit one row gap above their lists
- Settings gaps: each Macros tab's glyph key sits one row gap above the list it keys

### test_settings_layout.lua (13)

- Layout: Master controls takes the preview Lock frame tooltip and the two Macro Bar notes
- Layout: Reset all priorities… ends in an ellipsis because it raises a popup
- Layout: a single Macros tab reads Macro, Add an item or spell, Priority list
- Layout: a spec-aware tab says where its spec is changed
- Layout: the Macros empty states say where to fix them
- Layout: a composite tab reads Macro, In combat, Out of combat, with In macro ticks
- Layout: the Stat Priority banner lists the spec-aware tabs in strip order
- Layout: the composed Flyout and Text rows end with their Needs tail, once
- Layout: each reworded row says its default, then what it needs, then what multiplies it
- Layout: a row that does nothing is gray, and live again with its switch
- Layout: the page Defaults tooltips open with the shared words
- Layout: the Macros rows say their default, for this client
- Layout: the Macros and Stat Priority buttons speak the player's words

### test_slash.lua (96)

- /cm set toggles a bool setting through the schema
- /cm disable prints exactly one line, the enabled echo
- /cm enable prints exactly one line, the enabled echo
- /cm priority add then remove edits the FOOD candidate set
- /cm priority add accepts a spell sentinel (s:ID)
- /cm stat primary sets the current spec's primary stat
- /cm stat primary resolves a CLASS:SPEC token
- /cm version prints the canonical v<version> line, not 'version <v>'
- /cm list colors the header, page group, and key=value rows (no trailing colon)
- /cm get echoes the same colored key=value form as list
- /cm with an unknown command reports it and prints help
- /cm dump pick renders a category's effective priority and marks owned picks
- /cm rewrite is a back-compat alias for rewritemacros
- /cm with no argument opens the settings panel through config
- /cm with only whitespace opens the settings panel too
- /cm help prints the help table
- /cm lower-cases only the verb, leaving arguments alone
- /cm tolerates surrounding whitespace
- /cm help and the About panel read the same command table
- /cm resetall asks for confirmation instead of wiping immediately
- /cm resetall's confirmation still performs the full wipe when accepted
- /cm resetall confirmed in combat refuses and writes nothing
- /cm resetall help names a whole-profile reset
- /cm reset <path> restores exactly that row and leaves its neighbors alone
- /cm config reports when the settings panel cannot be opened
- /cm priority with no category prints the sub-verbs and known categories
- /cm priority with an unknown category reports it and prints help
- /cm priority <cat> with no sub-verb defaults to the list
- /cm priority list marks ownership and the current pick
- /cm priority list renders item and spell rows in the same columns
- /cm priority on a spec-aware category with no spec explains the refusal
- /cm priority rejects an unparseable id with a usage line
- /cm priority add/remove refuse non-positive, non-decimal ids with the usage line
- /cm priority add still takes a positive item ID and s:/S: spell IDs
- /cm priority reset clears the user's edits but keeps discoveries
- /cm priority up reorders the list by pinning
- /cm priority up on the top entry reports the edge instead of reordering
- /cm priority on a composite category points at the aio editor
- /cm priority with an unknown sub-verb reports it
- /cm stat with no sub-verb prints the stat help
- /cm stat list prints the resolved priority for the current spec
- /cm stat primary rejects a stat that is not a primary
- /cm stat secondary stores an ordered, deduplicated list
- /cm stat secondary rejects the whole list if any stat is unknown
- /cm stat secondary preserves the existing primary
- /cm stat reset drops the override and falls back to the seed
- /cm stat reset on a spec with no override says there is nothing to do
- /cm stat with an unknown sub-verb reports it
- /cm aio with no key prints the sub-verbs and the composite keys
- /cm aio on a single-pick category is rejected
- /cm aio list shows both sections with their on/off state
- /cm aio toggle flips a sub-category and back
- /cm aio toggle honors an explicit on/off argument
- /cm aio toggle on a ref with no stored flag flips it OFF, not on
- /cm aio toggle writes a real boolean, never a string or nil
- /cm aio toggle with an unrecognized word falls through to a flip
- /cm aio toggle rejects a ref that is not part of the composite
- /cm aio down reorders within a section
- /cm aio up at the top of a section reports the edge
- /cm aio reset restores both the enabled flags and the section order
- /cm aio with an unknown sub-verb reports it
- /cm dump with no target lists every dump target
- /cm dump with an unknown target reports it and lists the valid ones
- /cm dump <itemID> is a shortcut for the item target
- /cm dump bags lists each owned itemID and its count
- /cm dump pick on a composite renders the assembled macro body
- /cm dump statpriority prints the current spec's resolved stats
- /cm dump item without an itemID prints its usage line
- /cm dump item reports header, instant info, classification and usability in that order
- /cm dump item on an unclassifiable item says (none) in red
- /cm dump item on a pending tooltip says pending and asks no usability question
- /cm dump item renders every raw tooltip line, splitting left from right
- /cm dump pick without a category prints usage and the known keys
- /cm dump pick on an unknown category names the bad key
- /cm dump pick on a composite renders both sections with on/off tags
- /cm dump pick on a spec-aware category prints the spec context first
- /cm resync rediscovers, recomputes, and reports the count
- /cm resync warns that macro writes are deferred while in combat
- /cm rewritemacros in combat says the rewrite waits and never that it is done
- /cm resync drops cached tooltip parses first
- /cm gc sweeps an entry past the TTL and reports the count
- /cm gc keeps an item that is in the bags and bumps it
- /cm gc runs discovery before the sweep and recomputes after
- /cm gc warns that macro writes are deferred while in combat
- /cm sweep is gc by another name
- /cm rewritemacros clears the fingerprint cache before recomputing
- /cm debug on and off drive the logging flag through the DebugLog seam
- /cm debug with no argument toggles the window and leaves the flag alone
- /cm set reports an unknown setting path
- /cm get reports an unknown setting path
- /cm set rejects a non-boolean value for a bool setting
- /cm set on a numeric dropdown accepts a listed value as a number
- /cm set on a numeric dropdown rejects a value outside the list
- /cm set on a plain number row still clamps to min/max
- /cm set on a string dropdown still matches by text
- /cm list covers every row in the settings schema

### test_slash_degraded.lua (15)

- Slash: the library-absent line is WS-02's sentence, through the locale
- Slash: with LibKa0s absent, /cm enable prints the library-absent line and writes nothing
- Slash: with LibKa0s absent, /cm disable prints the library-absent line and writes nothing
- Slash: with LibKa0s absent, /cm lock prints the library-absent line and writes nothing
- Slash: with LibKa0s absent, /cm unlock prints the library-absent line and writes nothing
- Slash: with LibKa0s absent, /cm bar lock prints the library-absent line and writes nothing
- Slash: with LibKa0s absent, /cm bar unlock prints the library-absent line and writes nothing
- Slash: with LibKa0s absent, /cm bar on lands on the hand-declared row and says so once
- Slash: with LibKa0s absent, /cm bar off lands on the hand-declared row and says so once
- Slash: with LibKa0s absent, /cm bar lands on the hand-declared row and says so once
- Slash: with LibKa0s absent, /cm profile prints the library-absent line and switches nothing
- Slash: /cm bar on over a refused write never says ON
- Slash: the live disabled refusal is built from the library's DISABLED_LINE_FORMAT
- Slash: with LibKa0s absent, every sub-help still answers
- Slash: with LibKa0s absent, a sub-verb still dispatches

### test_slash_profile.lua (9)

- /cm profile: the row sits after set, closing the settings verbs
- /cm profile: help and the About page both list it through the library's formatter
- /cm profile: bare lists every profile, current marked, then the hint
- /cm profile <name>: switches to an existing profile and the handler runs
- /cm profile <name>: an unknown name is refused and no profile is created
- /cm profile "name": quotes are stripped, case and inner spaces kept
- /cm profile <name>: refused in combat, and the list still answers
- /cm profile <name>: the current profile answers that it already is
- /cm profile: the published CliProfile and ProfileSwitch reach the library

### test_slash_report.lua (13)

- Report: every report verb writes to the console with logging off and says one chat line
- Report: a hidden console is revealed, a shown one stays shown
- Report: the bags dump renders through the serializer, not DevTools_Dump
- Report: a usage or refusal line goes to chat and writes no report
- Report: a spec-aware list with no spec refuses in chat and writes no report
- Report: help, /cm list and the bare /cm dump listing stay in chat
- Report: without the library a report prints to chat as before, with no pointer
- Report: the serializer sorts keys, indents nested tables and stays bounded
- Report: DL.Report is the library's D:Report, called with the tag, title and body
- Report: a body that raises keeps what it wrote, adds one failed line and still points
- Report: SlashDump.Serialize renders through the library's D:Serialize
- Report: without the library the serializer answers one line, as the library's stub does
- Report: a long report writes its head in the verb's frame and the rest a step a frame

### test_slash_store.lua (26)

- /cm stat primary, secondary and reset leave exactly the stored map they always did
- /cm aio toggle, down and reset leave exactly the stored sections they always did
- /cm get and list render the list-shaped rows as text, never a table address
- /cm set and reset reach the slot order, a flag map and mouseover
- /cm set on an order keeps every unnamed key in its current stored order
- /cm set on a flag map merges the pairs given over the stored map
- every /cm stat and /cm aio write goes through the schema helper
- /cm unlock and /cm lock write the macro bar's stored lock flag
- /cm bar lock and /cm bar unlock land on the same stored flag
- /cm unlock on a switched-off bar says the bar is off
- /cm bar unlock on a switched-off bar says the same line
- /cm unlock on a shown bar keeps the drag wording
- bare /cm bar toggles the stored flag during a perf hold
- /cm lock and /cm unlock write through the schema helper, not the table
- /cm lock and /cm unlock are in the published command table
- Slash: enable / disable write the Enable row's own path
- Slash: enable / disable hold no state of their own
- Slash: the dispatcher still answers while the addon is disabled
- Slash: enable echoes the stored value in the canonical set shape
- Slash: a disabled addon refuses a feature verb and does not act on it
- Slash: a disabled addon refuses the macro-bar verb without touching the bar
- Slash: a disabled addon refuses resync rather than reporting a pass that wrote nothing
- Slash: a disabled addon refuses gc and leaves the discovered set alone
- Slash: every verb outside the live set refuses while disabled, and every live one answers
- Slash: enable itself still works while disabled, or the pair is one-way
- Slash: with LibKa0s absent there is no refusal to print, and the verb acts

### test_slashsetup.lua (26)

- Slash: the dispatcher IS the library's instance, not a host lookalike
- Slash: /cm routes through the instance rather than a parallel path
- Slash: the library reads the addon's live COMMANDS table, not a copy
- Slash: help rows are rendered by the library's own formatter
- Slash: the About panel's rows go through the SAME formatter, un-indented
- Slash: the addon's own shipped wording survives the library's strings
- Slash: every rendered string resolves to prose, not to its own key
- Slash: a bare /cm get answers with its usage line rather than raising
- Slash: a bare /cm reset points at /cm resetall rather than wiping
- Slash: the schema CLI reads the addon's shapes through the library
- Slash: a bad boolean is refused in this addon's ERR_BOOL wording
- Slash: a value outside an enum is refused in this addon's ERR_ALLOWED wording
- Slash: a bad color is refused through this addon's ERR_COLOR
- Slash: /cm set keeps a multi-word font name whole
- Slash: with the library absent every host-owned verb still dispatches
- Slash: with the library absent only the five library-backed verbs degrade
- Slash: with the library absent /cm diagnostics says the one line and floods nothing
- Slash: /cm help degrades without latching, and an unknown verb still reports
- Slash: with the library absent a bare /cm still runs config, every time
- Slash: the degraded path keeps the library's parse — verb only is lowercased
- Slash: the panel's degraded advice agrees with what /cm actually answers
- Slash: `/cm get` and the settings panel decode one stored color the same way
- Slash: every sub-help row has the one row shape (priority/stat/aio/bar)
- Slash: sub-verbs fold case and tolerate extra spaces, arguments keep theirs
- Slash: an unknown sub-verb still names itself in lowercase
- Slash: the sub-command vocabulary IS the library's, published at the seam

### test_statpriority.lua (40)

- Forever: the stat model is one ranked list over Forever's stats
- Retail: the stat model is the primary and the four secondaries, unchanged
- Degraded: without the library the stat model is Retail's
- Forever: every class ships a ranked order of real, distinct stats
- Forever: each class's order leads with its role's stat
- Forever: a ranked override wins and is cleaned on read
- Forever: a Retail-shaped override reads as none, takes the seed, and writes nothing
- Retail: a ranked entry is no override there, and the Retail resolver is unchanged
- Forever: the statPriority row keeps ranked entries and drops the Retail shape on a write
- Retail: the statPriority row still drops an entry with no primary
- Retail: stat weights and stat-category scores are exactly what they were
- Forever: a ranked stat weighs RANK_BASE^(N - k), and an unranked one nothing
- Forever: one place up outweighs any amount; within a stat the bigger amount wins
- Forever: Stat Food, Flask and Combat Potion rank a ranked stat above item level
- Forever: a penalty subtracts, and the explanation still adds up
- Forever: a spell still outranks every item under a long ranked list
- Forever: item level and quality still break a tie a long ranked list rounds away
- Forever: Weapon Enhancement still ranks by the stone's or oil's value
- Retail: a score tie still goes to the lower id, whatever the item level
- Forever: Stat Food ranks by the shipped order once a spec resolves
- TooltipCache (Forever): vanilla wording reads every Forever stat
- TooltipCache (Forever): a protection potion's school and a fishing buff are no stat
- TooltipCache (Forever): holy, nature and arcane spell damage are no SP; fire, frost, shadow keep their tag
- TooltipCache (Retail): Forever's wording reads exactly as it did before #48
- Forever: the page draws one row per Forever stat, the shipped order first
- Forever: the page draws no primary-stat dropdown
- Retail: the page still draws its primary-stat dropdown
- Forever: unticking and re-ticking a stat writes the ranked list
- Forever: the split runs over Forever's stats
- Forever: /cm stat order writes the ranked list; primary and secondary are absent
- Retail: /cm stat has no order verb
- Follow checkbox: the Stat Priority banner carries one Follow my current spec act
- Follow checkbox: ticking it jumps the page to the current spec and follows a respec
- Follow checkbox: unticking pins the CURRENT spec through a respec
- Picker: choosing another spec unticks Follow; choosing the current spec leaves Follow as it was
- Follow checkbox: ticking with no current spec keeps the viewed spec
- Follow checkbox: the Stat Priority banner draws the Follow act on Forever
- Retail: dragging a secondary stat writes the spliced order
- Retail: a repaint binds the same pooled rows and makes no frame
- Retail: the pooled list's holder keeps the one-stride-per-stat footprint

### test_spechelper.lua (16)

- SpecHelper.MakeKey joins classID_specID, nil on missing parts
- SpecHelper.GetCurrent reads the live spec and re-reads on respec
- SpecHelper.GetCurrent returns classID-only when no spec is chosen
- SpecHelper.GetStatPriority honors a user override
- SpecHelper.GetStatPriority falls back to class primary, never nil
- SpecHelper.GetStatPriority returns a well-formed seed default for a real spec
- SpecHelper.AllSpecs enumerates specs including the current one
- SpecHelper.MakeKey is stable regardless of numeric or string inputs
- SpecHelper.GetCurrent returns nothing when the client has no class yet
- SpecHelper.GetCurrent stops at the classID when the spec id is unresolvable
- SpecHelper.GetStatPriority ignores a user row that names no primary
- SpecHelper.GetStatPriority defaults a user override's secondary list to empty
- SpecHelper.GetStatPriority falls back on class primary for an unseeded spec
- SpecHelper.GetStatPriority never returns nil, even for a malformed key
- SpecHelper.AllSpecs yields fully-formed rows keyed the same way as GetCurrent
- SpecHelper.AllSpecs skips classes the client reports no specs for

### test_spectrees.lua (21)

- Trees: the tree with the most points leads; a tie and zero points answer t0
- Trees: a Druid with most points in Feral Combat keys 11_t2 and ranks as Feral
- Trees: the pseudo spec id is in no key, whatever the client answers
- Trees: zero points and a tie rank by the class-wide t0 order
- Trees: a reading is kept until a talent event, and never cached from combat
- Trees: an empty Groups() answer (talents not in yet) is t0 and is not kept
- Retail: GetCurrent still keys by the client's spec id
- Trees: AllSpecs lists every Forever class's trees, the Druid included
- Compat.ClassIDs: Forever's GetAllClassIDs, else 1..GetNumClasses
- Trees: /cm stat takes a tree key and CLASS:TREE
- Migration v8: a pseudo-spec override is copied into every tree of its class
- Migration v8: Retail moves nothing
- Migration v8: RunMigrations runs it once on a v7 profile
- Trees: a talent event re-resolves, and only a moved tree runs the spec-change path
- Trees: a talent event in combat reads nothing, keeps the last tree, and replays at regen
- Trees: Forever registers its three talent events on the tree handler
- Trees: a tree move retracks a following banner to the new tree key, and an unticked banner keeps its tree
- Trees: Stat Food ranks by the tree, Feral Combat and Restoration order the same foods differently
- Trees: a spec-aware Macros tab viewing a Forever tree ranks by that tree
- Trees: in combat with nothing kept, secret talent points never reach a comparison and nothing is kept
- Trees: two talent events in one fight replay once at regen, and the tree read is the latest

### test_surface_parity.lua (8)

- Parity: the LibKa0s-Core stub carries the whole live seam
- Parity: the LibKa0s-DebugLog stub carries the whole live seam
- Parity: the LibKa0s-Slash stub carries the whole live seam
- Parity: the LibKa0s-Options stub carries the whole live seam
- Parity: KCM.Compat degraded carries every LibKa0s-Compat member it wires
- Parity: the LibKa0s-Bus stub carries the major's whole surface
- Parity: the LibKa0s-Schema stub instance carries the whole live instance
- Parity: KCM.SchemaStub carries the LibKa0s-Schema-1.0 library surface

### test_tooltipcache.lua (26)

- TooltipCache: parses combined flat 'health and mana' into both values
- TooltipCache: parses health-only food with no manaValue
- TooltipCache: parses mana-only drink with no healValue
- TooltipCache: flags weapon enhancements via the 'your <weapon>' effect
- TooltipCache: parses combined percentage 'health and mana' form
- TooltipCache: parses Attack Power and Spell Power as AP/SP stats
- TooltipCache: weaponAffinity from bladed/blunt/plain phrasing
- TooltipCache: parses 'Primary Stat' as a PRIMARY stat buff
- TooltipCache: sets isAugmentRune from the category marker line
- TooltipCache: isAugmentRune fires on an inline 'Augment Rune' marker
- TooltipCache: partial consumable tooltip stays pending until body loads
- TooltipCache: an effectless consumable body is fetched a bounded number of times, then final
- TooltipCache: a name-only consumable stays pending past the bound and resolves once its body lands
- TooltipCache: effectless NON-consumable is cached, not pending
- TooltipCache: parses a 'cannot be used by players higher than level' cap
- TooltipCache: parses a drums 'above level' affect cap
- TooltipCache: a floor phrasing without a negation does NOT produce a maxLevel
- TooltipCache: an item whose only recognized line is a max-level cap resolves final, not pending (Emergency Soul Link)
- TooltipCache: an uncapped item reports no maxLevel
- TooltipCache.IsUsableByPlayer rejects an over-cap item and accepts at the cap
- TooltipCache: hour wins over a shorter unit on the same line
- TooltipCache: the longest duration seen across lines wins
- TooltipCache: 'over N sec' feeds the over-fields, never buffDurationSec
- TooltipCache: 'over' applies to the seconds form only
- TooltipCache: a cooldown note is stripped and a bare cooldown line skipped
- TooltipCache.Snapshot counts entries and lists pending ids without fetching

### test_vendor_sync.lua (3)

- libs/LibKa0s is the LibKa0s release CLAUDE.md says this addon bundles
- tests/_kit is the test kit that shipped with that release
- the automated-test runner is recorded executable (100755)

### test_weaponslots.lua (9)

- WeaponSlots: maps equipped weapon subtype to bladed/blunt/nil
- WeaponSlots: keys on weapon subClassID, not the localized subType
- WeaponSlots: every bladed weapon subclass reports bladed affinity
- WeaponSlots: every blunt weapon subclass reports blunt affinity
- WeaponSlots: ranged and wand subclasses take no stone, but are still weapons
- WeaponSlots: main hand and off hand are read independently
- WeaponSlots: an off-hand holdable (armor) is not enhanceable
- WeaponSlots: an unknown item in the slot yields no affinity
- WeaponSlots: a slot the client cannot report is safe to query

### test_widgets.lua (8)

- Widgets: every custom widget registers itself with AceGUI
- Widgets: each registration supplies a constructor function
- Widgets: each registration declares a positive integer version
- Widgets: the version guard skips a widget already registered at that version
- Widgets: no two widgets claim the same type name
- Widgets: every widget name used by the settings pages is registered
- Widgets: the score button lights no panel behind itself on hover
- Widgets: the info glyph comes from the catalog, as LootHistory's does

### test_eol.lua (2)

- eol: every tracked file carries the terminator .gitattributes declares for it
- eol: .gitattributes is line-endings-§5's canonical body for this repo kind

### test_prose.lua (16)

- prose: no authored file carries a British spelling from localization-§5's published list
- prose: the gate carries localization-§5's two lists whole, and nothing of its own
- prose self-test: the carve-out suppresses the named generated folder, and only it
- prose self-test: a path the carve-out does not name is not covered by one that looks like it
- prose self-test: a carve-out that is not a set of path strings is a failure, not a silence
- prose self-test: a TOC's file lines are read as paths, and its directives and comments are not
- prose self-test: a .pkgmeta's ignore block is read, and the keys around it are not
- prose self-test: an ignore entry covers a path exactly, by folder, and by wildcard
- prose self-test: the carve-out admits a generated dump and refuses a file the TOC loads
- prose self-test: a waiver-file exclusion meets the same two refusals as the carve-out
- prose self-test: each list is refused on the matching rule its own scan uses
- prose self-test: the scan and the refusals read the added exclusions through one reader
- prose self-test: a narrowing is refused by what it suppresses, not by how it is written
- prose self-test: the disclosure names what each entry suppressed, and says when it is bounded
- prose self-test: the seed-research, test-sim and settings-rework bundles are skipped, docs/testing.md is not
- prose self-test: a malformed waived is a failure, not a silence

### test_layout_cap.lua (13)

- layoutcap: every authored file over the 1500-line cap is named in the census
- layoutcap: no census row outlives the breach it records
- layoutcap: every over-cap census row carries one of layout-§1's three terminal states
- layoutcap: the census and the exempt set agree about which paths were exempted
- layoutcap: an empty census is written as a result rather than left standing empty
- layoutcap self-test: the parser reads the census nested under the register, and stops there
- layoutcap self-test: a census outside its register, or at the wrong level, is not read
- layoutcap self-test: an over-cap file missing from the census is reported, and an exempt one is not
- layoutcap self-test: a census row that outlives its breach is reported
- layoutcap self-test: an over-cap row that names no terminal state is reported
- layoutcap self-test: the census and the exempt set are held to naming the same paths
- layoutcap self-test: a census that states nothing is told apart from one that states none
- layoutcap self-test: the exempt set takes folders as well as paths

### test_diagnostics_contract.lua (9)

- diagnostics contract: both forms run the report
- diagnostics contract: the debug word is matched in any case
- diagnostics contract: both markers carry the brand and the end counts the report
- diagnostics contract: the report appends after what the console already holds
- diagnostics contract: the report lands with logging off and turns it on for the session
- diagnostics contract: an addon that opts out lands the report and leaves logging off (skipped: this addon keeps the default (Kit.diagnostics.enablesLogging is not false), so its report turns logging on; the case above holds it)
- diagnostics contract: with logging already on, the report writes no second enable line
- diagnostics contract: both forms run while the addon is disabled
- diagnostics contract: no other name runs the report

### test_lizard_sighted.lua (9)

- lizard sighted: every hazard lizard loses a function over is neutralized
- lizard sighted: fields, strings, comments and look-alike names come through unchanged
- lizard sighted: a method definition is rewritten to its dot form with self
- lizard sighted: no line is added or removed, CRLF included
- lizard sighted: a multi-line loop header keeps its line count
- lizard sighted: countFunctions counts the keyword, not strings, comments or longer names
- lizard sighted: listedCounts reads the per-file table, once per file
- lizard sighted: parity names every file whose counts differ, and only those
- lizard sighted: lizard lists every function of a hazard fixture once it is sanitized

### test_skin_values.lua (3)

- skin values: every host row carries its file, substring, why and a cause id or kit row category
- skin values: no typed value outside the kit's categories and the host's rows
- skin values: the check is falsifiable, a planted value of each shape is reported

### test_skin_switch.lua (49)

- skin switch: the check is falsifiable, a surface that redraws a literal is reported
- skin switch: the check is falsifiable, a bar whose texture never moves is reported
- skin switch: the bar's fill changes
- skin switch: the bar's edge color changes
- skin switch: the bar's edge style changes
- skin switch: the unlocked wash changes
- skin switch: the unlocked wash changes with the Scope ignored
- skin switch: a button's backdrop changes
- skin switch: a button's edge color changes
- skin switch: a button's edge style changes
- skin switch: a button's label color changes
- skin switch: a button's label face changes
- skin switch: a button's label shadow changes
- skin switch: the stack count's color changes
- skin switch: the stack count's color changes with the Scope ignored
- skin switch: the stack count's face changes
- skin switch: the stack count's shadow changes
- skin switch: the flyout's fill changes
- skin switch: the flyout's edge color changes
- skin switch: the flyout's edge style changes
- skin switch: the flyout indicator's shade changes
- skin switch: the flyout indicator's arrow changes
- skin switch: the flyout indicator's arrow changes with the Scope ignored
- skin switch: a flyout entry's backdrop changes
- skin switch: a flyout entry's edge color changes
- skin switch: a flyout entry's edge style changes
- skin switch: a flyout entry's stack count color changes
- skin switch: a flyout entry's stack count color changes with the Scope ignored
- skin switch: a flyout entry's stack count face changes
- skin switch: the macro bar's tooltip lines changes
- skin switch: the macro bar's tooltip lines changes with the Scope ignored
- skin switch: the icon button's mark changes
- skin switch: the icon button's label changes
- skin switch: the score button's mark changes
- skin switch: an item row's owned mark changes
- skin switch: an item row's pick mark changes
- skin switch: an item row's name changes
- skin switch: an item row's hand tag changes
- skin switch: the drag icon's label changes
- skin switch: a reorder row's glyph changes
- skin switch: a settings description changes
- skin switch: the icon button's hover wash changes
- skin switch: the drag icon's hover flash changes
- skin switch: the drag icon's edge changes
- skin switch: an item row's icon edge changes
- skin switch: a settings warning line changes
- skin switch: the score tooltip's note and summary changes
- skin switch: a reorder row's carried icon changes
- skin switch: a reorder row's carried text changes

### test_client_globals.lua (3)

- client globals: no call of a global a client lacks
- client globals: every allowlist row has a reason and a finding to excuse
- client globals: the check is falsifiable, a planted bare call is flagged for both clients

### test_toc_paths.lua (2)

- toc paths: every core/modules/settings path a TOC comment names exists
- toc paths: the check is falsifiable, a planted stale path fails and a live one passes

### test_foreverdb_loads.lua (3)

- foreverdb loads: no addon code loads ForeverDB, ForeverDB_Full or ForeverDB_Locales itself
- foreverdb loads: every allowlist row has a path, a reason and a load to excuse
- foreverdb loads: the check is falsifiable, a planted load is flagged and a comment is not

## Totals

| Suite | Cases |
|-------|------:|
| test_addbyid.lua | 19 |
| test_bagscanner.lua | 12 |
| test_bulklog.lua | 14 |
| test_bus.lua | 19 |
| test_categories.lua | 4 |
| test_classifier.lua | 16 |
| test_compat.lua | 26 |
| test_constants.lua | 12 |
| test_coresetup.lua | 12 |
| test_database.lua | 29 |
| test_debug.lua | 14 |
| test_debuglog.lua | 23 |
| test_debugcoverage.lua | 38 |
| test_docmap.lua | 1 |
| test_defaults.lua | 28 |
| test_disabled.lua | 29 |
| test_diagnostics.lua | 19 |
| test_envsetup.lua | 6 |
| test_forever.lua | 44 |
| test_poison.lua | 30 |
| test_itemsetup.lua | 11 |
| test_itemrow_quality.lua | 8 |
| test_events.lua | 33 |
| test_fade.lua | 14 |
| test_harness.lua | 11 |
| test_id.lua | 8 |
| test_libka0s.lua | 8 |
| test_librarylines.lua | 10 |
| test_launcher.lua | 28 |
| test_launcher_skin_entry.lua | 1 |
| test_lintconfig.lua | 4 |
| test_load.lua | 1 |
| test_locale.lua | 11 |
| test_macrobar.lua | 38 |
| test_macrobar_chrome.lua | 44 |
| test_macrobar_buttons.lua | 15 |
| test_macrobar_layout.lua | 39 |
| test_macrobar_display.lua | 34 |
| test_macrobar_count.lua | 13 |
| test_macrobar_flyout.lua | 22 |
| test_macrobar_layers.lua | 9 |
| test_macrobar_tooltips.lua | 22 |
| test_macromanager.lua | 60 |
| test_empty_macro_icon.lua | 16 |
| test_mediasetup.lua | 13 |
| test_perfsetup.lua | 11 |
| test_pipeline.lua | 36 |
| test_profiles.lua | 22 |
| test_ranker.lua | 30 |
| test_register.lua | 1 |
| test_refuse_in_combat.lua | 5 |
| test_runner_list.lua | 4 |
| test_sample_names.lua | 2 |
| test_schema.lua | 42 |
| test_schema_adoption.lua | 13 |
| test_schema_tabs.lua | 13 |
| test_selector.lua | 39 |
| test_selector_discovery.lua | 14 |
| test_selector_pins.lua | 14 |
| test_seedprobe.lua | 27 |
| test_skin.lua | 10 |
| test_skin_surfaces.lua | 23 |
| test_icon_rule.lua | 6 |
| test_skin_hud.lua | 20 |
| test_skin_flip.lua | 28 |
| test_skin_outline.lua | 10 |
| test_skin_picker.lua | 21 |
| test_skin_verb.lua | 6 |
| test_skin_settings.lua | 11 |
| test_settingsui.lua | 34 |
| test_settingsui_category.lua | 17 |
| test_macros_list.lua | 13 |
| test_settingsui_optionsui.lua | 25 |
| test_settings_gaps.lua | 2 |
| test_settings_layout.lua | 13 |
| test_slash.lua | 96 |
| test_slash_degraded.lua | 15 |
| test_slash_profile.lua | 9 |
| test_slash_report.lua | 13 |
| test_slash_store.lua | 26 |
| test_slashsetup.lua | 26 |
| test_statpriority.lua | 40 |
| test_spechelper.lua | 16 |
| test_spectrees.lua | 21 |
| test_surface_parity.lua | 8 |
| test_tooltipcache.lua | 26 |
| test_vendor_sync.lua | 3 |
| test_weaponslots.lua | 9 |
| test_widgets.lua | 8 |
| test_eol.lua | 2 |
| test_prose.lua | 16 |
| test_layout_cap.lua | 13 |
| test_diagnostics_contract.lua | 8 |
| test_lizard_sighted.lua | 9 |
| test_skin_values.lua | 3 |
| test_skin_switch.lua | 49 |
| test_client_globals.lua | 3 |
| test_toc_paths.lua | 2 |
| test_foreverdb_loads.lua | 3 |
| Skipped | 1 |
| **Total** | **1804** |
