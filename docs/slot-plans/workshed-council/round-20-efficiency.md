# Round 20: efficiency and valuation

**Score: 9.8 / 10.** I would approve the plan. The slot decision, daily values, horizon, thresholds, Crimbo test and sale verdicts all hold. The findings concern only the spending limits around the slot's goods.

## What I checked

I recomputed the headline figures from `sources.md`, fetched public pricegun data for about 20 items, and read the allowance, block and sale-purchase code in `smmSpend.ash` and `smmPortfolio.ash`.

| Figure | Plan | Recomputed |
|---|---|---|
| Train set, ordinary day | 174,000 cash, 14,000–63,000 items | 173,950; 14,200–63,190 |
| Asdon with rum, a day | 54,000–66,000 | 54,300–66,000 |
| Asdon with bought fuel, a day | 35,000–60,000 | 35,300–60,400 |
| Visits in ten days | three to four | 3.4 |
| Crimbo gain / break-even at worst | 100,000–155,000 / about 45% | 101,000–155,000 / 41% to 47% |
| Choir break-even table | section 6.4 | all eight match |
| Purchases by hand, 14 places | 2.7M (3.6M with held copies) | 2.67M (3.59M) |

**Round 19 dispositions in my area: done and right.**

- *Row 2:* the "portfolio selected" line is printed just before the setting is rewritten, so it is a valid test.
- *Row 3:* items 4342 and 787 are Polka Pop and rum, and the appended command parses correctly.
- *Row 4:* the factor of 1.5 is right: half through the day's net, and the whole price as operating spend.

## Findings

1. **Nit: toast is exposed in the same way as rum, and neither list names it (snapshot, "Do-not-buy list").**
   - The train's diner makes toast (item 641), and the snapshot says that it fails at both milestones. Its rank is stored (#150), with tenth place about a million copies away.
   - Its average is 192, so the step counts anything up to 153 as on sale. The price swings: daily means were 113 on 12-23 and 296 on 12-24, and some copies still sold at 100. Each copy autosells for 14.
   - It has happened: on 12-02 an earlier version of the step bought 12 toast "on sale" at 100. That loss was tiny, but the allowance now often passes 2.76 million.

   *Fix:* add toast to the list, and `641:99999` to the first command.

2. **Nit: if the block fails, rum has no fallback (6.2, "If they are gone").**
   - `smm.spend.rankPass` = `false` stops whole gaps only. `smmSpendGapOffer` handles copies on sale before it looks at that setting, so rum and toast would stay exposed.
   - Raising `smm.spend.minDiscount` to 0.5 closes this: rum's limit falls from 126 to 79 and toast's from 153 to 96, both under the 100-Meat minimum. It also pauses purchases at 20% to 50% off.

   *Fix:* add "and set `smm.spend.minDiscount` to 0.5 until the averages of rum and toast are under 125".

3. **Nit: the purchases by hand have a cheaper time of day, and the plan does not name it (6.2).**
   - The plan gives only the cost of buying before the step (1.5 times the price).
   - `smmSpendDayClose()` stores the Meat held when the step ends, and the next day opens from that figure. A purchase after the day's last `smmdaily` run therefore takes only half its price off the next day's allowance.
   - For 2.7 million this is about 1.35 million of allowance instead of 4 million.

   *Fix:* "Buy the cheapest first, after the day's last `smmdaily` run: that takes half the price off the next day's allowance, while a purchase before the step takes 1.5 times the price off the same day's."

## Not verified

- Wiki rules, and every mechanic labelled untested. I read the block's code but did not run it.
- Holdings after 12-05, today's Museum pages, and whether the mall lists enough copies for the 14 places.
- When the step's rotation will reach rum or toast, and how many cheap copies will be listed then.

I read four earlier efficiency papers and the round 19 Museum and KoLmafia papers before my view was final. A file search showed me the name of one round 20 paper; I did not open it.
