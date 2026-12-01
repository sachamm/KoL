# KoL aftercore: what is left to do

Collected 2026-11-28 from every document in `docs/`, the code's own notes and the run logs of November 25 to 28. On 2026-12-01 the rest moved here too: every `TODO` comment in the KoL and KoLUtils scripts (section 9), the backlog lists that other documents kept, and the open items in the project's memory notes. This is the one list of open work; each line points at the document that explains it. When an item is done, remove it here and update that document. Do not start a backlog anywhere else: no `TODO` comments in code, no "still open" lists in other documents. The goal all of it serves is in [aftercore-goals.md](aftercore-goals.md).

## Where this stands

A pass on 2026-11-28 did everything here that could be done and tested offline. What is left falls into four groups, and none of it should be built blind:

- **Needs a live run** (section 1). Tonight's run is the first for most of this. Read its log before adding more unproven code on top.
- **Needs Sacha's answer** (section 2).
- **Needs measurements first** (section 7): the forced-noncombat chooser, the audit's values, the Museum valuation, the seal-clubbing club and most missing route adapters all depend on figures nobody has measured yet.
- **Needs something these sessions do not have**: a saved copy of the tattoo page.

## 1. Check in the game first

Built and tested offline, never run against the game. One nightly run answers most of these.

- [ ] **Completionism turns.** `completion.heartstone`, `completion.leprecondo` and `completion.locket` have never spent a turn, and neither has the toy Cupid bow ride-along. Check that letters are stolen, furniture is found, the sweep reaches zones, and what 100 turns a day (the cap since 2026-11-28) costs garbo. [daily-script.md](daily-script.md#completionism)
- [ ] **The li'l ghost costume grind.** It stopped twice on 2026-11-30 with "nonCombatChance: called with location none": a vote-monster redirect picked no zone. #100 (merged that day, after those runs) sends such a redirect to the smut orc camp instead. Check that `ghostCostume` finishes on the next run.
- [ ] **Neverending Party hand-in (2026-12-01).** The snack and booze quests now wait to hand in until free turns would no longer be lost (`nepDelayTurnIn` in `nep.ash`), and a finished quest no longer sends `nep` back to a closed party. Check that the quest still finishes and that all 10 free turns are used. [daily-script.md](daily-script.md)
- [ ] **NPC resale stock (2026-12-01).** The ceiling is now 30 days of a 25% share of the mall's sales (`smm.spend.npcBufferDays`, `smm.spend.npcMarketShare`), down from a year of all of it. Check the next resale pass buys a few hundred copies at most, and whether they sell. [daily-spending.md](daily-spending.md#npc-resale-batches)
- [ ] **garbo runs plain (2026-11-30, #108 and #109).** smmdaily calls `garbo` itself, with no Museum, buy or allowance hold and no closet fence; `forced.nc` still runs first so the Fiesta Exits get the Cinch. Check that garbo finishes, and how much rest and Cinch it leaves.
- [ ] **Price cap at the average plus 10% (2026-11-30).** Every buy (smmSpend, diet, the Dinsey ticket) may now pay up to 10% over the average sale price; the ticket's own 5% tolerance is set to 0 so the two do not stack. Check that the ticket is bought and that garbo's paid turns and the nightcap follow. [daily-script.md](daily-script.md)
- [ ] **Beaten Up before a forced noncombat.** The cure after the June cleaver's Poetic Justice, and the refusal to launch a carrier while Beaten Up. [quality cycle 33](daily-script-quality-cycles.md)
- [ ] **Black Rose Garden guard.** Fixed in cycles 22 and 23; no run has reached the task through the adapter since. [quality cycles](daily-script-quality-cycles.md)
- [ ] **`diet.ash`.** Matches the old `diet.js` offline on 36 catalogs; not yet seen planning and buying a real day. [diet.md](diet.md)
- [ ] **The second batch of IoTM route workers** (`more.*` in `smmIotmRouteMore.ash`). [iotm-route.md](iotm-route.md)
- [ ] **`burnMP` and `moodExecute`** (KoLUtils, fixed 2026-11-28): `burnMP` keeps its reserve before running the mood, and a failed mood cast is reported and no longer stops the day. Check that buffs stay up on a day that starts with little MP.
- [ ] **Five unattended days in a row.** The acceptance milestone for `smmdaily`: no intervention, no unexplained failed task, reconciled spending. Re-score from those days. [daily-script-scorecard.md](daily-script-scorecard.md)

## 2. Waiting on Sacha

- [ ] **Diet optimizer licence.** Permission to redistribute the port of tehtmi's calculator is an open question. [diet.md](diet.md)

## 3. Completionism

- [ ] **Toy Cupid bow as a Museum farm.** The completion phase now takes familiars that own none of their equipment. Each familiar gives one a day, so further copies for Museum rank are a route item, not built.
- [ ] **IoTM tattoos and trophies.** No reader for the tattoo page (FantasyRealm, Spacegate, PirateRealm, TakerSpace, burning leaves, Interesting Coin and others). Needs a saved copy of the tattoo page (`account_tattoos.php`) to write the reader against.
- [ ] **Leprecondo pieces out of reach.** Wartime zones wait for an ascension. Hobopolis and Dreadsylvania pieces need the clan dungeons. The sensory deprivation tank needs the Marinara Trench map.
- [ ] **Locket sweep reach.** The sweep only enters all-combat zones (`completionNoncombatZones` is off) and skips zones opened by using up an item. Widen it once a live run shows what is left.
- [ ] **Locket route carriers.** Broader conditional-drop evaluation and an exhaustive target search. [iotm-route.md](iotm-route.md)
- [ ] **Sea maps no IoTM opens** (Marinara Trench, Dive Bar, Madness Reef, Skate Park) and the automated sea quest (`smmUnrestricted.ash` aborts when it is incomplete).

## 4. The daily run (`smmdaily`)

From [daily-script.md](daily-script.md#not-built-yet) and the [scorecard](daily-script-scorecard.md).

- [ ] **Forced-noncombat target chooser.** `forced.nc` goes to the Shadow Rift unless `smm.forcedNC.targets` names something; nothing picks the best target by itself.
- [ ] **Block a purchase before it happens.** Today's code and garbo still buy through KoLmafia's automatic buying and are checked afterwards. Direct buys and finished-item retrieval go through an adapter; implicit sourcing inside other native methods, unsupported creation methods, purchase URLs, delegated CLI commands and scripts, and recovery and crafting costs do not. [quality cycles](daily-script-quality-cycles.md#remaining-purchase-boundary-and-live-acceptance-work)
- [ ] **garbo's own questions.** garbo can still stop on a question of its own unless `smm.daily.garboAutoConfirm` is true, which garbo calls experimental.
- [ ] **Overdrunk MP fallback.** Buying Doc Galaktik tonic for an overdrunk fight refuses when no verified average price is known, and the fight then stops on purpose.
- [ ] **New implementations of the legacy tasks.** Only `day.open`, `mp.bootstrap`, `garbo`, the completion phase and the close tasks are new code; the rest wraps `dailyGrind()`.
- [ ] **Planner pools** for MP, banishes, paid turns and organs. Banishes need a per-source model (uses, slots, duration, turn cost).
- [ ] **CyberRealm free-fight adapter** with an access check (garbo fights there today; Tquilla has no Snojo).
- [ ] **Museum valuation**: the Meat price of a Museum place, liquidity values, garbo's price overrides file.
- [ ] **Values in the audit.** It lists unused daily resources with an owner for each, without a value. The values wait on the measurements in section 7.
- [ ] **`gbc win` by hand.** Its buff-cost question is in code no task runs; garbo uses the city's turns when left alone.

## 5. Museum and collection

- [ ] **Refresh the rankings.** Unknown rankings block spending and selling. Confirm the nine cheap first places bought on November 24 still hold. [resource-ledger.md](resource-ledger.md)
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

- [ ] Read current ownership, unlocks, source counters, wallets and garden and workshed state. Script references and old preferences are not proof that something is available today.
- [ ] Real sales volume and what a turn costs in buffs; Barf against the Oasis with item proceeds counted. The cash return of a Barf turn is measured: 4,592 Meat ([resource-ledger.md](resource-ledger.md#measured-turn-value-november-2328-2026)).
- [ ] Whether each carrier and replacement chain is really free, with setup costs and failed attempts recorded.
- [ ] The best forced-choice targets against the full Rift reward sequence.
- [ ] Calibrate the liquidation model against realised sales.
- [ ] Collect live garbo phase samples and reconcile source costs with realised proceeds.
- [ ] A profitable use for the last Sword charge (99 of 100 used) and saber use (4 of 5) on 2026-11-27; none confirmed.

## 8. Only if the garbo guard is turned back on

Since 2026-11-30 smmdaily runs plain `garbo` (Sacha: garbo always does its job). These matter only with `smm.daily.garboGuarded=true`.

- [ ] A buy the guard refuses inside one of garbo's free-fight tasks ends garbo ("unable to acquire 1 tied-up flaming leaflet", 2026-11-30). The diet skips such a step (#101, `_smm.daily.garboDietSkipped`); free-fight and other grimoire tasks should skip the task the same way. #106 stops garbo after five refusals of one item in a row instead of looping.
- [ ] Copies garbo buys in one run and does not use (Dinsey ticket, Sacramento wine on 2026-11-30) count as Museum stock in the next run. Workaround: `smm.IR.museumSpend.<item id>=true`.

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

- `winSprinkles()`: only acquire if we need to use it to buff
- `gingerGrind()`: integrate this into the main function

**`pr.ash`**

- `grindPirateRealm()`: the `goLong` option (a slow ship for as many PirateRealm turns as possible) is not built

**`smmAutomation.ash`**

- `smmConfirm()`: header: the pickpocket item should look for pickpocket-only items only
- `smmConfirm()`: redirecting to the pirate unlocks is not built
- `smmConfirm()`: the smut orc camp is a poor last-ditch redirect default; find something better
- `targetMob()`: make the latte ingredient lists preferences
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
- `runTurn()`: a choice that follows a fight is not handled
- `targetMob()`: not sure this works as intended -- should be in dressup()
- `adv1TargetingMobs()`: refactor to amalgamate this with targetMob??: only thing that needs to be done is to allow targetMob take a script to pass to run_combat
- `adv1TargetingMobs()`: use the replace skill data
- `buffForMeatDrop()`: use a cost threshold instead of "useSweetSynthesis"
- `maximizeStringForMeatDrop()`: add item-specific equips
- `buffForItemDrop()`: this underestimates the possible if we already have turns of the effect

**`smmConsult.ash`**

- add Army of Toddlers when wearing xp shirt
- `feelEnvyMinGain()`: these pickpocket array constants should probably be removed and a more general check done
- `canStagger()`: some monsters can't be staggered
- `expectedRoundsToKill()`: could be any insta kill
- `pickpocketable()`: don't steal if no pp-only item and all items are both 100% pp AND 100% drop
- `smmConsultDebuffItems()`: stealth Mistletoe
- `debuffMonsterRecords()`: figure best one ----- DOESN'T STAGGER
- `debuffMonsterRecords()`: add survivable rounds to debuff needed
- `defaultAttack()`: if we take more damage than we heal
- `doingEnoughDamage()`: figure the amount of hp we're regaining
- `resyncMonsterStats()`: figure something else to do
- `doItemsAndBuffs()`: use the Big Book of Pirate Insults only when needed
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
- `grindGuzzlr()`: should warn or something if we aren't equipping everything we need to properly finish the GUZZLR quest
- `grindPoolSkill()` is unfinished
- `grindTotCostume()`: need a better way to get default fam equip
- `applyMummingBuffs()`: figure a fam to use hp, mys buffs
- `burnFax()`: figure out benefit from other fams
- `setupChoiceAdventures()`: jingle Bells TT buff bot buff
- `LOVprep()`: detect specific thrall that causes a problem
- `idealAdvToOverdrink()`: `foodGains` and `drinkGains` are always 0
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
- `is_hatchling()`: find a better way than a fixed hatchling list
- `defaultSongs()`: different songs for different situations
- `ensure_not_beaten_up()`: the hot tub is very useful for the slime tube
- `isErrorPage()`: probably a more efficient way to do this
- `isFightPage()`: needs fixing
- `skillToUse()`: make sure the item can be equipped
- `perAdventureCost()`: double-check and generalise
- `saveAmount()`: is_equipment is buggy right now, see is_equipment
- `monsterTotalMeatValue()`: does not consider pickpocketing
- `getFreeGoofballs()` is unfinished
- `saveState()` is a stub that returns true
- `useMoMifNeeded()`: probably only need one of the running-out-check or the fullAcquire
- `endGameTurnsSpent()`: can probably do everything in xpath...
- `pickpocketonomics()`: should be copyable OR able to get to via (relatively) normal adventuring
- `frEnsureHoursNeeded()` returns at once; its check is commented out
- `isToteSwitchSafe()`: detect all charges spent
- `getColdMedicineCabinetMedication()`: fix this: static map doesn't work, need to build dynamically based on sniffing the items from the HTML
- `banishSkillData()`: Patriotic Eagle: its screech is a familiar skill, so it does not fit `.theItem`
- `banishSkillData()`: the skill seems to be bugged??? Seems to work now
- `chooseFreeRunaway()`: make this use the same PrioritySkillRecord as everything else
- `prepForYellowRay()`: detect which YR we're using and only prep for that
- `currentlySneaking()` is unimplemented (asserts false)
- `preAdventureChecks()`: tiny stillsuit placement needs work
- `postAdventure()`: play with the boombox (11 a day)
- `postAdventure()`: LOVe potion #0 and tainted LOVe potion
- `postAdventure()`: move to pre-adventure
- `postAdventure()`: number depends on number of times we got the Manual of Numberology
- `postAdventure()`: could add one for familiar minigame completion
