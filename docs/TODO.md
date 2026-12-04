# KoL aftercore: what is left to do

Collected 2026-11-28 from every document in `docs/`, the code's own notes and the run logs of November 25 to 28. On 2026-12-01 the rest moved here too: every `TODO` comment in the KoL and KoLUtils scripts (section 9), the backlog lists that other documents kept, and the open items in the project's memory notes. This is the one list of open work; each line points at the document that explains it. When an item is done, remove it here and update that document. Do not start a backlog anywhere else: no `TODO` comments in code, no "still open" lists in other documents. The goal all of it serves is in [aftercore-goals.md](aftercore-goals.md).

## Where this stands

The December 2 passes fixed the leaf-jump precondition and reward, tattoo
reading, latte preferences, redundant combat actions, Guzzlr equipment, buff
duration accounting, Gingerbread purchases and diagnostics. The follow-up also
implements scoped state restoration, FantasyRealm progress, macro targeting,
PirateRealm long voyages, dartboard targeting, contextual songs, acquisition
limits, daily utility resources, native banish tracking, recurring cost
estimates, limited outfit rewards, exclusive-steal outfits and reachable
pickpocket reports. Resolved and stale notes were removed below; supporting
documents record the checks and limits. This list is not empty or complete.

The December 3 pass adds guarded CyberRealm free fights, complete Kiwi shop
input accounting, native Bastille score/command handling, prism-day Drip
guards, war exchange and Autumn-aton reports, and utility fixes for raid-log
parsing, hot-tub conservation, contextual boombox changes and zero-code Love
Potions. Completed implementation notes were removed; live acceptance,
measurements and the remaining implementation/research work stay below.

The December 4 code-only pass adds shared organ/cast/macro enforcement,
native banish costs and source holds, register-driven collection attempts and
source receipts, burning-leaf fights, contextual Photo Booth effects, ten
consumable tattoo mappings with funded acquisition, observed realm outcomes,
and a measured Fiesta target chooser. Changes are committed in both repos;
offline verification is recorded in the supporting documents. No live account
actions or acceptance claims are part of this pass. The remaining entries
below have not been declared complete.

- **Needs a live run** (section 1). Sacha granted exclusive ownership of the open session on December 3 and closed the GUI for the guarded runner. The turn-free follow-up refreshed six Museum rows (two now verified), captured the current Bastille leaderboard and checked the new reader. This does not establish unattended acceptance or the remaining encounter scenarios.
- **Needs measurements first** (section 7): the forced-noncombat comparisons, the audit's values, the Museum valuation, the seal-clubbing club and most missing route adapters all depend on figures nobody has measured yet.
- **Needs a mechanics or policy decision** (section 9): the remaining historical ideas do not define tested replacement behaviour. They remain research items rather than speculative default changes. Consumable tattoo-kit mapping and acquisition are implemented; trophies and outfit claims remain in section 3.

## 1. Check in the game first

These need the specific live scenario and its outcome, not just a successful compile.

- [ ] **December 4 worker acceptance.** Confirm the new reservation boundaries, leaf fights, Photo Booth effects, funded tattoo acquisition/use and observed realm outcomes in their real scenarios. The measured Fiesta chooser also needs fresh comparable full-chain values before allocating to an alternative. This pass was explicitly limited to code and offline checks. [daily script](daily-script.md), [IoTM route](iotm-route.md), [resource planner](resource-planner.md)

