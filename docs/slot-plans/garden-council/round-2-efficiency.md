# Round 2: efficiency and valuation lead

Score: 8.2/10

The daily schedule is right and I would start it as written. The round 1 problems are largely fixed. What remains is in the thresholds and in F7: one trigger still uses the one-day c\* the plan rejects, small-mushroom visits are costed at an average that never applies, and two disposal rules leave Meat behind. None of these blocks F1 or F2.

I re-pulled prices from pricegun and rankings from museum.loathers.net on 2026-12-24, re-read the valuation code in this worktree, and read the session logs for c\*.

## Findings

### P2-1. The 630k colossal trigger is built on the one-day c\* that 5.2.1 rejects (5.2.1, section 6). Deduct 0.4

- **Evidence.** The plan does not derive 630k. It matches c\* = 3.58M: half a point is 1.79M, divided by four houses is 447k, plus 181k of breakdown gives 629k. That c\* is the single value recorded on 12-23.
- **With a steady c\*.** The logs hold eight end-of-day values from 12-10 to 12-23, and their median is about 115k. The same formula then gives about 196k, barely above the breakdown value alone.
- **It also conflicts with 5.2's principle.** The house-sized mushroom cannot be displayed any other way than by growing or buying a colossal, yet it gets a price test while the five sizes get none.
- **Effect.** At a sale price of 200k–630k the plan breaks down colossals that its own steady c\* says to sell.
- **Fix.** Choose one of these:
  1. Write the trigger as a formula, `181k + (steady c* / 2) / houses still needed`, and recompute it each run.
  2. Drop the price test and take the four houses only from colossals the market will not absorb. That costs no sales and takes about 72 days at one sale per 28 days, or 165 days at one per 15.

  I prefer the second.

### P2-2. Small-mushroom visits are costed at an average, not at the margin (5.2 table, 5.2.1, 5.4, section 6). Deduct 0.4

- **Evidence.** 46k–72k is a blend of one sold colossal and the surplus that gets broken down. A diverted visit costs one of two other amounts:

| Visit taken from | Cost per visit | Visits available |
|---|---|---|
| Surplus colossals (breakdown only) | about 16.5k | 4 in 15 days, or 17 in 28 |
| The colossal that would sell | about 91k | 11 in the same period |

- **Effect on the bulky #1 trigger.** Its 36 visits cost about 0.6M if taken from surplus, not 1.7M–2.6M. The c\* needed is about 1.2M, not 3.3M–5.2M. Taking them all from surplus needs 59 to 135 days.
- **Effect on the top-ten table.** "Colossals given up" is overstated when the work is interleaved: plump is about 0.2M, not 0.6M–0.9M.
- **Effect on 5.4.** "The cheapest unbuyable places in this plan" does not hold. A Black Thorn place is about 0.27M in Meat paid out. A house from surplus colossals is free, and plump from surplus visits is about 0.2M in forgone Meat.
- **Fix.** Show both marginal costs. Set the bulky trigger from the surplus cost and pursue #1 gaps only with surplus visits. Say that top-ten gaps come before saleable colossals by Sacha's rule, and what that costs. A gap does not expire, but an unused month of colossal demand does, so offer interleaving as the alternative. Reword the 5.4 claim.

### P2-3. F7 exempts top-ten gaps, so gravel and whet stone may be kept at a poor price (section 1, section 4, F7). Deduct 0.3

- **Evidence.** The plan says depositing the first 60–80 of each rock "is right" because "we would otherwise buy" them. From zero, gravel's top ten costs about 1.14M and whet stone's about 563k, each for half a point. That needs a c\* of about 2.3M and 1.1M. The recent median is about 115k, and most buying days closed much cheaper gaps.
- **Effect.** About 26.2k a day of saleable rock goes to one Museum point over roughly 65 days. At the prices the spending step has mostly been paying, the same 1.7M buys several points. Milestone (about 35k for its whole gap) is worth keeping on any view.
- **Fix.** Let F7 ask about both steps: keep a tradeable copy only while the remaining gap to the next step, top ten or #1, costs no more than half the steady c\*. If Sacha wants every top ten regardless of price, record that as his choice and drop "otherwise buy". Also say what F7 uses until 14 buying days are recorded, which is about a month at the recent pace.

