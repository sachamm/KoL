# Executable daily IoTM route

The standing objective is **Museum rank #1 for each displayable item, accepting top ten as a milestone**. Meat funds collection purchases. See [the collection policy](collection-objective.md) for rank-aware valuation, protected stock, competing conversions and verified upward-only deposits.

`dailyGrind()` now invokes `smmIRDailyRoute(false,true)` after second breakfast and before legacy daily deeds. `dailyNoAdventureGrind()` invokes `smmIRDailyRoute(true,true)` at the same point. The existing older daily routines continue afterward.

The route builds executable candidates from current character state, solves their shared resource allocation with `smmResourcePlanner.ash`, executes the selected candidates newest first, and verifies each result. The model is regenerated only when something material changed (see *When the route replans*). A dependency such as a locket fight can carry a newer Sword ability; it is dated as that newer ability. Merely owning an item or having its counter in the planner does **not** mean every ability has an executor.

## When the route replans

A solved plan is a work queue, not a single step. After each worker the route compares real state with what the plan expected and keeps the remaining plan when they match. It regenerates and re-solves only when:

- the action failed or was blocked;
- a pool some candidate draws on holds more or less than the plan expected (extra Meat is ignored);
- a generator gate was crossed (adventures at 0 or below 3, HP below a third, MP below 30, drunkenness, Lucky!, Fishy), or the item/Meat drop modifiers, familiar weight, Sword target, garden layout or total non-case ownership of a valued item changed;
- the action changes prices or creates capacity the checks above cannot see: Interesting Coin and knucklebone purchases, the noodle summon, the TakerSpace collection and the leaf jump;
- the next queued cast can no longer be afforded;
- the queue is empty. This confirming pass picks up actions that ordinary loot made possible, and the run ends when it selects nothing.

Zone farming is one candidate covering all remaining paid turns, run as a single block; its worker still rechecks zone income before every turn. Repeated actions other than farming are planned one per pass, so they interleave across passes instead of running back to back. The run prints its action and planning-pass counts.

## Commands

```text
iotmroute plan       # server reads and current-price estimates; no workers
iotmroute plan-free  # exclude paid turns
iotmroute run        # execute, newest selected item first
iotmroute free       # execute free workers only
iotmroute status
iotmroute reset      # recover saved settings/lock after an interruption
```

Planning reads inventory, item descriptions, accessible locations, the existing rose garden and shops. It enters and leaves the garden/shop menus to inspect their actual forms. It does not play a baseball inning, cast a skill, consume a drink, purchase goods, replace the garden, or equip gear.

Execution requires sober unrestricted aftercore. It never opens packaged IoTMs automatically. `reset` requires the current combat/choice to be resolved and preserves actual daily usage and the route's paid-turn accounting.

## Economics and limits

The monetary component is **expected net Meat equivalent**: realizable sale proceeds for surplus, or avoided acquisition cost for copies still needed by a known Museum target. Separate rank-progress utility favors closing collection gaps. These are estimates, not booked sales or a guarantee of profit. Input items retain their sale opportunity cost. Paid adventures cost `smm.TurnValue` (the existing default is 5,000); ordinary combat has an additional configurable cost allowance. Cup drinks include liver opportunity cost. Zero-cost non-Meat utility has a small positive preference; the default collection-loss budget is zero. Collection expense is cumulative across workers and repeated runs in the same day/ascension; failed actions that actually consume resources still count.

