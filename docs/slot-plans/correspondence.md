# Correspondence (Eudora) slot plan

**Status:** revised after council round 1 (mean 8.76); round 2 pending. See [council record](#council-record).
**Tracking issue:** [#550](https://github.com/sachamm/KoL/issues/550).
**Serves:** [aftercore goals](../aftercore-goals.md): the Museum first, then completionism.
**Scope:** planning only. Nothing here logs in, switches the correspondent, eats, buys or deposits.

## 1. Decision

One correspondent is active at a time and sends one delivery a day.

1. **Make the New-You Club the default.** Its daily item is worth about 16,100 Meat, against about 9,100 for Our Daily Candles and about 150 for the Black and White Apron, the last one seen active. It is also the only owned one with permanent progress left.
2. **Leave it there.** No routine rotation pays on the figures we have. Candles stays available as a one-day manual override.
3. **Put the banked Apron meal kits in the Display Case.** There were 954 on 2026-12-05, and none are in the case. They would rank #5 at once.
4. **Buy no missing correspondent.** The best one would take decades to pay for itself.

### What Sacha can do now, with no new code

In KoLmafia, if "New-You Club" is in the Correspondence drop-down in Options:

```text
eudora newyou
dc refresh Black and White Apron Meal Kit
dc --dry-run addall Black and White Apron Meal Kit
dc addall Black and White Apron Meal Kit
```

The first line matters most: each day's delay costs about 16,000 Meat. The rest place the kits, including those in Hagnk's.

The slot is small. New-You earns about 0.7% of a 540-turn Barf Mountain day, so automation should stay small too.

## 2. What is owned

Ownership is an account flag, listed only on `account.php?tab=correspondence`. That page has not been captured, so this is evidence from local files, read on 2026-12-24.

| Correspondent | Owned? | Evidence |
|---|---|---|
| Black and White Apron | **Yes** | Session log: form bought from Mr. Store and used on 2024-01-28. Kit stock rose by exactly one per game day across four state captures, 2026-11-27 to 2026-12-05. |
| Our Daily Candles | **Yes** | A runed taper candle was wielded on days from 2022-04-19 to 2024-01-24. It is an untradeable quest item that vanishes at rollover and comes only from this subscription. |
| New-You Club | **Yes, by inference** | The New-You tattoo is on the "tattoos you have unlocked" page saved 2026-12-03. The wiki says it needs 14 VIP points, which come only from quests in New-You messages. The [audit](../iotm-completion-audit.md#not-owned) listed it as not owned. |
| My Own Pen Pal kit | Unknown | No conclusive evidence. Older than the oldest item the audit found owned. |
| GameInformPowerDailyPro | Unknown | None found. Also older than that. |
| Xi Receiver Unit | Probably not | KoLmafia shows no 5D printer recipe unlocked, and there is no printer or wrist-puter. |

The issue listed five correspondents. The Apron is the sixth. It was still active on 2026-12-05; today's setting has not been read.

**Question for Sacha (Q1):** which names are in the Correspondence drop-down? The plan does not wait for the answer: [section 5](#5-the-schedule) covers every case, and the first follow-up issue reads the list automatically.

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

### The Museum side

Every regular delivery can be bought, so a correspondent never opens a rank that Meat cannot. It saves purchases. This is what 365 deliveries would do if every copy is placed and other collections stand still (Museum counts read 2026-12-24):

| Default | Ranks now | Ranks after a year | Places gained |
|---|---|---|---:|
| **New-You** | Collecting 8, Win-Lose 7, Superficially 8, Adapt 9, Mind Master 7, Work 8, Free Hate 10 | 5, 3, 6, 5, 4, 6, 7 | **21** |
| Candles | Scent 6, Beast 6, Napalm 6, magick 5, banana 9; five others from 3 to 6 | 4, 5, 4, 3, 6; the others unchanged | 10 |
| Apron | Kits 5, once placed | 2 | 3, which about 53,000 Meat also buys |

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

- **Place the 953 first.** It gives up at most about 125,000 Meat of sales.
- **Buying up to #2 is a separate one-time choice for Sacha.** The goals accept any place in the top ten, so the plan does not assume it.
- **The spending step will not aim for #2.** Once a ranking is stored, `smmSpend` aims at first place and may buy part of that gap when kits are on sale, inside its usual daily limits.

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

**Among the owned correspondents, only New-You has permanent progress to make.** Each message carries one quest: cast a named skill, once per fight, against a named monster. The wiki gives 5 to 40 casts. Finishing it earns one VIP point.

| Level | Points | Reward |
|---|---:|---|
| 1 | 1 | An Affirmation Cookie in the next message after each finished quest |
| 2 | 7 | A free cookie on each ascension |
| 3 | 14 | The New-You tattoo: **unlocked** |
| 4 | 21 | The Incredible Self-Esteem skill, given with the next message and again on each ascension |
| 5 | 30 | A custom title, then another every 30 points |

This table is quoted from the wiki ([source notes](correspondence-council/source-notes.md)). The first New-You message confirms it, because every message states the current total and the next threshold.

- **Done means 30 points.** Later titles repeat the same reward.
- **We have at least 14 points.** The exact number is unknown. Self-Esteem is not in the captured skills, but it arrives only with a New-You message, and none may have come this ascension.
- **At most 16 quests remain,** possibly none. That is 80 to 640 fights, or 0.36M to 2.88M Meat if every one were a paid turn.
- **Side benefits are small.** A cookie saves about 7,000 Meat, since `diet.ash` already buys one when it pays. Self-Esteem is worth about 3,000 Meat a day, and existing code already casts it when it is known.

**Quest policy**

1. **Ride along first.** If the monster lives in a zone one of our own grinds visits that day, cast the skill there. Garbo's turns cannot do this, because it fights with its own macros.
2. **Pay for a quest only when it passes the test the completion phase already uses:** the unlock value, shared over the points left, plus the cookie, must cover the turns. At the highest unlock value (500,000) that allows about 17 paid turns a quest up to 21 points, and about 13 up to 30. At the lowest (50,000) it allows about 3.
3. **Pay only if the quest can be finished that day.** The message says "today" and KoLmafia resets its quest counters daily, so an unfinished quest may be lost.
4. **Stay inside** `smm.daily.completionTurns` and `smm.completion.dailyBudget`. Skip any quest that needs a new zone, a dangerous fight or a displaced Sword or locket plan.

**The others**

- **Locket and other copiers:** no correspondent adds a monster. KoLmafia marks the Video Game monsters and the Xiblaxian political prisoner as not copyable.
- **Candles, Apron, Pen Pal and GameInform** have no permanent progress.
- **Xi** has seven permanent printer recipes. They are out of scope only because Xi is probably not owned. Its familiar is already in the terrarium.

## 5. The schedule

### Default by what is owned

| If the drop-down shows | Default |
|---|---|
| New-You Club (expected) | **New-You** |
| Xi Receiver Unit, with recipes missing | **Xi first, for about 25 deliveries,** opening each one until all seven recipes are used. Then New-You. This costs about 400,000 Meat of New-You deliveries, and New-You loses no points by waiting |
| Pen Pal but not New-You | Pen Pal, checked against 30 days of real deliveries |
| Candles but neither New-You nor Pen Pal | Candles |
| Only GameInform and the Apron | GameInform |

The 25 deliveries assume every kind of transmission is equally likely, which is not documented.

### What changes it

| Trigger | Action |
|---|---|
| This plan is approved | Switch to New-You before the next rollover |
| Monthly price check | Switch only if another owned correspondent is worth at least 20% more on that month's averages. Otherwise stay. Before 30 VIP points, New-You also wins ties |
| New-You reaches 30 points | No change. Its Meat value still leads |
| An ascension is planned | Select New-You before an unrestricted run: the first message brings back Self-Esteem and a free cookie, if those levels are reached |
| Sacha wants Candles for a day | Manual one-day override, set before rollover and switched back before the next |

**No seasonal window applies.** Prices of the affirmations and candles are the only thing expected to move.

**Ascending under restrictions.** Standard excludes New-You's 2017 items and Candles' 2021 items, and will exclude the Apron's from the start of 2027. Hardcore allows no pulls, so banked kits help only in Softcore. Choose the correspondent with the rest of the run's plan; the [ascension checklist](../ascension-checklist.md) needs an entry for it.

### Why item-farming days are not a trigger yet

Three of the five equipment candles are one-handed weapons with +25% items. The best one-handed weapon we own for items gives +13%, so the gain is +12%, on three days in five.

| Value of +1% items | Turns a day needed to cover New-You's lead |
|---|---:|
| 2 Meat (configured, set for Barf Mountain) | about 490 |
| 9 Meat (the diet code's fallback) | about 110 |

Neither rate was measured in a collection zone, and most turns are at Barf Mountain with a better weapon. So this stays off until a real block is measured. The test is: item-farming turns × 0.6 × 12 × measured value of +1% items must exceed 7,088.

## 6. Switching rules and costs

- **Free.** Switching takes no Meat, adventures or items, and VIP points stay with the account.
- **It never changes a delivery already received.** The wiki dates deliveries to rollover on some pages and to the first login on others. Switching before rollover is right either way.
- **The nightly run starts after rollover** (03:30 UTC). Its delivery has already come from the old setting, so a switch made in the run counts for the next night.
- **How often it can change is not documented.** The issue said once a day; no source we read states a limit. This plan never needs more than one change a day. Record what the game says the first time.
- **Finish today's New-You quest before switching away.** Whether it survives a switch is not documented. The wiki says it is lost on ascension.
- **Missed days:** Candles pile up until the next login, and Pen Pal banks up to five days. The others are not documented for normal play. The nightly login makes it rare.

KoLmafia support (r29557):

- `eudora` prints the current correspondent. `eudora newyou` switches; the others are `penpal`, `game`, `xi`, `candle` and `apron`.
- In ASH, `eudora()`, `eudora(string)` and `eudora_item()` do the same. After a switch KoLmafia re-reads the setting from the game, so a true result is real confirmation.
- `questEUNewYou` and the `_newYouQuest*` preferences track the quest's skill, monster and count.
- Nothing stores the VIP total or the owned list. Both must be read from the game's own pages.

## 7. Fit with the rest of the system

- **Workshed ([#548](https://github.com/sachamm/KoL/issues/548)) and garden ([#549](https://github.com/sachamm/KoL/issues/549)):** separate slots with separate limits. The only shared resource is turns for New-You quests, and the completion cap settles that.
- **Existing code:** nothing in this repository or KoLUtils reads or sets the correspondent. The installed autoscend only reads it. libram can switch it when an ascension is prepared.
- **Deposits:** the route's `museum.deposit` step runs before garbo and can already place affirmations, whose rankings are stored. That also keeps them from garbo, which can use Be a Mind Master as a banish. It uses Keep Free Hate in your Heart only when PvP fights are valued above it, which is not the default.
- **Diet:** `diet.ash` stays the only owner of the stomach.

## 8. Risks and measurement

| Risk | Guard |
|---|---|
| New-You is not in the drop-down after all | Section 5 has the next choice. Never switch to one the page does not list |
| The switch does not take effect | Read the setting back, then confirm the next delivery is an affirmation |
| The mean depends on one item, and equal odds are assumed | Compare real deliveries after 30 days |
| The VIP rules differ from the wiki | The first message states the total and the next threshold. No paid quest before that |
| Kits deposited, then wanted | They cost about 150 Meat each. The case is never emptied |
| Automation costs more than it earns | Report first. Quests and measurement are separate, later issues |

**Where the data comes from:** deliveries do not appear in session logs. Each day's in-game message names the item, the VIP total and the quest, so the first follow-up issue reads that message and records it.

**Judge it by:**

1. **After the first rollover:** an affirmation arrived, and the VIP total is known.
2. **After 30 days:** mean value a day against 16,147. Chance alone gives anything from about 9,000 to 23,000. Outside that, re-price and look at the odds.
3. **Museum, every quarter:** places gained against the table in section 3 (about 5 a quarter), and all 18 ranks still in the top ten. The kits are confirmed in the case.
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

To be filed when the plan is approved, in this order:

1. **Read, set and record the correspondent.** An early `smmdaily` task (phase 1, so a day that stops later still sets it), with `smm.daily.eudora` as `off`, `report` or `act`, starting at `report`.
   - It reads the owned list by option number (1 to 6) and the current setting.
   - It applies the default from section 5, or a one-day manual override, and confirms it at the next run.
   - It reads the day's message and records the item, VIP total and quest.
2. **Find owned items with no stored ranking.** `dc refresh` covers only the case and rankings already stored. That is why nearly a thousand kits went unnoticed, and other items may be hidden the same way. The kits themselves need only the commands in section 1.
3. **New-You quests.** Read the quest from issue 1's record before the grinds start, ride along in our own grinds, and add `completion.newyou` ahead of `completion.locket` with the rules in section 4. Start only if the first message shows fewer than 30 points.
4. **Correct the records.** The audit's ownership rows, a correspondent entry in the ascension checklist, and Pen Pal's 22 products in `scripts/smmIotmItems.ash`, which lists none.
5. **Optional: test the Candles days.** Measure what +1% items is worth in a collection block. Candles picks are predictable, so also test switching for Smoldering Clover days: 25,281 against 16,147, or about 1,800 a day on average at best.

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
