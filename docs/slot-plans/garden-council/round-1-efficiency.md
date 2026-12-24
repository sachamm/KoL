# Round 1: efficiency and valuation lead

Score: 6.2/10

The schedule is sound and I would act on its core (daily rock harvest, mushroom as a visitor, tall grass around paid fights). I would not act on the mushroom rule or book the stated Meat as written. The arithmetic mostly checks out. The problems are in what the numbers are taken to mean: outputs counted as Meat that the current code deposits, a Museum value that moves by orders of magnitude, a pick rule that discards growth, and a colossal price applied to more copies than the market takes.

Prices were re-pulled from pricegun on 2026-12-24. Code is this worktree. Log checks were read-only.

## Findings

### P1-1. The headline Meat is not realised under the current Museum policy (sections 1, 4, 7, 9, F7)

- **Evidence, code.** `smmMuseumDepositAmount` deposits any inventory copy until the case reaches the #1 target. `smmIRRewardValue` prices such a copy at replacement cost, not as a sale.
- **Evidence, logs.** On nearly every garbo day from 11-29 to 12-18 the route placed that day's fertilizer drops in the Display Case. Where the route printed its reasoning, it put their surplus sale value at 0 Meat. The 2026-12-20 colossal was deposited too.
- **Evidence, rankings.** The stored #1 counts are 2,156 for groveling gravel, 300 for whet stone, 80,000 for milestone and 4,019 for fertilizer. At one rock of each a day, essentially every rock would be deposited for years.
- **Effect.** "26.6k Meat a day", "373k per 14 days", "9.7M a year", "44,580 already earned" and "about 15k" are avoided purchase cost at best. Past the top ten they are worth far less by the plan's own logic. A gravel between the top ten (66) and #1 (2,157) closes *M*/2,091, about 860, against a 17k sale. That is the same argument 5.2 makes for selling the colossal.
- **Fix.**
  1. Label each output as sold, avoided purchase or Museum progress, and state the Meat actually received under today's policy.
  2. Widen F7 from the colossal to gravel, whet stone and fertilizer.
  3. Make F7's decision a prerequisite for any Meat claim. Until then, quote "26.6k of items at market price".

### P1-2. The milestone value *M* is too unstable to drive the break-even table (5.2, section 6)

- **Evidence.** *M* is half of `smm.museum.placePrice`, the dearest whole gap bought on the last day that bought one. The session logs show that preference moving between the low thousands and 3.58M within ten days in December. At the value logged at the end of 12-15 (87,420), *M* is about 44k, and no size beats a 95k colossal crop-day even at *n* = 1.
- **It is also not a marginal price.** From-zero top-ten gaps for this garden's own rocks cost far less at current averages: bolder boulder 32 × 292 = 9k, hard rock 43 × 392 = 17k, fruity pebble 17 × 1,911 = 32k, milestone 105 × 451 = 47k. Depth would raise those costs, but not to 1.79M.
- **Effect.** The main mushroom decision ("small sizes first") depends on which item the spending step happened to buy yesterday. Section 6 has triggers for the colossal price and the rankings, but none for c\*.
- **Fix.** Set a stable garden *M*: an explicit figure Sacha approves, or a trailing median of c\* over at least 14 buying days. Show the break-even table at two or three values of *M*. Add a c\* trigger. If the small sizes are wanted because they are unbuyable, say so as policy with a crop-day budget, rather than deriving it from one day's c\*.

### P1-3. The "decision at the current level" rule throws away growth (5.2)

- **Evidence.** The rule charges each waiting day at *ρ*, the best fresh-crop rate. A top-ten gap is finite and does not expire, so finishing the current crop only postpones it. The true cost of a crop-day is the rate of the last, marginal use (the colossal), not the best one.
- **Simulation.** I compared the rule with an exact optimum over 44 visits, with *M* = 1.79M paid when a gap closes, a colossal at 1.045M, and leftover growth valued pro rata:

