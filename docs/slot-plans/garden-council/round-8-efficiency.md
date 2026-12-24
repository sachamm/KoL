# Round 8: efficiency and valuation lead

Score: 9.7/10

I would start F0, F8, F1 and F2 as written. My three round 7 findings are in the plan text as the dispositions say. The four findings below concern F7: how its test prices copies that nobody will buy, and what question 5 tells Sacha. None changes the daily schedule.

On 2026-12-24 I pulled prices and sales from pricegun again (about 19:30 UTC), recounted the tall grass harvests in the archived logs, recomputed sections 4 and 6, and read the listing and valuation code in this worktree.

## Findings

### P2-1. F7's test prices copies we cannot sell, so gravel would be neither sold nor displayed (section 10, F7). Deduct 0.15

- **What the plan says.** The test counts "every copy still missing from the case, at its sale price ... since those could be sold instead". Market depth plays no part. Question 1's table therefore has gravel at 1.14M, "sell".
- **Evidence.** Before the holiday rush, gravel sold six copies in nine days. If that is a normal fortnight, our 15% share is about 0.064 a day, or **12 copies in 180 days**. Rock harvested daily adds 180 in the same time.
- **Effect.** The test would still say "sell", because 66 copies at 17k is far above the 44k limit. The listing step would offer one copy at a time. The rest would pile up with no sale and no Museum place. In a normal market, displaying those copies costs nothing, because the next harvests cover every sale we could make. Gravel's top ten would be lost to a price nobody pays.
- The plan sees this for gravel ("the choice makes itself"), but only as a remark. F7's shared code would keep answering "sell".
- **The repo already has the rule.** The approved [daily plan](../../maximize-daily-goals-plan.md) (3.3 item 4) sets `glutDepositDays = 180`, and `kSmmGlutDepositDays` and `smmLiquidUnitValue` in [`smmDailyPolicy.ash`](../../../scripts/smmDailyPolicy.ash) implement the valuation. F7 does not mention them.
- **Fix.** In F7, count a missing copy at its sale price only while our share of 180 days' sales exceeds what the garden will add in that time. Count the others at zero, so they go into the case up to the milestone. Items with their own listing rule (the colossal) use that rule's sales rate, because the shared rate is zero for them. Add a test: gravel with six sales in 14 days and a daily harvest is deposited to top ten; the same gravel at the 12-20 sales rate is sold.

### P3-1. Gravel's buyers may already be gone (section 9, F7 question 1). Deduct 0.05

- **Evidence.** The last gravel sale on pricegun is 2026-12-23 14:01 UTC, more than 29 hours before my pull. Whet stone sold minutes before it, and 952 whet stones had sold on 12-24.
- **Effect.** "By about 01-03" is the day our listing limit shrinks, not the day buyers leave. Until then the code would still list about 735 copies, whether or not anyone buys. A reader could take the date as time to spare.
- **Fix.** Ask for the gravel answer now, and say that a sale is no longer sure. If "sell" is chosen and the listed copies have not sold by about 01-04, apply P2-1's rule to them.

### P3-2. Question 5 does not state what a bad result costs (section 10, F7; section 6). Deduct 0.05

- **Evidence.** The stop rule is about 1,100 patches without a Mu. At three a day that is **a year**. Each patch gives up about 11k (14,860 less 3.9k of berries and equipment), so the full test costs about **12M** if the rate is really near zero.
- The logged rate is sound: I counted the same 4 Mu in about 1,504 patches, two of them on patches grown with fertilizer. But the market points lower. At the usual 34M–47M a Mu, the logged rate would earn about 30M or more on each one, yet only 20 have sold since August, while over 9,000 fertilizer sold in 14 days.
- **Effect.** The recommendation can stand, but Sacha is asked to approve it without the size of the loss.
- **Fix.** Add to question 5: "If the rate has dropped to nothing, the stop rule ends this after about a year and 12M." Offer a smaller stake as an option, for example 400 patches (about 4.4M, four to five months, a 35% chance of no Mu at the logged rate).
- **Same place, no deduction.** Section 6 compares very tall grass with *selling* eight fertilizers. If question 5 is approved, compare it with eight patches instead: about 244k with a Mu at 10M, against about 181k for a hatchling with Stoopers at today's 1.0M.

### P3-3. A Mu would not be listed (section 10, F3 and F7 question 5). Deduct 0.05

- **Evidence.** The recommendation is to sell the first Mu, and nearly all of question 5's value depends on that sale. Mu sold three copies in 14 days. The portfolio lists nothing below five (`smmSpendMinSales`, `smmLiquidDailyRate`). The plan found this for the colossal and gave it its own rule, but not for Mu.
- **Effect.** The Mu, worth 10M–45M, would sit in the inventory with no notice.
- **Fix.** Extend F3's listing rule to Mu, or have the ledger report a Mu so that Sacha lists it by hand. At about one every four months, by hand is enough.

Deductions: 0.15 + 0.05 + 0.05 + 0.05 = 0.3.

## What holds up

- **Round 7 dispositions.** Gravel is asked first, the first trigger values every output by price and market share, and the spare colossal is in 5.2.1, the level table and F1's tests.
- **Mushroom values.** A sale every 36 to 58 days gives 47k–53k. After the slabs are covered, 27k–37k without a spare and 31k–50k with one. The surplus share and the 74k–124k holding cost also reproduce.
- **Fertilizer arithmetic.** 31k and 57k a patch, 11k–18k at the low end, break-even at 4.1M and 15M, and the 5% chance of 1,100 empty patches are all right. Buying none is the right limit while the rate is this uncertain.
- **Overnight crop.** Only one crop's growth can be harvested a day, so leaving grass overnight would cost the rock set. Rock is right.
- **Section 4 arithmetic.** The rock, Thanksgarden, fertilizer and 14-day figures reproduce. Prices have hardly moved since the plan's pull.
- **Absence rows, first trigger, loam.** The crop choices and switch points are right.
- **Question 1's other rows.** Whet stone, lodestone, slab, Unspeakachu and Stooper costs are right, and those markets are deep enough for the sale price to mean something.
- **Steady c\*.** No buying day has been added since 12-23, so 87k still stands, and so does the warning that two dear days lift it to about 2.8M.
- **Black Thorn estimate.** Keys at 41k–43k and passes at 22k still fit the stated range.
- **Double counting.** One harvest a day is booked, ordinary-day fertilizer is marked as already collected, and its use on the grass is shown as an alternative to selling, not added to it.
- **Measurement.** The ledger counts uses, patches and Mu, so question 5's stop rule can be checked, and it keeps Meat received apart from market value.
