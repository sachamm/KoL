# Round 12: efficiency and valuation lead

Score: 9.9/10

I would start F0, F8, F9, F1 and F2 as written, and ask F7's questions now. Both of my round 11 findings are in the plan as the dispositions say, and F7 is simpler for it. The one finding below is a gap between F7's new "sell" rule and the portfolio's purchases. It changes neither the schedule nor the questions to Sacha.

**Method.** On 2026-12-24 (about 20:00 UTC) I pulled the garden prices and sales from pricegun again and recomputed the mushroom, fertilizer, rock and holding figures. I read the portfolio, stock and deposit code in this worktree. I also listed every garden planting, fertilizing and pick in the session logs since April 2020, to test the new claim about a night under another garden.

## Findings

### P3-1. The portfolio can buy into a "sell" item whose loose copies may not be deposited (section 10, F7). Deduct 0.1

**What the plan says.**

- A "sell" item is "never deposited automatically".
- The portfolio doesn't use the test and "deposits what it buys in the same pass". It skips a "sell" item only "while we have copies listed or sold some in the last 14 days".

**What that leaves open.** Copies marked "sell" that are neither listed nor recently sold. The portfolio counts loose copies as stock (`smmSpendTenGap`, `smmMuseumStock`), so it sees only the rest of the gap and may buy it. Then one of two things happens:

- If the loose copies stay out, as the "sell" rule says, the Meat is spent and the place stays open. No later pass repairs it, because stock now covers the gap. This is the fault F9 is meant to remove.
- If they go in, as F9's result says ("the case itself holds the milestone"), copies marked "sell" are deposited for good.

**When it can happen.** The listing step needs a steady market. A purchase needs only five sales in 14 days. Lodestone will soon sit between the two: once the 42 sales of 12-13 leave the 14-day window, the 183 sales of 12-21 are about 91% of the volume. That is over the code's 80% limit, so lodestones are not listed, but they can still be bought at about 27k each. Any item with bunched sales does the same.

**Fix.** Make the exception: "an item marked 'sell' while we **hold loose copies**, have copies listed, or sold some in the last 14 days". In round 10 I argued against a skip for held copies, because F7 then covered every tradeable item and would have stranded cheap ones. It now covers only the pause table, and the report names what does not sell, so that objection is gone. Add a test: a "sell" item with loose copies, bunched sales and an affordable gap is neither bought nor deposited.

Deductions: 0.1.

## What holds up

- **Round 11 dispositions.** "Sell" items are no longer deposited because their sales are bunched or rare, the report names what does not sell, and question 1 says "more than half".
- **The night under another garden.** The logs since April 2020 support the plan. The only nights I found under another garden began right after a pick, when the level was already back at 1. So nothing shows whether a higher level survives.
- **The test night is worth its cost.** At level 2 or 3 it risks one or two visits, about 36k–72k at the surplus rate. Until it runs, spores overnight cost nothing on a normal day, because fresh rock has the same day's growth. If it passes, each missed day saves a rock set, and absence crops no longer put the mushroom at risk.
- **Prices.** Rock is still 26.6k a set. Gravel has had no sale since 12-23 13:56 UTC, so asking about it first is right. Whet stone still sells, at about 8.4k.
- **Rock after the rush.** At six gravel sales in 14 days a set brings in about 10k–10.5k, close to the plan's 11k. The first trigger compares every crop on the same basis, so the choice stays right.
- **Mushroom values.** 46.6k–52.9k a visit for a sale every 36 to 58 days, 69%–81% surplus visits, 36.2k for a surplus visit, 91k for one that sells and 217k for a house all reproduce.
- **Question 5.** 31k and 57k a patch, break-even at 4.1M, a 35% chance of no Mu in 400 patches and a 4.4M stake are right. So is the 5% chance for the full test.
- **Holding the slot.** 74k–124k a day is right, so day passes remain the cheaper way to a grown maze. Passes now sell at 22k, a little under the plan's 27k, and keys at 41k–43k, a little over its 40k.
- **Absence rows.** The yields, values and crop choices are right for each length, and the plan now counts lost mushroom levels against the absence crop.
- **Steady c\*.** No buying day has been added since 12-23, so 87k stands. The three-buying-day rule still protects the answers from one dear day.
- **Double counting and measurement.** One harvest a day is booked, fertilizer use is an alternative to its sale, and the ledger keeps Meat received apart from market value.