| Remaining gap | Start level | Rule's first action | Loss against optimum |
|---|---|---|---|
| plump, *n* = 3 | 4 | picks a giant with no value | 380k |
| plump, *n* = 3 | 7 | picks an immense with no value | 665k |
| free-range, *n* = 10 | 4 | picks a giant with no value | 380k |
| plump *n* = 3 and free-range *n* = 10 | 7 | picks an immense with no value | 665k |
| plump, *n* = 6 | 4 or 7 | grows to colossal first | 0 |

- **Effect.** The logs left the crop at level 4 on 12-23, so the first live run could hit this case. The text says the rule prevents exactly this.
- **Fix.** Use the long-run (post-campaign) rate for *ρ*. Better, replace the rule with a small DP over (level, remaining gap per size, days left) that pays *M* once per closed gap. Add an explicit urgency term only if a rival is moving. Put the table's cases in F4's tests.

### P1-4. The colossal rate assumes a market that is not there (section 4, 5.2, section 9)

- **Evidence.** 91k–95k a crop-day needs one sale every 11 days at about 1.0M. The 14-day volume is 2. There were about 13 real sales in 48 days, and only one since 12-10, at 999,900 after 1.53M. The plan notes the thinness, then uses the full rate everywhere.
- **Recomputed.** With the repo's 25% maximum market share, and surplus colossals broken down (2 slabs + 9 filets, about 181k, or 16.5k a crop-day):

| Volume basis | Sales allowed | Blended rate per crop-day |
|---|---|---|
| 2 in 14 days | 1 per 28 days | about 46k |
| 13 in 48 days | 1 per 15 days | about 72k |

- **Break-even shift.** At 46k the free-range break-even is *n* = 38, which covers the whole from-zero top-ten gap of 33. At 95k it is 18. That is a different policy.
- **Two shared functions disagree.** `smmIRSaleCapacity` returns 0 for a volume of 2 (default minimum of 5 sales), so the route would value the colossal at autosell. `smmLiquidUnitValue` returns about 0.94M. "Realizable colossal value" in F4 is therefore undefined.
- **Fix.** Give the rate as a function of copies sold per 30 days, with breakdown as the floor. Name the function F4 uses. Count copies already listed or held for sale. Drop the 1.27M–1.33M horizon figure.

### P2-1. The absence rules are off by one, which costs about 77k–110k at the edges (5.1, section 6)

- **Evidence.** A crop planted by the guard after that day's harvest starts at 0 (R3) and gains one growth per rollover. Missing *m* whole days gives growth *m* + 1 on return.
- **Rock.** Three missed days return at growth 4: three medium rocks (about 2.6k), not the 80k implied by "nothing is lost for up to three days" and "absence of 1–3 days: leave rock".
- **Thanksgarden.** Six missed days return at growth 7: one megacopia, not 15 cornucopias (about 112k at the latest price).
- **Fix.** Key the table on growth at the next harvest: 1–3 rock; 4–6 Thanksgarden (8/11/15 cornucopias); 7 or more see P2-2. In missed days that is up to 2, 3–5, and 6 or more.

### P2-2. The long-absence default is the only unpriced option (section 6)

- **Evidence.** For 7 or more days the plan plants the black rose, whose full maze it calls "unmeasured". The large rocks have a price: 27,349 + 2,596 + 957 = 30.9k, with the last lodestone sales near 40k. "Ours are already used" does not matter, because they can be sold. The megacopia is worth less than shown: its TWAP is 6,827, but every sale from 12-16 to 12-23 was at 2,444–3,000.
- **Fix.** Default to rock for long absences. Use the rose only as a deliberate one-off census (F5), or after the census shows more than about 31k.

### P2-3. The 160k-a-day cost of holding the rose is an upper bound used as a threshold (sections 4, 5.4)

- **Evidence.** It adds the unsaturated colossal rate (P1-4) to three fertilizer drops, which only happen on farming days, and counts both as Meat (P1-1). With P1-4's rates the total is about 117k–143k on a farming day and 88k–114k on an event day. The mushroom part is a delay, since the level persists.
- **What still holds.** Ten day passes cost about 220k–270k (latest sales are near 22k), so passes still beat holding the slot by a wide margin.
- **Fix.** State the range by day type and use it as the threshold in 5.4 step 4 (go or stop) and step 5.

### P2-4. The measurement plan would pass without showing the claimed gain (section 9)

