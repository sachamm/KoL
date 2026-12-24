# Round 20: Museum and Display Case

**Score: 9.8 / 10**

## What I checked

- I recomputed the main figures of section 6.2 and the snapshot from the case file of 12-23, the 12-05 stock capture, stored ranks, saved Museum pages, and pricegun averages fetched again on 12-24 (item IDs only).
- I read the spending step (`smmSpend.ash`) and the Museum policy against the round 19 changes.

These hold:

- **Round 19 dispositions:** all done in the plan. The "Spending: portfolio selected" line exists and is printed only after the shop refresh, so the test now proves something.
- **The block:** the command in 6.2 parses, even if the setting is empty. The step reads the entries before it looks at any item and writes future-dated ones back.
- **Free places:** gin, boxed wine, star pops, vinyl ore.
- **Costs:** velcro ore 33,000, cardboard ore 174,000, styrofoam ore 114,000, anchor bombs 725,000. The missing copies for the 14 top-ten places come to 2.68 million (plan: 2.7).
- **Ore first places:** linoleum and chrome 6.9 million each, asbestos 11 million, so "over 5 million" is right.
- **Sales:** Breathitin (133 past the target of 182), Polka Pop (1.26 million at the latest sales less 10%), groggles, Goldschlepper.
- **The factor of 1.5** for purchases by hand made before the step: right. The net falls by the price, half of which counts, and the price is also booked as operating cost.

## Findings

1. **Nit: the fallback does not cover rum (6.2, "If they are gone").** If the entries do not survive, "the rest waits for #579". The only brake named, `smm.spend.rankPass` = `false`, stops whole gaps, but `smmSpendGapOffer` returns copies on sale before it looks at `rankPass`. Rum is exposed through exactly that path: its average is still 158, so the sale limit is 126, and it sells at 100.

   *Fix:* add one sentence. "For rum, add the entry again before each run, since the step reads it at the start, or set `smm.spend.minDiscount` to 0.5 until rum's average is back near 100." At 0.5 the limit is 79. The cost is that sales between 20% and 50% under the average are missed meanwhile.

2. **Nit: there is a cheaper moment for the purchases by hand (6.2, "Purchases by hand").** The plan says to buy on days with allowance to spare, because a purchase before the step lowers that day's allowance by 1.5 times its price. A purchase after the day's last `smmdaily` run, but before rollover, costs only 0.5 times, and from the next day's allowance. `smmSpendDayClose` has by then recorded the Meat from which the next day opens, so the purchase lowers the next day's net. It is not booked as that day's operating cost, because only the current day's log is read. For the full 2.7 million this keeps about 2.7 million of allowance for other gaps.

   *Fix:* "Buy after the day's last run and before rollover. That lowers the next day's allowance by half the price, instead of the same day's by 1.5 times."

3. **Nit: sugar shard may have to wait (snapshot, second candy table).** Its average is 160, so the ceiling is 176, but 999 copies sold at 200 on 12-24. If the quote is also 200, the purchase breaks the plan's own ceiling, as with pile of candy, which is marked. It would still pass the 700,000 line, at about 530,000.

   *Fix:* add "waits if the quote is above 176".

None of these changes a verdict, and none makes the plan unsafe. Finding 1 matters only if the block fails its test.

## Not verified

- Stock outside the case after 12-05.
- Live Museum pages. I used the copies saved on 12-24 and the stored ranks.
- Current mall quotes, including the one for sugar shard, and how many copies are listed.
- The block and the `minDiscount` fallback in use. Both come from reading the code.
- The first-place costs of the Choir products, whose prices are still falling.

**Independence:** I read the dispositions and the round 19 Museum paper early, before finishing my own checks. The three findings are not in either. I read no other round 20 paper.
