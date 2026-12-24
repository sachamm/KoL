# Round 6: efficiency and valuation lead

Score: 9.7/10

I would start F0, F8, F1 and F2 as written. Both of my round 5 findings are handled in the plan text. The four findings below are small, and none changes the daily schedule. Two come from round 5's new facts (3.43 cashews a cornucopia, breakdown one size at a time), which were not carried through to every row that depends on them.

On 2026-12-24 I pulled the main prices from pricegun again, recomputed the section 4 and 6 figures, took c\* from the December session logs again, and read the spending and deposit code in this worktree.

## Findings

### P3-1. The absence rows and the 6-day hold still value cornucopias unopened (sections 4 and 6). Deduct 0.1

- **Evidence.** The first row of section 6 counts a cornucopia at the better of its sale price and 3.43 cashews (18k–23k), for up to a quarter of the cashew market. The absence rows in the same table use only the sale price. With the first row's rule:

| Missed days | Growth on return | Rock | Thanksgarden, opened | Cashews |
|---|---|---|---|---|
| 1 | 2 | 53k | 54k–69k | 10 |
| 2 | 3 | 80k | 90k–114k | 17 |
| 3–5 | 4–6 | medium rocks, 3k–8k | 144k–343k | 27–51 |

- A quarter of the cashew market is about 90 per 14 days, so every row fits within the plan's own limit.
- **Effect.** For two missed days Thanksgarden wins by 10k–34k. One missed day is close to a tie at the lower cashew price. The 3–5 day row picks the right crop, but shows less than half its value.
- **Section 4 has the same slip.** It says a 6-day Thanksgarden hold earns "less than daily rock alone". Opened, with the rest sold unopened beyond the cashew limit, it earns about 38k–50k a day, against 26.6k for rock. The decision not to hold still stands, because the hold also blocks the 58k–76k mushroom visits.
- **Fix.** Apply the first row's valuation to the absence rows. Use rock for one missed day and Thanksgarden for two to five, repriced when the absence is declared. In section 4, replace "less than daily rock alone" with "less than rock and mushroom together".

### P3-2. F7 question 1 does not say how easily its answer flips (section 10). Deduct 0.1

- **Evidence.** The last seven buying days recorded 27.6k, 29.4k, 4.1k, 87.4k, 141.7k, 2.76M and 3.58M. The median is 87k, as the plan says. If the next two buying days are as dear as the last two, the two oldest values drop out and the median becomes **2.76M**.
- **Effect.** The limit would go from about 44k to about 1.38M. Gravel (1.14M) and whet stone (563k) would then be kept, not sold, and the house place (870k) would pass too. Deposits cannot be undone. "It moves with each buying day" does not tell Sacha that two days can reverse the recommendation.
- **Fix.** Add one sentence to question 1: "Two more buying days like 12-21 and 12-23 would lift it to about 2.8M, and gravel and whet stone would then be kept." Ask whether that is wanted, or whether a "keep" must hold for several buying days before anything is deposited.

### P3-3. Above the target level, the right-hand column wastes a visit when a larger gap is open (5.2). Deduct 0.05

- **Evidence.** For *L* > *T* the table says to break down to *T*. *T* is the gap needing the fewest visits, usually plump. At level 3 with the plump and bulky gaps both open, it turns a bulky (three visits) into a plump (two visits) and three filets. Kept as a bulky, it would fill a bulky gap. So "growth already made is never wasted either way" is not true here.
- **Effect.** One visit, 36k–91k. It can happen when question 3 is answered in mid-crop, or when a refresh reopens a small gap. The left-hand column already does this correctly.
- **Fix.** For *L* > *T*, stop at the **largest** size with an open gap that the crop can supply, still going through level 5 for slabs where the exception applies. Add the case to F1's table test.

### P3-4. The slab limit is attached to the wrong end of the range (section 4). Deduct 0.05

- **Evidence.** The text says the high end (76k) needs slab sales that may not come. The high end has one colossal sale every 15 days and only four surplus visits, which give about 1.6 slabs. The 25% share allows two or three in that time. The **low** end has 17 surplus visits in 28 days, which give about 6.8 slabs against a share of four to six.
- **Effect.** Once our own nine slabs are covered, the low end is about 49k–55k instead of 58k. The high end stands. No decision changes, because the slot-holding cost stays far above any alternative.
- **Fix.** Say "the low end", and give 49k–76k as the range after the nine slabs.

Deductions: 0.1 + 0.1 + 0.05 + 0.05 = 0.3.

## What holds up

- **Round 5 dispositions.** F7 no longer limits the portfolio. It skips only items being sold, and what it buys goes into the case in the same pass, with tests for both. That matches how `smmSpendDeposit` and `smmSpendPlacePrice` work in [`smmSpend.ash`](../../../scripts/smmSpend.ash). The 87k steady c\* is stated and is correct.
- **Section 4 arithmetic.** The rock, unopened Thanksgarden, fertilizer, visit-extra and 14-day figures reproduce. So do the top-ten purchase costs (1.14M / 35k / 563k) and the 85k–147k holding cost, from its stated parts.
- **New mushroom values.** 36.2k for a surplus visit, 91k for a saleable one, 217k for a house, and the 400k and 181k triggers are right.
- **The exception for giant and bulky.** Each extra visit adds a slab worth about 90k, which is as good as a visit to a colossal that sells. Ending it at nine slabs is right.
- **Bulky #1 as a by-product.** Stopping at bulky gives up only filets, so dropping the separate campaign is correct.
- **Daily harvest choice.** Rock is still ahead at 26.6k against 18k–23k for an opened cornucopia, and the 15–30% switch point is right.
- **Shop prices.** At 3.43 cashews, the can opener, bomb and turkey blaster ranges are right, and so is "a third to a half" of the mall cost.
- **Black Thorn estimate.** The cost range, the cost per place and the cost per point agree with each other. Keys now sell near 42.5k and day passes near 22k, which roughly cancel out.
- **Market depth.** One of each small rock and three fertilizers a day are far below the volumes sold. Colossals, slabs, cashews and bread molds are treated as thin.
- **Double counting.** One harvest a day is booked, ordinary-day fertilizer is marked as already collected, and the event-day gain is separate and seasonal.
- **Measurement.** The baseline has no rock harvests and no fertilizer after garbo, so both gains show as counts from the first day. Writing the ledger from `close.report` and rebuilding a missing row covers bad days.
