# Round 9: Museum and collection review

Score: 9.7/10

Method: I read the plan, its evidence pages, the round 7 and 8 disposition tables and my specialty's papers from those rounds. I checked the Museum claims against the code (`smmMuseumPolicy.ash`, `smmIotmRoute.ash`, `smmSpend.ash`, `smmDailyPolicy.ash`, KoLUtils `smmUtils.ash`), over 160 public Museum pages, pricegun, the 2026-12-05 state capture and the December logs. No game request was made. Our counts are left out.

Deductions: F1 0.2, F2 0.1 (total 0.3).

F0, F8, F9, F1 and F2 of the plan can go ahead, and F7 can go to Sacha. Finding 1 must be fixed before F7's test is built.

## Findings

### 1. (P2, 0.2) F7's test would deposit the colossal that is meant for sale

**Sections:** 10 (F7), 5.2.1, 7 (pause table).

**Evidence**

- Round 8 added this to F7: a missing copy counts at its sale price only up to "our share of 180 days' sales, **less what the garden adds in that time**". The rest count at zero and go into the case. An item with its own listing rule uses that rule's sales rate.
- That works for gravel, which the garden adds every day whatever sells. It fails for the colossal, because 5.2.1 grows the next one only when the last has sold. The garden then adds as many as are sold, by design:

| Case | Sold in 180 days | Added in 180 days | Left to count |
|---|---|---|---|
| With a spare | 3.8–7.2 (one every 25 to 47 days) | the same | 0 |
| Without a spare, at the rule's own rate | 3.1–5.0 (one every 36 to 58 days) | the same | 0 |

- So every missing colossal counts at zero, and the step to #1 looks free. Zero is under half the steady c\*, so the answer is "keep". The deposit step, the sale guard and the listing all follow that answer.
- The pause no longer helps: a "sell" answer ends it as soon as the test is live.
- Each colossal would then go into the case, about 1M at the last sale. The route never takes copies back. This contradicts question 1, which says colossals are sold on either answer.
- Slabs past the number wanted have the same problem once the cheap lots leave the 14-day window. At ten sales in 14 days our share is about 19 in 180 days, while surplus immense picks could add 50 or more.
- F7's test list has gravel and fertilizer cases but no colossal case.

**Fix**

1. Subtract only copies the garden adds **whether or not we sell**, such as the daily rocks. Do not subtract copies grown to replace a sale: colossals and surplus slabs under 5.2.1.
2. Say that the colossal on sale and the one spare are never deposited while F3's rule holds them.
3. Add a test: two colossal sales in 14 days and one or two held gives a listing and no deposit.

### 2. (P3, 0.1) Copies in our own mall shop are not counted, and one shop item's place can be filled from there

**Sections:** 7 (Thanksgiving shop), 10 (F8, F7 question 2).

**Evidence**

- The plan says stock comes first, but it means storage, closet and inventory. `smmMuseumStock` leaves out shop listings on purpose, and no step in F0, F8 or F7 looks there.
- In the captures of 11-26 and 12-05 our own shop listed enough **glass casserole dishes** to fill that top-ten place (8 copies) with no purchase. No sale of one appears in the store logs from 11-13 to 12-23. Pricegun shows two sales in the whole mall in 14 days.
- Eight dishes average about 124k in the mall, or 17k–23k through cornucopias. Question 2's price table would ask Sacha to buy what we are already selling.
- F8's full pause stops new listings. It does not take down old ones, so a paused item could still sell from the shop before he answers.
- I found no other garden product in the shop.

**Fix**

1. When F8 sets a pause, check our shop for that item and take listed copies down (`shop take all <item>`), unless Sacha listed them by hand.
2. In question 2's table, count those copies as owned stock.

## Notes (no deduction)

- **Whet stone's deadline.** Question 1 sends unsold copies of both rocks to the case about 01-04. That date fits gravel. Whet stones sold 20 to 115 a day before the rush (12-10 to 12-15), so our share clears them in weeks at normal demand too. If any are left on 01-04, there is no hurry to deposit them.
- **Bomb of unknown origin.** Bread mold's top ten is held with copies to spare. Sacha could take six out by hand for the bombs instead of buying them. That is an exception to the rule that case copies stay, and it saves only about 26k–35k.

## What holds up

- **Round 8 dispositions.** All four Museum findings are done as claimed. A "sell" answer keeps the pause until the test is live. F0 step 5 covers every displayable garden product. Mu is named as the largest bill and sold by hand. The Egnaro berry and cashew have their rows.
- **Thresholds.** Today's pages match every top-ten count in the plan: the six mushroom sizes, house 4, slab 5, all nine rocks, cornucopia 797, cashew 148, the eight shop items, bomb 6, loam 4, the eleven rose products, the four Black Thorn pieces, the nine cheap foods and drinks, Stooper 15, Unspeakachu 30 and Mu 2. First place matches for the mushroom sizes and the Black Thorn pieces.
- **F0 step 5.** All nine named food and drink places are open, and the captured stock reaches each one. No other garden food or drink is missing from the list: where a top-ten place is open, the stock does not reach it.
- **Steady c\*.** The last seven buying days (12-12 to 12-23) give a median of 87,420. Two more dear days lift it to about 2.76M.
- **Question 1's table.** The costs from zero and the answers at both levels are right at today's prices.
- **Gravel first.** About 90% of its 14-day sales fell on 12-20 and 12-21, and it still sold over 400 a day on 12-22 and 12-23. Asking about it first is right.
- **First claim.** The untradeable sizes come before colossals, fewest visits first, with no price test. Immense copies stay out of the case until question 3 is answered.
- **Pauses.** Each has an end, held copies still count as stock, and `keepItem` 9999 is safe for the colossal, which sells too rarely for the portfolio to buy.
- **F9.** The code still counts closet and storage copies as closing a gap that the deposit step cannot fill, so the fix is needed. Stating it by its result covers every case.
- **F7's purchase rule.** The portfolio stays outside the test, deposits what it buys in the same pass, and never buys what it is selling.
