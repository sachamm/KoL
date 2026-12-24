# Round 9: efficiency and valuation lead

Score: 9.7/10

I would start F0, F8, F9, F1 and F2 as written. My four round 8 findings are in the plan as the dispositions say. The first finding below is a fault in wording I proposed in round 8. It must be fixed before F7 is built, because the shared test would put colossals and a Mu into the case for good. The second is about which crop to harvest once the holiday market ends.

On 2026-12-24 (about 19:40 UTC) I pulled prices and daily sales from pricegun again, recomputed sections 4 to 6, and ran F7's test through the sales rate the code uses (`smmLiquidDailyRate`, `smmNRMarketFrom`).

## Findings

### P2-1. F7's market-depth rule would deposit colossals and a Mu (section 10, F7). Deduct 0.2

**What the plan says.** A missing copy counts at its sale price only up to "our share of 180 days' sales, less what the garden adds in that time". The rest count at zero. If the total is under half the steady c\*, the test says "keep", and the deposit step uses the test.

**What it does.** When the garden adds as many copies as we can sell, nothing counts. The next step then looks free, so every copy goes into the case, including the ones that would have sold.

| Item | We can sell in 180 days | Garden adds in 180 days | Counted copies | Test says | Plan wants |
|---|---|---|---|---|---|
| Colossal, no spare (5.2.1) | 3.8–7.2 | 3.1–5.0 | 0.7–2.2 | sell | sell |
| Colossal, with the spare | 3.8–7.2 | the same | 0 | **deposit** | sell |
| Mushroom slab after the tattoo, at ten sales in 14 days | 19 | up to about 50 | 0 | **deposit** | sell |
| Mu | **0** (three sales in 14 days, below the code's minimum of five) | about 1.4 | 0 | **deposit** | sell by hand |
| Gravel past top ten, at the rate before the rush | 12–18 | 180 | 0 | **deposit** | sell |

- **Colossal.** The plan says colossals are sold "on either answer". With the spare it recommends, the test says the opposite. At 1.0M every 25 to 47 days that loses 21k–40k a day.
- **Mu.** Its pause ends when a "sell" answer is given and the test is live. The next Mu, worth 10M–45M, would then go into the case, where it stays. Nearly all of question 5's value depends on that sale.
- The three-buying-day rule doesn't help, because these results are steady.

**Fix.** Compare the copies we *hold* with the market, not the garden's output with the market:

1. Decide "keep" or "sell" with every missing copy at its sale price, as before round 8.
2. For an item the test says to sell, keep up to 180 days of our expected sales for sale. Only held copies beyond that go into the case, up to the next step. This is how the approved [daily plan](../../maximize-daily-goals-plan.md) uses `glutDepositDays`: as a limit on surplus stock.
3. A sales rate of zero means "unknown", not "worthless". Such an item is neither deposited nor listed. Leave the Mu's pause on for as long as it is sold by hand.

Gravel still comes out right: about 12 to 18 copies wait for buyers, and the rest fill its top ten.

Add tests: a colossal and a spare are not deposited; a Mu with three sales in 14 days is not deposited; an item whose garden output equals our sales is sold.

### P3-1. After the rush, one tall grass patch beats the rock set, and no trigger says so (sections 3.2, 4 and 6). Deduct 0.1

**Evidence**

- Section 3.2 values a grown patch at one fertilizer (14.9k), and rock wins at 26.6k.
- Section 6 says a rock set brings in about 11k at gravel's earlier sales rate. I get 11.1k: whet stone 8.9k, milestone 0.5k, gravel 1.7k. The last gravel sale is still 2026-12-23, over 29 hours before my pull.
- So the order flips on the plan's own figures, probably in early January, about when F1 ships. A patch is worth 14.9k as a saved fertilizer, 11k–18k at the low end of the Mu rate, and 31k or more at the logged rate.
- The first trigger covers "another owned day-1 crop" but gives only the cornucopia a value. An implementer could price the patch at 3.9k (berries only), at 14.9k or at 31k. The last would replace rock today, on an uncertain number.
- The switch costs nothing to make. Fresh tall grass has one patch when nothing was harvested that day (R3), and the day's fertilizer can still be used after it.

**Effect.** About 4k a day at the fertilizer price, more at the logged rate. Section 4's "26.6k a day at market price, every day" is also a holiday figure. The normal range is about 11k–27k.

**Fix**

1. In the first trigger, count one patch at the fertilizer's sale price if question 5 is approved, and at its berries and equipment (3.9k) if not.
2. When grass wins, skip step 3 and take the patch in step 5 before using fertilizer.
3. Give rock's daily value as about 11k–27k in section 4's summary.
4. In section 9, let the "rock on 13 days" line accept the crop the trigger chose.

Deductions: 0.2 + 0.1 = 0.3.

## What holds up

- **Round 8 dispositions.** Gravel and whet stone are asked first with a date for the unsold ones, question 5 states its cost and the 400-patch stake, a Mu is sold by hand, and very tall grass is compared with the use fertilizer then has.
- **Whet stone.** It sold 62 to 115 copies a day before the rush, so our share stays well above one a day. Its 8.9k is real income after the holiday too, although the price is falling (8.4k today).
- **Mushroom values.** One colossal sale every 36 to 58 days with immense picks between gives 46.6k–52.9k a visit, as stated. The 36.2k, 91k and 217k figures and the 76 visits for four places are right.
- **Question 5.** 31k and 57k a patch, 11k–18k at the low end, break-even at 4.1M and 15M, a Mu about every four months, and a 35% chance of none in 400 patches all reproduce. The stake limits the loss to about 4.4M.
- **Absence rows.** Growth on return, crop choices and values are right. Grass from six missed days and Thanksgarden for three to five also hold when a patch is priced at one fertilizer.
- **Question 1's table.** At a steady c\* of 87k every "sell" and "keep" is right when missing copies count at full price, which is what fix 1 above restores.
- **Thanksgiving shop.** The can opener, bomb and turkey blaster ranges and the 0.9M total reproduce at 3.43 cashews a cornucopia.
- **Holding the slot.** 74k–124k a day is right today, and day passes remain far cheaper.
- **Black Thorn estimate.** Keys at about 40k–43k still fit. Passes now sell near 22k, slightly below the plan's 27k.
- **Double counting and measurement.** One harvest a day is booked, fertilizer already collected is marked, and its use is shown as an alternative to its sale. The ledger separates Meat received from market value and counts patches and Mu.
