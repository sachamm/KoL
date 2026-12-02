# KoL aftercore: what is left to do

Collected 2026-11-28 from every document in `docs/`, the code's own notes and the run logs of November 25 to 28. On 2026-12-01 the rest moved here too: every `TODO` comment in the KoL and KoLUtils scripts (section 9), the backlog lists that other documents kept, and the open items in the project's memory notes. This is the one list of open work; each line points at the document that explains it. When an item is done, remove it here and update that document. Do not start a backlog anywhere else: no `TODO` comments in code, no "still open" lists in other documents. The goal all of it serves is in [aftercore-goals.md](aftercore-goals.md).

## Where this stands

The 2026-12-02 pass fixed the leaf-jump precondition and reward, tattoo reading,
latte unlock preferences, redundant combat actions, Guzzlr equipment, buff
duration accounting, Gingerbread buff purchases, diagnostics and the referenced
KoLUtils helpers. Resolved and stale notes were removed below. The supporting
documents record the changes and checks.

- **Needs a live run** (section 1). The existing logs were reviewed; the current run was interrupted and does not qualify as unattended. Sacha allowed login and work but no turns for this pass. Adventure-dependent acceptance waits for a future day.
- **Needs measurements first** (section 7): the forced-noncombat chooser, the audit's values, the Museum valuation, the seal-clubbing club and most missing route adapters all depend on figures nobody has measured yet.
- **Needs a mechanics or policy decision** (section 9): the remaining historical ideas do not define tested replacement behaviour. They remain research items rather than speculative default changes. The tattoo-page blocker is resolved; tattoo-kit mapping and acquisition remain in section 3.

## 1. Check in the game first

These need the specific live scenario and its outcome, not just a successful compile.

- [ ] **Completionism turn allocation.** The December 2 journal confirms a Leprecondo piece, three Heartstone letter gains, familiar equipment and one new locket monster. The locket required an interrupted attempt and a retry; 19 completion turns were charged across the phase. Measure the full 100-turn cap's cost to garbo before widening the sweep. [daily-script.md](daily-script.md#completionism)
- [ ] **Neverending Party hand-in (2026-12-01).** The snack and booze quests now wait to hand in until free turns would no longer be lost (`nepDelayTurnIn` in `nep.ash`). The 2026-12-01 run drew the Pay the DJ quest instead: dressed for Meat, it paid the DJ in 6 free fights and lost the other 4. The DJ quest now dresses for items until the free fights left could not pay what is owed, and stops after the free fights unless one more fight finishes it (`nepDJSelector`, `nepDJKeepGoing`). Check both on a live run. [daily-script.md](daily-script.md)
- [ ] **NPC resale stock (2026-12-01).** The ceiling is now 30 days of a 25% share of the mall's sales (`smm.spend.npcBufferDays`, `smm.spend.npcMarketShare`), down from a year of all of it. The first pass under it, on 2026-12-01, still bought 6,954 Bowls of Scorpions for 3,129,300 Meat, listed at 460 for a projected profit of 69,540 (2%): a high-volume item fills the ceiling. Check whether they sell, and whether such a thin margin is worth the Meat it ties up. [daily-spending.md](daily-spending.md#npc-resale-batches)
- [ ] **Beaten Up before a forced noncombat.** The cure after the June cleaver's Poetic Justice, and the refusal to launch a carrier while Beaten Up. [quality cycle 33](daily-script-quality-cycles.md)
- [ ] **Black Rose Garden guard.** Fixed in cycles 22 and 23; no run has reached the task through the adapter since. [quality cycles](daily-script-quality-cycles.md)
- [ ] **`diet.ash` later phases.** Phase 1 was confirmed live: 288 adventures for 89,073 Meat, without spending a turn. Verify turngen and finish through the unattended runner with reconciled purchases; manual later consumption does not establish the full sequence. [diet.md](diet.md)
- [ ] **The second batch of IoTM route workers** (`more.*` in `smmIotmRouteMore.ash`). [iotm-route.md](iotm-route.md)
- [ ] **`burnMP` and `moodExecute`** (KoLUtils, fixed 2026-11-28): `burnMP` keeps its reserve before running the mood, and a failed mood cast is reported and no longer stops the day. Check that buffs stay up on a day that starts with little MP.
- [ ] **Five unattended days in a row.** The acceptance milestone for `smmdaily`: no intervention, no unexplained failed task, reconciled spending. Re-score from those days. [daily-script-scorecard.md](daily-script-scorecard.md)

## 2. Waiting on Sacha

Nothing at the moment. (The diet optimizer licence was settled on 2026-12-01: the repository stays private; ask tehtmi before publishing. [LICENSING.md](../LICENSING.md))

