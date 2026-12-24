# Round 3: efficiency and valuation lead

Score: 9.4/10

I would start F1 and F2 as written. All eight of my round 2 findings are handled in the plan text, not only in the dispositions. One threshold still depends on a choice the plan does not make, and three small items concern one-off purchases and the ledger.

I re-pulled prices from pricegun and rankings from museum.loathers.net on 2026-12-24, recomputed the tables, and read the session logs for c\*.

## Findings

### P2-1. "Steady c\*" is not defined, and the choice of average decides the outcome (5.2.1, section 6, F7). Deduct 0.3

- **Evidence.** The plan takes "7-day average or median once five buying days exist" from the [daily plan](../../maximize-daily-goals-plan.md), which leaves the choice open too ("7-day EMA/median"). I applied each version to the eight end-of-day values logged from 12-10 to 12-23:

| Statistic | c\* | Bulky to #1 (needs about 1.19M) | Keep whet stone for top ten (needs about 1.13M) | Keep gravel for top ten (needs about 2.28M) |
|---|---|---|---|---|
| Median of all 8 | 115k | no | no | no |
| Median of the last 5 | 142k | no | no | no |
| Mean of all 8 | 892k | no | no | no |
| Mean of the last 5 | 1.31M | **yes** | **yes** | no |
| 7-period EMA (weight 0.25) | 1.51M | **yes** | **yes** | no |

- **Effect.** The same history gives opposite answers for whet stone and for the bulky trigger. Two expensive buying days at the end of the period cause it, which is the instability the plan set out to remove.
- **The window is unclear too.** Only two of the eight values fall in the last seven calendar days, so a calendar window would rarely hold five buying days.
- **Fix.** In 5.2.1 and F7 question 3, specify the **median of the last seven buying days, with at least five**. Leave out the averages.

### P3-1. Two purchases skip the price test that F7 applies to everything else (5.4, section 7, F0). Deduct 0.15

- **Bombs of unknown origin.** Six cost about 121k–157k for half a point, so 240k–310k a point. That is two to three times the median c\*. Under F7's own rule a tradeable copy at that price would be sold, yet F0 buys the bombs now.
- **The cap in F0 may also block the purchase.** Bread mold sold 2 copies in 14 days. The spending step ignores an average built on fewer than 5 sales, so "the normal spending caps" authorise nothing there.
- **Black Thorn.** 0.25M–0.28M a place is 0.50M–0.56M a point, four to five times the median c\*. The plan gives the cost per place but never this comparison. The trial alone can spend 270k.
- **Fix.** Move the bombs from F0 to Sacha's F7 answers, or give them an explicit limit, such as 27k a mold and 160k in total. In 5.4 step 4, list the cost per point beside the steady c\*. Both may still be worth buying, because neither end product is sold. Sacha should see the price.

### P3-2. Combining 23 chunks costs more than buying the cherub statue (section 7, F0). Deduct 0.1

- **Evidence.** The plan refuses a statue above the average plus 10% (about 13.8k) and combines 23 statuary chunks instead. Those chunks sell for about 49k. Made into partial tombstones, which F5 calls their better use, they are worth about 73k–80k. The latest statue sale was 39,666, and other ordinary sales were 35k–45k.
- **Effect.** The fallback gives up about 10k–40k to avoid a purchase that only looks overpriced, because dumped lots at 222 Meat pull the average down.
- **Fix.** Buy the statue if it costs less than 23 chunks at their best use. Combine only when it costs more.

### P3-3. The first 14-day report cannot show the headline gain in Meat (section 9, F0). Deduct 0.05

- **Evidence.** F0 holds gravel, whet stone, fertilizer and colossals until F7 is decided. If that takes two weeks, the ledger shows copies held and almost no Meat. The row has no market price, so the 26.6k a day cannot be checked against it.
- **Fix.** Add the day's pricegun value of each output to the row, reported separately from Meat received.

Deductions: 0.3 + 0.15 + 0.1 + 0.05 = 0.6.

## What holds up

- **Section 4 arithmetic.** The rock, Thanksgarden and fertilizer rows, the top-ten purchase costs (1.14M / 35k / 563k), the 46k–72k blend, the 73k–143k holding cost and the visit extras all reproduce.
- **Marginal costs.** 16.5k for a surplus visit and 91k for a saleable one are right, and so is the surplus share of a quarter to 60%. Bulky to #1 is 36 visits, 0.59M, and needs a c\* of 1.19M.
- **The mushroom rule.** It never discards growth. Top ten first is stated as Sacha's rule, with its cost. From zero, 76 visits displace about three to five colossal sales at the market's pace, which fits "a few".
- **Houses from surplus only.** Four take about 72 to 165 days and cost no sales. The breakdown trigger no longer uses c\*.
- **Black Thorn estimate.** 12.5 chests with perfect zapping, about 22 without, and 0.94M–1.11M in total. The estimate leans cautious: it counts no chests during growth and no pressed roses won from chests. The recent key price is about 43k, which adds under 40k.
- **Rankings.** The live pages confirm the copies needed for gravel, whet stone, milestone, the house, the bomb and all eleven rose products. Those eleven cost about 0.47M–0.54M from zero, so "about 0.5M" is fair. At under 0.1M a point they are the best Museum purchase in the plan.
- **Absence table.** The missed-day boundaries and the crop chosen for each are correct at current prices.
- **Loam trigger.** A rock set is worth about 8% more than a loam today, so the 20% margin correctly keeps it off.
- **Fertilizer test.** Two days of 60 or more fights each matches the per-day evidence.
- **Double counting.** One harvest a day is booked, ordinary-day fertilizer is marked as already collected, and the event-day gain is seasonal.
- **Holds.** Holding fertilizer, colossals, gravel and whet stone while F7 is open is right. Milestone is correctly left out, since its whole gap costs about 35k.
- **Measurement.** The log baseline shows zero rock harvests and no fertilizer after garbo, so both new gains will be visible as counts from the first day.
