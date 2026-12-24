# Correspondence (Eudora) slot plan

**Status:** draft for council round 1.
**Tracking issue:** [#550](https://github.com/sachamm/KoL/issues/550).
**Serves:** [aftercore goals](../aftercore-goals.md): the Museum first, then completionism.
**Scope:** planning only. Nothing here logs in, switches the correspondent, eats, buys or deposits.

## 1. Decision

One correspondent is active at a time and sends one delivery a day. In short:

1. **Make the New-You Club the default correspondent.** Its daily item is worth about 16,100 Meat, against about 9,100 for Our Daily Candles and about 150 for the Black and White Apron, the last correspondent seen active. It is also the only owned one with permanent progress left to make.
2. **Use Our Daily Candles only on days with a known payoff:** a planned item-farming block, or (later, if predicted) a Smoldering Clover day.
3. **Stop collecting Apron meal kits.** About 950 are banked and more cost about 150 Meat each. Put the bank in the Display Case, where it would rank about #5 at once.
4. **Buy no missing correspondent.** The best one would take decades to pay for itself.

The slot is small: New-You earns about 0.7% of a 540-turn Barf Mountain day. The first switch captures nearly all of the value, so automation should stay small too.

## 2. What is owned

Ownership is an account flag, listed only on `account.php?tab=correspondence`. That page has not been captured, so this is evidence from local files, read on 2026-12-24.

| Correspondent | Owned? | Evidence |
|---|---|---|
| Black and White Apron | **Yes** | Session log: form bought from Mr. Store and used on 2024-01-28. Kit stock rose by exactly one per game day across four state captures, 2026-11-27 to 2026-12-04. |
| Our Daily Candles | **Yes** | A runed taper candle was wielded on days from 2022-04-19 to 2024-01-24. It is an untradeable quest item that vanishes at rollover and comes only from this subscription. |
| New-You Club | **Yes, by inference** | The New-You tattoo is on the "tattoos you have unlocked" page saved 2026-12-03. It needs 14 VIP points, which come only from quests in New-You messages. The [audit](../iotm-completion-audit.md#not-owned) listed it as not owned. |
| My Own Pen Pal kit | Unknown | No conclusive evidence. Older than the audit's cut-off for owned items. |
| GameInformPowerDailyPro | Unknown | None found. Also older than the cut-off. |
| Xi Receiver Unit | Probably not | No 5D printer recipe is unlocked in KoLmafia's preferences, and there is no printer or wrist-puter. |

The issue listed five correspondents. The Apron is the sixth, and it was the active one.

**Last confirmed active:** the Apron, on 2026-12-04. Today's setting has not been read.

**Question for Sacha (Q1):** which names are in the Correspondence drop-down in Options? The follow-up in section 9 also reads this automatically. The plan does not wait for the answer: section 5 covers every case.

## 3. What each one is worth

Prices are Pricegun averages of completed sales, read 2026-12-24. That is the "recent average sale price" the [goals](../aftercore-goals.md#spending-rules) use. A copy the Museum still needs is worth the purchase it saves, and a surplus copy is worth its sale, so the same average serves for both. These are before selling costs and undercutting.

| Correspondent | Delivery in aftercore | Meat a day | 30 days | 365 days | Permanent progress |
|---|---|---:|---:|---:|---|
| **New-You Club** | One of 7 Daily Affirmations, random | **16,147** | 484,000 | 5.89M | **VIP levels** (section 4) |
| **Our Daily Candles** | 1 premium candle, 2 different basic candles, 1 equipment candle that lasts the day | **9,059** plus the equipment | 272,000 | 3.31M | None |
| **Black and White Apron** | 1 meal kit | **146** | 4,400 | 53,000 | None |
| My Own Pen Pal kit | One of 22 items; odds unpublished | 12,500–16,000 if all are equally likely | 376,000–481,000 | 4.6–5.9M | None |
| GameInformPowerDailyPro | 1 magazine | 446 | 13,400 | 163,000 | None |
| Xi Receiver Unit | 1 transmission from planet Xi | 30,705 sold unopened | 921,000 | 11.2M | 7 printer recipes and a familiar |

How the figures are built:

- **New-You** is the mean of: Always be Collecting 60,063; Think Win-Lose 25,961; Work For Hours a Week 10,360; Keep Free Hate in your Heart 7,216; Be Superficially interested 6,350; Be a Mind Master 2,579; Adapt to Change Eventually 498.
- **Candles** is the mean premium candle (7,146) plus two mean basic candles (957 each). Premium: Smoldering Clover 23,367; Salsa Caliente 11,959; Scent of a Human 152; Napalm In The Morning 150; The Beast Within 100. Basic: rainbow glitter 3,189; votive of confidence 790; ear 449; natural magick 222; banana 134.
- **Pen Pal** depends on one thinly traded figurine: the low figure prices it at its 60-day average, the high figure at its last average.

**How firm is New-You's lead of 7,088 a day?**

- Always be Collecting alone would have to fall from 60,063 to about 10,450 to erase it.
- Think Win-Lose has had many sales near 100 Meat. At 100, New-You is still worth 12,452.
- One copy of each affirmation a week is under 2% of recent sales volume, so our own sales should not move the price.

### The Museum side

Every output above can be bought, so a correspondent never opens a rank that Meat cannot. It saves purchases. Museum counts were read on 2026-12-24 (our rank from the Museum page):

| Collection | Our rank | Note |
|---|---|---|
| 7 Daily Affirmations | #7–#10, all in the top ten | Keep Free Hate in your Heart is the weakest: #10, with 204 copies against 201 for the next collector |
| Affirmation Cookie | #7 | Earned only through New-You quests, or bought |
| 10 candles | #3–#9, all in the top ten | Banana candle is the weakest, at #9 |
| **Meal kit** | **None in the case** | Only 87 collections hold any. Tenth place has 246, fifth has 902, second has 1,314 |

New-You therefore feeds the seven affirmations and the cookie, where the ranks are lower and each copy costs more. The candles are cheap to defend with Meat.

**The kits are the one placement available now.** About 950 kits placed today would be #5. About 370 more, some 55,000 Meat at the average price, would make #2. First place needs over 46,600 and is a normal spending decision, not part of this plan. The kits were never in the case because their ranking had never been looked up.

### Should the kits be eaten instead?

Not on present figures. A kit is size 3 and gives 12 adventures, plus 100 turns of one effect fixed by its seed: +100% Meat, +50% items, +10 familiar weight, +100% initiative, +3 resistance or +3 stats. It is not a choice.

| Food (turn value 4,500, effects at the diet's own rates) | Net Meat per fullness |
|---|---:|
| jumping horseradish | 46,250 |
| meal kit, best case (+100% Meat or +50% items) | 32,950 |
| FantasyRealm turkey leg | 31,500 |
| meal kit, effect worth nothing | 17,950 |

The diet planner does not know the kit exists. Pantry ingredients can add up to five more effects and were not priced. Kits stay cheap to rebuy, so placing them loses nothing if a later diet change wants some.

## 4. Completionism

**Only New-You has permanent progress to make.** Each New-You message carries one quest: cast a named skill, once per fight, against a named monster, 5 to 40 times. Finishing it gives one VIP point.

| Level | Points | Reward |
|---|---:|---|
| 1 | 1 | An Affirmation Cookie in the message after each finished quest |
| 2 | 7 | A free cookie on each ascension |
| 3 | 14 | The New-You tattoo: **unlocked** |
| 4 | 21 | The Incredible Self-Esteem skill, given with the next message and again on each ascension |
| 5 | 30 | A custom title, repeated every 30 points |

- **Done means 30 points.** Later titles repeat the same reward and are not counted.
- **We have at least 14 points, and the exact number is unknown.** Self-Esteem is missing from the captured skill list, but that proves nothing: it is given only with a New-You message, and none may have arrived this ascension. Every message states the current total, so the first delivery answers it.
- **At most 16 quests remain,** and possibly none.
- **The Affirmation Cookie has a daily eating limit of one.** `diet.ash` already eats a bought cookie when it pays, so each earned cookie saves about 7,000 Meat.

**Quest policy.** A quest cannot pay for itself with paid turns: at 4,500 a turn, one cookie covers less than two of them. So:

1. Always check whether the monster lives in a zone the day already visits. If it does, cast the skill there. This costs nothing but the cast.
2. Otherwise the quest is ordinary completionism work. It competes inside the existing `smm.daily.completionTurns` cap and completion budget, ranked by turns per point. It gets no budget of its own.
3. Skip any quest that needs a new zone unlock, a dangerous fight or a displaced Sword or locket plan.

Once 30 points are reached, New-You stays the default on Meat alone.

**No correspondent adds a locket monster.** KoLmafia marks the Video Game monsters and the Xiblaxian political prisoner as not copyable. The Candles, Apron and Pen Pal have no permanent progress.

**Xi would add progress but is out of scope.** The goal covers Items of the Month that Tquilla owns. The Xi Receiver Unit was a KoL Con item, not an Item of the Month, and is probably not owned.

## 5. The schedule

### Default by what is owned

Use the first row that applies:

| If the drop-down shows | Default | Why |
|---|---|---|
| Xi Receiver Unit | Xi, after New-You reaches 30 points | Highest daily value. Use the first two transmissions each ascension, then sell unless a recipe is missing |
| New-You Club (expected) | **New-You** | Highest value among those owned, and VIP progress |
| Pen Pal but not New-You | Pen Pal | About the same value as New-You. Re-check with 30 days of real deliveries |
| Candles but not those above | Candles | |
| Only GameInform or the Apron | GameInform | 446 against 146 a day |

### What changes it

| Trigger | Switch to | Rule |
|---|---|---|
| First run of this plan | New-You | Before the next rollover. Each day's delay costs about 16,000 Meat |
| **Item-farming day planned** for tomorrow | Candles for that day | Only if at least about 90 turns will be fought in an outfit where the candle weapon is really worn (see below) |
| Smoldering Clover day, if predicted | Candles for that day | Worth 25,281 against 16,147. Happens on 1 day in 5 at most, so about 1,800 a day on average. Optional |
| Prices move | The better one | Re-price monthly. Switch only when the other leads by more than 20% on a 30-day view |
| An ascension is planned | See below | |
| New-You is worth less than Candles and 30 points are reached | Candles | |

**The item-farming rule.** Three of the five equipment candles are one-handed weapons with +25% items. The best such weapon owned today gives +10%, so the gain is +15%, on three days in five.

- At Barf Mountain +15% items is worth about 11 Meat a turn, and a better weapon is normally worn there. Ignore it.
- In a collection block, the diet's rate of 9 Meat for each +1% makes it about 135 a turn. New-You's lead of 7,088, divided by 135 and by 3 days in 5, gives about 88 turns.
- That 9 Meat is a policy constant, not a measurement. Check it against the real block before relying on it.

**Ascending.** Tquilla is not about to ascend, but when it happens:

- Select New-You before ascending. The first message of the run restores Self-Esteem and brings a free cookie, if those levels are reached.
- During the run, the choice belongs to the [ascension checklist](../ascension-checklist.md). In-run New-You deliveries are predictable. Banked kits can be pulled, so the Apron is not needed for them.
- An unfinished New-You quest is lost on ascension.

## 6. Switching rules and costs

- **Free.** Switching takes no Meat, adventures or items, and loses no permanent progress. VIP points stay with the account.
- **It applies to the next delivery.** Deliveries arrive at the first login after rollover, from whichever correspondent is selected then. So switch **before** rollover for tomorrow. Today's delivery is not replaced.
- **How often it can change is not documented.** The issue said once a day. No wiki page states a limit. This plan never needs more than one change a day, so it holds either way. Record what the game says the first time.
- **Today's New-You quest:** finish it before switching away. Whether an open quest survives a switch or the next message is not documented.
- **Missed days:** Candles pile up until the next login. For the others this is only documented after a restricted run. The nightly login makes it rare.

KoLmafia support (r29557):

- `eudora` prints the current correspondent. `eudora newyou` switches, and `penpal`, `game`, `xi`, `candle` and `apron` are the others.
- In ASH, `eudora()`, `eudora(string)` and `eudora_item()` do the same.
- `questEUNewYou` and the `_newYouQuest*` preferences track the quest's skill, monster and count.
- Nothing stores the VIP total or the list of owned correspondents. Both must be read from the game's own pages.

## 7. Fit with the rest of the system

- **Workshed ([#548](https://github.com/sachamm/KoL/issues/548)) and garden ([#549](https://github.com/sachamm/KoL/issues/549)):** separate slots with separate limits. The only thing shared is time: a New-You quest with paid turns competes with every other use of a turn, and the completion cap already settles that.
- **Existing code:** nothing in this repository or KoLUtils reads or sets the correspondent. autoscend and libram can switch it when an ascension is prepared. garbo does not.
- **Garbo and the affirmations:** garbo can use Keep Free Hate in your Heart for PvP and Be a Mind Master as a banish. New copies should go to the Display Case before garbo starts, as with other Museum items.
- **Deposits and sales:** use the existing Display Case and store code. No new selling logic.
- **Diet:** `diet.ash` stays the only owner of the stomach.

## 8. Risks and measurement

| Risk | Guard |
|---|---|
| New-You is not in the drop-down after all | Section 5 has the next choice. Never switch to a name the page does not list |
| The switch does not take effect | Read the setting back, then confirm the next delivery is an affirmation |
| Mean value depends on one item | Compare real deliveries after 30 days. Seven equally likely items is itself an assumption |
| Kits deposited, then wanted | They cost about 150 Meat each. The case is never emptied |
| Automation costs more than it earns | Report first. Prediction and quests are separate, later issues |

**Record each day:** correspondent, items received, VIP total and quest, and Meat value at that day's average price.

**Judge it by:**

1. After the first rollover: an affirmation arrived, and the VIP total is known.
2. After 30 days: mean value a day against 16,147. With one random item a day, expect anything from about 9,000 to 23,000. Outside that, re-price and look at the odds.
3. Museum: the kit placement is confirmed in the case, and all 18 affirmation, cookie and candle ranks are still in the top ten.
4. Completionism: VIP points gained, and paid turns spent for each.

## 9. Should a missing correspondent be bought?

No.

| Item | Last average price | Gain over New-You a day | Pays back in |
|---|---:|---:|---|
| Xi Receiver Unit | 498M | 14,558 | about 94 years |
| My Own Pen Pal kit | 500M | none | never |
| GameInformPowerDailyPro card | 990M (one sale) | none | never |

Completionism does not change this. The goal covers owned Items of the Month, and half a billion Meat buys far more Museum places elsewhere. Look again only if one is offered at a very large discount.

## 10. Follow-up issues

To be filed when the plan is approved, in this order:

1. **Read and switch the correspondent.** A `correspondence` task in `smmdaily`, with `smm.daily.eudora` set to `off`, `report` or `act`. It reads the owned list and the current setting, applies section 5 and verifies the change. Default `report` until Sacha approves `act`.
2. **Place the meal kits.** Look up the ranking, move the kits from inventory and Hagnk's into the case, and let the spending step consider #2.
3. **New-You VIP quests.** Read the total from the message, add a row to `completion.read`, and do quests that fit the day's zones. Paid turns only inside the completion cap.
4. **Correct the records.** Fix the audit's ownership rows and add Pen Pal's 22 products to `scripts/smmIotmItems.ash`, which lists none.
5. **Optional: predict Candles deliveries** and use them for Clover days and item-farming days. Worth about 1,800 Meat a day at most from Clover days, so last.

The one manual step that needs no code: type `eudora newyou` in KoLmafia before the next rollover, if New-You is in the drop-down.

## 11. Sources

- **Game rules:** KoL wiki pages [Correspondence](https://wiki.kingdomofloathing.com/Correspondence), [Correspondence strategy](https://wiki.kingdomofloathing.com/Correspondence_strategy), [New-You Club Membership Form](https://wiki.kingdomofloathing.com/New-You_Club_Membership_Form), [New-You Club Messages](https://wiki.kingdomofloathing.com/New-You_Club_Messages), [Affirmation Cookie](https://wiki.kingdomofloathing.com/Affirmation_Cookie), [Incredible Self-Esteem](https://wiki.kingdomofloathing.com/Incredible_Self-Esteem), [Our Daily Candles order form](https://wiki.kingdomofloathing.com/Our_Daily_Candles™_order_form), [Black and White Apron Enrollment Form](https://wiki.kingdomofloathing.com/Black_and_White_Apron_Enrollment_Form), [Prepare your Meal](https://wiki.kingdomofloathing.com/Prepare_your_Meal), [My Own Pen Pal kit](https://wiki.kingdomofloathing.com/My_Own_Pen_Pal_kit), [GameInformPowerDailyPro subscription card](https://wiki.kingdomofloathing.com/GameInformPowerDailyPro_subscription_card), [Xi Receiver Unit](https://wiki.kingdomofloathing.com/Xi_Receiver_Unit), [Transmission from planet Xi](https://wiki.kingdomofloathing.com/Transmission_from_planet_Xi), read 2026-12-24.
- **KoLmafia r29557:** `items.txt`, `modifiers.txt`, `monsters.txt`, `defaults.txt` and [EudoraCommand.java](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/textui/command/EudoraCommand.java).
- **Prices:** `https://pricegun.loathers.net/api/<item ID>`. **Ranks:** `https://museum.loathers.net/item/<item ID>`. Both read 2026-12-24.
- **Account evidence:** local state captures, session logs and the saved tattoo page. They stay outside the repository ([game-state capture](../game-state.md)).