### P2-4. Fertilizer keeps being deposited while F7 is open (5.2.1, F0). Deduct 0.2

- **Evidence.** The plan holds new colossals back with `smm.IR.keepItem` because the route never takes copies out of the case. The same argument applies to fertilizer: its top ten is held, #1 is thousands of copies away, and an ordinary farming day yields up to 44.6k. That is more than the rock harvest, and it is lost for good each day F7 waits.
- **Fix.** Add a `keepItem` hold for Poké-Gro fertilizer to F0. It needs no code and is reversible. Do the same for each rock once its top ten is reached.

### P2-5. The colossal sale rule names two methods that disagree (5.2.1, F3). Deduct 0.2

- **Evidence.** The text caps sales at 25% of the observed rate but values copies with `smmLiquidUnitValue`. That function uses 20% of volume over 180 days. At a 14-day volume of 2 it prices about five surplus copies at roughly 0.94M each, so it would never say "the market will not take this one". If the 14-day volume falls to 0, it returns 0 for every copy.
- **Fix.** State the operating rule directly. For example, keep one colossal listed, break down the next one if the listing is still unsold when it is picked, and measure volume over at least 49 days. Use the valuation function only for reporting.

### P3-1. The 60-fight fertilizer test must be per day (sections 6 and 9). Deduct 0.1

The evidence counts fights from the start of each day: the first drop came after 7–48 paid fights that day. Sixty fights spread over three days could fairly give none, and the plan would withdraw a correct estimate. **Fix:** say "at least 60 paid tall-grass fights on one day", and ask for two such days before withdrawing.

### P3-2. The chest trial can stop too early (5.4 step 3). Deduct 0.1

The maze takes 10 days to reach full size and the age of the first chest is unknown. Stopping at day 5 without a chest could end the campaign on no evidence. **Fix:** at day 5, compare the maze with KoLmafia's 4-fight test page, which has one chest. Stop only if the maze is already that large without one. Otherwise continue, up to a stated cap of about 270k for ten passes.

### P3-3. The colossal's #1 distance is out of date (5.2.1). Deduct 0.1

The stored leader has left the live ranking, and first place is now 68. A colossal is therefore worth more than three times the stated "one hundredth of a half point". Selling still wins at any recent c\*, so the decision stands. **Fix:** update the fraction or drop it, and keep the refresh in 5.2 step 1 ahead of any F7 figure.

Deductions: 0.4 + 0.4 + 0.3 + 0.2 + 0.2 + 0.1 + 0.1 + 0.1 = 1.8.

## What holds up

- **Arithmetic.** I reproduced the rock rows (26,626, 372,764, 1,298, 18,165, 4,415, 61,804), the Thanksgarden and fertilizer rows, the 46k–72k blend, the visit counts, the 73k–143k holding cost, the cherub comparison and the locket odds (96% for the gnome, also about 96% for all three).
- **Thresholds.** The live pages confirm the copies needed for the three small rocks, the four mushroom sizes and the four Black Thorn pieces, including ties.
- **Black Thorn estimate.** With perfect zapping it is 12.5 chests and 0.94M–1.11M in total. Without zapping it is about 22 chests, so the zaps matter. The assumption is labelled, and the approval step and the stop at twice the estimate limit the loss.
- **The pick rule.** It no longer discards growth. My round 1 counterexamples now finish the crop.
- **Absence table.** The missed-day boundaries are correct, and rock is the right default for a long absence.
- **Double counting.** One harvest a day is booked, ordinary-day fertilizer is marked as already collected, and the event-day gain is separate and seasonal.
- **Measurement.** A log-parsed baseline that ships with F1, plus separate deposits, sales and Meat, would show the rock gain and the event-day gain against zero.
- **Loam.** At about 2k over cost it is correctly left as a trial.
- **Day passes over holding the slot.** About 27k a day against 73k–143k, and recent pass sales are nearer 22k.