- [ ] **December 2–3 helper and adapter acceptance.** Check the changed daily resources, chosen yellow-ray preparation, banish tracking, limited outfit rewards, strange stalagmite, CyberRealm free fights, Bastille leaderboard-driven game stopping, prism-day hook, completed Cupid equipment sequence and long PirateRealm voyage in their actual scenarios. The Bastille reader and exhausted-game refusal passed live without playing; its game-stopping scenario needs fresh games. The prism hook needs a future liberation after applying the shared preferences. Offline fixtures and native-source checks are recorded in [daily-script.md](daily-script.md); they do not prove a live claim or voyage succeeded.
- [ ] **Completionism turn allocation.** The December 2 journal confirms a Leprecondo piece, three Heartstone letter gains, familiar equipment and one new locket monster. The locket required an interrupted attempt and a retry; 19 completion turns were charged across the phase. Measure the full 100-turn cap's cost to garbo before widening the sweep. [daily-script.md](daily-script.md#completionism)
- [ ] **Neverending Party hand-in (2026-12-01).** The snack and booze quests now wait to hand in until free turns would no longer be lost (`nepDelayTurnIn` in `nep.ash`). The 2026-12-01 run drew the Pay the DJ quest instead: dressed for Meat, it paid the DJ in 6 free fights and lost the other 4. The DJ quest now dresses for items until the free fights left could not pay what is owed, and stops after the free fights unless one more fight finishes it (`nepDJSelector`, `nepDJKeepGoing`). Check both on a live run. [daily-script.md](daily-script.md)
- [ ] **NPC resale stock (2026-12-01).** The ceiling is now 30 days of a 25% share of the mall's sales (`smm.spend.npcBufferDays`, `smm.spend.npcMarketShare`), down from a year of all of it. The first pass under it, on 2026-12-01, still bought 6,954 Bowls of Scorpions for 3,129,300 Meat, listed at 460 for a projected profit of 69,540 (2%): a high-volume item fills the ceiling. The December 3 refreshed shop snapshot still contains 6,954 copies; no later restock appears in the December 1–3 session logs. There is no demonstrated sell-through or realised profit yet. Check subsequent sales before treating this margin as useful cash return. [daily-spending.md](daily-spending.md#npc-resale-batches)
- [ ] **Beaten Up before a forced noncombat.** The cure after the June cleaver's Poetic Justice, and the refusal to launch a carrier while Beaten Up. [quality cycle 33](daily-script-quality-cycles.md)
- [ ] **Black Rose Garden guard.** Fixed in cycles 22 and 23; no run has reached the task through the adapter since. [quality cycles](daily-script-quality-cycles.md)
- [ ] **`diet.ash` later phases.** Phase 1 was confirmed live: 288 adventures for 89,073 Meat, without spending a turn. Verify turngen and finish through the unattended runner with reconciled purchases; manual later consumption does not establish the full sequence. [diet.md](diet.md)
- [ ] **The second batch of IoTM route workers** (`more.*` in `smmIotmRouteMore.ash`). [iotm-route.md](iotm-route.md)
- [ ] **Low-MP whole-day buff maintenance** (KoLUtils). The December 3 fix also bounds mood casts while above the reserve and disables arbitrary `lastChanceBurn` actions during bounded burning. Turn-free live checks preserved 46- and 45-MP reserves and restored settings; check that buffs stay up through a day that starts with little MP. [daily-script.md](daily-script.md)
- [ ] **Five unattended days in a row.** The acceptance milestone for `smmdaily`: no intervention, no unexplained failed task, reconciled spending. Re-score from those days. [daily-script-scorecard.md](daily-script-scorecard.md)

## 2. Account ownership and licence

Sacha confirmed on December 3 that the Tquilla session is available for this
task and closed the GUI normally. Live checks now use the existing exclusive
root/account lease and login-hook guards. Do not start a competing GUI or runner
while that lease is held.

The diet optimizer licence was settled on December 1: the repository stays
private; ask tehtmi before publishing. [LICENSING.md](../LICENSING.md)

## 3. Completionism