Surplus sale estimates use autosell as a floor. A mall premium needs verified completed-sale data: the estimate is capped by the discounted listing, recent average and recent sale median. Demand uses 14 complete UTC dates, requires at least three selling dates and rejects a single-date spike above 80% of volume. The existing `smm.spend.minSales` filter also applies. Forecast capacity uses `smm.dailyGrind.liquidationDays` (default 7, at most 30) and `smm.econ.marketShare` (default 0.15, at most 0.25; [the shared model](daily-spending.md#expected-sales-q)), after all existing non-case copies, including storage/free pulls, shop and equipped copies. Beyond that capacity, new surplus receives only autosell value. Unknown demand also falls back to autosell. An untradeable output does not receive hypothetical conversion proceeds; an explicit conversion must be modeled separately. Consumed inputs keep their opportunity prices, and known needed Museum copies can retain their separate replacement value.

Mall and completed-sale lookups share the route's existing 150-lookup limit; completed-sale responses already fetched by spending policy are reused. The values are forecasts, not booked sales. Batch sizes stop at the first price/rank tier, and valued stock changes trigger replanning before later workers. The paid farming worker also rechecks zone value before each turn. Candidate totals are not a jointly optimized liquidation portfolio, so the report calls them a forecast score rather than realized or guaranteed net profit. Unmodeled conditional/unknown drops are excluded (complete locket models are supported below), and Sword candidates require simple known drop tables. Conservative limits can miss profitable opportunities, especially in a large locket collection or an unmodeled conversion chain.

The route has **no default cap** on paid adventures or on the number of workers per invocation: it runs until no profitable action is left or adventures run out. Because it runs before the older daily grinds, a profitable zone can take the adventures those grinds would have used. Set `smm.IR.maxPaidTurns` to limit actually spent paid adventures per day/ascension (cumulative across repeated runs), and `smm.IR.maxActions` to limit workers per invocation. It may spend fewer or none when prices and available encounters do not support a profitable action. An unexpectedly costly nominally free action records its actual cost and stops. Underwater/flooded paid adventures require Fishy; the route does not automate flooding.

Locket reminiscences supply encounters, not free fights. Ordinary locket fights, Sword seeding and Maiden blessings through the locket each reserve one paid adventure and include its turn value plus the combat-cost allowance. They are excluded from `free` and `plan-free`, and when the paid-turn budget is exhausted. The route records actual turns spent, including zero if a monster or combat effect makes the encounter free.

Examples of settings in Mafia's CLI:

```text
set smm.IR.enabled = false
set smm.IR.maxPaidTurns = 20   # unset = no cap
set smm.IR.maxActions = 200    # unset = no cap
set smm.IR.locations = The Oasis|The Skeleton Store
set smm.IR.saleDiscount = 0.8
set smm.IR.combatCost = 50
set smm.IR.mpValue = 1
set smm.IR.coinReserve = 10000000
set smm.IR.boneReserve = 0
set smm.IR.collectionBudget = 0
set smm.IR.bczCasts = 3
set smm.IR.substatValue = 1
set smm.IR.emberReserve = 0
set smm.IR.emberValue = 0
set smm.IR.leafCraftCap = 5
set smm.IR.leafReserve = 0
set smm.IR.kiwiBuyCap = 5
```

`smm.IR.keepItem.<item ID>` preserves that many physically owned ingredients. Cup and cooking candidates share ingredient capacities, free cooking capacity and organ capacity. The default Cup liver value is `max(0,6.17 * smm.TurnValue - 2850)`; override `smm.IR.liverValue` to match your diet.

Ordinary Interesting Coin purchases occur only above the reserve, never down to zero. `smm.IR.coinValue` prices each spent surplus coin's future value (default 0 after meeting the reserve). Set it above zero to include further compounding beyond the reserve. That policy is a user-configurable savings target, not a claim that surplus coins have no future value. With no explicit `coinReserve`, the default 10M is earmarked for the Gross Prophet target: once affordable, acquisition may spend that earmarked principal while retaining one coin. Requiring an additional 10M reserve would be impossible under the 16,777,215 item cap. Any explicitly configured reserve takes precedence. `grossProphetValue` in monetary mode and an explicitly set `coinEquipmentValue` are functional-goal premiums, never fictitious Museum progress or Meat sale proceeds; `coinValue` and the collection-loss budget still apply. Knucklebone familiar income is bounded by remaining daily redemption demand; it is not valued as unlimited daily-special stock.

## One shared garden slot

The garden slot is run by the **garden schedule** (`smmGarden.ash`, [garden plan](slot-plans/garden.md) 5.1, #593), not by the route. The slot does several jobs a day in a fixed order: `garden.open` (just before the route) takes a held crop or a missed day's crop first, then plants the rose for its maze census and the locket fights below, harvests rock, makes the mushroom visit (the day's free piranha plant fight, then the zero-turn Mushy Center choice) and the spade's digs, and plants tall grass for the paid fights. `smmGardenEnsureGrass()` puts tall grass back before `route.paid`, every garbo start and `crimbo.labyrinth`. `garden.close` plants the night's crop once the fighting is over. Seeds come back when you switch, and the game has no once-a-day limit on changing gardens (garden.md R1, R2): the old one-change-a-day guard, the 14-day hold and the route's own switch and harvest actions are gone. The schedule makes at most 10 verified swaps a day; one unconfirmed swap stops garden work for the day. `iotmroute run` and `iotmroute free` run `garden.open` first.

The route still evaluates **Black Rose, Rock, Mushroom, Tall Grass and Thanksgarden** with owned seeds and the planted crop, over `smm.IR.gardenHorizon` days (default 14), and prints each forecast for comparison only. Owned Pumpkin, Peppermint, Skeleton, Beer and Winter seeds are evaluated with Mafia's growth tables; an unrecognized crop is explicitly unpriced. The rose's workers fight and loot the planted maze; `gardenDaily.black_rose` supplies a forecast for a newly planted one.

**The rose locket fights** (#596): right after the census, `garden.open` reads the combat lover's locket and fights each reachable rose monster it lacks, with the locket on (`garden.photo`), then reads the locket again to confirm the photograph. When a missing monster stands behind another, the one in front is fought first. The rose garden ghost is immune to physical damage, so it is fought only when Saucestorm or Saucegeyser can finish it within the rounds, HP and unreserved MP; the combat script then casts it. The tearaway pants are worn for the rose golem. The fights have the mushroom visit's gate and free heals. Whatever is left of the maze is garbo's; a failed gate or fight is a note. KoLmafia's data lists the golem's drop as the black rose key, and `smmIRDropItem` corrects it to the black thorn key for the route's values.

**The mushroom rule** (garden.md 5.2) is a pure function of today's level, read from the Mushy Center's page, and the open top-ten gaps (`smmIRMushroomAction`): fertilize up to the gap that needs the fewest visits and pick there, else grow a colossal. With `smm.IR.mushroomBreakdown=true` (F7 question 3 approved) immense picks feed slab breakdowns while the slabs are not covered. The page wins over `mushroomGardenCropLevel` when it shows less, and a preference of 11 with an immense page means level 10 (fertilize, no pick). The visit needs adventures, sobriety, 30 MP and a third of HP; a free heal (bat wings, Cannelloni Cocoon, Tongue of the Walrus) is tried, never Meat, and an owed visit is retried in `nightcap.before`. The tearaway pants are worn for the plant until their daily adventure has come.

**The mushroom stock** (garden.md 5.2 and 5.2.1, #595) is handled once a day in `garden.open`, right after the visit. Before the visit the rankings of the mushroom sizes and the house are renewed when the target gap changes, and at least weekly. A size whose case, inventory, closet and storage copies together reach the next Museum place is deposited with the exact count, stored copies included (`smmSpendCloseCase`); a Museum pause or a `keepItem` copy still holds. Two parts stay off until Sacha's settings for the answers on #599 are in:

- **Breakdowns** (question 3) need `smm.IR.mushroomBreakdown=true` and `smm.IR.museumSpend.<ID>=true` for all of 10484 to 10488 (plump to colossal). Free-range ones are only used up with 10483 set as well. One mushroom is used at a time: today's pick, colossals past the one for sale (and one spare once the slabs are covered), and held immense ones past what their own top ten needs. An immense stops at the first open gap in the order bulky, plump, giant, free-range while slabs are wanted, at the largest open gap once they are covered, and at bulky while bulky's first place is open. Each result is checked: a use that changes nothing stops breakdowns for the day, and an unexpected one sets `smm.IR.mushroomBreakdown` to false.
- **The colossal's listing** needs `smm.IR.museumSell.10488=true`. One is kept in our mall shop at the recent sale price (at most the mall price, never more than 10% under it), without the portfolio's steady-market check: one recorded sale is enough. Our own ask follows the price down; a price set by hand stays. Under `smm.IR.colossalFloor` nothing is listed.

The manager disables native Softcore breakfast harvesting while the route is on, saving the prior preference. Disabling the IoTM route and running it or second breakfast restores that preference. The manager does not alter Hardcore garden preferences.

The garden schedule's settings (all optional):

```text
set smm.IR.gardenHeld = <crop>|<reason>|<yyyyMMdd>   a crop left planted on purpose
set smm.IR.gardenAbsence = <yyyyMMdd>                 a planned absence: rock, Thanksgarden or tall grass overnight
set smm.IR.gardenAscend = <yyyyMMdd>                  an ascension that day: pick the mushroom at any level
set smm.IR.mushroomBreakdown = true                   F7 question 3 approved: larger mushrooms may be used up
set smm.IR.museumSpend.<10484..10488> = true          the same approval for each size, plump to colossal (all five are needed)
set smm.IR.museumSell.10488 = true                    F7: colossals are for sale; one is kept in our shop
set smm.IR.colossalFloor = 181000                     the least to ask for a colossal (its breakdown's worth)
set smm.IR.museumSpend.9761 = true                    F7 question 5: use the fertilizer on the tall grass
set smm.IR.gardenGrassStop = true                     question 5's use stopped (also set by the schedule, once the stake is spent)
set smm.IR.gardenPatchStake = 400                     fertilizer patches approved without a Mu
set smm.IR.gardenPatchValue = 3900                    one tall grass patch without question 5
set smm.IR.gardenMasquerade = claimed|declined        the Mushroom Masquerade tattoo is settled
set smm.IR.gardenSlabTopTen = true|false              F7 question 1 keeps or gives up the slab's top ten (unset: none is deposited)
set smm.IR.gardenSlabsSell = false                    slabs no longer sell
set smm.IR.gardenRosePasses = <n>                     day passes approved in all (default none, ten at most)
set smm.IR.gardenLoamTrial = rock                     one homeowner's loam on fresh rock, once (default none)
```

**Fertilizer on the grass** (F7 question 5, approved 2026-12-25). With `smm.IR.museumSpend.9761=true`, `garden.open` uses the previous day's drops (three at most) on the tall grass, one patch at a time. Nothing buys any. While the use is on, fertilizer is never bought, listed or deposited, whatever its pause says. `smm.IR.gardenFertilizerPatches` counts `<patches>:<Mu>` for good. When the stake (400 patches) is spent without a Mu, the schedule sets `smm.IR.gardenGrassStop=true` and leaves a note; the fertilizer is then for sale. To go on after that, raise the stake and clear the stop. A Mu is never listed automatically: Sacha sells it by hand. `iotmroute status` and `gardenledger report` print the stake, and the report also shows the fertilizer used, the Mu harvested, and a Mu sale under 4,000,000 Meat, which should end the use (garden.md section 6).

**The grown rose maze** (garden.md 5.4, #597). A pressed black garden rose opens a rose maze beside whatever is planted. The schedule and the route both see it through `_blackRoseGardenToday`. While a pass is active `garden.open` plants no rose, tells garbo its rose tasks are done, records the maze in `smm.IR.gardenPassHistory` (`<date>:<age>:<points>:<fights>:<items>:<chests>`; a missed day restarts the age) and works its items and fights. A held rose is worked the same way before any other planting. **Nothing buys a pass, a loam or a key.** A pass on hand is used only while `gardenRosePasses` allows more than `gardenRosePassesUsed`, with `smm.IR.museumPause.12327=all` set, one a day and before anything is harvested. From day 5 a maze with four fights and no chest ends the passes. A chest is opened there only while passes are approved or `thornOutfitValue` is positive, and a key may be spent (`keepItem.12331=0`, `museumPause.12331=all`); this does not draw on `collectionBudget`. `smm.IR.gardenChests` keeps what each chest held. The loam trial records the plots' growth before and after in `smm.IR.gardenLoamResult` and clears its setting.

`smm.IR.gardenTestNight`, `smm.IR.gardenMushroomSize`, `smm.IR.gardenMushroomGap`, `smm.IR.gardenColossalAsk` and `smm.IR.gardenFertilizer` are the schedule's own state, kept across rollover. Its daily state is in `_smm.garden.*`, and it prints `SMM_GARDEN` lines for the garden ledger (#594). `iotmroute status` shows whether today's harvest is done, the schedule's swaps and why garden work stopped, if it did.

## Optional collection and utility policies

Default zero collection spending preserves sellable keys and does not invent resale values for unique equipment or buffs. To fund a goal, set a positive **daily** `collectionBudget` and a larger utility premium for that goal:

- `thornOutfitValue`: value of an attempt at a missing Black Thorn outfit piece. The pieces' Museum progress is added to it, a fifth of the four pieces' total, on the unmeasured assumption that the five chest results are equally likely. A chest consumes a real key and may give another reward; no missing-piece guarantee is assumed.
- `gardenBuffValue.<effect ID>`: value of the fountain's 1-Meat HP/MP-capacity buff or 1,000-Meat initiative buff. Fountain options are read from actual offered labels.
- `blessingValue.Physical/Hot/Cold/Spooky/Stench/Sleaze`: non-Meat value of a 50-turn blessing. Known native free fights compete with their ordinary familiar/Sword alternatives for the same encounter.
- `maidenSongValue`: value of the song's +ML while Maiden is active; its 50 MP is a cost.
- `acornValue.<EFFECT>`: explicit value of an otherwise unpriced terrain effect, using Mafia's effect keys such as `STUN`, `SEA_FRUIT` or `SEA_COWS`.
- `acornTarget.<location ID>.SNIFF` or `.BANISH`: a native monster name/ID. Banishing is permanent for that planting and never chooses an unsolicited target. Unsupported bosses, empty-zone banishes and ambiguous targets are rejected.

The six Maiden blessings are now registered centrally as `maiden.physical`, `maiden.hot`, `maiden.cold`, `maiden.spooky`, `maiden.stench`, and `maiden.sleaze`, so other scripts can reserve them with the existing shared planner.

## Current executor coverage, newest first

| Month/item | Executed policy | Remaining specialized abilities |
|---|---|---|
| 2027-01 pegasus petasus | No route worker or combat/gear automation yet ([#816](https://github.com/sachamm/KoL/issues/816)). Ownership and IoTM registries (`12530` `packaged pegasus petasus` -> `12531` `pegasus petasus`) are updated on KoLmafia `r29587`. | **Confirmed primary data (`r29587`):** hat, power `100`, `Moxie: +15`, `Moxie Experience: +4`, `Never Fumble`, `Hot Damage: +1`, `Avoid Attack: 1`, `Win initiative (almost) all the time`, `Occasionally get +1 Adventure after combat`, and equipped combat skill `Petasus Dash` (`7607`). **Provisional spading (unconfirmed in KoLmafia):** `Petasus Dash` reported as an `11/day` monster replacer at `~15%` max MP; non-free combat `+1 Adventure` proc schedule/cap pending upstream `kolmafia/kolmafia#4112`. Daily-pool tracking, hat-slot dressup selection (vs. displaced hats and redirect/free-fight exclusions), and `Petasus Dash` combat/replacement wiring wait on `#4112`. |
| 2026-12 Hell's Bell Choir | The route never installs it or sets its bells. Locket repeats of the overdressed demon get Feel Envy (below); its equipment is valued at the native drop rates otherwise. `smm.IR.swordSeedExclude` keeps the Sword of S Words off chosen monsters. | The first abdominous and boozehound repeats, which show whether their foods and drinks drop without the Choir, are fought with `smmdaily choir repeat`. The Choir itself is a workshed: see `slot-plans/workshed.md` and `daily-script.md`. |
| 2026-11 legendary acorndion | Existing item/bridge plantings plus profitable underground sniff/MP restoration; actual flooded terrain; explicit valued policies for all 24 skill/terrain combinations. Sniff waits for the modeled native target, and permanent banishing requires an explicit target. All plantings share remaining zone slots and daily charges. | Autonomous flooding, unverified fruit/sea-cow encounter rates, and replacing existing full planting sets. Unpriced effects need an explicit utility value and a funded collection budget. |
| 2026-10 black garden rose | Joint garden selection; parse blocked/live forms; collect recurring loot (including native `spleen` incense nodes), free fights, budgeted keyed outfit chests, fountain buffs/Lucky with actual input costs, and the puzzle's demon-name unlock through Grandpa. | Chest probabilities remain unknown; no promised missing-piece drop. Demon summoning, outfit tattoo, and spending loam for speculative maze growth are not automatic. |
| 2026-09 Meat Shield Maiden | Commanded blessings on known free garden or paid locket carriers; individual shared blessing pools, hit survival margin, actual buff confirmation, minimum-tier Tax Shield economics. Optional explicitly valued +ML song while Maiden is already active. | Deliberately taking dangerous hits for higher tiers. Mixed/ambiguous elemental attacks are excluded. Tiers describe the current 50-turn buff, not a permanent trained upgrade. |
| 2026-08 Interesting Coin | Daily goods, current inflationary-price resale, missing once-per-ascension equipment, and an earmarked Gross Prophet chrysalis acquisition. Museum mode retains the hatchling; monetary mode can use the explicit familiar acquisition/hatch policy. All purchases share one actual wallet and refresh inflation before replanning. Explicit reserves remain protected. | Tattoo ownership discovery/use and the drop-destroying coin kill. Existing owned tradeable chrysalis is preserved rather than consumed without a diet/collection opportunity-cost policy. |
| 2026-07 Cup of 13s | Select owned tradeable inputs using current Mafia tiers, actual jewels, available liver and input/diet opportunity costs. Require actual liver/adventure/jewel changes. | Optimizing the equipment's repeated booze drops and special drink effects. |
| 2026-06 Sword of S Words | Compare replacement loot against native loot and alternative familiars; reserve replacement capacity in the model. Seed an improved simple-drop target in a paid locket fight, checking the actual new target. | Full equipment-name optimization, conditional tables and deliberate chains of paid/copied encounters. |
| 2026-05 legendary pasta wand | Summon one batch of three noodles while Mafia reports a remaining daily cast; recheck before equipping and verify all three arrive. Cook positive-value size-one tradeable meals with physically owned ingredients and free cooking available. | Eating/digestion policy and thrall-specific extra encounters. |
| 2026-04 Baseball Diamond | Play existing full lineups using actual offered pitches; prefer useful drops/restoration/stats and avoid banish/tracking/+ML commitments. Verify completion, not merely entry. | Building a particular lineup and routing Curveball carriers. An unknown pitch set stops for manual completion because entry itself spends an inning. |
| 2026-03 Archaeologist's Spade | Compare conservative local/ancient loot against the minimum payout of the current zone's eligible random skeletons. All share eleven uses. Require a confirmed Mushroom Garden visit or an observed zone turn from a successful worker in this run. A restored `lastAdventure` alone leaves the digs for a later verified visit or garbo. An unconfirmed submission stops route digs for the day. | Buying a paid setup adventure solely for a dig target and bias-effect optimization. |
| 2026-02 Heartstone | Already-unlocked familiar-weight buff with an evaluated farming use; best available supported Lucky encounter after turn and MP costs. | Letter/word unlock routes, kills, banishes, stuns and attribute buffs. |
| 2026-01 legendary seal-clubbing club | Complete-evidence Across, delayed Next Week and Back in Time workers; see below. | Fresh full-chain valuation and exact menu/landing acceptance are required; no speculative account policy is installed. |
| 2025-12 Skeleton of Crimbo Past | Evaluate skeleton-carrier bone income; redeem unclaimed regular/daily-special goods above the bone reserve. Refresh actual shop stock first. | Campground-rest bone timing and long-term currency goals. |
| 2025-11 shrunken head | Opportunistic preparation on already scheduled locket/leaf carriers, using native seeded zombie weights and exact target wins. | Deliberate setup fights require a full-chain value. |
| 2025-10 blood cubic zirconia | The three item-making skills (blood thinner, spinal tapas, pheromone cocktail), limited to the first `bczCasts` cheap casts of each per day. Requires the product and the cast counter to increase, and stops a skill for the run if the measured substat loss is far above plan. | The six combat/buff skills, Refracted Gaze versus Sword loot, and a base-stat floor. The planned substat prices (11, 23, 37, then tenfold every three casts) are a reported schedule, not Mafia data. |
| 2025-09 Monodent of the Sea | Evidence-gated wave and bounded lightning blocks with breathing, Fishy, MP, native-zone and resource receipts. | Account forecasts and live acceptance. |
| 2025-08 Möbius ring | Fresh full-chain evidence can select an offered choice; otherwise use the neutral established option. | Account forecasts and live acceptance. |
| 2025-07 Cooler Yeti | Reserve-aware XP spending and sober drink preparation with scoped familiar/equipment. | Account diet and reward acceptance. |
| 2025-06 prismatic beret | Predict the exact replacement hat/outfit power; busk for guaranteed Meat and retain unpriced effects as additional benefits. | Outfit search for specific effects, Blasts and Boasts. |
| 2025-04 April Shower Thoughts shield | Collect daily wet-paper currency and require the actual collection flag. | Currency crafts and individual enhanced class-skill buff policies. |
| 2025-01 McHugeLarge duffel bag | Unpack the ski set once per ascension when no piece is owned; Avalanche uses the measured forced-noncombat pipeline. | Ski Plow and Slash valuation. |
| 2024-12 TakerSpace letter of Marque | Collect the daily delivery when it is the installed workshed; make saleable or collection products from the six supplies, which share the planner's `taker.*` pools. Supplies needed by the best product per day of deliveries are saved until it is affordable. Rollover-melting gear, the tattoo kit and the dinghy are excluded. | Fresh complete values compare owned worksheds before replacement; anchor-bomb use and consuming the food/booze have no automatic policy. |
| 2024-11 Peace Turkey | Native weight-based chance and known cycle drops participate in familiar comparisons. | No unmeasured future cycle rewards are booked. |
| 2024-10 Clan Photo Booth | Collect one of eleven props, valued for sale or Museum progress, under the shared three-prop daily cap. Requires a VIP key and an installed clan booth; a personal unopened crate does not qualify. Each claim verifies the exact item/counter increase and unchanged turns, adventures and Meat. | Native effect claims also follow the explicit encounter-rate mood or missing-MP context; see below. |
| 2024-10 bat wings | Observed recovery; profitable selected-target Swoop and conservative whole-kill Cauldron alternatives share native charges. | Exploration abilities remain with legacy routines. |
| 2024-09 Sept-Ember Censer | Read today's balance, then spend embers above `emberReserve` on products that sell or close a Museum gap. Requires the item and a lower balance. | The owned-surplus Hulk fight is implemented below; structural ember use and mouthwash as a levelling tool have no route valuation. Untradeable gear is bought only for a known Museum gap. |
| 2024-06 Mini Kiwi | Trade owned ingredients at the Kiwi Kwiki Mart, including one kiwi plus one vodka for a mini kiwitini, up to `kiwiBuyCap` (default 5) a day, when the product's sale or Museum value justifies the inputs. | Consuming products, and familiar choice beyond the existing combat comparison. |
| 2024-05 Mayam Calendar | Complete remaining-day evidence can replace the established ring plan; shared per-symbol costs and native reward receipts. | Account forecasts and live acceptance. |
| 2023-11 A Guide to Burning Leaves | The free daily jump; up to `leafCraftCap` leaf conversions per day into tradeable products, honouring Mafia's daily limits. Leaves are a Museum item: with unknown or unmet rankings they are held until `museumCopyValue.11341` prices them. | Bounded leaf monsters and tattoo-leaf acquisition/use are implemented. Ant egg and quest gear have no automatic route valuation. |
| 2023-07 2002 Mr. Store Catalog | Allocate already collected credits across all native store rows, using shared credit costs and sale or Museum values. Claims verify exact item and credit changes and unchanged turns, adventures and Meat. The legacy close-out uses the same solver instead of always buying cookie sheets. | Collecting unclaimed credits remains with existing breakfast/login behaviour. |
| 2022-02 combat lover's locket | Up to three identified paid carriers, evaluated against native/Sword loot and alternative familiars, including turn and combat costs. A repeated target cannot be simultaneously booked as both ordinary fight and Sword seed. | All available targets are evaluated, with dated source-specific conditional-drop models; global selection is bounded and unknown conditions remain unpriced. |

The second batch lives in `smmIotmRouteMore.ash` (`more.*` workers). Its mechanics come from the local Mafia source. The December 3 Photo Booth tests pass ten offline checks; the leased live inspection verified installed access and refusal at three used props, with zero turns, adventures or Meat spent. A successful fresh prop claim and the other second-batch workers still need their live scenarios.

Identical copies are batched. Legendary pasta cooking, TakerSpace and burning-leaf creation, Sept-Ember purchases and Mini Kiwi trades are planned as one action with a quantity (shown as `x3`) and run as a single worker call (`create(3, …)` / `buy(…, 3, …)`) instead of one planning pass and one worker per copy. A batch only covers copies that are worth the same: under Museum pricing it stops where the product's value changes (top-ten milestone reached, #1 goal met, surplus sold at sale price) or where an ingredient stops being surplus and starts eating into Museum stock. The copies beyond that boundary are planned at their own value by the next planning pass. When two queued actions share an ingredient, the route replans after the first so the second is priced on what is left. The worker first asks for the whole batch in one request; recipes that only make one copy per request (or stop short) are then topped up one copy at a time until a request adds nothing. A batch that still ends with fewer copies than planned is recorded as not achieved and blocked for the run; daily counters record the copies that actually arrived. The leaf and kiwi daily caps are shared pools (`route.leafCrafts`, `route.kiwiBuys`), so a plan cannot exceed them across products, and `leafReserve` is held out of the leaf pool. Inflation-priced Interesting Coin purchases, zirconia casts and once-a-day knucklebone goods are not batched: every copy changes the next one's price or is limited to one.

Shop prices use `smmIRShopPrice`: `buy_price()` returns 0 for coinmasters defined by shop rows, which had left the Interesting Coin and knucklebone purchases without candidates.

Every planned action prints a `why:` line (the economic or Museum reasoning: gain, cost, shared pools, and whether the product is kept for rank or sold) and an `expected result:` line, plus a `then:` line saying what happens to the product (Display Case for rank, held pending rankings, or surplus for you to sell) and flagging food, drink, spleen, potion, combat and equipment items worth keeping on hand via `smm.IR.keepItem.<id>`. When the action runs, the route prints `achieved:` or `NOT achieved` against that expectation. Adapters set `work.why` and `work.expect` explicitly; actions that don't get a generated explanation from their benefit, cost and pool figures.

The items without an adapter were compared in [#172](https://github.com/sachamm/KoL/issues/172) (see [the comparison](#opportunity-cost-and-owner-comparison-172)); the rest are tracked in [#173](https://github.com/sachamm/KoL/issues/173). Monodent acceptance is tracked in [#155](https://github.com/sachamm/KoL/issues/155). Other items in the 2016-09–2027-01 registry retain their research and existing daily automation. This execution layer does not claim complete automation of all 123 non-clan monthly offerings. Add further generators/workers in reverse release order, with verified prerequisites, explicit shared costs and actual-result checks.

## Resource ownership, combat and recovery

The solver respects current-epoch reservations belonging to other scripts. Each worker runs under owner `iotm.route`, inside `smmRPBegin`/`smmRPFinish`; only observed counter changes decrement that owner's existing holds. Route-local ingredient, currency, organ, carrier and turn capacities are freshly rebuilt rather than written as fake Mafia usage properties. This is synchronous execution, not a reservation protocol for independent concurrent Mafia processes.

The dedicated `smm-iotm-route.ccs` invokes the existing damage/survival strategy through `smmIotmCombat.ash`. It bypasses the broader routine's optional replacements, banishes, item uses and instakills. A queued acorn/Sword intent is checked against the actual foe and current skill availability; queuing is never recorded as successful use.

Workers restore equipment and familiar equipment when the encounter is finished. The outer route saves/restores CCS, battle action, autoattack, mood, adventure hooks, familiar script, recovery and automatic-purchase settings. Mall/NPC/coinmaster/stash/shop acquisition is disabled while workers run; existing preferences for retrieving owned closet/storage items are retained. Saved settings can be recovered with `reset` following a hard interruption. An unfinished encounter or defeat stops the route; gear restoration waits until that encounter can be resolved. The next executing route call (or catalog close-out) then restores the saved outfit itself when no route is active and no encounter is open, so a worker that ended inside a choice does not block later calls; with an encounter still open it stops as before. The Peridot worker enters its zone with a direct request: when that lands on an ordinary choice, it takes the option KoLmafia is set to take and leaves an unconfigured choice open.

Only a defeat during a worker counts as that worker's defeat (Beaten Up grew while it ran). Beaten Up left over from before the route is noted in the plan; candidates that can fight (a named monster or zone, or paid turns) are not generated until it is gone, and the other actions run.

The receipt is Mafia's `data/smm-iotm-route-last.txt`: attempted action IDs, confirmed success, actual paid turns, direct Meat delta, adventures gained, and confirmed Display Case transfers. `REPLAN` lines give the reason for each new planning pass and the final `SUMMARY` line counts actions and passes. Loot may be retained/placed rather than sold, so direct Meat receipts do not equal avoided collection purchases or non-cash rank utility. Consult Mafia's session log for item drops. A failed worker is blocked for the rest of that invocation; it cannot loop indefinitely on a stale flag.

## Validation

### Burning-leaf jump

The 2026-12-02 correction selects the option labelled `Jump in the Flames` from
the current choice, rather than submitting option 2 without checking it. The
worker leaves if no jump is offered and never burns leaves to enable one. A
successful jump must increase Aura of Fire and set `_leavesJumped`; it produces
no inflammable leaves. Offline cases cover absent, unrelated and offered
options. The official [request tests](https://github.com/kolmafia/kolmafia/blob/main/src/test/java/net/sourceforge/kolmafia/request/concoction/BurningLeavesRequestTest.java)
and [jump response](https://github.com/kolmafia/kolmafia/blob/main/src/test/root/request/test_choice_burning_leaves_just_jumped.html)
establish option 2 and the buff. The live check on December 2 confirmed the
button and the zero-stoke refusal: "The fire is barely burning, maybe jump in
later?" Neither turns nor leaves were spent. Planning and execution now require
`_leavesBurned > 0` as well as an unused jump, so an unstoked fire is skipped
without consuming protected leaves. A stoked fire still requires the actual
offered jump and an observed buff increase; no minimum positive stoke is assumed
to guarantee success. Eight offline cases cover these checks.

`fixes/iotm-route/run-tests.sh` compiles all production entry points and the full daily automation against the installed Mafia jar in an isolated runtime. It uses a fake HTTP client that rejects unexpected requests; no account login or live adventure is used. Real Mafia rose-garden, campground and Cup HTML fixtures exercise parsing. Additional tests cover blocked nodes, all five owned garden alternatives, harvest-versus-grow decisions, shared-slot gating, breakfast ownership, terrain changes, targeted plant economics, blessing reservations and persistent collection spending. The shared allocator regressions and thirty independently enumerated allocation models also run against the updated planner. Regressions cover Sword replacement accounting, shared input quantities, newest-first execution, cumulative/free turn budgets, failed casts, partially consumed failed actions, reservation preservation, receipts, and configuration restoration. Live economic outcomes remain dependent on prices, RNG, gear and encounter state.

### Mixed-ingredient Kiwi trades (December 3)

The generator reads the entire native `sell_cost` row rather than treating
every row as a single kiwi price. Each ingredient is valued and charged to its
own shared inventory pool, including vodka for the mini kiwitini. Batching
stops at either input's stock, reserve or valuation boundary. No ingredient is
acquired implicitly. The worker rejects a recipe changed since planning,
rechecks the shared daily cap and spirits' once-a-day limit, and verifies the
exact output increase and every input decrease. Partial outputs still count
against the local cap before the failed action is blocked. Seventeen logged-out
checks cover native recipe data, stale/invalid rows, missing stock and caps;
these run in `tests/smmdaily-tests.sh`. Actual shop trades still need the live
adapter acceptance tracked in [#156](https://github.com/sachamm/KoL/issues/156).

The toy Cupid bow now has a collection worker for familiars whose equipment
has a known Museum gap. A sequence budgets all one-to-five remaining fights,
compares native loot with that familiar and bow at an accessible all-combat
land zone, and charges every allowed paid turn. It only succeeds when the
native daily familiar list changes and the exact equipment arrives. Interrupted
charging retains the actual counter but earns no invented equipment receipt.
A completed sequence forces replanning before another familiar is selected.
Overdrunk characters, underwater/noncombat zones, unavailable equipment and
insufficient turn budgets are excluded. Fourteen offline cases pass. The leased live overdrunk check rejected the
generator and worker without changing turns, adventures, Meat, MP, familiar
or charging progress. A completed sober sequence still needs live acceptance. Five-fight charging and daily per-familiar limits agree with
[libram's native-property helper](https://github.com/loathers/libram/blob/main/src/resources/2025/ToyCupidBow.ts).

Ordinary locket and Sword-seed generation now evaluate every eligible available
target rather than stopping after twelve ranked by raw loot. The final shared
route still retains at most sixty candidates and uses bounded solving; this
does not claim a globally exhaustive portfolio or complete conditional-drop
knowledge.

The December 3 verification pass ran 73 isolated CLI invocations, including
46 case scripts with 2,120 assertions; every compile, expected refusal,
rollover/fence check and static assertion passed. KoLUtils separately passed
145 mechanics checks. Logs remain outside Git in the task runtime.

Collection gear at the Spacegate Fabrication Facility and SpinMaster lathe
now uses exact native item currencies, including each special lathe wood.
Candidates require a known Museum gap, shop access and owned surplus inputs;
the route prices their opportunity cost and shares inventory pools with other
conversions. Recipes are frozen in the plan and rechecked before buying.
The worker confirms the exact gear and input changes and unchanged turns,
adventures, Meat and MP. It excludes property/Meat currencies, tattoo units
and other non-equipment goods. Existing Sept-Ember and Mini Kiwi gear rows
already use the collection policy. Eleven new offline cases pass, including
special woods and the 3,000-research insignia; all seventeen Kiwi input cases
still pass after sharing the physical-recipe validation.

KoLUtils now supplies the Monodent lightning banisher to shared combat users:
eleven charges, one replaceable slot until rollover, and the entire paid-turn
cost. It is kept behind free sources, requires the owned weapon and respects
reservations. The live zero-budget check confirmed eleven charges and a 4,500
modeled turn cost with no resource or equipment changes. It did not cast a
bolt. KoLUtils passes 154 mechanics checks; the 140 daily-core, 39 consult,
57 dressup and 14 Cupid checks also pass against the new selector.
The leased live survey found eight displayable equipment rows with known
rankings, two payable from surplus and one generated candidate. Its stale
recipe refusal left the full inventory, turns, adventures, Meat and MP
unchanged. The expanded regression run passed all 74 CLI invocations.
A follow-up using the exact tested scripts and shared allocator identified
that candidate as a hemlock helm: one Dreadsylvanian hemlock valued at 120,000
Meat, zero cash reward, and 750 collection utility. With the configured
collection-loss budget at zero, it selected no purchase. The full inventory
and all turn, adventure, Meat and MP boundaries remained unchanged. This
validates live allocation/refusal; it does not claim a completed gear trade.

The December 3 guarded state check also measured the Möbius ring's native
availability: twelve encounters used and one more turn until the next
noncombat can occur. It did not open or consume a choice. Native choices
shuffle option numbers and pair rewards with later timeline changes; some
include damage, debuffs or item/Meat costs. The implementation must use the
offered labels and value those consequences. Sources: KoLmafia's
[availability calculation](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/textui/RuntimeLibrary.java)
and [choice descriptions](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/session/ChoiceAdventures.java).

The first Peridot targeting worker uses an already equipped Peridot of Peril,
so its forecast uses the actual outfit and familiar. It evaluates ordinary
positive-rate copyable, nonboss targets in the configured reachable land
zones with native wanderer support. Each zone has one shared daily selection;
every candidate charges one paid turn and the configured combat cost. Known
eligible Museum drop progress uses the existing collection budget. It neither
acquires an accessory nor assumes which equipped item a swap would displace.

Execution enters the exact zone without the legacy redirect, pauses choice
1557, verifies the target's actual hidden form field, and selects that monster.
Success requires the target's win page, native zone-use flag and at most one
paid turn. Unexpected combat is resolved but cannot confirm the requested
target. An unselected Peridot choice exits through "I choose peace"; the saved
choice preference and autoattack are restored. Lucky or pending forced noncombats,
overdrunkenness, underwater/wave zones, missing equipment and insufficient
turn capacity refuse before entry. Fifteen checks cover identifiers, native
form-field shapes, missing-source refusal and competing targets' shared zone
budget. A selected-target win needs a sober live run. Accessory swaps and the
separate Foresee Peril buffs need their own valuation.

The guarded December 3 live refusal confirmed an owned, unequipped Peridot
and the already-overdrunk account: no candidates or encounter were started.
The full inventory, equipment, familiar, zone-use/Foresee counters, autoattack,
choice setting, MP, Meat, adventures and turns stayed unchanged. The full
77-invocation suite passed; the 15 focused checks and live-script compilation
were repeated after the final Lucky/familiar consistency guards.

Peace Turkey's native fixtures confirm an eight-step action cycle: whirled
peas, olive, HP/MP restoration, Helping Fingers, whirled peas, piece of cake,
slap and tickle, then a peace shooter. All five physical products are
tradeable in native item data. The December 1–3 account session logs provide
no observed Turkey cycle, so these fixtures establish outcomes rather than
an activation rate or expected per-turn cash return. Sources:
[native progression parser](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/request/FightRequest.java)
and [cycle fixtures](https://github.com/kolmafia/kolmafia/tree/main/src/test/root/request).

Mechanics follow Libram's
[Peridot helper](https://github.com/loathers/libram/blob/main/src/resources/2025/PeridotOfPeril.ts)
and KoLmafia's
[native zone-choice fixture](https://github.com/kolmafia/kolmafia/blob/main/src/test/root/request/test_choice_peridot_zone.html).

### Burning-leaf fights (December 4)

The route values the three native free encounters: 11 leaves for a flaming
leaflet, 111 for a flaming monstera and 666 for a leaviathan. All share the
native five-fight daily pool and compete with leaf crafting for owned leaves.
The installed campground guide, reservations, leaf/Museum reserves, readiness,
full input opportunity cost and combat allowance all apply. Unknown ranged
multi-drops receive no forecast credit. One worker runs per plan step.

Success requires the exact monster's win, one native counter increment,
reconciled leaf consumption after the actual page's leaf rewards, unchanged
turns/adventures, no net cash loss, and no unfinished encounter. A failure
blocks that worker and records actual expenditure. Fourteen leaf regressions
and daily compilation pass offline; no live encounter was attempted.

Mechanics are from KoLmafia's
[BurningLeavesRequest](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/request/concoction/BurningLeavesRequest.java)
and [native monster data](https://github.com/kolmafia/kolmafia/blob/main/src/main/resources/data/monsters.txt).

### Contextual Photo Booth effects (December 4)

Effects have their own three-charge native pool, separate from props. An
explicit `-combat` mood chooses Wild and Westy; `+combat` chooses Towering
Muscles. Without either request, missing MP chooses Spaced Out. Contradictory
rate moods, no adventures, an already active chosen effect or an active
opposing rate effect leave the charge unused. `smm.IR.photoEffect` can select
`wild`, `tower`, `space`, or `off` explicitly.

These are free contextual utility, with no invented cash return. Each claim
requires an installed booth and VIP key, honors charge reservations, checks
the context again, verifies at least 50 additional effect turns and one native
charge, and requires unchanged turns, adventures and Meat. The turn count is a
minimum because KoLmafia's own count can trail the game's (an effect it had
counted off may still hold a turn); MP is no cost of the claim and is not
checked. Changed effects force replanning. Twenty-two Photo Booth checks pass offline; no live claim was
made. Native command and effect mappings follow
[PhotoBoothCommand](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/textui/command/PhotoBoothCommand.java)
and [ChoiceAdventures](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/session/ChoiceAdventures.java).

## Cooler Yeti and Peace Turkey (December 4)

Cooler Yeti joins the route's familiar comparison using Mafia's native fairy
modifiers. Diet execution also spends surplus XP immediately before a sober,
non-speakeasy phase 1/2 drink. It saves the once-daily cold preparation for the
largest modeled eligible drink in that execution; otherwise it can prepare the
100-turn Looking Cool effect when fewer than 50 turns remain and at least 25
adventures are available. Late/rollover drinks are excluded so the nightcap's
adventure bounds are not silently changed. Existing preparations are preserved.
The worker retains at least 400 XP (base weight 20), honors a larger
`smm.IR.yetiXpReserve` and other owners' `yeti.xp` holds, checks menu labels and
costs, verifies the native mode and exact XP loss, and restores the familiar.
`smm.IR.yeti=false` disables preparation. No XP-training profit is assumed.

Peace Turkey is offered to the noncombat maximizer alongside Disgeist. Combat
loadout comparison prices only its next known pea/cake/shooter outcome at
`(24 + sqrt(weight)) / 100`, clamped to one. Random olives/cocktails, healing
and its damage buff have no speculative cash premium. Its known products are
included in source receipts, and a selected Turkey forces a fresh comparison
after its encounter. These formulas and cycle indices follow native
`FightRequest` tracking and [the original mechanics analysis](https://loathers.net/analysis/2024-11-peace-turkey/).
Yeti menu costs/modes follow native choice 1560 and
[the familiar's mechanics analysis](https://loathers.net/analysis/2025-07-cooler-yeti/).
The diet fixture passes 118 checks and the route body fixture 18; both new
workers remain subject to the shared live-acceptance issue [#155](https://github.com/sachamm/KoL/issues/155).

## Peridot accessory comparison (December 4)

The targeting generator compares each owned accessory slot using native
`speculate`, which calculates the full prospective outfit locally without
acquiring or equipping gear. Expected loot and Meat include the displaced
accessory's full modifier change and native set bonuses. Swaps that change
monster level, combat rate or familiar weight, or lower the modeled defensive
and attack modifiers, are excluded rather than assigned a guessed combat cost.
The worker re-quotes the exact slot and prior item, equips only the quoted
Peridot, verifies the predicted drop modifiers, and relies on the route's
persistent equipment restoration. The 20-check Peridot fixture covers refusal
and comparison gates; live swap/selection acceptance stays in the common entry.
Native source: `SpeculateCommand` and `Speculation`.

The old "Foresee Peril buffs" note was incorrect. Native choice 1558 sends
fruit to another player and explicitly rejects foreseeing your own peril; it
is not a self-buff source. There is no automatic gifting worker. See
[ChoiceControl](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/session/ChoiceControl.java)
and [the original item analysis](https://loathers.net/analysis/2025-05-peridot/).

## Shrunken-head preparation (December 4)

The route can carry reanimation on an already selected ordinary locket or
burning-leaf fight. It compares the native path-seeded zombie weights of named
scheduled carriers, defaults to the strongest Meat bonus, and requires at least
30% (`smm.IR.headFocus=item` changes the focus; `headMinBonus` changes the floor).
It preserves any existing living zombie. The head must be owned in inventory,
the offhand empty and the weapon one-handed; no paid setup turn, acquisition,
Sword replacement or displaced-offhand value is assumed. The one-shot combat
intent names the exact monster, and the normal persistent outfit restoration
applies. `smm.IR.head=false` disables this optional preparation.

After combat it checks the native monster/HP receipt and reports the actual
abilities. Future bonus income, zombie lifetime and collapse loot are not
booked as cash or used to justify another fight. The 24-check route body
fixture includes the native swamp-owl seeded-weight example, invalid carriers,
replacement refusal and inactive-route intent refusal. Sources:
[ShrunkenHeadDatabase](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/persistence/ShrunkenHeadDatabase.java),
`FightRequest`, and [the original mechanics analysis](https://www.loathers.net/analysis/2025-11-shrunken-head/).

## Evidenced workshed comparison (December 4)

The daily and direct unrestricted paths share `smmWorksheds.ash`. Without a
values file, they preserve the established Asdon-to-owned-train behavior.
With `smm.workshed.valuesFile` set, the selector compares owned inventory/closet
train, TakerSpace and Asdon installations against a required installed baseline.
Every row must match the current remaining-adventure horizon and
`smmWorkshedContext()`, carry an evidence label and a past measurement timestamp,
and be no older than `smm.workshed.maxAgeDays` (30 by default, capped at 365).
Ties preserve the installed workshed; missing baseline evidence holds the change.

The tab-separated map has fields `item`, `horizon`, `net`, `measured`, `evidence`,
`context`. `net` is full-chain marginal economic value, including setup,
conversion inputs, displaced returns and retained collection copies, not gross
revenue. Asdon alternatives include the common configured Driving Observantly
preparation. The context records player/path, installed workshed/change flag,
Taker delivery/supplies and train configuration/position. Obtain the exact key
with `ash print(smmWorkshedContext());` from a script importing the module.
No synthetic forecast file is installed as account policy.

Before replacing TakerSpace the delivery must already be collected. Workers
recheck the selection after preparation, transfer only an owned closet item,
and require the installed item, native daily-change flag, unchanged adventures,
turns and installation cash. The workshed task now uses the observed worker.
The realm/workshed fixture passes 20 checks. Comparable account measurements
and live acceptance remain in the shared measurement/acceptance entries.

## Möbius timeline choices (December 4)

Route zone entry and Peridot targeting now handle choice 1562 by its current
labels. The neutral "I'm not messing with the timeline!" is identified from
the menu, not a presumed shuffled option number. A free interruption is
resolved before at most one retry of the planned encounter; no fishing loop is
added and the ring is not equipped at an invented accessory/encounter value.

`smm.IR.mobiusValuesFile` can supply evidenced alternatives relative to the
neutral baseline. Its tab-separated map fields are `label`, `before`, `after`,
`horizon`, `net`, `measured`, `evidence`, `context`, `product`, `quantity`, `buff`,
`duration`, `meat`, `adventures`, `remember`. The state/horizon must match exactly;
context comes from `smmMobiusContext()` while the choice is pending and includes
stock certificates, memory charges, today's cops and the full offered label
set. Net value covers future effects, delayed consequences, changed ring
modifiers and displaced returns. It is not just the immediate item price.
The default maximum age is 30 days (`smm.IR.mobiusMaxAgeDays`, capped at 365).
No real account forecast file is created by offline tests. The nap and the alarm
also get rows from recorded uses, without a file; see
[measured-values.md](measured-values.md). `after` may be -1 when the Paradoxicity
step is not known; it is then not checked.

Without a fresh positive comparison the handler preserves the timeline. Paid
cash/adventure alternatives, ambiguous labels and incomplete reward metadata
are excluded. Execution verifies the same game day, free choice completion,
expected Paradoxicity and exact declared item/effect/cash/adventure/memory
changes. A mismatch stops the worker for review; forecast value is not booked
as realized income. Native source: `ChoiceAdventures` dynamic label spoilers and
`ChoiceControl` timeline tracking. The forced-choice fixture covers shuffled
labels, horizon/state changes, cost refusal and unavailable evidence.

## Monodent wave and lightning blocks (December 4)

`smmIotmSea.ash` adds optional evidence-gated workers while the Monodent and
required familiar/accessory are already equipped. Neither invents an account
valuation or acquires setup. Set `smm.IR.seaValuesFile` to a tab-separated map
with fields `id`, `zone`, `foe`, `horizon`, `net`, `measured`, `evidence`,
`context`, `mp`, `complete`. IDs start with `wave.` or `lightning.`; context is
`smmIRSeaContext()`. Rows require explicit full-chain completion, nonnegative
full-block MP, fresh evidence (30 days by default, `seaMaxAgeDays`) and positive
marginal net value. Net includes paid encounters, setup, displaced equipment,
banisher replacement, lost drops and all subsequent underwater costs. It is a
forecast score, never booked income. No account values file is installed.

Wave setup requires Fishy and player/familiar breathing for all remaining
adventures, and an exact horizon equal to that count. Before the cast it checks
the server's last-adventure link in a fresh character pane, then verifies the
native used flag and flooded zone without cash, MP or turn changes. The flood
cannot be undone that day. Route zone entry and income forecasts refuse flooded
or underwater zones when their breathing/Fishy coverage has expired; external
scripts retain their own policies.

Lightning targets a currently offered Peridot monster (excluding bosses,
uncopyable monsters, and native `NOBANISH` encounters via
`smmIRSeaLightningTarget()` in `smmIotmSea.ash` and `smmIRCombatPrefix()` in
`smmIotmRoute.ash`), requires an observed
winning fight, one native lightning use and the target's active banish, then
executes only the declared bounded farming block. Shared MP, paid turns,
lightning, source overwrite permission and the zone's Peridot use all compete
with other candidates. Each follow-up encounter rechecks health, MP, turn
budget and positive native farming income. Combat intent is cleared on every
exit. Wave readiness also permits `$familiar[none]` consistently with
`smmIotmRouteCore.ash`. The route body fixture covers native character-pane
markup, incomplete/invalid forecasts, `NOBANISH`/boss/uncopyable lightning
refusals, and logged-out wave/lightning refusal. Native sources:
`CharPaneRequest`, `ChoiceControl` choice 1566 and `FightRequest` skill 7568.

## Bat-wing combat abilities (December 4)

When bat wings are already equipped, the route allocates Swoop to the most
valuable named locket, leaf or Peridot fight still in its selected queue. It
uses one ordinary native pickpocket attempt as a conservative value floor for
the boosted duplicate, including the one-item probability limit. It does not
subtract the normal death drop. Unknown conditional, fixed and accordion tables
are excluded. The default minimum is 50 Meat of forecast reward
(`smm.IR.swoopMinValue`); `smm.IR.swoop=false` disables it. No extra encounter,
equipment swap or guessed turn saving is scheduled. The first-round combat
gate checks the exact target, actual health and shared charge permission, then
clears its one-shot intent. Lease reconciliation records the native charge
change rather than assuming a successful steal or sale.

The regular consult now compares Summon Cauldron of Bats against a selected
paid spell kill. It uses the published physical and spooky components, ignores
the favorable group multiplier and positive spell bonuses, excludes negative
spell modifiers, and requires no more rounds, a lower total MP cost, survival,
timeout safety and sufficient unreserved charges for the entire kill. It does
not replace free weapon attacks or special hobo/instant-kill policies. The
combat fixture passes 62 checks and the route body fixture 35. Mechanics follow
[the original bat-wings analysis](https://www.loathers.net/analysis/2024-10-bat-wings/)
and native `FightRequest`/daily-limit counters. Acceptance is tracked in [#155](https://github.com/sachamm/KoL/issues/155).

## Sept-Ember Hulk collection fight (December 4)

The Hulk worker uses an already owned surplus miniature, retaining Museum and
operating copies. It reserves one paid turn and the single native daily use,
charges the miniature's opportunity cost plus the full turn/combat allowance,
and requires a funded collection-loss budget when the return is negative. A
missing Emberiza Aureola adds proportional familiar-completion utility until
21 hunks are held; this utility is not income. Protected inputs are never bought
or consumed implicitly. The existing ember shop allocator remains responsible
for owned currency purchases and reprices after changes.

The worker requires a confirmed win against the actual Embering Hulk, one
miniature consumed, at least one new hunk, a clean encounter and at most one
paid turn. `_emberingHulkFought` alone cannot confirm success: native
`UseItemRequest` sets it even when an attempted use does not start a fight.
The body fixture passes 38 checks, including logged-out refusal, explicit
source receipts and native paid/noncopyable monster metadata.

The old Septapus-fight note was inaccurate. The native item table defines the
Septapus summoning charm as a combat item, and the native monster table has no
Septapus encounter. It is not an item-started daily fight adapter. Structural
ember use and mouthwash leveling remain separate from the implemented shop
allocator and Hulk worker. Sources: native `items.txt`, `monsters.txt`,
`concoctions.txt` (21 hunks per egg), `UseItemRequest`, and
[the original Censer analysis](https://www.loathers.net/analysis/2024-09-sept-ember-censer/).

## The overdressed demon and the Sword of S Words (#646)

The route's combat script leaves out the consult's own Feel Envy, so
`smm.envy.minGain` has no effect there. In a locket fight with the overdressed
demon (Hell's Bell Choir) the route casts Feel Envy itself while
`_feelEnvyUsed` is under 3 and values the fight at all ten pieces. It prints a
red line if the cast was not counted. With the Sword of S Words out, the drops
are its target's, so no cast is spent.

`smm.IR.swordSeedExclude` (monster numbers separated by commas, empty by
default) names monsters the daily Sword seed must not use. An excluded monster
is left off the shortlist, and an excluded current target counts as worth
nothing, so the next seed moves the Sword to the best other target. Set it to
`2552`, the overdressed demon, once the equipment gaps are full and the seed has
not moved the Sword by itself, or before extra overdressed fights
([workshed.md](slot-plans/workshed.md), section 3.4).

## Conditional locket-drop models (December 4)

Locket evaluation now accepts complete conditional-drop models through
`smm.IR.conditionalDropsFile`. Each tab-separated row contains `id`, `foe`,
`product`, `source`, `rate`, `item_bonus`, `conditions`, `measured`, `evidence`,
`context`, `complete`. Source must be `locket`; the exact monster/item pair
must appear once as a conditional drop in native data. Rates are percentages,
with item-drop scaling applied only when explicitly declared. Unmodeled drops
remain unknown. No rate is invented or installed as account policy.

Conditions are an ampersand-separated list of exact native preference matches,
with URL-encoded values, for example `questExample=step+2&_counterExample=0`.
Every condition must match, including quest and counter gates necessary for the
reported chance. The context from `smmCDContext()` fixes character, ascension
and path. Complete mechanics coverage, a dated evidence label and freshness
(default 30 days, `conditionalDropMaxAgeDays`, maximum 365) are required.
Duplicate eligible models for an item refuse rather than double counting it.

**The Choir demons' foods and drinks** (#646, `scripts/smmChoirDrops.ash`). The
abdominous demon's three foods and the boozehound demon's three drinks are
capped at three of each kind a day. A won route locket fight with either counts
its drops into `_smm.choir.foodDrops` and `_smm.choir.drinkDrops`, and the third
sets `_smm.choir.foodCapped` or `_smm.choir.drinkCapped` to `true`. It also
writes a row for each item that dropped (30%, scaled by item drop, valid while
none of the kind has dropped that day, dated that day) and takes out the row of one that did not
though its drop was certain (+234% item drop) and the cap was open. The rows go to the file `smm.IR.conditionalDropsFile`
names, or to `smm-conditional-drops.txt` with the command that makes the route
read it. Until a repeat has dropped an item there is no row, so the route counts
it as nothing and does not choose the fight for it. A fight with the Choir
installed counts toward the caps but changes no row.

The expected reward participates in every available locket target's familiar
comparison, economic value, Museum progress and source-attempt receipts. It
does not leak into zone farming, Peridot fights or Sword replacement tables.
Execution reloads the file and rechecks the reward fingerprint before any
locket action, so changed conditions or modifier behavior invalidate a queued
candidate. The new fixture passes 15 cases for exact gates, expiry, incomplete
models, native pair matching, scaling and duplicate refusal. Fresh account
measurements and game acceptance remain distinct from these offline checks.

The December 4 familiar comparison uses native local `speculate familiar` plus
the familiar's actual equipment to obtain full prospective item/Meat modifiers.
It includes equipment weight changes rather than subtracting the old familiar
and reusing its weight adjustment blindly. Percentage-weight changes without
a supported forecast are excluded. Quotes are cached only for one immutable
generation pass; workers and legacy comparisons get fresh values.

The legacy fax worker compares the known target against the route's familiar
models after preparing its initial outfit, excludes Sword replacement, and
rechecks the actual selected outfit before keeping the change. It restores the
baseline policy when the real alternative fails to improve value. No new fax
or clan interaction is introduced. Body (41), liquidity (23), Peridot (20) and
entrypoint offline checks pass; account acceptance remains separate.

## Evidenced legendary-club blocks (December 4)

`smmIotmClub.ash` implements the three skills as optional complete-chain workers,
requiring the club and Peridot already equipped, a named currently offered
carrier and a fresh positive forecast. No account values or guessed drop-loss
policy are installed. Set `smm.IR.clubValuesFile` to a tab-separated map with
fields `id`, `zone`, `carrier`, `target`, `horizon`, `net`, `mp`, `measured`,
`evidence`, `context`, `complete`. IDs start with
`across.`, `nextweek.` or `backtime.`. The exact context comes from
`smmIRClubContext(row)` and includes epoch, gear/familiar modifiers, health/MP,
Peridot/club counters, pending copy state and relevant loot stock/case counts.
Default evidence age is 30 days (`clubMaxAgeDays`, capped at 365).

Net is a full-chain marginal value after all paid encounters, MP, weapon and
familiar displacement, lost native Meat/items, setup and delayed consequences.
It is a forecast score, never booked income. Complete evidence is required even
when a component is zero. MP for the full block, Peridot selection and native
club charges compete with other shared resources. Bosses, uncopyable targets,
known instant-kill immunity, Sword replacement, pending forces and uncertain
setup are excluded. The selected instant kill executes before an ordinary kill
forecast; failed eligibility or an unconfirmed instant kill stops the encounter.

Across requires the server's last zone. Its menu is choice 1589 ("Clubbed 'Em
Into..." in KoLmafia's `ChoiceControl`), which offers monsters by ID in a
`victim` field, so the worker picks the declared target by ID and refuses any
other menu. The carrier's actual win and one native use must be observed first. A
clean choice confirms the roll, not a guaranteed item drop. Horizon is zero.

Back in Time and Across also have a second path that needs no values file:
`measure backtime run` and `measure across run` record real casts, and once those
show a gain the route casts the skill itself. See
[measured-values.md](measured-values.md).

Next Week requires no pre-existing pending copy and a declared 8–20-encounter
landing block. Native tracking creates an eight-turn counter; the worker scopes
fixed-wanderer stopping only for its planned landing, and verifies the native
pending target, use counter, actual winning landing and clean completion within
the paid bound. Every farm entry rechecks value, HP, MP and remaining budget.
An unlanded copy stops further route/daily work and retains a review marker
across interruption, so it cannot silently land in an unrelated block. Resolve
the actual pending encounter before starting another route; native completion
clears the marker. No extra fishing loop is added.

Back in Time requires an actual selected-target win, one native use and zero
paid turns/adventure loss. Its forecast must already subtract the destroyed
native loot/Meat; it cannot masquerade as a normal looted fight. Horizon is zero
and no follow-up reward is inferred. The body fixture passes 48 cases and the
Peridot fixture 20; both entrypoints compile. Live receipts and account
valuations remain in the common acceptance/measurement entries. Mechanics:
native `FightRequest`/daily-limit tracking and
[the original club analysis](https://www.loathers.net/analysis/2026-01-legendary-seal-clubbing-club/).

### Legendary club, Skeleton, and Maiden audit & offline calibration (#173)

The offline audit across all five workers in [issue #173](https://github.com/sachamm/KoL/issues/173)
hardened guards, receipt checks, and reproducible valuation helpers without
installing any synthetic account measurements or overrides:

- **Offline full-chain valuation & diagnostics (`scripts/smmIotmClub.ash`)**:
  - `smmIRClubRejectReason()` validates every row before planning/dispatch and
    returns an explicit reason on failure.
  - `smmIRClubEvaluateChain()` computes reproducible full-chain marginal net
    value from explicit measured inputs (`SmmIRClubChain`), enforcing `paid_turns >= 1`
    for Across, `horizon` in 8–20 with `paid_turns >= horizon + 1` and follow-up
    delta accounting for Next Week, and `paid_turns == 0` / `followup_delta == 0`
    with destroyed native loot subtracted for Back in Time.
  - `smmIRClubBest()` compares evidenced rows deterministically and ignores any
    stale, incomplete, or context-mismatched entry.
- **Hardened worker guards**:
  - **Club workers (`smmIotmClub.ash`)**: `smmIRClubReady()` now enforces
    `have_skill()`, native `dailylimit != 0` alongside `smmRPAllowedSkillUses()`,
    blocking all club skills while `smm.IR.clubPendingReview` + `clubEmNextWeekMonster`
    are pending, `my_adventures() >= row.horizon + 1`, and `max(row.mp, mp_cost(sk))`
    against unreserved MP (matching the planner cost in `smmIRGenerateClub()`).
    `smmIRClubDispatch()` enforces logged-out refusal, `!in_multi_fight()` and
    `Beaten Up == 0` on receipts, and per-encounter sobriety/adventure/pending-monster
    rechecks in the Next Week landing loop.
  - **Skeleton of Crimbo Past (`smmIotmRouteCore.ash`, `smmIotmRoute.ash`)**:
    `smmIRBoneValue()` now respects `boneReserve` when computing remaining
    knucklebone demand; `bones.buy` dispatch verifies logged-in/clean-encounter
    state, familiar ownership, unconsumed daily flag, exact bone debit, and
    post-purchase flag/choice receipts.
  - **Meat Shield Maiden (`smmIotmRouteExtras.ash`)**: `smmIRGenerateMaiden()`
    now excludes Beaten Up, guards garden carriers against overdrunkenness, and
    requires `have_skill(7598)` + unreserved MP for the +ML song. `extra.maiden`
    dispatch enforces logged-in/clean-encounter/familiar/MP/Beaten Up/sobriety
    gates, clears `smm.IR.combatSkill` and `smm.IR.seedMonster` in a `finally`
    block, and verifies clean post-combat completion.
- **Offline test suite**: `tests/ash/smmIotmClubTest.ash` (wired into
  `tests/smmdaily-tests.sh`) verifies club kind/skill/counter mappings, all
  `smmIRClubRejectReason` paths, `smmIRClubEvaluateChain`,
  `smmIRClubBest`, logged-out refusals for all three club workers, Skeleton
  valuation/dispatch guards, and Maiden blessing/safety/dispatch guards.
- **Remaining live acceptance gates (required before live allocation)**:
  1. **Across the Battlefield**: run `measure across run`
     ([measured-values.md](measured-values.md)).
  2. **Next Week**: supply a fresh measured full-chain `smm.IR.clubValuesFile`
     row (including 8–20 landing turns and follow-up zone delta) and verify a
     sober live run confirming `_clubEmNextWeekUsed`, `clubEmNextWeekMonster`,
     and clean landing/marker clearance inside the bounded block.
  3. **Back in Time**: run `measure backtime run`
     ([measured-values.md](measured-values.md)).
  4. **Skeleton of Crimbo Past**: run a sober live `bones.buy` redemption
     confirming knucklebone debit, item receipt, daily flag flip, and clean
     exit (beyond the December 5 discovery cleanup).
  5. **Meat Shield Maiden**: run a sober live blessing (garden or locket
     carrier) confirming `_blessingShield<Type>Received`, shield effect receipt,
     safe HP margin, and clean gear/familiar restoration (plus optional song
     cast when `maidenSongValue` is funded).

## Complete Mayam plans (December 4)

The legacy Mayam entrypoint now supports comparing complete remaining-day ring
plans through `smm.mayam.valuesFile`. Every alternative and the required
`baseline` row carry a fresh complete full-chain value for the same context;
partial combinations cannot displace a whole-day baseline. This avoids adding
independent XP, rest or duplicate-item values that depend on the same future
benefit. Without a strictly better evidenced plan, established choices remain.
No account forecast file is installed by the offline pass.

The TSV map fields are `id`, `rings`, `net`, `companion`, `products`, `meat`,
`effects`, `measured`, `evidence`, `context`, `complete`. `rings` is a semicolon-
separated sequence of four native symbols, for example the established three
combinations `yam lightning yam clock;vessel yam cheese explosion;fur meat wall
yam`. The baseline has empty rings and values the complete remaining policy.
Plans consume exactly all remaining inner-ring choices, cannot reuse symbols,
and preserve the clock when turn generation still needs it. Yam positions on
separate rings are distinct shared resources.

Use `smmMayamContext(genTurns)` after a fresh calendar read. It includes epoch,
current symbol usage, horizon, active familiar/XP/equipment, modifiers, HP/MP,
cash, relevant product stock/case counts and resource ownership/holds. The
active familiar must already be the declared XP destination. Default age is
seven days (`smm.mayam.maxAgeDays`); missing/incomplete/stale evidence preserves
the baseline. Net includes all items, buffs, XP uses, rest/Cinch consequences,
equipment displacement and timing. It is not realized income.

`products` and `effects` declare numeric `id=minimum` receipt pairs; `meat` is a
minimum direct gain. Execution validates exact ring grammar, current symbol
availability and other owners' holds, then verifies every consumed symbol,
clock adventures, chair rests, fur XP (up to the 400-experience cap), declared
reward minima, unchanged paid turns, MP (unchanged, or not lower when the plan
uses the vessel) and clean completion. Choice settings/scripts restore on every
exit. A partial run, or one that ends inside an encounter, aborts without
falling through to legacy choices. Once every symbol is confirmed used, a
receipt that does not match is reported and the run continues: nothing is left
for the legacy choices to spend.
Both optimized and established uses share a resource lease. The 13-case Mayam
fixture covers full plans, repeated/wrong-ring symbols, partial baselines,
shared holds, receipt formats and logged-out refusal. Native sources:
`MayamCommand`, `ChoiceControl` choice 1527, and
[the original mechanics analysis](https://www.loathers.net/analysis/2024-05-mayam-calendar/).

## Existing owners before September 2024 (December 4 source audit)

A second route adapter is not required merely because an older IoTM has no row
in the executor table. The daily run delegates its existing routines and then
garbo. This audit read the installed garbo code without running it or changing
its installation. Its SHA-256 was
`03cd5b237621a448ab6a20671c4a023f6cdc29f04727fed4412290002723d6d6`.
Upstream task/resource sources were also inspected. Presence of a worker proves
code coverage, not account access, successful execution or optimal allocation.

| Resource family | Existing executable owner/evidence | Coverage boundary |
|---|---|---|
| Tearaway pants (2024-08) | Installed `tearawayPantsFreeFightOutfit` and leaf-fight macros; upstream `tasks/freeFight/index.ts`. | Values the native plant-adventure chance and invokes the tear-away skill. This pass does not duplicate those workers before garbo. |
| Roman Candelabra (2024-07) | Installed target outfits/macros equip it and use its green candle; native combat sources retain their shared availability gates. | A separate full-chain comparison of every candle is not inferred from ownership. |
| Mayam (2024-05), Mini Kiwi (2024-06) | Complete Mayam plans and Kiwi route trades documented above. | These have local executors; forecasts and live receipts remain separate. |
| Apriling instruments (2024-04) | Local `apriling.ash`, `setupItems` and `burnNextAprilingBandQuadTom`; installed `Get April Instruments`, `Play the April piccolo` and tuba noncombat tasks; upstream `resources/aprilingband.ts`. | Local setup retains its sax/quad-tom priorities. Replacing them needs a comparable full-day plan, including the forfeited instrument slot. |
| Dart holster and spring shoes (early 2024) | Local targeted dart selection and native banish/runaway source records; installed Bullseye and Spring Shoes Freerun workers. | Neither is an unimplemented daily resource. |
| Free fights, copiers and familiars (2016–2023) | Local `burnFreeCombats`, `burnInstaKills`, `burn_timespinner`, locket/fax workers, familiar comparisons and named realm workers. Installed tasks include Machine Elf, God Lobster, Witchess, X-32-F, Kramco, void, LOV tunnel, mimic charging/eggs and familiar preparation. | Limits, access and profitability depend on current state. Copier collection progress remains with the completion phase. |
| Daily menus, worksheds, gardens and currencies | Local `setupItems`, `burnFreeUseItems`, shared garden/workshed planners, Bastille, realm and resource workers. Installed tasks cover terminal enhance/enquire/extrude, KGB dispenser, Cargo pocket, campground claims and ordinary familiar setup. | Native menu ownership does not imply every reward is valued or every purchase is cooperatively intercepted. |
| Expiring consumables, skills and organs | Diet/shared consumption gates, native skill/macro costs and the installed garbo turn-generation/daily-skill tasks. | Garbo remains unguarded by standing policy; independent source methods are outside the cooperative ASH contract. |

The broad claim that all older items lack automation is therefore stale. This
review does not claim a globally optimal policy for every ability of all 123
non-clan monthly offerings. New comparisons need explicit resource opportunity costs and
complete reward chains; account-specific acceptance and measurements remain in
the shared backlog. Source references:
[garbo daily items](https://github.com/loathers/garbage-collector/blob/main/packages/garbo/src/tasks/dailyItems.ts),
[free fights](https://github.com/loathers/garbage-collector/blob/main/packages/garbo/src/tasks/freeFight/index.ts),
[Chest Mimic](https://github.com/loathers/garbage-collector/blob/main/packages/garbo/src/resources/chestMimic.ts),
and [Apriling instruments](https://github.com/loathers/garbage-collector/blob/main/packages/garbo/src/resources/aprilingband.ts).

### Opportunity-cost and owner comparison (#172)

The audit below evaluates the seven remaining daily resource families from
[issue #172](https://github.com/sachamm/KoL/issues/172) against current local
and garbo owners. In line with the standing policy, no duplicate route adapter
is added where an existing owner already covers the resource and no full-chain
improvement is evidenced.

| Resource family | Current owner & exact code references | Resource & opportunity cost | Slot, turn, charge & cooldown contention | Improvement over current owner supported? | Verdict & exact forecast / measurement gate |
|---|---|---|---|---|---|
| **Chest Mimic** (2024-01) | **Garbo**: `packages/garbo/src/resources/chestMimic.ts` and installed garbo familiar-charging/egg tasks. **Local**: item registry only (`scripts/smmIotmItems.ash`, `baby chest mimic` -> `googly chest eyes`, `mimic egg`); Halloween-only `burn extra` note in `scripts/smmHallo.ash`. No local route adapter or planner pool. | Charging requires active-familiar turns or shared familiar XP (50 XP per differentiated `mimic egg`); fighting an egg consumes an encounter unless paired with a free-kill/copy chain. | **Familiar slot** (displaces Sword of S Words, Peace Turkey, Cooler Yeti, Skeleton of Crimbo Past, Meat/item familiars) and **shared familiar-XP pools** (Apriling piccolo, Mayam `fur` ring). | **No.** Garbo already optimizes Chest Mimic XP and egg fights inside its global familiar loop; a duplicate pre-garbo adapter would steal familiar turns or XP without a shared XP shadow price. | **Keep with garbo / defer local adapter.** Revisit only if a specific unbuyable Museum target (`docs/target-register.md`) or completionism copy requires an egg fight garbo skips, backed by a full-chain model pricing displaced familiar income/XP and paid turns plus live garbo phase receipts ([#179](https://github.com/sachamm/KoL/issues/179)). |
| **Apriling instruments** (2024-04) | **Local**: `scripts/apriling.ash` (helmet songs & instrument play); `scripts/smmUnrestricted.ash` `setupItems()` (claims `Apriling Band Celebration Bop`, then `sax` and `quad tom` while `_aprilBandInstruments < 2`) and `burnNextAprilingBandQuadTom()` (3 free sandworm fights); `scripts/smmDailyTasks.ash` `smmDTPools` tracks `Apriling band tuba` (`_aprilBandTubaUses`, 3 uses, valued at `force`). **Garbo**: `packages/garbo/src/resources/aprilingband.ts`, `Get April Instruments`, `Play the April piccolo`, and tuba forced-NC tasks. | Choosing 2 of 5 instruments (`_aprilBandInstruments` cap = 2) forfeits the other 3 for the entire day. `sax` grants 3 `Lucky!` effects (each still costs a paid turn and competes with Hermit clovers / Heartstone / August Scepter via `smmLuckyDestination()` in `scripts/smmLucky.ash`); `quad tom` grants 3 free fights (familiar/gear/MP overhead); `tuba` grants 3 forced NCs; `piccolo` grants 3 × 40 familiar XP; `staff` grants 3 × 100 MP. | **Hard 2-instrument daily cap** (`sax` + `quad tom` in `setupItems()` leaves 0 slots for `tuba`, `piccolo`, or `staff`) and **band song slot** (`Celebration Bop` vs. `-combat` / `+combat`). | **Not yet evidenced.** Replacing `sax` or `quad tom` with `tuba` or `piccolo` cannot be decided without comparing all five instruments on the same day's marginal values. | **Defer local replacement.** Requires a comparable full-day valuation of all 2-of-5 instrument pairs combining: (1) measured forced-NC value (`smmForcedNcValues.ash` / `smm.forcedNC.riftValue`, [#167](https://github.com/sachamm/KoL/issues/167)), (2) net `Lucky!` margin after `smm.TurnValue` (4,500), (3) measured Quad Tom free-fight loot/charging value, and (4) marginal familiar-XP value from live garbo phase samples ([#179](https://github.com/sachamm/KoL/issues/179)). |
| **Spring shoes** (2024-02) | **Local**: `scripts/smmAutomation.ash` `targetMobFightHelper()` handles `$skill[Spring Kick]` from `banishToUse()` (calling `run_combat()` because Spring Kick does not end combat); native banish/runaway records in `KoLUtils`; registry in `scripts/smmIotmItems.ash`. **Garbo**: installed `Spring Shoes Freerun` worker (`Spring Away`). | `Spring Away` saves 1 paid turn on an unwanted encounter (≈ `smm.TurnValue` minus any lost encounter value) at the cost of equipping the accessory; `Spring Kick` banishes without ending combat (so it still costs a turn unless paired with a free kill). | **Accessory slot** (1 of 3, displacing `mafia thumb ring`, `lucky gold ring`, `Peridot of Peril`, `Everfull Dart Holster`, `Lil' Doctor bag`) and **30-turn `Everything Looks Green` cooldown** (shared with `Roman Candelabra` green candle). | **No.** `Spring Kick` is already in the shared local banish selector and garbo already schedules `Spring Away` freeruns inside its turn-by-turn farm loop. | **Keep with local banish selector + garbo freerun.** Revisit only if a local multi-turn collection grind needs pre-garbo freeruns, using `speculate`-verified accessory displacement (as in `scripts/smmIotmPeridot.ash`) and explicit `Everything Looks Green` cooldown accounting. |
| **Everfull Dart Holster / Darts** (2024-03) | **Local**: `scripts/smmAutomation.ash` equips the holster when an accessory slot is open and either `Everything Looks Red == 0` or `_dartsLeft >= 3` on item/Meat dressup, while free-fight dressups (`GodLobster.ash`, `nep.ash`, `pr.ash`, `smmUnrestricted.ash`) pass `-equip Everfull Dart Holster`; `scripts/smmConsult.ash` `smmDartBuffMacro()` throws `butt`/`torso` buff darts while preserving the last dart (`max(0, dartsLeft - 1)`), fires `Darts: Aim for the Bullseye` when `Everything Looks Red == 0` (skipping `sausage goblin`), and `smmConsultGuaranteedKill()` + `smmUnrestricted.ash` `smmJellyFinisherGuaranteed()` exclude fallible Bullseye from guaranteed 1-round/zero-turn finishers (tested in `tests/ash/smmConsultEconomyTest.ash` and `tests/ash/smmDailyRealmsTest.ash`). **Garbo**: installed Bullseye worker. | Bullseye saves 1 paid turn (≈ `smm.TurnValue`) only on an **otherwise-paid** fight; firing it on an already-free fight saves zero turns (`docs/resource-ledger.md`). Buff darts consume `_dartsLeft` charges and combat rounds. | **Accessory slot** (1 of 3), **daily `_dartsLeft` pool**, and **30-turn (15 with perks) `Everything Looks Red` cooldown** (shared with `Roman Candelabra` red candle). | **No.** Local combat already guards fallibility, reserves the final dart, avoids free fights/sausage goblins, and garbo schedules Bullseye across paid farming. | **Keep current local consult/dressup + garbo Bullseye owners.** Any future holster-priority change requires measured accessory displacement over the block and verified live Bullseye hit-rate/perk state ([#179](https://github.com/sachamm/KoL/issues/179)). |
| **Roman Candelabra** (2024-07) | **Garbo**: installed target outfits/macros equip `Roman Candelabra` and cast its green (and other valued) candle skills. **Local**: registry in `scripts/smmIotmItems.ash` and native availability gates in `KoLUtils`. No standalone route adapter. | Each candle trades off-hand modifiers and a long shared cooldown for a free runaway (purple), combat/banish utility (red), or copy/drop chain utility (green). | **Off-hand slot** (displaces `Kramco`, `cursed magnifying glass`, `latte mug`, `aerogel attache case`, `April Shower Thoughts shield`, `shrunken head`, and all 2-handed weapons) plus **shared color cooldowns**: `Everything Looks Red` (collides with Dart Bullseye), `Everything Looks Green` (collides with `Spring Away`), and `Everything Looks Purple`. | **No.** An isolated local adapter that ignores off-hand displacement and cross-item color-cooldown collisions would misallocate charges relative to garbo's integrated loop. | **Keep with garbo / defer local adapter.** Revisit only with a full-chain per-candle model pricing off-hand displacement (`speculate`), the foregone `Spring Away` / Dart Bullseye cooldown turns, and live garbo phase receipts showing unused profitable charges ([#179](https://github.com/sachamm/KoL/issues/179)). |
| **Tearaway pants** (2024-08) | **Garbo**: installed `tearawayPantsFreeFightOutfit` and leaf-fight macros; upstream `packages/garbo/src/tasks/freeFight/index.ts`. **Local**: registry in `scripts/smmIotmItems.ash` (local dressup in `scripts/smmAutomation.ash` defaults to `pantogram pants` when free). | Plant-adventure / tear-away free-fight triggers trade pants-slot modifiers and combat rounds for free encounters and plant drops. | **Pants slot** (displaces `pantogram pants`, `designer sweatpants` sweat generation for `Sweat Out Some Booze`, `Cargo Cultist Shorts`, and high-Meat/item pants) and free-fight/familiar-charging capacity. | **No.** Garbo already values the plant-adventure chance and invokes the skill in a dedicated outfit/macro; duplicating it pre-garbo risks displacing sweatpants or pantogram drops. | **Keep with garbo / defer local adapter.** Revisit only if live garbo phase samples ([#179](https://github.com/sachamm/KoL/issues/179)) show unused profitable tearaway triggers or an unbuyable Museum plant drop garbo skips, paired with a `speculate`-verified pants displacement model. |
| **Monodent of the Sea** (2025-09: wave & lightning) | **Local (implemented, evidence-gated)**: `scripts/smmIotmSea.ash` (`smmIRGenerateSea()`, `smmIRSeaReady()`, `smmIRSeaFresh()`, `smmIRSeaDispatch()`, `smmIRSeaLastZone()`, `smmIRSeaContext()`, `smmIRSeaLightningTarget()`), `scripts/smmIotmRoute.ash` (`smmIRCombatPrefix()` skill 7568, `smmIRDispatch()` `sea.*`), `scripts/smmIotmRouteCore.ash` (underwater/flooded `Fishy` + breathing gate & acorn/farm exclusions), `KoLUtils` (`monodent.wave`, `monodent.lightning`, `banish.slot.<7568>`), tested offline in `tests/ash/smmIotmBodyBudgetTest.ash`. | **Wave (`sea.wave`)**: 1/day, irreversible flood of `lastAdventure`; `+30%` item/Meat underwater bonus vs. full-horizon `Fishy` + player/familiar breathing + underwater gear cost (an extra adventure per turn if uncovered overwhelms `+30%`). **Lightning (`sea.lightning`)**: 11/day charges, 1 paid turn + combat cost + Peridot zone selection per cast, and only **one** active lightning banish at a time (later casts overwrite the prior banish). | **Two-handed weapon slot** (requires Monodent already equipped, displacing 1H weapon + off-hand), **Peridot accessory & daily zone pool** (`route.peridot.<zone>` for lightning), **single active lightning banish slot** (`banish.slot.<7568>`), **shared MP/paid turns**, and **excludes `Sword of S Words`, bosses, uncopyable monsters, and `NOBANISH` monsters**. | **Implemented locally; not yet activated on account.** Workers enforce full-chain evidence gates via `smm.IR.seaValuesFile` and install no synthetic account forecast. | **Keep evidence-gated; awaits account forecasts & live acceptance.** Supply fresh dated `smm.IR.seaValuesFile` rows matching `smmIRSeaContext()` (covering breathing/Fishy, 2H+off-hand displacement, and banish-slot displacement), then run sober live acceptance for a `sea.wave` and a `sea.lightning` block ([#155](https://github.com/sachamm/KoL/issues/155), [#179](https://github.com/sachamm/KoL/issues/179)). |

## Shared demand for guaranteed production

Guaranteed product workers now share per-item `route.need.<item id>` and
`route.rank.<item id>` capacities. The first is the remaining acquisition gap;
the second is the remaining gap to the next top-ten/strict-first milestone.
Two independent shops or recipes cannot both book the same last needed copy
or each receive the full remaining rank premium in one queue. Multi-copy rewards
book only their needed premium copies, so a useful bundle is not discarded
merely because it crosses a boundary. Existing batch tier checks still apply.

The quotas are added after generation, before allocation, and also in standalone
catalogue close-out. They are recomputed from actual stock after each result.
Unknown targets supply no quota. This applies only to named guaranteed product
workers; locket/other stochastic loot and kit-consuming tattoo actions are not
invented as guaranteed producers. Existing resource/budget and reward receipts
remain in force. The body-budget fixture passes 56 checks, including eight
finite-demand cases; the catalogue fixture passes 22.

## Skeleton shop discovery, December 5

Live overdrunk planning exposed a discovery stop at the Skeleton of Crimbo
Past shop. Its exit is option 5, labelled "Let's talk later"; the old search
for "leave" never selected it. Discovery now validates that exact native
option/label pair and leaves before allocating. An absent or changed button
still stops instead of submitting a purchase. This agrees with Mafia's
[coinmaster exit](https://github.com/kolmafia/kolmafia/blob/4838933632865fa6c467b69533848db656035ec0/src/main/java/net/sourceforge/kolmafia/request/coinmaster/SkeletonOfCrimboPastRequest.java)
and its `test_choice_crimbo_past_none.html` fixture.

The shop/discovery fixture passes 15 checks, including missing/changed exit
cases. A guarded live retry refreshed the daily special and ended outside a
choice/combat with unchanged turns, adventures, cash and MP. The subsequent
overdrunk `iotmroute plan-free` completed. This proves discovery cleanup;
it does not claim a Skeleton purchase or combat reward was tested.

## Second-batch `more.*` worker audit and hardening

An offline audit of all twelve `more.*` workers in `scripts/smmIotmRouteMore.ash`
tightened pre-execution guards, shared-pool accounting and postcondition checks:

- **Sept-Ember Censer (`more.buy`):** added a shared `route.embers` pool in
  `smmIRResources()` and charged both `embers` and `route.embers` in
  `smmIRGenerateEmbers()` so `emberReserve` and external reservations are
  enforced jointly across competing products. Dispatch now verifies login,
  ownership, balance-checked state, shop access, seller, exact item gain,
  exact ember deduction and unchanged turns, adventures and Meat.
- **Blood Cubic Zirconia (`more.cast`):** added spec/cap validation before
  equipping the gem (`smmIRZirconiaSpecValid`, `smmIRZirconiaAllowed`,
  non-negative `smmIRZirconiaEstimate`), substat-floor checks and exact
  product/counter/turn/adventure/Meat postconditions.
- **McHugeLarge duffel bag (`more.duffel`):** added `smmIRDuffelReady()` to
  require login, duffel ownership and zero owned ski pieces before visiting
  `inventory.php?action=skiduffel`, and verified all four ski pieces arrive
  with unchanged turns, adventures and Meat.
- **TakerSpace (`more.taker.collect`, `more.create` choice 1537):** added
  `smmIRTakerCollectReady()` and `smmIRTakerSupplyReady()` to recheck workshed
  installation, delivery state, non-rollover recipe membership, supply counters
  and shared `taker.*` reservations before creating, plus turn/adventure/Meat
  postconditions.
- **Burning Leaves (`more.leaves.fight`, `more.leaves.jump`, `more.create`
  choice 1510):** added `sword.loot` pool charging when Sword of S Words is
  chosen for a leaf fight, added sobriety and loadout-consistency checks on
  leaf fights, added campground/counter/leaf-conservation checks on jumps, and
  enforced `smmIRLeafCraftAllowed()` (`leafCraftCap` and allowed craft list)
  plus campground/choice-ID whitelisting in `more.create`.
- **Kiwi, Photo Booth, Catalog and collection gear (`more.kiwi`, `more.photo`,
  `more.catalogue`, `more.shopgear`):** added login, encounter, batch-sign,
  `allowed_turns==0`, `catalog.credits` reservation and turn/adventure/Meat
  postcondition checks.

`tests/ash/smmIotmMoreTest.ash` adds 49 offline checks covering these workers
and helpers alongside the existing `smmIotmCatalogueTest`, `smmIotmKiwiTest`,
`smmIotmLeavesTest`, `smmIotmPhotoTest` and `smmIotmShopGearTest` fixtures.
Live in-game acceptance of the `more.*` workers (a fresh Photo Booth prop/effect
claim, BCZ cast, duffel unpack, TakerSpace delivery/craft, Sept-Ember purchase,
Kiwi trade, Burning Leaves fight/jump/craft, 2002 Catalog purchase and
Lathe/Spacegate gear purchase) remains an open manual gate on the account.

## Zero-action audit for Meat Shield Maiden and Legendary Acorndion (#731)

Session logs from `2026-12-14` (Barf Mountain) and `2026-12-27` (Crimbo) plus
Tquilla's runtime preferences (`tquilla_prefs.txt`) confirm why both 2026 IoTM
workers produced zero actions under default aftercore settings:

- **Meat Shield Maiden (`smmIRGenerateMaiden` / `smmIRGenerateMaidenCarrier`):**
  1. **Free garden carriers (choice 1637):** Tquilla's installed garden is
     `mushroom` (`smm.IR.gardenPlan=mushroom`). When no Black Rose Garden day
     pass is open, there are no free garden monster nodes; when a day pass is
     open, Maiden competes against the normal familiar/Sword loadout on the
     same `route.garden.<id>` slot with zero blessing premium and positive HP
     restoration cost (`hpValue * 2 * (base_attack + ML)`).
  2. **Paid locket carriers (choice 1463):** Excluded from `smmDaily`'s free
     `route` pass (`paid turns remaining 0`). In `route.paid`, each locket
     carrier charges one paid turn (`4,500` Meat + `50` combat allowance) plus
     restoration. All six `smm.IR.blessingValue.*` prefs and
     `smm.IR.collectionBudget` are unset (`0`), and minimum-tier
     `Blessing of the Tax Shield` (`blessingShieldSleazeTier=1`, `+5%` Meat
     Drop for 50 turns ≈ `750` Meat at `smm.MeatDropValue=3.0`) cannot repay a
     `4,550`+ Meat locket turn.
  3. **+ML song (`extra.maiden.song`, skill 7598):** Requires Maiden already
     active and `smm.IR.maidenSongValue > 50 * mpValue` (unset `0`); `+20%` ML
     while Maiden is active is unwanted in Barf/CyberRealm aftercore.
  - **Fix & decision:** Keep `blessingValue.*` and `maidenSongValue` unset by
    default (zero actions is EV-protective). Guarded `smmIRGoal()` in
    `smmIRGenerateMaidenCarrier()` so an unset `blessingValue.<Type>` (`0`) no
    longer overwrites an existing Museum collection goal with `0`.

- **Legendary Acorndion (`smmIRGenerateAcorn` / `smmIRGenerateMoreAcorns`):**
  1. Excluded from `smmDaily`'s free `route` pass (`smmIRPaidRemaining() < 3`).
  2. In `route.paid`, `smm.IR.locations` is unset, so `smmIRZones` only checks
     the six default aftercore zones (`The Oasis`, `The Skeleton Store`, and
     four Haunted Manor rooms) plus `my_location()`. None of those zones meet
     the self-funding gate (`smmIRZoneIncome(zone) > smmIRTurnValue() +
     combatCost`, `4,550` Meat/turn).
  3. All `smm.IR.acornValue.*`, `smm.IR.acornTarget.*`, and
     `smm.IR.collectionBudget` prefs are unset (`0`).
  - **Decision:** Keep `smm.IR.locations` and `acornValue.*` unset by default.
    Adding `Barf Mountain` to `smm.IR.locations` would expose Barf turns to
    `route.paid` (`2026-01.farm.*` / 10-turn `acorn.block` with 2H weapon
    displacement) before garbo equips its Barf outfit and buffs. Live
    acceptance for Maiden and Acorndion remains separate under `#173` / manual
    configured runs.