- **Evidence.** "Rock value of at least 20k a day at that period's prices" multiplies output by a quote, so it passes if every rock is deposited. "Three fertilizer drops on 220-fight days" tests income that already exists. The new gain (drops from paid fights after garbo) has no acceptance line. No baseline is recorded.
- **Fix.**
  1. Record each output's disposition (sold, deposited, held, used) and the Meat received.
  2. Report incremental drops: those after garbo ends, against the zero seen on 12-19..23.
  3. Freeze a pre-change baseline from the existing logs.
  4. Land F3's minimal row with F2, not after F1. Otherwise the first and largest change is unmeasured.

### P2-5. F4's rule ships before the decision it depends on (5.2, section 10)

- **Evidence.** 5.2 gives two answers: about 95k a crop-day if colossals are sold, 1.6k if deposited. F7, which decides, comes last. Until then the route deposits, so F4 would optimise for a sale that does not happen. At one visit a day the current crop could reach level 11 within about a week.
- **Fix.** Ask Sacha the colossal question now, before F4's rule. Specify F4's default if there is no answer: use the 1.6k branch, because it matches what the code does. `smm.IR.museumSell.<id>` alone is not enough: it affects store stocking, not the route's deposit.

### P3-1. The event-day fertilizer gain has no end date or total (sections 1, 4)

"About 15k" is right per qualifying day: the logged post-garbo counts (49–132) imply one drop, rarely two. It applies only while an event puts paid fights after garbo. **Fix:** say it is seasonal and give a total, such as 15k × the event days left. Do not set it beside rock as a standing gain.

### P3-2. The price snapshot is a holiday spike (section 4)

About 90% of gravel's 9,793 volume fell on 12-20 and 12-21. Before that its daily averages ranged from 14.0k to 29.4k on very few sales. Whet stone fell from about 12.0k to 8.4k in eight days. Selling one a day is still easy, so the ranking of options holds. **Fix:** drop the "9.7M a year" extrapolation or give a range, and describe depth outside the spike.

### P3-3. The spade digs tied to the mushroom visit are missing (sections 4, 5.1, 8)

On most days the route follows the piranha fight with eleven Archaeologist's Spade digs that yield piranha pollen, about 4.5k a day at 409. The new schedule swaps the garden soon after the visit. **Fix:** list this interaction, and finish the digs before leaving the mushroom garden unless they are shown to work after the swap.

### P3-4. Small corrections

- **Bulky #1 example (5.2 step 4, section 6).** *n* = 11 matches neither the from-zero count (17) nor the step from top ten to #1 (12), so it reads like a holding. Use *n* = 12, about 547k, and change the 600k trigger to match.
- **Slab price.** The API's volume of 46 includes a run of 100-Meat sales on 12-06. Dated history shows 10 sales in the last 14 days, at 100,000. Four slabs for F6 are a noticeable share of that, so buy them over time.
- **Pristine piranha seed.** Its drop rate is called unknown, but the retained logs can estimate it: one drop in 31 logged piranha fights, about 3%, or roughly 1k a visit. One drop is a weak sample, so quote it as a range.

## What holds up

- **Arithmetic.** I reproduced the 26,626, 372,764, 1,298, 4,415, 18,750–25,358, 44,580, 16k and 36k figures, the break-even table at both colossal prices, the 0.28-point comparison and the 17k deposit value.
- **Thresholds.** The top-ten and #1 copies in 5.2 match the stored public rankings, including ties.
- **Rock over cornucopia.** One day of rocks (26.6k) beats one cornucopia (7.5k–10.1k) at every recent price. Small rocks grow linearly, so one to three days between harvests costs nothing.
- **No double counting of the harvest.** The plan books one harvest a day and treats ordinary-day fertilizer as already earned.
- **Overnight rock.** It adds no yield on a normal day, as the plan says. It is cheap insurance for a missed day and for R3 being wrong.
- **Replacing the 14-day single-resident model.** The current DP gives Museum value only to the first pick and assumes holds that garbo ends the same day. The visitor model is the right correction.
- **Day passes over holding the slot**, and a census before spending, are right even at the lower opportunity cost.
- **Order of value.** The storage deposit and rock harvest first is correct.
