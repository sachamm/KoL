# What +1% item drop is worth, and whether candle days can be predicted

**Issue:** [#582](https://github.com/sachamm/KoL/issues/582), follow-up 5 of the [correspondence plan](correspondence.md#10-follow-up-issues). Measured 2026-12-24 from archived session logs. Nothing was switched, bought or changed in the game.

## Results

1. **+1% item drop is worth about 1.2 Meat a fight in our item zones, and about 2.5 in the Oasis,** our main collection block. The configured `smm.ItemDropValue` of 2.0 is reasonable and stays. The diet code's fallback of 9 is far too high for these zones.
2. **Item farming does not justify Our Daily Candles.** The issue's test gives 2,148 Meat a day in the last month and 3,600 to 4,200 in earlier periods. It needs 7,088.
3. **The candle rule is real.** The published seed formula predicted the equipment candle on 590 of 591 logged days, including all 516 in aftercore.
4. **Clover days cannot be scheduled yet.** The logs show which equipment candle came, not which premium one, and the seeds we would need now are higher than any we have seen. Best case, scheduling them adds about 2,250 Meat a day. One delivery would settle it: see [the smallest trial](#the-smallest-live-trial).

**Decision:** New-You stays the default, and item-farming days are ruled out as a reason to switch. Do not build any candle scheduling before the trial.

## 1. The value of +1% item drop

### Method

- **Fights:** every won fight in the session logs, by zone and monster. Yellow-rocketed fights were left out of the value, because their drops are guaranteed.
- **Value of +1% for one fight:** the sum, over the monster's drops, of base drop rate × 1% × price. Base rates are from KoLmafia r29557. Fixed, conditional and pickpocket-only drops were left out, except for the hobo and Dreadsylvania drops, which KoLmafia marks as conditional.
- **Capped drops count as zero.** The +item bonus in force was fitted for each zone and period from the drops seen. A drop already certain at that bonus gains nothing.
- **Prices:** Pricegun averages of completed sales, read 2026-12-24, with no 10% sale discount. All periods use today's prices.
- **The test:** 0.6 × 12 × the day's total value of +1%, against 7,088. It counts every fight outside Barf Mountain, free ones too, as if a candle could replace the weapon in all of them. That favours Candles.

### Every day against the test

The range is a 95% interval on the daily mean.

| Period | Days | Fights a day | Value of +1% a fight | Test, Meat a day | Days over 7,088 |
|---|---:|---:|---:|---:|---:|
| 23 Nov to 23 Dec 2026 | 31 | 258 | 1.16 | **2,148 ± 594** | 0 |
| Jan to Aug 2026 | 182 | 385 | 1.30 | 3,611 ± 265 | 5 |
| 2025 | 341 | 490 | 1.20 | 4,230 ± 221 | 30 |

- **Known heavy days do not help.** Switching only on the 30 best days of 2025 would have gained about 22,000 Meat in the whole year.
- **Adding Barf Mountain does not change it:** 3,816 a day in the last month, with 2 of 31 days over. A better weapon is worn there anyway.

### The main blocks

"Fights needed" is what one day would need in that zone alone to reach 7,088.

| Zone | Period | Fights | Value of +1% | Fights needed |
|---|---|---:|---:|---:|
| The Oasis | 2025 | 40,293 | 2.80 | 352 |
| The Oasis | Jan to Aug 2026 | 22,777 | 2.45 | 402 |
| The Oasis | last month | 562 | 2.51 | 393 |
| Shadow Rift (The 8-Bit Realm) | last month | 672 | 2.20 | 448 |
| The Slime Tube | 2025 | 2,066 | 6.22 | 158 |
| The Hidden Bowling Alley | last month | 153 | 30.02 | 33 |
| Barf Mountain | last month | 9,828 | 0.73 | 1,347 |

- **The Oasis** is the best measured. Across the 265 days of 2025 with at least 50 fights there, the mean was 2.75 ± 0.03. The median Oasis day had 121 fights in 2025 and 148 in 2026, well short of the need. Only one day in the three periods passed. The daily run now leaves the Oasis off.
- **The Bowling Alley** is worth so much only because of the pill cup (38,820 Meat). We fight there about 5 times a day, not 33.

### How sure this is

- **A second method agrees.** Dividing the value of what actually dropped by the bonus in force gives 2,100, 3,621 and 4,214 for the three periods.
- **Judging capped drops item by item** instead of zone by zone gives 2,197, 3,616 and 4,187.
- **Conditional drops would raise it.** Counting every conditional drop actually seen, at its listed rate, gives 2,540, 4,895 and 5,221, with 0, 30 and 95 days over. The averages still fail the test. This is the high end, because many of those drops ignore +item bonuses.
- **Prices are the largest uncertainty,** and mostly make the figures too high: they assume every drop sells at its average price or saves a purchase, though we hold thousands of many of them. In the last month, drop values would have to more than triple to reach 7,088.
- **Dungeon monsters** with random names (hobos, slimes, Dreadsylvanians) were matched by zone, so their values are less exact. They barely appear in the last month.

## 2. Predicting the candles

### The rule

The formula was posted in the [Forums of Loathing thread](https://forums.kingdomofloathing.com/vb/showthread.php?t=246137) on the item, and says that equal seeds give the same four candles:

```text
seed = 3 × path number + 19 × class number + day of the ascension
```

The forum and the wiki refuse automated reads, so this comes from search results that quote the thread. The wiki is also reported to say that the item's first three days were random.

### The test

Equipment candles vanish at rollover, so one worn in a log was delivered that day. The logs show one on 661 days from August 2021 to January 2024. For each day, the prediction was the candle most often seen on the same seed **in other ascensions**.

| Days | Correct |
|---|---:|
| Before the king was freed | 74 of 75 |
| Aftercore | **516 of 516** |
| Always guessing the commonest candle | about 37% |

- It covers 50 ascensions and 138 different seeds. The other 70 days had a seed seen in only one ascension.
- **In aftercore the path number is 0.** Keeping the old path number breaks the prediction. This is our finding, not part of the quoted formula.
- In class-changing paths, the class number is the one played, not the one chosen at the gash.
- The highest day tested is 106. We are now on day 869.

### What is still unknown

- **The premium candle.** No log records which one arrived. The stock put in the closet at 19 ascensions fits the rule (a shorter run of the same class rarely held more than a longer one; about a 2% chance if it were random), but that is weak evidence.
- **The candle for each seed.** A Turtle Tamer in aftercore has seed 38 + day: 907 on 24 December 2026, 908 on the 25th. Our logs stop at 713 and cover only equipment. About 4,900 variations on PHP's usual random picks, the kind KoLmafia already models for other items, did not reproduce the order. A published table is needed.

### What it could be worth

With the item value above, at average prices and equal odds:

| Rule | Extra Meat a day |
|---|---:|
| Switch on Clover days only (1 day in 5) | about 2,250 |
| Switch whenever the known four candles beat 16,147 | about 2,500 |

That is about 0.8 to 0.9 million Meat a year, before the 10% lost on selling. Each such day also gives up a New-You quest. The plan's earlier figure, 1,800, left out the weapon.

## The smallest live trial

One delivery, on a day the published table calls a Clover day:

1. Open the wiki's candle spading page or the forum thread in a browser, and find the four candles for the coming seeds (38 + day). If the table stops at or before seed 907, stop here: the idea is dead without one.
2. Before the rollover into a Smoldering Clover day, run `eudora candle`.
3. After the next login, record all four candles, then run `eudora newyou`.

All four must match. By luck that happens about 1 time in 250, so one delivery is enough. If the prediction is wrong, the day costs about 7,100 Meat on average. If it is right, the day gains about 9,100, both before counting the weapon, and the override in [#578](https://github.com/sachamm/KoL/issues/578) can use the table.