- [ ] **Trophies and outfit tattoos.** The December 4 implementation maps ten consumable IoTM tattoo kits, reports their permanent state/currency recipes, and supplies funded, reserve-aware route acquisition/use workers. Trophy discovery and outfit-based tattoo claims remain separate from those consumable kits. [Completion audit](iotm-completion-audit.md#tattoo-reading)
- [ ] **Leprecondo pieces out of reach.** Wartime zones wait for an ascension. Hobopolis and Dreadsylvania pieces need the clan dungeons. The sensory deprivation tank needs the Marinara Trench map.
- [ ] **Locket sweep reach.** The sweep only enters all-combat zones (`completionNoncombatZones` is off) and skips zones opened by using up an item. Widen it once a live run shows what is left.
- [ ] **Locket route carriers.** Broader conditional-drop evaluation. The December 3 pass evaluates every eligible available locket target before the bounded final plan, replacing the old twelve-target raw-loot shortlist. [iotm-route.md](iotm-route.md)
- [ ] **Sea maps no IoTM opens** (Marinara Trench, Dive Bar, Madness Reef, Skate Park). `completion.seamaps` (2026-12-03) buys them from Big Brother as sand dollars allow; on 2026-12-03 only the Anemone Mine map was bought and the Sea Monkees quest stood at step 7. Check on a live run that the buy works and how fast sand dollars come in. The rest of the sea quest (Mom, the Caliginous Abyss) is not automated; `smmUnrestricted.ash` aborts the sea grind only when no seahorse is tamed, and Starfish Sailor is.

## 4. The daily run (`smmdaily`)

From [daily-script.md](daily-script.md#not-built-yet) and the [scorecard](daily-script-scorecard.md).

- [ ] **Forced-noncombat measurements and carrier coverage.** The December 4 chooser compares dated, evidenced full-chain target values against the Rift baseline and automatically allocates remaining Fiesta Exits to the best eligible target. Fresh measurements are required before it changes the default route. Spikes/Avalanches retain their established Rift route until their different carrier costs have their own measured comparisons. [daily-script.md](daily-script.md#measured-forced-noncombat-selection-december-4)
- [ ] **Block a purchase before it happens.** Today's code and garbo still buy through KoLmafia's automatic buying and are checked afterwards. Direct buys and finished-item retrieval go through an adapter; implicit sourcing inside other native methods, unsupported creation methods, purchase URLs, delegated CLI commands and scripts, and recovery and crafting costs do not. [quality cycles](daily-script-quality-cycles.md#remaining-purchase-boundary-and-live-acceptance-work)
- [ ] **New implementations of the legacy tasks.** `day.open`, `mp.bootstrap`, `garbo`, completion and close tasks have new workers. The December 4 pass also adds FantasyRealm, PirateRealm, Daily Dungeon and Gingerbread workers with required-command and observed-endpoint checks; the other legacy task families retain their existing implementations.
- [ ] **Remaining planner coverage.** The December 4 pass adds diet/shared consumption enforcement, repository ASH casts, shared macro gates, native banish turn/fuel/fury costs, additional charge pools, per-target expiry and reusable exclusive banisher-source holds. Third-party native actions, a full encounter forecast for repeated combat/setup costs, and optimal horizon-dependent banish allocation still require models. [resource-planner.md](resource-planner.md)
- [ ] **Museum valuation**: the Meat price of a Museum place, liquidity values, garbo's price overrides file.
- [ ] **Values in the audit.** It lists unused daily resources with an owner for each, without a value. The values wait on the measurements in section 7.

## 5. Museum and collection

- [ ] **Four stale Museum rows.** The turn-free December 3 recheck verified porcelain candy dish and Dragonscale breastplate at rank 2. Beer lens (5,558 in case / 5,554 on Museum), drum machine (11,249 / 11,247), unremarkable duffel bag (5,064 / 5,063) and van key (5,216 / 5,215) remain stale. Recheck when the Museum catches up; their displayed ranks are not current evidence. [resource ledger](resource-ledger.md#museum-refresh-2026-12-02)
- [ ] **Collection boundaries and chains.** Audit legacy consumers outside the route and add collection-aware production/upgrade chains. The December 4 portfolio now allocates purchases/listings across multiple items without counting unrealized proceeds as cash. [collection-objective.md](collection-objective.md)
- [ ] **Partly filled gaps.** smmSpend cannot see how many copies a mall listing holds (no ASH API), so a Display Case gap may be bought only in part.

## 6. IoTM route

- [ ] **Items without an adapter**, newest first: shrunken head, Monodent wave and route-specific lightning allocation (the shared KoLUtils combat banisher is now implemented), Möbius ring, Cooler Yeti, Peace Turkey, then everything from August 2024 back that the route does not list. [iotm-route.md](iotm-route.md)
- [ ] **Parts left out of existing adapters**: Peridot accessory-swap valuation and Foresee Peril buffs (the first targeting worker uses an already equipped Peridot), TakerSpace workshed comparison, bat wings' other abilities, Sept-Ember fights. Peridot's selected-target win and the December 4 leaf-fight and contextual Photo Booth buff workers still need their live scenarios. [iotm-route.md](iotm-route.md)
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

**`smmAutomation.ash`**

- `smmConfirm()`: redirecting to the pirate unlocks is not built
- `wantVoteMonster()`: only guessing at the redirection outfit... can we calculate it
- `maximizerStringForDressup()`: the fiberglass foil (kept off for Turtle Tamers) might be useful against scaling foes
- `redirectionDelayLocation()`: zap wand
- `redirectionDelayLocation()`: hmm, wiki says it is a NC with a 5-7 turn delay, but i'm not so sure -- pretty sure this is a superlikely
- `redirectionDelayLocation()`: poop deck
- `realAdvLocation()`: figure out better things to do with lucky
- `maximizeStringForMeatDrop()`: add item-specific equips

**`smmConsult.ash`**

- `debuffMonsterRecords()`: figure best one ----- DOESN'T STAGGER
- `defaultAttack()`: if we take more damage than we heal
- `customScriptWithDefaultKillHelperTop()`: redo this WORKAROUND: KoL stats are not consistent with reality until we interact with the monster -- do that here before we get to the main debuff calculations
- `customScriptWithDefaultKillHelperTop()`: expected_damage() > the amount healed at the end of a fight

**`smmUnrestricted.ash`**

- kGB, pillkeeper, frosty hand (cargo pocket)
- `applyMummingBuffs()`: figure a fam to use hp, mys buffs
- `burnFax()`: figure out benefit from other fams
- `setupChoiceAdventures()`: jingle Bells TT buff bot buff
- `LOVprep()`: detect specific thrall that causes a problem
- `spikolodonSneak()`: which outfit is best for each free combat
- `grindJelly()`: make this more general, look for specific buffs
- `grindSpacegate()`: sniff value and switch based on that
- `getScarabBeatles()`: skateboard is equivalent to +100% PLUS all the existing drop bonuses
- `slimetubeWithDressup()`: automatic dressup could work in the early turns of the slime tube
- `dailyFishingGrind()`: automate sea quest

**KoLUtils `smmUtils.ash`**

- `postAdventure()`: could add one for familiar minigame completion
