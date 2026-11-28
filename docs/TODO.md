# KoL aftercore: what is left to do

Collected 2026-11-28 from every document in `docs/`, the code's own notes and the run logs of November 25 to 28. This is the one list of open work; each line points at the document that explains it. When an item is done, remove it here and update that document. The goal all of it serves is in [aftercore-goals.md](aftercore-goals.md).

## Where this stands

A pass on 2026-11-28 did everything here that could be done and tested offline. What is left falls into four groups, and none of it should be built blind:

- **Needs a live run** (section 1). Tonight's run is the first for most of this. Read its log before adding more unproven code on top.
- **Needs Sacha's answer** (section 2).
- **Needs measurements first** (section 7): the forced-noncombat chooser, the audit's values, the Museum valuation, the seal-clubbing club and most missing route adapters all depend on figures nobody has measured yet.
- **Needs something these sessions do not have**: a saved copy of the tattoo page.

## 1. Check in the game first

Built and tested offline, never run against the game. One nightly run answers most of these.

- [ ] **Completionism turns.** `completion.heartstone`, `completion.leprecondo` and `completion.locket` have never spent a turn, and neither has the toy Cupid bow ride-along. Check that letters are stolen, furniture is found, the sweep reaches zones, and what 100 turns a day (the cap since 2026-11-28) costs garbo. [daily-script.md](daily-script.md#completionism)
- [ ] **Dinsey ticket at 5 percent.** Check that the ticket is bought when it lists within 5 percent of its average, and that garbo's paid turns and the nightcap follow. [daily-script.md](daily-script.md)
- [ ] **Beaten Up before a forced noncombat.** The cure after the June cleaver's Poetic Justice, and the refusal to launch a carrier while Beaten Up. [quality cycle 33](daily-script-quality-cycles.md)
- [ ] **Black Rose Garden guard.** Fixed in cycles 22 and 23; no run has reached the task through the adapter since. [quality cycles](daily-script-quality-cycles.md)
- [ ] **`diet.ash`.** Matches the old `diet.js` offline on 36 catalogs; not yet seen planning and buying a real day. [diet.md](diet.md)
- [ ] **The second batch of IoTM route workers** (`more.*` in `smmIotmRouteMore.ash`). [iotm-route.md](iotm-route.md)
- [ ] **`burnMP` and `moodExecute`** (KoLUtils, fixed 2026-11-28): `burnMP` keeps its reserve before running the mood, and a failed mood cast is reported and no longer stops the day. Check that buffs stay up on a day that starts with little MP.
- [ ] **Five unattended days in a row.** The acceptance milestone for `smmdaily`: no intervention, no unexplained failed task, reconciled spending. Re-score from those days. [daily-script-scorecard.md](daily-script-scorecard.md)

## 2. Waiting on Sacha

- [ ] **Diet budget.** `smm.diet.budget` is 500,000 Meat a day, a figure that was never confirmed. [daily-spending.md](daily-spending.md)
- [ ] **Diet optimizer licence.** Permission to redistribute the port of tehtmi's calculator is an open question. [diet.md](diet.md)
- [ ] **Value of a turn.** 4,500 Meat is provisional; replace it with measured marginal farming income. [resource-ledger.md](resource-ledger.md)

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
- [ ] **Block a purchase before it happens.** Today's code and garbo still buy through KoLmafia's automatic buying and are checked afterwards.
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
- [ ] **Shop gear never bought** with an IoTM's own currency (Sept-Ember, lathe, Mini Kiwi, Spacegate gear): Display Case targets.

## 6. IoTM route

- [ ] **Items without an adapter**, newest first: shrunken head, Monodent wave and lightning, Möbius ring, Cooler Yeti, Peridot of Peril, toy Cupid bow, Peace Turkey, Clan Photo Booth, then everything from August 2024 back that the route does not list. [iotm-route.md](iotm-route.md)
- [ ] **Parts left out of existing adapters**: TakerSpace workshed comparison, bat wings' other abilities, Sept-Ember fights, the kiwitini, leaf monsters.
- [ ] **The legendary seal-clubbing club** has no worker by design: its three skills need a valuation first (Across the Battlefield, Next Week, Back in Time). The Skeleton of Crimbo Past and Meat Shield Maiden workers already exist and start now that the familiars are owned; check them on a live run.

## 7. Measurements

From [resource-ledger.md](resource-ledger.md) and the scorecard.

- [ ] Marginal cash-farm return, real sales volume and operating costs; Barf against the Oasis with item proceeds counted.
- [ ] Whether each carrier and replacement chain is really free, with setup costs and failed attempts recorded.
- [ ] The best forced-choice targets against the full Rift reward sequence.
- [ ] Calibrate the liquidation model against realised sales.

## 8. Old notes in the scripts

`grindDrip()` carries a note not to run on the day the prism breaks; that only matters after an ascension.

Roughly 90 `TODO` comments sit in the older scripts, mostly `smmUnrestricted.ash`, `smmAutomation.ash` and `smmConsult.ash`. Most are small ideas, not commitments. To list them: `grep -n TODO scripts/*.ash`.
