# Round 4: efficiency and valuation lead

Score: 9.3/10

I would start F0, F8, F1 and F2 as written. All four of my round 3 findings are handled in the plan text. The main problem is in F7's new shared test, added after round 3: used as a purchase limit, it would stop most of the Museum buying and could never loosen again. The other two findings are small and also concern F7.

On 2026-12-24 I pulled prices from pricegun and rankings from museum.loathers.net again. I also recomputed the tables, read the spending code in this worktree, and took c\* and the portfolio's purchases from the December session logs.

## Findings

### P2-1. F7's shared test, applied to purchases, can only push c\* down (F7, 5.2.1). Deduct 0.4

- **Why.** c\* is defined by what the portfolio buys: `smmSpendPlacePrice` in [`smmSpend.ash`](../../../scripts/smmSpend.ash) records twice the cost of a whole gap, and the day keeps the dearest. F7 would let the portfolio buy a gap only if it costs at most half the steady c\*. So no new day can record more than the current median, and the median can fall but never rise.
- **Size.** The end-of-day values from 12-10 to 12-23 give a median of about 87k over the last seven buying days, so the limit would be about 44k a gap. I applied the rule to the logged purchases, starting once five buying days existed:

| Buying day | Limit per gap, from the actual history | Share of that day's portfolio spending refused |
|---|---|---|
| 12-16 | 15k | 91% |
| 12-21 | 29k | 97% |
| 12-23 | 44k | 93% |

- **With the feedback included,** the steady c\* ends at about 26k instead of 87k.
- **It contradicts section 7.** The plan says the portfolio can buy the eleven rose places under its own caps. A 44k limit refuses the black thorn key (4 copies, about 160k), the pentacle (3, about 77k) and the day pass (2, about 54k).
- **The median is still right for its first purpose.** I asked for it in round 3 as a steady reference for keeping or selling our own copies. It does not work as a cap on the purchases it is computed from.
- **Fix.** In F7, use the test for **deposits, the sale guard and surplus listings only**. The portfolio keeps its present order, budget and caps, with one addition: it does not buy an item the test currently says to sell. That still prevents selling and buying back. State that the steady c\* comes from purchases the test did not limit, and add an F7 test case: after a dear buying day, the steady c\* can rise.

### P3-1. "Remaining gap" would count copies we could still sell (F7, F8). Deduct 0.15

- **Evidence.** The code's gap functions (`smmMuseumMissing`, `smmSpendTenGap`) subtract stock as well as displayed copies, and F8 says paused copies still count as stock. So each paused rock makes the gap look cheaper.
- **Effect.** The answer depends on how long the pause lasted. From zero, gravel's top ten costs 1.14M and the test says sell. With 64 paused copies, the last two cost about 34k and the test says keep all 66. Depositing them still gives up 1.14M of sales for the same half point.
- **Fix.** For keep-or-sell, define the cost as **every copy not yet in the case, at its sale price, including the ones we hold**. Copies already in the case are sunk, because they never come out. The portfolio's own purchases can go on counting stock.

### P3-2. The Thanksgiving shop is priced at its dearest source, and as an average (section 7, F7 question 1). Deduct 0.15

- **The source.** The 0.9M and "about 113k a place" use cashews at 6.7k from the mall. The plan's own figures say a cornucopia costs 7.5k–10k and holds 2–5 cashews. The 135 cashews needed would then come from 27 to 68 cornucopias, about 0.2M–0.7M. At 3.5 each, that is 39 cornucopias and 0.29M–0.40M, well within the 14-day volume of 503. The yield is unmeasured, which is why F0 opens five.
- **The average.** F7's test works per item, and the items differ almost fivefold:

| Place | Cashews | From mall cashews at 6.7k | From cornucopias at 3.5 each |
|---|---|---|---|
| Can opener | 7 | 47k | 15k–20k |
| Glass casserole dish | 8 | 54k | 17k–23k |
| Potato masher | 11 | 74k | 24k–32k |
| Bomb (six molds) | 12 | 80k | 26k–35k |
| Glass pie plate | 16 | 107k | 34k–46k |
| Dispenser, gravy boat (each) | 24 | 161k | 51k–70k |
| Turkey blaster | 33 | 221k | 71k–96k |

- **Effect.** Sacha would be asked about eight places at 113k each, when four or five of them may cost under 50k.
- **Fix.** Price a cashew at the cheaper of the mall and a cornucopia divided by F0's measured yield. Put the per-item table, not the average, in F7 question 1.

Deductions: 0.4 + 0.15 + 0.15 = 0.7.

## What holds up

- **Section 4 arithmetic.** The rock, Thanksgarden, fertilizer, visit-extra and 14-day figures all reproduce, as do the 46k–72k colossal blend and the 73k–143k holding cost.
- **Marginal costs.** 16.5k for a surplus visit, 91k for a saleable one, and a surplus share of 27% to 61% are right.
- **The mushroom rule.** The live rankings confirm every threshold in the 5.2 table. From zero, 76 visits displace about three to five colossal sales at the market's pace. No growth is discarded. Bulky to #1 is 12 more copies, 36 visits and 0.59M, so a steady c\* of about 1.2M is the right trigger.
- **Black Thorn estimate.** A simulation of the plan's two assumptions gives 14.2 chests over 14 days at one chest a day, and 15.8 chests over 8 days at two. That matches 14–16 chests, 8–14 days and 1.05M–1.3M. Without zaps it is about 22 chests. In a bad run (one in ten) it is 18 to 20, which the stop at twice the estimate still covers. Pressed roses won from chests are not credited, so the estimate is slightly cautious.
- **Shop and rose thresholds.** The live pages confirm all nine shop items, the slab and loam. The eleven rose places cost about 0.47M–0.54M from zero.
- **Triggers.** The absence table is right for each number of missed days. A small-rock set is worth about 8% more than a loam, so the 20% margin correctly keeps loam off. The cornucopia trigger already counts measured contents, so F0's result will correct the harvest choice by itself.
- **Incremental gain and double counting.** One harvest a day is booked, ordinary-day fertilizer is marked as already collected, and the event-day gain is separate and seasonal.
- **The pause.** Depositing is permanent and a pause is not, so F8 before F7 is the right order. Prices can fall while copies wait (whet stone went from about 12k to 8.4k in a week), which is a reason to answer F7 soon, not to change the plan.
- **Measurement.** The baseline has no rock harvests and no fertilizer after garbo, so both gains show as counts from the first day. The added pricegun column shows their value while copies are paused.
