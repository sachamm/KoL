# Round 5: efficiency and valuation lead

Score: 9.7/10

I would start F0, F8, F1 and F2 as written, and I have nothing to change in the schedule, the mushroom rule or the triggers. Both findings are in F7. One sentence there brings back the purchase limit that round 4 removed. My round 4 fix used almost the same words, so part of the fault is mine.

On 2026-12-24 I pulled the main prices from pricegun again and recomputed the tables. I also read the spending and deposit code in this worktree, and replayed F7's test against the December session logs.

## Findings

### P2-1. F7 still limits purchases through "does not buy an item the test says to sell" (F7). Deduct 0.25

- **Why.** The test says "keep" only when the next step costs at most half the steady c\*. For every dearer gap it says "sell", whether or not we hold a copy. So "does not buy an item the test says to sell" refuses every gap above half the steady c\*. That is the limit from round 4 finding P2-1, which the dispositions record as removed.
- **Effect.** No day could then record a c\* above the current median, so it could only fall. I applied the sentence to the logged portfolio purchases, starting once five buying days existed:

| Buying day | Limit per gap | Share of that day's portfolio spending refused |
|---|---|---|
| 12-16 | 15k | 91% |
| 12-21 | 29k | 97% |
| 12-23 | 44k | 93% |

  With the feedback included, the steady c\* ends at about 26k instead of 87k.
- **It contradicts the plan's own text.** F7 also says the portfolio keeps its order, budget and caps, and asks for a test that the steady c\* can rise after a dear day. Both cannot hold together with this sentence. Section 7 also expects the portfolio to buy the black thorn key place (about 160k), which it would refuse.
- **The deposit side has the same gap.** The portfolio deposits what it buys through `smmMuseumDepositAmount` ([`smmSpend.ash`](../../../scripts/smmSpend.ash), `smmSpendDeposit`), the same function the route's deposits use. If the test goes in there, a dear gap would be bought, not deposited, and then listed as surplus.
- **Fix.** Replace the sentence with: "The portfolio skips an item only while we hold loose copies the test marks for sale, have some listed, or sold some in the last 14 days. What it buys goes into the case in the same pass, without the test." Add a test case: an item with no loose copies, no listing and a gap above half the steady c\* is bought and deposited, and the steady c\* rises.

### P3-1. Sacha is asked about F7 without the number that decides it (F7, question 1). Deduct 0.05

- **Evidence.** The plan never gives the steady c\*'s present value. From the logged end-of-day values of 12-10 to 12-23 it is about 87k, so the test keeps a copy only if the next step costs under about 44k.
- **Effect.** At that level the answer is clear for each garden item. If top ten is covered, gravel (1.14M) and whet stone (563k) are sold, and milestone (35k) is kept. Fertilizer and colossals are sold on either answer, because their top ten is already held. Question 1 therefore decides about 26k a day for roughly 65 days, for one Museum point.
- **Fix.** Add those two or three lines to question 1, dated, and say that the median moves with each buying day.

Deductions: 0.25 + 0.05 = 0.3.

## What holds up

- **Round 4 dispositions.** The cost now counts every copy missing from the case, including held ones. The shop is priced per item and from cornucopias. The pauses have ends. Only the purchase sentence above differs from what the dispositions say.
- **Section 4 arithmetic.** The rock, Thanksgarden, fertilizer and 14-day figures reproduce, as do the top-ten purchase costs (1.14M / 35k / 563k), the 46k–72k colossal blend and the 73k–143k holding cost.
- **Marginal costs.** 16.5k for a surplus visit, 91k for a saleable one, and a surplus share of 27% to 61% are right.
- **The mushroom rule.** It discards no growth, and its cost is stated: 76 visits from zero, or about three to five colossal sales. Bulky to #1 is 36 surplus visits and about 0.6M, so 1.2M is the right trigger.
- **Black Thorn estimate.** Simulating the plan's two assumptions again gives 14.2 chests at one a day and 15.8 at two, in 14 and 8 days. That matches the text. Keys now sell near 42.5k and day passes near 22k, which roughly cancel out.
- **Shop prices.** The can opener, bomb and turkey blaster ranges are right at 3.5 cashews a cornucopia. The seven items and the bomb need 135 cashews, which is the 0.9M in the text.
- **Triggers.** The absence boundaries, the 20% loam margin (a rock set is worth about 8% more today), the cornucopia comparison and the per-day fertilizer test are all correct.
- **Market depth.** Three fertilizers and one of each small rock a day are far below the volumes sold. The thin markets (colossals, slabs, bread molds) are handled as thin.
- **Whet stone has no better use here.** It adds one adventure, and the diet values an adventure at 4,500, so it would not eat a stone worth 8.9k.
- **Double counting.** One harvest a day is booked, ordinary-day fertilizer is marked as already collected, and the event-day gain is separate and seasonal.
- **Measurement.** The baseline has no rock harvests and no fertilizer after garbo, so both gains show as counts from the first day. The pricegun column shows their value while copies are paused.
