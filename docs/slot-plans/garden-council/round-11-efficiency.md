# Round 11: efficiency and valuation lead

Score: 9.85/10

I would start F0, F8, F9, F1 and F2 as written. My three round 10 findings are in the plan as the dispositions say. Both findings below concern F7 and follow from the fix I proposed last round. Neither changes the schedule, the triggers or the questions to answer first.

**Method.** On 2026-12-24 (about 19:50 UTC) I pulled pricegun again and ran the code's steady-market test (`smmLiquidMarketSteady`, 14 complete days) on the items in the pause table. I also recounted the route's deposits of 12-10 to 12-23 from the session logs, using the stored rankings and the 12-05 capture. Counts below are item types, not copies.

## Findings

### P3-1. "No steady market" is not the same as "unsaleable" (section 10, F7). Deduct 0.1

**What the plan says.** If the sales lookup works "but there is no steady market, the copies count as unsaleable surplus" and go into the case. Only copies worth more than half the steady c\* (44k) are held back.

**What the code calls unsteady.** Fewer than five copies in 14 days, fewer than three selling dates, or one date with over 80% of the volume. Below that line, the number of copies that wait for buyers drops straight to zero. Three items the plan wants sold are at or near it:

| Item | Price | Market now | What F7 would do |
|---|---|---|---|
| Pristine piranha seed | 31k | 4 sales on 4 dates, the last at 38k: unsteady | Deposit every seed past top ten. At our 15% share, about 7 would sell in 180 days, and the garden gives about one a month |
| Unspeakachu | 7.7k | 5 sales, exactly the minimum | One sale fewer, and the copies that wait go from 9 to 0. At the recent pace that happens about 01-05 |
| Lodestone | 27k (40k lately) | Sold on 10 of 14 days, but 183 of 247 on 12-21 | Around 12-28 that one date passes 80%, so every lodestone counts as unsaleable while it still sells almost daily |

The three-buying-day rule does not help, because it covers the keep-or-sell answer, not the market check. Deposits are never undone. The Meat at stake is modest while F7 covers only the pause table, but the rule is meant to be extended. In the recount, 136 of the 234 item types over the limit without a steady market had sold five or more copies.

**Fix.** Keep the steady-market check for automatic listing only. For the deposit decision, use:

- waiting copies = 180 days × 15% × actual sales of the last 14 days ÷ 14, leaving out the largest date when it has over 80% of the volume;
- only copies beyond that are surplus;
- copies under about 1,000 Meat each need no waiting stock, so the "100 Meat item with one sale" test still passes;
- waiting copies that the listing step refuses are reported for listing by hand, as the plan already does for dear ones.

Add two tests: a 31k item with four sales on four dates keeps up to seven copies out of the case; an item with 183 of 210 sales on one date is not deposited.

### P3-2. The "about 70%" in question 1 no longer matches the rule (section 10, F7). Deduct 0.05

**Evidence.** The figure is mine, from round 10: 311 of 438 types cost more than the limit. But 95 of those had no steady market, and the plan now deposits them as the route does today. That leaves 216 of 438, or **49%**. My recount uses a wider set of types (916) and gives the same picture: 80% are over the limit, but only **54%** would no longer be deposited directly.

**Effect.** Sacha would see the reach of a later extension overstated. The narrow start and the dry run are still right.

**Fix.** Write "about half of the item types". If P3-1 is accepted, the share rises somewhat, so the dry run should give the final number.

Deductions: 0.1 + 0.05 = 0.15.

## What holds up

- **Round 10 dispositions.** F7 starts with the pause table, a failed lookup does nothing, resale listings no longer block purchases, and a chosen grass crop is carried through 5.1, section 6 and F1's tests.
- **Prices.** Rock is still 26.6k a set. Gravel has had no sale since 12-23 13:56 UTC, so asking about it first is right. Whet stone still sells, now at about 8.4k.
- **Tearaway pants.** The chance is 1/2 on the first try (libram `plantsAdventureChance`), so 2.2k at 4,500 Meat a turn is right. The logs show them used on the piranha plant once in December. garbo's other use, on burning leaf fights, came on that same day only.
- **Mushroom values.** A sale every 36 to 58 days gives 46.6k–52.9k a visit. The 36.2k surplus visit, 91k saleable visit and 217k house follow.
- **Section 4 arithmetic.** The rock, fertilizer and extras totals over 14 days and the 74k–124k holding cost are right.
- **Question 5.** The 11k loss a patch, the 4.4M stake and the 35% chance of no Mu reproduce.
- **Section 6.** The first row counts every crop the same way, and the absence crops are the best choice for each length. The snow machine's 24k is right and marked as unknown.
- **Steady c\*.** The last seven buying days still give a median of 87k. No buying day has been added since 12-23.
- **Pauses.** A "keep" that only lowers a pause to `top10` avoids sending rocks and cornucopias toward a far-off #1.
- **Measurement.** The ledger keeps Meat received apart from market value, and the acceptance line follows the crop the trigger chose.
