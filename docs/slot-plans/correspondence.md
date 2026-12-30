# Correspondence (Eudora) slot plan

**Status:** approved by the council in round 5 (mean 9.96, target 9.9). See [council record](#council-record).
**Tracking issue:** [#550](https://github.com/sachamm/KoL/issues/550).
**Serves:** [aftercore goals](../aftercore-goals.md): the Museum first, then completionism.
**Scope:** planning only. Nothing here logs in, switches the correspondent, eats, buys or deposits.

## 1. Decision

One correspondent is active at a time and sends one delivery a day.

1. **Make the New-You Club the default.** Its daily item is worth about 16,100 Meat, against about 9,100 for Our Daily Candles and about 150 for the Black and White Apron, the last one seen active. It is also the only owned one that can still add permanent progress, including a skill we lack.
2. **Leave it there for now.** Switching to Candles on days when its best candle is predicted might add about 2,250 Meat a day. [The prediction rule holds for the equipment candle](item-drop-value-and-candle-days.md), but not yet for the premium one that matters. Until one trial delivery settles that, Candles is a one-day manual override.
3. **Put the banked Apron meal kits in the Display Case, once the spending step can be told not to buy more.** There were 954 on 2026-12-05, and none are in the case. They would rank #5 at once. [Follow-up 2](#10-follow-up-issues) does both.
4. **Buy no missing correspondent.** The best one would take decades to pay for itself.

### What Sacha can do now, with no new code

Open the game's Options page and find "Choose your Active Correspondent", under Eudora. If New-You Club is listed there, run this in KoLmafia:

```text
eudora newyou
```

Each day's delay costs about 16,000 Meat.

**Deposit the kits only once the installed scripts can block buying them** ([#579](https://github.com/sachamm/KoL/issues/579)); [follow-up 2](#10-follow-up-issues) has the check and the commands. Until then, every `dc`, `targets` or `museumroute` command that names the kits or the Apron enrollment form, even `dc --dry-run addall`, looks up the kits' Museum ranking and stores it. The nightly spending step [buys toward first place](#the-meal-kits) for any item with a stored ranking. A plain `dc refresh` is safe while the kits are outside the case.

The slot is small. New-You earns about 0.7% of a 540-turn Barf Mountain day, so automation should stay small too.

## 2. What is owned

Ownership is an account flag, listed only on `account.php?tab=correspondence`. The correspondent task read that page on 2026-12-24, after this plan was approved: it lists New-You Club, Our Daily Candles and Black and White Apron, with the Apron active. The evidence from local files below came first and agrees.

| Correspondent | Owned? | Evidence |
|---|---|---|
| Black and White Apron | **Yes** | Session log: form bought from Mr. Store and used on 2024-01-28. Kit stock rose by exactly one per game day across four state captures, 2026-11-27 to 2026-12-05. |
| Our Daily Candles | **Yes** | Session log: order form used on 2021-08-02. A runed taper candle was wielded on days from 2022-04-19 to 2024-01-24. It is an untradeable quest item that vanishes at rollover and comes only from this subscription. |
| New-You Club | **Yes** | Session log: membership form used on 2017-05-01. The New-You tattoo is on the "tattoos you have unlocked" page saved 2026-12-03. The wiki says it needs 14 VIP points, which come only from quests in New-You messages. A 2022-05-24 session log also shows 1,299 Daily Affirmations in stock, 154 to 205 of each kind: years of deliveries. The [audit](../iotm-completion-audit.md#correspondents) once listed it as not owned. |
| My Own Pen Pal kit | No | Not on the Options page. |
| GameInformPowerDailyPro | No | Not on the Options page. |
| Xi Receiver Unit | No | Not on the Options page. KoLmafia shows no 5D printer recipe unlocked, and there is no printer or wrist-puter. The simcodes in Hagnk's prove nothing: they are tradeable, and a session log shows three wrist-puter simcodes coming from PirateRealm. |

The issue listed five correspondents. The Apron is the sixth, and the active one on 2026-12-24.

**Q1, answered:** the names listed under "Choose your Active Correspondent" are the three above, so the default in [section 5](#5-the-schedule) is New-You Club.

## 3. What each one is worth

Prices are Pricegun averages of completed sales, read 2026-12-24: the "recent average sale price" the [goals](../aftercore-goals.md#spending-rules) use. A copy the Museum still needs is worth the purchase it saves. A copy we sell nets about 10% less, which does not change the order (New-You 14,532, Candles 8,153).

| Correspondent | Delivery in aftercore | Meat a day | 30 days | 365 days | Permanent progress |
|---|---|---:|---:|---:|---|
| **New-You Club** | One of 7 Daily Affirmations, random | **16,147** | 484,000 | 5.89M | **VIP levels** |
| **Our Daily Candles** | 1 premium candle, 2 different basic candles, 1 equipment candle that lasts the day | **9,059** plus the equipment | 272,000 | 3.31M | None |
| **Black and White Apron** | 1 meal kit | **146** | 4,400 | 53,000 | None |
| My Own Pen Pal kit | One of 22 items; odds unpublished | 12,500–16,000 if all are equally likely | 376,000–481,000 | 4.6–5.9M | None |
| GameInformPowerDailyPro | 1 magazine | 446 | 13,400 | 163,000 | None |
| Xi Receiver Unit | 1 transmission from planet Xi | 30,705 at first; about 11,000 once we saturate the market | 330,000–921,000 | about 4M | 7 printer recipes |

How the figures are built:

- **New-You** is the mean of: Always be Collecting 60,063; Think Win-Lose 25,961; Work For Hours a Week 10,360; Keep Free Hate in your Heart 7,216; Be Superficially interested 6,350; Be a Mind Master 2,579; Adapt to Change Eventually 498.
- **Candles** is the mean premium candle (7,146) plus two mean basic candles (957 each). Premium: Smoldering Clover 23,367; Salsa Caliente 11,959; Scent of a Human 152; Napalm In The Morning 150; The Beast Within 100. Basic: rainbow glitter 3,189; votive of confidence 790; ear 449; natural magick 222; banana 134.
- **Pen Pal** depends on one thinly traded figurine: the low figure uses its 60-day average, the high figure its last average.
- **Xi** trades only about two transmissions a day, so selling one every day would push the price down.

**How firm is New-You's lead of 7,088 a day?**

- Always be Collecting alone would have to fall from 60,063 to about 10,450 to erase it.
- Think Win-Lose has had many sales near 100 Meat. At 100, New-You is still worth 12,452.
- One copy of each affirmation a week is under 2% of recent sales volume, so our own sales should not move the price.
- The equal-odds assumption fits our own history. Weighting today's prices by the 1,299 copies held in 2022 gives about 15,050 a day.

### The Museum side

Every regular delivery can be bought, so a correspondent never opens a rank that Meat cannot. It saves purchases. This is the most 365 deliveries would do, if every copy is placed and other collections stand still (Museum counts read 2026-12-24):

| Default | Ranks now | Ranks after a year | Places gained |
|---|---|---|---:|
| **New-You** | Collecting 8, Win-Lose 7, Superficially 8, Adapt 9, Mind Master 7, Work 8, Free Hate 10 | 5, 3, 6, 5, 4, 6, 7 | **up to 21** |
| Candles | Scent 6, Beast 6, Napalm 6, magick 5, banana 9; five others from 3 to 6 | 4, 5, 4, 3, 6; the others unchanged | up to 10 |
| Apron | Kits 5, once placed | 2 | 3, which about 53,000 Meat also buys |

**Expect about 18 for New-You.** One other collector added two or three copies of each of five affirmations between 2026-11-28 and 2026-12-24, about the rate we would. If that continues, we do not pass them on Adapt to Change or Mind Master, and Think Win-Lose is a toss-up. New-You still leads.

Bought at today's averages, New-You's 21 places would cost about 4.38M Meat, and Candles' 10 only about 52,000 if enough copies are listed. So the candle places are better bought than waited for, and they are no reason to switch.

All 17 affirmation and candle ranks and the Affirmation Cookie (#7) are already in the top ten. No correspondent takes any of them to #1 within a year. The weakest is Keep Free Hate in your Heart: #10, with 204 copies against 201 for the next collector. Two more copies, about 14,400 Meat, make it #9.

### The meal kits

Only 87 collections hold any kits. `dc` keeps one copy back, so 953 of the 954 can go in. Recount before buying.

| Place | Copies needed | More to buy | At 146 each |
|---|---:|---:|---:|
| **#5** | 903 | **0** | **0** |
| #4 | 993 | 40 | 5,800 |
| #3 | 1,024 | 71 | 10,400 |
| #2 | 1,315 | 362 | 52,900 |
| #1 | 46,601 | 45,648 | about 6.7M, if that many were for sale |

- **Place the 953, in follow-up 2.** It gives up at most about 125,000 Meat of sales. Waiting only delays the place.
- **Then stop.** The goals accept any place in the top ten. If Sacha wants more, #3 is the good stopping point: 10,400 Meat for two places. #2 costs 42,500 more for one.
- **Keep the spending step away from the kits.** `smmSpend` buys only items with a stored ranking, and then aims at first place. When kits are on sale it could spend hundreds of thousands of Meat for no place: copies past 1,315 gain nothing until 46,601. In mid-December it spent up to 1.38M Meat on one such purchase of another item. `smm.IR.museumPause.<item ID>=buy` now excludes one item, and the kits are excluded by default. It has to be installed before the kits are deposited, so section 1 has no `dc` line.

**Should the kits be eaten instead?** No. A kit is size 3 and gives 12 adventures, plus 100 turns of one effect fixed by its seed, not chosen.

| Food (turn value 4,500, effects at the configured rates) | Net Meat per fullness |
|---|---:|
| jumping horseradish | 38,750 |
| FantasyRealm turkey leg | 31,500 |
| meal kit with +100% Meat | 27,950 |
| meal kit with +50% items | 21,300 |
| meal kit with +10 familiar weight | 20,450 |
| meal kit with any other effect | about 18,000 |

Up to five pantry ingredients can add effects and were not priced. Kits are cheap to rebuy, so placing them loses nothing if that ever changes. The installed `c2t_apron` script can eat them on request; nothing calls it.

## 4. Completionism

**Among the owned correspondents, only New-You has permanent progress to make.** It serves both halves of the goal: the VIP levels, and [every obtainable skill](../aftercore-goals.md#completionism), because Incredible Self-Esteem comes only from here. Each message carries one quest: cast a named skill, once per fight, against a named monster. The wiki gives 5 to 40 casts. Finishing it earns one VIP point.

| Level | Points | Reward |
|---|---:|---|
| 1 | 1 | An Affirmation Cookie in the next message after each finished quest |
| 2 | 7 | A free cookie on each ascension |
| 3 | 14 | The New-You tattoo: **unlocked** |
| 4 | 21 | The Incredible Self-Esteem skill, given with the next message and again on each ascension |
| 5 | 30 | A custom title, then another every 30 points |

This table is quoted from the wiki ([source notes](correspondence-council/source-notes.md)). The first New-You message confirms it, because every message states the current total and the next threshold.

- **Done means 30 points.** Later titles repeat the same reward.
- **Update, after the council's approval: more than 30 are already earned.** Session logs from 2017 to 2019, which this plan had not read, show it ([evidence](../iotm-completion-audit.md#correspondents)). The estimates below are kept as the council saw them. The quest policy applies only if a New-You message shows fewer than 30.
- **We have at least 14 points.** The exact number is unknown. Self-Esteem is not in the captured skills, but it arrives only with a New-You message, and none may have come this ascension.
- **Probably all 30 are already earned.** The 1,299 affirmations held in May 2022 mean about three and a half years of messages, each with a quest. A log from 2022-05-09 shows 221 Affirmation Cookies in the Display Case. Cookies come from finished quests or from the mall, and the only buying in the April to June 2022 logs is a standing order at 10 Meat that never filled. This is good evidence, not proof: purchases before April 2022 are not in the logs.
- **If so, the likely quest cost is zero,** and the first message should bring back Self-Esteem with no paid turns.
- **Worst case, 16 quests remain,** at most 7 of them before the skill. All 16 would cost at least 80 to 640 turns, or 0.36M to 2.88M Meat if all are paid. That counts casts. Only fights with the named monster count, so other monsters and noncombats in its zone add turns.
- **Self-Esteem also pays.** It gives 50 turns a day of a random affirmation. At the configured rates the seven average 62.5 Meat a turn (Always be Collecting 400, Work For Hours a Week 37.5, the rest 0), so about 3,100 Meat a day, or 1.1M a year. Existing code already casts it when it is known.
- **A cookie saves about 7,000 Meat,** since `diet.ash` already buys one when it pays.

**Quest policy**

1. **Ride along first.** If the monster lives in a zone one of our own grinds visits that day, cast the skill there. Garbo's turns cannot do this, because it fights with its own macros.
2. **Pay for a quest only when it passes the test the completion phase already uses:** the unlock value, shared over the quests of the whole stage, plus the cookie, must cover the turns. The completion phase divides by the work left; this rule divides by the whole stage, for the reason under "Limit".
   - **Count expected turns, not casts:** casts left ÷ the chance that a turn in that zone meets the monster. `smmCZoneScore` can work out that chance. For example, 5 casts against a monster met one turn in four take about 20 turns.
   - **Limit:** share the unlock value over the whole stage, 7 quests from 14 to 21 points and 9 from 21 to 30, and keep that limit for the stage. Today's unlock value is its maximum, 500,000, so the limit is about 17 expected turns a quest up to 21 points and about 14 up to 30. At the minimum (50,000) it would be about 3. A fixed limit keeps a stage's paid turns under its value plus its cookies. Sharing over only the points left would let the last quest's limit pass 100 turns, held to 40 only by the daily budget.
3. **Pay only if the quest can be finished that day.** The message says "today" and KoLmafia resets its quest counters daily, so an unfinished quest may be lost.
4. **Stay inside** `smm.daily.completionTurns` and `smm.completion.dailyBudget`. Skip any quest that needs a skill we do not have, a zone the completion phase excludes, a dangerous fight, or a displaced Sword or locket plan.

**The others**

- **Locket and other copiers:** no correspondent adds a monster. KoLmafia marks the Video Game monsters and the Xiblaxian political prisoner as not copyable.
- **Candles, Apron, Pen Pal and GameInform** have no permanent progress.
- **Xi** has seven permanent printer recipes. They are out of scope only because Xi is not owned. Its familiar is already in the terrarium.

## 5. The schedule

### Default by what is owned

| If the Options page lists | Default |
|---|---|
| Xi Receiver Unit, with recipes missing | **Xi first, for up to 25 deliveries,** then the next row that applies. See the steps below |
| New-You Club (expected) | **New-You** |
| Pen Pal but not New-You | Pen Pal, checked against 30 days of real deliveries |
| Candles but neither New-You nor Pen Pal | Candles |
| Only GameInform and the Apron | GameInform |

**The Xi steps**, needed only if Xi turns out to be owned:

1. Use a cache locator simcode to get the 5D printer. No recipe can arrive without one. Two cache locator simcodes were in Hagnk's on 2026-12-05, and the second transmission of an ascension always gives one.
2. Open each delivery and use each new recipe.
3. After 25 deliveries, stop unless the recipes gained are worth more than the 16,147 Meat a day given up. All seven would take about 25 only if every outcome is equally likely. Their high sale prices suggest they are much rarer.
4. Compare with buying the cheap ones: the space whiskey schematic averages 8,900 Meat and the xeno-goggles 19,836.

### What changes it

| Trigger | Action |
|---|---|
| This plan is approved | Switch to New-You before the next rollover |
| Monthly price check | Switch only if another owned correspondent is worth at least 20% more on that month's averages. Otherwise stay. |
| New-You reaches 30 points | No change. Its Meat value still leads |
| An ascension is planned | Select New-You before an unrestricted run: the first message brings back Self-Esteem and a free cookie, if those levels are reached |
| Sacha wants Candles for a day | Manual one-day override, set before rollover and switched back before the next |

**No seasonal window applies.** Prices of the affirmations and candles are the only thing expected to move.

**Ascending under restrictions.** Standard excludes New-You's 2017 items and Candles' 2021 items, and will exclude the Apron's from the start of 2027. Hardcore allows no pulls, so banked kits help only in Softcore. Choose the correspondent with the rest of the run's plan; the [ascension checklist](../ascension-checklist.md#1-set-the-route-before-spending-turns) has an entry for it.

### Why item-farming days are not a trigger

Three of the five equipment candles are one-handed weapons with +25% items. The best one-handed weapon we own for items gives +13%, so the gain is +12%, on three days in five.

The test is: item-farming fights × 0.6 × 12 × value of +1% items must exceed 7,088. [Measured in 554 days of logs](item-drop-value-and-candle-days.md) (#582):

| Value of +1% items | Fights a day needed to cover New-You's lead |
|---|---:|
| 1.2 Meat (measured, all zones but Barf Mountain) | about 820 |
| 2 Meat (configured, set for Barf Mountain) | about 490 |
| 2.5 Meat (measured, the Oasis) | about 390 |

**It fails.** We fight about 258 times a day outside Barf Mountain, and the test gives 2,148 Meat a day. No day of the last month reached 7,088. The configured 2 Meat is reasonable and stays.

## 6. Switching rules and costs

- **Free.** Switching takes no Meat, adventures or items, and VIP points are expected to stay. The wiki says VIP levels survive ascension but does not mention switching, so compare the total after the first switch back.
- **It never changes a delivery already received.** The wiki dates deliveries to rollover on some pages and to the first login on others. Switching before rollover is right either way.
- **The nightly run starts after rollover** (03:30 UTC). Its delivery has already come from the old setting, so a switch made in the run counts for the next night.
- **How often it can change is not documented.** The issue said once a day; no source we read states a limit. This plan never needs more than one change a day. Record what the game says the first time.
- **Finish today's New-You quest before switching away.** Whether it survives a switch is not documented. The wiki says it is lost on ascension.
- **Missed days:** Candles pile up until the next login, and Pen Pal banks up to five days. The others are not documented for normal play. The nightly login makes it rare.

KoLmafia support (r29557):

- `eudora` prints the current correspondent. `eudora newyou` switches; the others are `penpal`, `game`, `xi`, `candle` and `apron`.
- In ASH, `eudora()`, `eudora(string)` and `eudora_item()` do the same. After a switch KoLmafia re-reads the setting from the game, so a true result is real confirmation.
- `questEUNewYou` and the `_newYouQuest*` preferences hold the quest's skill, monster and count, read from the quest log.
- Nothing stores the VIP total or the owned list. Both must be read from the game's own pages.

## 7. Fit with the rest of the system

- **Workshed ([#548](https://github.com/sachamm/KoL/issues/548)) and garden ([#549](https://github.com/sachamm/KoL/issues/549)):** separate slots with separate limits. The only shared resource is turns for New-You quests, and the completion cap settles that.
- **Existing code:** nothing in this repository or KoLUtils reads or sets the correspondent. The installed autoscend only reads it. libram can switch it when an ascension is prepared.
- **Deposits:** the route's `museum.deposit` step runs before garbo and can already place affirmations, whose rankings are stored. That also keeps them from garbo, which can use Be a Mind Master as a banish. It uses Keep Free Hate in your Heart only when PvP fights are valued above it, which is not the default.
- **Diet:** `diet.ash` stays the only owner of the stomach.

## 8. Risks and measurement

| Risk | Guard |
|---|---|
| New-You is not on the Options page after all | Section 5 has the next choice. Never switch to one the page does not list |
| The switch does not take effect | Read the setting back, then confirm the next delivery is an affirmation |
| The mean depends on one item, and equal odds are assumed | Compare real deliveries after 30 days |
| The VIP rules differ from the wiki | The first message states the total and the next threshold. No paid quest before that |
| Kits deposited, then wanted | They cost about 150 Meat each. The case is never emptied |
| Automation costs more than it earns | Report first. Quests and measurement are separate, later issues |
| VIP points are lost by switching | Not expected. Record the total before and after any switch |
| The spending step buys too many kits | No `dc`, `targets` or `museumroute` command names the kits or the Apron enrollment form until follow-up 2's check shows the installed scripts exclude them |

**Where the data comes from:** deliveries do not appear in session logs. The in-game message gives the VIP total and the quest, but the copy of its text we have does not name the item. So the first follow-up issue takes the item from the message's attachment if one is shown, and otherwise from the change in inventory. It saves the first raw message, outside the repository, before the parser is written. The Apron's messages, saved on 2026-12-24, do attach the item; no New-You message has been seen yet.

**Judge it by:**

1. **After the first rollover:** an affirmation arrived, and the VIP total is known. If it is 21 or more, Incredible Self-Esteem arrived too.
2. **After 30 days:** mean value a day against 16,147. Chance alone gives anything from about 9,000 to 23,000. Outside that, re-price and look at the odds.
3. **Museum, every quarter:** places gained against the table in section 3 (4 to 5 a quarter), and all 18 ranks still in the top ten. Count deliveries beside places, because `smmSpend` also buys affirmations. The kits are confirmed in the case.
4. **Completionism:** VIP points gained, and paid turns spent on each.

## 9. Should a missing correspondent be bought?

No.

| Item | Cheapest known price | Gain over New-You a day | Pays back in |
|---|---:|---:|---|
| Xi Receiver Unit | about 402M (7 Mr. Accessories at the KoL Con 13 Merch Table, when it is open) | 14,558 at best, before saturating the market | at least 76 years |
| My Own Pen Pal kit | 500M | none | never |
| GameInformPowerDailyPro card | 990M (one sale) | none | never |

Completionism does not change this, because the goal covers owned items. Hundreds of millions of Meat buy far more Museum places elsewhere. Look again only at a very large discount.

## 10. Follow-up issues

Filed after the council approved the plan, in this order:

1. **Read, set and record the correspondent** ([#578](https://github.com/sachamm/KoL/issues/578)). An early `smmdaily` task (phase 1, so a day that stops later still sets it), with `smm.daily.eudora` as `off`, `report` or `act`, starting at `report`.
   - It reads the owned list by option number (1 to 6) and the current setting.
   - It applies the default from section 5, and confirms it at the next run.
   - When it switches away from New-You with a quest open, it does so in a late task, after the completion phase, so the quest is finished first (section 6). If a run stops before that task, the next run reports the missed override and clears it, so it never fires a day late.
   - `smm.daily.eudoraOverride` chooses a correspondent in advance for one delivery, and clears once that delivery is confirmed. A switch typed by hand after the night's run also lasts one delivery, because the next run switches back. Use one or the other, not both.
   - It records the day's item, VIP total and quest, as described in section 8. The recent events log announces the message. For the inventory method, it saves item counts at the end of each run, because the delivery arrives at login.
   - Once a month it prints, without acting, each owned correspondent's value at current averages and the last 30 days' real mean. That is the monthly price check in section 5.
   - It moves to `act` after one night's report matches the Options page.
   - **Done** ([#578](https://github.com/sachamm/KoL/issues/578)): built 2026-12-24 (see [Correspondent](../daily-script.md#correspondent)), moved `smm.daily.eudora` to `act` on 2026-12-25 (switching to New-You Club on 2026-12-26), and captured and parsed the first New-You Club message on 2026-12-27 (Daily Affirmation item table, VIP milestone bonus tables, and VIP points sentence wording verified).
2. **Protect and place the kits, then find other unranked items** ([#579](https://github.com/sachamm/KoL/issues/579)). In this order:
   - Add a setting that lists items `smmSpend` must not buy, starting with the kits. Built: `smm.IR.museumPause.<item ID>=buy`, on for the kits by default ([Museum settings](../collection-objective.md)).
   - Then deposit the kits with `dc addall`, which stores their ranking. First check that the installed scripts have the block: this must print `Museum pause buy`. An error, or anything else, means stop.

     ```text
     ash import <smmSpend.ash>; print(smmSpendBuyBlock($item[Black and White Apron Meal Kit]));
     ```

     Then, after the day's `smmdaily` run, preview and deposit. The preview should offer every kit but one, 953 on the 2026-12-05 count:

     ```text
     dc --dry-run addall Black and White Apron Meal Kit
     dc addall Black and White Apron Meal Kit
     ```
   - Then make `dc refresh` list owned items with no stored ranking, without looking them up, because each stored ranking lets `smmSpend` buy that item. Built. Before, it covered only the case and rankings already stored. That is why nearly a thousand kits went unnoticed, and other items may be hidden the same way.
3. **New-You quests** ([#580](https://github.com/sachamm/KoL/issues/580)). Load the quest log, then read the quest from KoLmafia's preferences before the grinds start (an empty skill or monster means no quest), cast through `smmConsult.ash`, ride along in our own grinds, and add `completion.newyou` ahead of `completion.locket` with the rules in section 4, counting expected turns. Start only if the first message shows fewer than 30 points. The old logs show more than 30, so it is not needed unless a message says otherwise.
4. **Correct the records** ([#581](https://github.com/sachamm/KoL/issues/581)). The audit's ownership rows, a New-You row in the audit and in `completion.read` (points known, next level, done at 30), Incredible Self-Esteem in the skill list of [#567](https://github.com/sachamm/KoL/issues/567), a correspondent entry in the ascension checklist, and Pen Pal's 22 products in `scripts/smmIotmItems.ash`, which lists none.
5. **Optional: test the Candles days** ([#582](https://github.com/sachamm/KoL/issues/582)). [Results](item-drop-value-and-candle-days.md):
   - **Item value: done.** It does not justify Candles (section 5).
   - **Prediction: partly done.** The published rule predicted the equipment candle on 590 of 591 logged days. The premium candle is unconfirmed.
   - **Left:** one trial delivery on a predicted Smoldering Clover day, worth about 2,250 a day at best if it works. Each such day also gives up a New-You quest.

## 11. Sources

- **Game rules:** KoL wiki pages [Correspondence](https://wiki.kingdomofloathing.com/Correspondence), [Correspondence strategy](https://wiki.kingdomofloathing.com/Correspondence_strategy), [New-You Club Membership Form](https://wiki.kingdomofloathing.com/New-You_Club_Membership_Form), [New-You Club Messages](https://wiki.kingdomofloathing.com/New-You_Club_Messages), [Affirmation Cookie](https://wiki.kingdomofloathing.com/Affirmation_Cookie), [Incredible Self-Esteem](https://wiki.kingdomofloathing.com/Incredible_Self-Esteem), [Our Daily Candles order form](https://wiki.kingdomofloathing.com/Our_Daily_Candles™_order_form), [Black and White Apron Enrollment Form](https://wiki.kingdomofloathing.com/Black_and_White_Apron_Enrollment_Form), [Prepare your Meal](https://wiki.kingdomofloathing.com/Prepare_your_Meal), [My Own Pen Pal kit](https://wiki.kingdomofloathing.com/My_Own_Pen_Pal_kit), [Pen Pal Messages](https://wiki.kingdomofloathing.com/Pen_Pal_Messages), [GameInformPowerDailyPro subscription card](https://wiki.kingdomofloathing.com/GameInformPowerDailyPro_subscription_card), [Xi Receiver Unit](https://wiki.kingdomofloathing.com/Xi_Receiver_Unit), [Transmission from planet Xi](https://wiki.kingdomofloathing.com/Transmission_from_planet_Xi) and [KoL Con 13 Merch Table](https://wiki.kingdomofloathing.com/KoL_Con_13_Merch_Table), read 2026-12-24. The passages the plan leans on are quoted in the [source notes](correspondence-council/source-notes.md).
- **KoLmafia r29557:** `items.txt`, `modifiers.txt`, `monsters.txt`, `defaults.txt` and [EudoraCommand.java](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/textui/command/EudoraCommand.java).
- **Prices:** `https://pricegun.loathers.net/api/<item ID>`. **Ranks:** `https://museum.loathers.net/item/<item ID>`. Both read 2026-12-24.
- **Account evidence:** local state captures, session logs and the saved tattoo page. They stay outside the repository ([game-state capture](../game-state.md)).

## Council record

Five independent reviewers score each round: valuation, KoL game, KoLmafia/ASH, Museum and completionism. Their papers are in [correspondence-council](correspondence-council/).

| Round | Scores | Mean |
|---|---|---:|
| 1 | 8.8, 8.7, 8.1, 9.0, 9.2 | **8.76** |
| 2 | 9.6, 9.6, 9.7, 9.7, 9.7 | **9.66** |
| 3 | 9.9, 9.9, 9.8, 9.9, 9.9 | **9.88** |
| 4 | 10.0, 9.9, 9.8, 9.7, 10.0 | **9.88** |
| 5 | 10.0, 10.0, 9.9, 9.9, 10.0 | **9.96** |

**Round 1 findings.** All five agreed with the main decision. Every must-fix finding was accepted.

| Finding | What changed |
|---|---|
| The item-farming trigger used the wrong weapon and rate | Corrected to +12% and both rates shown; no longer a trigger until measured |
| Two price triggers conflicted | One monthly rule |
| The food table did not use the configured rates | Recalculated; the conclusion is firmer |
| Xi was ranked first without a market check, and its reason for being out of scope was wrong | A stint of about 25 deliveries for the recipes, then New-You; non-ownership is the only reason |
| The paid-quest rule did not match the completion phase, and had no total cost or deadline | Uses the existing value test, states the cost, and requires finishing the same day |
| VIP rules were stated without support a reviewer could check | Quoted in the source notes, and confirmed by the first message before any paid quest |
| Delivery timing, Pen Pal's backlog and restricted ascensions were wrong or missing | Corrected in sections 5 and 6 |
| The first follow-up issue could not know tomorrow's farming, and had no phase or data source | Reduced to default plus override, placed in phase 1, reads the daily message |
| Existing deposit commands were overlooked, and the spending step cannot aim for #2 | Manual commands in section 1; the follow-up now fixes the missing ranking |
| No Museum result over time, and the cheap next kit places were missing | Both tables added |
| autoscend does not switch correspondents; the checklist has no entry | Corrected; entry added to follow-up 4 |

One optional suggestion was declined: choosing the better of two *predicted* correspondents each day. The wiki says New-You's aftercore picks are random, so only Candles can be predicted.

**Round 2 findings.** Fresh reviewers, all agreeing with the main decision. Every must-fix finding was accepted.

| Finding | What changed |
|---|---|
| Quest costs counted casts, not turns (three reviewers) | The total is now a minimum, and the paid-quest test uses expected turns |
| The Xi case missed the 5D printer and had no stop | Printer first, then a review after 25 deliveries |
| "VIP points stay" was stated as fact | Marked as expected, with a check |
| "No rotation pays" contradicted follow-up 5 | Now says the possible gain is untested |
| The tie rule could never apply | Deleted |
| The Museum forecast assumed other collections stand still | "Up to 21, expect about 18"; the quarterly check is 4 to 5 |
| The spending step could buy kits without asking | Warning added; follow-up 2 adds an exclusion setting |
| The daily message may not name the item | Read from the attachment or the inventory change |

The optional suggestions were taken too. Since round 2, the goals also ask for [every obtainable skill](../aftercore-goals.md#completionism), so section 4 now counts Incredible Self-Esteem as a target.

**Round 3 findings.** Fresh reviewers again, each with one or two small findings. All were accepted.

| Finding | What changed |
|---|---|
| The paid-quest limit rose as points were earned (two reviewers) | One fixed limit for each stage |
| `dc refresh` in section 1 would switch on kit buying | Line removed; the ranking waits for follow-up 2 |
| Old logs suggest all 30 VIP points are already earned | Evidence added; the quest cost is now a worst case |
| The override's timing was wrong, and the monthly check had no owner | Both corrected in follow-up 1 |

**Round 4 findings.** Two reviewers found nothing to fix. The other three findings were accepted.

| Finding | What changed |
|---|---|
| `dc addall` stores the kit ranking itself, so round 3's fix did not hold | No `dc` command for the kits in section 1; follow-up 2 blocks buying first, then deposits |
| The cookie count was wrong (221, not 292) and the evidence overstated | Corrected; "good evidence" |
| A one-day override would switch before the day's quest was done | It switches in a late task |
| The "40 turns" comparison was wrong | Corrected to "over 100, held to 40 by the daily budget" |

**Round 5 findings.** Three reviewers found nothing to fix. Two found the same small gap, fixed after the round and not re-reviewed.

| Finding | What changed |
|---|---|
| Commands that name the Apron enrollment form, and `targets` and `museumroute`, also store the kit ranking | The caution in section 1 and the risk table now cover them |

The optional suggestions on follow-ups 1 and 2 and the Xi steps were taken.

**Independent pre-review** (a different reviewer, after round 5): one P2 and three optional P3s, all fixed. The P2 was a leftover sentence in the paid-quest rule that still divided by "the points left", against the fixed limit below it.