## 3. Completionism

- [ ] **Toy Cupid bow as a Museum farm.** The completion phase now takes familiars that own none of their equipment. Each familiar gives one a day, so further copies for Museum rank are a route item, not built.
- [ ] **IoTM tattoo acquisition and trophies.** `completion.read` now reads unlocked tattoo image identifiers from `account_tattoos.php` (2026-12-02, six parser regressions; page structure inspected live without turns). Map the IoTM kits to these identifiers and price missing unlocks against their currencies before buying them; trophy discovery remains separate. [Completion audit](iotm-completion-audit.md#tattoo-reading)
- [ ] **Leprecondo pieces out of reach.** Wartime zones wait for an ascension. Hobopolis and Dreadsylvania pieces need the clan dungeons. The sensory deprivation tank needs the Marinara Trench map.
- [ ] **Locket sweep reach.** The sweep only enters all-combat zones (`completionNoncombatZones` is off) and skips zones opened by using up an item. Widen it once a live run shows what is left.
- [ ] **Locket route carriers.** Broader conditional-drop evaluation and an exhaustive target search. [iotm-route.md](iotm-route.md)
- [ ] **Sea maps no IoTM opens** (Marinara Trench, Dive Bar, Madness Reef, Skate Park) and the automated sea quest (`smmUnrestricted.ash` aborts when it is incomplete).

## 4. The daily run (`smmdaily`)

From [daily-script.md](daily-script.md#not-built-yet) and the [scorecard](daily-script-scorecard.md).

- [ ] **Forced-noncombat target chooser.** `forced.nc` goes to the Shadow Rift unless `smm.forcedNC.targets` names something; nothing picks the best target by itself.
- [ ] **Block a purchase before it happens.** Today's code and garbo still buy through KoLmafia's automatic buying and are checked afterwards. Direct buys and finished-item retrieval go through an adapter; implicit sourcing inside other native methods, unsupported creation methods, purchase URLs, delegated CLI commands and scripts, and recovery and crafting costs do not. [quality cycles](daily-script-quality-cycles.md#remaining-purchase-boundary-and-live-acceptance-work)
- [ ] **garbo's own questions.** garbo can still stop on a question of its own unless `smm.daily.garboAutoConfirm` is true, which garbo calls experimental.
- [ ] **New implementations of the legacy tasks.** Only `day.open`, `mp.bootstrap`, `garbo`, the completion phase and the close tasks are new code; the rest wraps `dailyGrind()`.
- [ ] **Planner pools** for MP, banishes, paid turns and organs. Banishes need a per-source model (uses, slots, duration, turn cost).
- [ ] **CyberRealm free-fight adapter** with an access check (garbo fights there today; Tquilla has no Snojo).
- [ ] **Museum valuation**: the Meat price of a Museum place, liquidity values, garbo's price overrides file.
- [ ] **Values in the audit.** It lists unused daily resources with an owner for each, without a value. The values wait on the measurements in section 7.

## 5. Museum and collection

- [ ] **Six stale Museum rows.** The turn-free December 2 pass refreshed all 86 items changed through `dc` on November 24: 80 current top-ten rows, including 55 first places, matched the actual case count. Beer lens, drum machine, porcelain candy dish, Dragonscale breastplate, unremarkable duffel bag and van key still had older player counts. Recheck these when the Museum catches up; do not claim their stale ranks as current. [resource ledger](resource-ledger.md#museum-refresh-2026-12-02)
- [ ] **Target register.** Let the register steer `dailyGrind()` and the IoTM route. Its measured rate covers grind targets only; log other sources too. [target-register.md](target-register.md)
- [ ] **Portfolio.** One budgeted buy-or-sell decision across many items, an audit of legacy consumers outside the route, and collection-aware production chains. [collection-objective.md](collection-objective.md)
- [ ] **Partly filled gaps.** smmSpend cannot see how many copies a mall listing holds (no ASH API), so a Display Case gap may be bought only in part.
- [ ] **Shop gear never bought** with an IoTM's own currency (Sept-Ember, lathe, Mini Kiwi, Spacegate gear): Display Case targets.

## 6. IoTM route

- [ ] **Items without an adapter**, newest first: shrunken head, Monodent wave and lightning, Möbius ring, Cooler Yeti, Peridot of Peril, toy Cupid bow, Peace Turkey, Clan Photo Booth, then everything from August 2024 back that the route does not list. [iotm-route.md](iotm-route.md)
- [ ] **Parts left out of existing adapters**: TakerSpace workshed comparison, bat wings' other abilities, Sept-Ember fights, the kiwitini, leaf monsters.
- [ ] **The legendary seal-clubbing club** has no worker by design: its three skills need a valuation first (Across the Battlefield, Next Week, Back in Time). The Skeleton of Crimbo Past and Meat Shield Maiden workers already exist and start now that the familiars are owned; check them on a live run.

## 7. Measurements

From [resource-ledger.md](resource-ledger.md) and the scorecard.

- [ ] **Interpret remaining unlock availability.** A refreshed live snapshot of current ownership, gameplay counters, wallets, campground and workshed was captured on December 2 without turns. It is client-observed state, not an exhaustive proof of every unlock; verify the access of each remaining adapter before scheduling it. The raw snapshot stays outside Git.
- [ ] Real sales volume and what a turn costs in buffs; Barf against the Oasis with item proceeds counted. The cash return of a Barf turn is measured: 4,592 Meat ([resource-ledger.md](resource-ledger.md#measured-turn-value-november-2328-2026)).
- [ ] Whether each carrier and replacement chain is really free, with setup costs and failed attempts recorded.
- [ ] The best forced-choice targets against the full Rift reward sequence.
- [ ] Calibrate the liquidation model against realised sales.
- [ ] Collect live garbo phase samples and reconcile source costs with realised proceeds.
- [ ] A profitable use for the last Sword charge (99 of 100 used) and saber use (4 of 5) on 2026-11-27; none confirmed.

## 8. (Dropped 2026-12-01)

The garbo-guard items were dropped by Sacha on 2026-12-01: garbo always runs unguarded. The guard code stays, off (`smm.daily.garboGuarded`).

## 9. Old notes in the scripts

These were `TODO` comments in the scripts until 2026-12-01; the comments are gone and the notes live here. Most are small ideas, not commitments. Each names the function it sat in.

- [ ] `grindDrip()` (in `dailyGrind()` and `smmDLDrip()`) should not run on the day the prism breaks; that only matters after an ascension.

**`basty.ash`**

- `printHelp()`: sniff the high scores and stop only when one is beaten (now it locks in over 1900)

**`dc.ash`**

- check Item Filters in preferences (bottom group), Keep One

**`fr.ash`**

- `dressForFRZone()`: figure out how to detect if we've done the monsters AND the choice at the end

**`gbc.ash`**

- `gingerGrind()`: integrate this into the main function

**`pr.ash`**

- `grindPirateRealm()`: the `goLong` option (a slow ship for as many PirateRealm turns as possible) is not built

**`smmAutomation.ash`**

- `smmConfirm()`: header: the pickpocket item should look for pickpocket-only items only
- `smmConfirm()`: redirecting to the pirate unlocks is not built
- `smmConfirm()`: the smut orc camp is a poor last-ditch redirect default; find something better
- `chooseFamiliar()`: the [tracker] familiar branch never triggers now that On the Trail is always owned
- `chooseFamiliar()`: move this to where the pocket professor is used
- `wantVoteMonster()`: only guessing at the redirection outfit... can we calculate it
- `maxStringForLocation()`: since these are required items only, will not check if the existing maxString allows dressing with the returned item(s)
- `maximizerStringForDressup()`: the fiberglass foil (kept off for Turtle Tamers) might be useful against scaling foes
- `maximizerStringForDressup()`: lucky golden ring -- wear whenever we have access to spring break beach, conspiracy island, dinseylandfill, etc., not sure how to figure out if we have access
- `maximizerStringForDressup()`: candy cane sword cane: most of its noncombat drops come once a day
- `maximizerStringForDressup()`: unsure whether the melee-versus-ranged weapon choice is wanted
- `redirectionDelayLocation()`: zap wand
- `redirectionDelayLocation()`: hmm, wiki says it is a NC with a 5-7 turn delay, but i'm not so sure -- pretty sure this is a superlikely
- `redirectionDelayLocation()`: poop deck
- `realAdvLocation()`: figure out better things to do with lucky
- `targetMob()`: not sure this works as intended -- should be in dressup()
- `adv1TargetingMobs()`: refactor to amalgamate this with targetMob??: only thing that needs to be done is to allow targetMob take a script to pass to run_combat
- `adv1TargetingMobs()`: use the replace skill data
- `buffForMeatDrop()`: use a cost threshold instead of "useSweetSynthesis"
- `maximizeStringForMeatDrop()`: add item-specific equips

**`smmConsult.ash`**

- add Army of Toddlers when wearing xp shirt
- `canStagger()`: some monsters can't be staggered
- `expectedRoundsToKill()`: could be any insta kill
- `smmConsultDebuffItems()`: stealth Mistletoe
- `debuffMonsterRecords()`: figure best one ----- DOESN'T STAGGER
- `debuffMonsterRecords()`: add survivable rounds to debuff needed
- `defaultAttack()`: if we take more damage than we heal
- `doingEnoughDamage()`: figure the amount of hp we're regaining
- `resyncMonsterStats()`: figure something else to do
- `doItemsAndBuffs()`: Everfull Dart Holster: work out which body parts can be hit
- `chooseActionRecord()`: figure out how to include increasing debuff from curse of weaksauce? will the current round > maxRounds() work
- `customScriptWithDefaultKillHelperTop()`: redo this WORKAROUND: KoL stats are not consistent with reality until we interact with the monster -- do that here before we get to the main debuff calculations
- `customScriptWithDefaultKillHelperTop()`: expected_damage() > the amount healed at the end of a fight

**`smmEcon.ash`**

- `warProfiteering()`: economics of frat/hippy war items
- `cheapestMPRegenHTML()`: needs updating
- `autumnatonLocationMeatValue()`: the calculation is a rough first pass

**`smmUnrestricted.ash`**

- kGB, pillkeeper, frosty hand (cargo pocket)
- lotions of hotness and spookiness last longer for a Sauceror
- `stockStore()`: should change kTurnValue to 5000???? and set this minPrice to kTurnValue
- `grindNextBackupCameraWithDressup()`: this shouldn't be necessary as we know the number of turns
- `grindTotCostume()`: need a better way to get default fam equip
- `applyMummingBuffs()`: figure a fam to use hp, mys buffs
- `burnFax()`: figure out benefit from other fams
- `setupChoiceAdventures()`: jingle Bells TT buff bot buff
- `LOVprep()`: detect specific thrall that causes a problem
- `burnBuffs()`: conditional-ize this to make it faster
- `burnFreeUseItems()`: burn Strange Stalagmite
- `burnFreeUseItems()`: sniff best and buy that catalogueEconomics
- `spikolodonSneak()`: which outfit is best for each free combat
- `tquillaDrinks()`: hollow Leg
- `grindGhostCostume()`: do first before grinding scarab beatles, use red-nosed snapper to track undead (sheet ghost), check others for tracking possibility
- `grindJelly()`: make this more general, look for specific buffs
- `grindSpacegate()`: sniff value and switch based on that
- `getScarabBeatles()`: skateboard is equivalent to +100% PLUS all the existing drop bonuses
- `grindDrumMachine()`: we might not be able to equip because of stats
- `grindDrumMachine()`: this might get triggered when we redirect
- `slimetubeWithDressup()`: automatic dressup could work in the early turns of the slime tube
- `dailyFishingGrind()`: automate sea quest
- `outOfRonin()`: identify Dungeon of Doom potions?? i think these are being done in smmConsult.ash

**KoLUtils `smmUtils.ash`**

- `smm_abs()`: one of the libraries i'm importing includes an abs function, should use that
- `my_familiar_weight()`: normalize the two familiar weight functions
- `fullAcquire()`: make a property
- `is_tattookit()`: can probably sniff this somehow -- certainly by searching the description for "tattoo kit"
- `is_skillbook()`: can probably sniff this somehow -- certainly by searching the description for "skillbook"
- `defaultSongs()`: different songs for different situations
- `ensure_not_beaten_up()`: the hot tub is very useful for the slime tube
- `isErrorPage()`: probably a more efficient way to do this
- `perAdventureCost()`: double-check and generalise
- `saveAmount()`: is_equipment is buggy right now, see is_equipment
- `monsterTotalMeatValue()`: does not consider pickpocketing
- `getFreeGoofballs()` is unfinished
- `saveState()` is a stub that returns true
- `endGameTurnsSpent()`: can probably do everything in xpath...
- `pickpocketonomics()`: should be copyable OR able to get to via (relatively) normal adventuring
- `frEnsureHoursNeeded()` returns at once; its check is commented out
- `isToteSwitchSafe()`: detect all charges spent
- `banishSkillData()`: Patriotic Eagle: its screech is a familiar skill, so it does not fit `.theItem`
- `banishSkillData()`: the skill seems to be bugged??? Seems to work now
- `chooseFreeRunaway()`: make this use the same PrioritySkillRecord as everything else
- `prepForYellowRay()`: detect which YR we're using and only prep for that
- `preAdventureChecks()`: tiny stillsuit placement needs work
- `postAdventure()`: play with the boombox (11 a day)
- `postAdventure()`: LOVe potion #0 and tainted LOVe potion
- `postAdventure()`: move to pre-adventure
- `postAdventure()`: number depends on number of times we got the Manual of Numberology
- `postAdventure()`: could add one for familiar minigame completion
