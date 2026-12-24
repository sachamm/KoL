# Round 7: efficiency and valuation lead

Score: 9.7/10

I would start F0, F8, F1 and F2 as written. My four round 6 findings are handled in the plan text as the dispositions say. The three findings below change neither the daily schedule nor F1. The first is about timing and matters most: it affects how soon F7's question 1 needs an answer.

On 2026-12-24 I pulled the garden prices and daily sales from pricegun again and recomputed sections 4 and 6 at the 15% market share. I also took c\* from the December session logs again and read the listing code in this worktree.

## Findings

### P2-1. Waiting for F7 can cost the gravel sale, so "nothing is lost" is wrong (section 9, F7 question 1). Deduct 0.15

- **Evidence.** Pricegun's daily gravel sales are:

| Dates | Copies sold | Price |
|---|---|---|
| 12-10 to 12-18 | 6 in nine days | 14k–29k |
| 12-19 | 19 | 16.9k |
| 12-20 and 12-21 | 4,114 and 4,740 | 16.7k |
| 12-22 and 12-23 | 429 and 484 | 18.9k |

- The listing code sizes our shop stock from the last 14 days of sales (`smmListingQuantity` in [`smmDailyPolicy.ash`](../../../scripts/smmDailyPolicy.ash)). Today it would allow about 735 gravel. The two big days leave that window on about 01-03 and 01-04. If sales then return to the earlier rate, it allows one listed copy, and we could expect to sell one about every ten days.
- Whet stone still sells every day, but its price fell from about 12.0k to 8.4k in eight days.
- **Effect.** Question 1 is described as a one-time choice to display the held gravel or sell it. After early January the sale half may be gone: 66 copies, the top-ten quantity, are worth about 1.14M now and might take well over a year to sell. The pause blocks listing until Sacha answers, so a late answer makes the choice for him.
- **Fix.** In section 9, replace "nothing is lost" with "nothing is lost except the holiday price". In F7, put gravel and whet stone first, as a question that can be answered alone: "Sell or display the held gravel? Please answer by about 01-03." If the answer is sell, lift their pauses and list them at once, without waiting for the shared test.

### P3-1. The first trigger limits cashews by market share but not gravel (section 6). Deduct 0.05

- **Evidence.** The row counts a cornucopia within our share of the cashew market, but counts rock at its full price. Gravel is 65% of the rock value. At the sales rate of 12-10 to 12-18, our share is about 0.1 copies a day against the one we harvest.
- **Effect.** In that case a rock set brings in about 11k a day, against 18k–23k for an opened cornucopia. The gravel price could stay near 17k on a handful of sales, so a trigger that reads only the price would not fire. That loses about 7k–12k a day.
- **Fix.** Value every output in the row the same way: price times the smaller of the copies harvested and our share of its daily sales. Where a gravel still fills an open top-ten gap we chose to keep, count it in full.

### P3-2. "Grow the next only when none is held" does not reach the stated mushroom value (sections 4 and 5.2.1). Deduct 0.1

- **Evidence.** The 49k–60k assumes a new colossal is on sale the moment the last one sells. Under 5.2.1 the next one is only started then, so the shop is empty for 11 days in every cycle. A sale comes every 36 to 58 days, not every 25 to 47.

| | As stated | Under 5.2.1's rule |
|---|---|---|
| While slabs have a use | 49k–60k | 47k–53k |
| After our nine slabs are covered | 31k–50k | 27k–37k |
| Surplus visits | 56%–77% | 70%–81% |

- **Effect.** While slabs have a use, a spare colossal costs 11 visits at 36.2k and takes two to five months to pay back, so the rule is fine and only the figures are off. Once the slabs are covered, most surplus visits have no buyer. A spare then costs little and adds about 4k–12k a day. The level table prevents it: rule 1 breaks down any colossal picked while one is held.
- **Fix.** Once the slabs are covered, keep one spare colossal beside the listed one, and list it when that one sells. Change rule 1 to match: break a colossal down only when the listed one and the spare are both held. Correct the first row's figures, and the holding cost to about 74k–124k.

Deductions: 0.15 + 0.05 + 0.1 = 0.3.

## What holds up

- **Round 6 dispositions.** The absence rows price opened cornucopias. Both c\* levels are shown, with the three-day rule. A breakdown stops at the largest open gap, and the slab limit now sits at the right place.
- **Steady c\*.** The last seven buying days in the logs are 27.6k, 29.4k, 4.1k, 87.4k, 141.7k, 2.76M and 3.58M. The median is 87k, and two more dear days would lift it to about 2.8M, as the plan says.
- **Section 4 arithmetic.** The rock, Thanksgarden, fertilizer and 14-day figures reproduce, and so do the top-ten costs. The six-day Thanksgarden hold at 31k–40k a day is right at the 15% share. The colossal sales count (13 in seven weeks) is right.
- **Marginal costs.** 36.2k for an immense visit, 91k for a colossal that sells, 217k for a house and the 400k and 181k triggers are right.
- **Absence rows.** The crop choice, the boundaries and the cashew counts are right. The longest, 15 cornucopias, gives about 51 cashews against a share of 54.
- **Growing small sizes through an immense.** The rule saves visits at every size while slabs are wanted, and bulky first is right.
- **Shop prices.** The can opener, bomb and turkey blaster ranges are right at 3.43 cashews a cornucopia.
- **Black Thorn estimate.** Its parts agree with each other. Keys now sell at 41k–44k and passes at about 22k, which roughly cancel out.
- **Loam.** A rock set is worth about 8% more than a loam today, so the 20% margin rightly keeps it off.
- **Double counting.** One harvest a day is booked, ordinary-day fertilizer is marked as already collected, and the event-day gain is separate.
- **Measurement.** The baseline has no rock harvests and no fertilizer after garbo, so both gains show as counts from the first day. The ledger keeps Meat received apart from market value, which is what would show a gravel surplus that doesn't sell.
