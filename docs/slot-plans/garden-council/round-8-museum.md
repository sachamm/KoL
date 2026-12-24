# Round 8: Museum and collection review

Score: 9.4/10

Method: I read the plan, its evidence pages, the disposition tables of rounds 4 to 7 and my specialty's papers from rounds 5 to 7. I checked the Museum claims against the code (`smmMuseumPolicy.ash`, `smmIotmRoute.ash`, `smmSpend.ash`, `smmPortfolio.ash`, `smmDailyPolicy.ash`, KoLUtils `smmUtils.ash`), KoLmafia's data files, the local ranking store, about 90 public Museum pages and pricegun, all on 2026-12-24. I also used the 2026-12-05 state capture and the December logs. No game request was made. Our counts are left out.

Deductions: F1 0.2, F2 0.2, F3 0.1, F4 0.1 (total 0.6).

F0, F8, F9, F1 and F2 of the plan can go ahead. Finding 1 must be fixed before Sacha's answer on gravel is acted on. Finding 3 should be fixed before F7 goes to him.

## Findings

### 1. (P2, 0.2) A "sell" answer lifts the pause before anything stops the route from depositing

**Sections:** 7 (pause table), 10 (F7 question 1 and closing paragraph).

**Evidence**

- Question 1 says that if the answer is "sell", "lift their pauses and list the held copies at once", with `smm.IR.museumSell.<id>=true`, without waiting for the shared test. The closing paragraph says either answer ends the pauses marked "F7's answer".
- `museumSell` is read in one place only: `smmMuseumSaleQuantity` in KoLUtils, the guard for store stocking. The deposit code never reads it. `smmMuseumDepositAmount` still returns every inventory copy above the keep, up to #1, and `smmIRGenerateMuseumDeposits` offers it.
- So between the answer and F7's code, each day's gravel and whet stone would go into the case. Held copies pulled from storage for listing would follow if a route pass came first. Case copies are never taken back.
- This is the loss F8 exists to prevent, and it would hit the items Sacha had just decided to sell. The other items waiting for F7's answer have the same problem.
- The slab row has a smaller slip: it says "then its top ten is filled", although question 1 may give that place up.

**Fix**

1. A "keep" answer ends the pause at once. A "sell" answer ends it only when F7's shared test is live.
2. For gravel and whet stone, keep the full pause, set `museumSell`, and list by hand within the market share. The pause stops only the portfolio's listing, so this works.
3. Add an F8 test: a paused item with `museumSell` set is not deposited and can still be stocked.
4. End the slab row with "then as question 1 decides".

### 2. (P2, 0.2) F0 step 5 misses the gardens' food and drink: about nine more top-ten places can be filled from stock

**Sections:** 1 (one-off gains), 7, 10 (F0 step 5, F9).

**Evidence**

- Step 5 covers the rocks and the hatchlings. F9 leaves "items whose stored copies alone reach a place, outside the garden" for a separate look. Garden products that are neither rocks nor hatchlings fall between the two.
- I compared the case plus loose copies in the 12-05 capture with today's thresholds. The December logs show none of the stored copies being pulled since. These places are open, and the stock reaches all of them:

| Item | Garden | Copies to beat tenth place | Price each |
|---|---|---|---|
| Mushroom whiskey | mushroom | 12 | 165 |
| Candied sweet potatoes | Thanksgarden | 12 | 7.2k |
| Green bean casserole | Thanksgarden | 12 | 6.7k |
| Leftovers | Thanksgarden | 240 | 100 |
| Leftovers sandwich | Thanksgarden | 92 | 100 |
| Raw green beans | Thanksgarden | 193 | 100 |
| Raw turkey | Thanksgarden | 333 | 100 |
| Raw mincemeat | Thanksgarden | 324 | 101 |
| Raw bread | Thanksgarden | 229 | 108 |

- Each passes step 5's own test: the missing copies are worth less than 44k an item, and about 0.12M for all nine. That is 4.5 points, far cheaper than the eleven rose places at 0.5M.
- A tenth, the thanksgiving turkey (12 copies, 14.2k each), is also reachable but fails the 44k test, so it belongs with question 1.
- The portfolio cannot fix these. `smmSpendTenGap` counts the stored copies, so it sees no top-ten gap. F9's repair reaches only items the portfolio bought. That may include some raw foods, but the plan's figures for it start on 12-10.
- Some of these reach the threshold only just, so `keepItem` must be 0 for them.

**Fix:** widen F0 step 5 from the named items to every displayable product of the five gardens, with the same rule and exact counts. Name the table above as known cases. Refresh each ranking first. Add the thanksgiving turkey to question 1.

### 3. (P3, 0.1) Question 1 names the wrong largest bill, and nothing would list a Mu

**Sections:** 10 (F3, F7 questions 1 and 5), 6.

**Evidence**

- Question 1 says that if top ten is kept at any price, "Stooper is by far the largest bill". The same table puts Stooper at 8M–15M and Mu at tens of millions. Two Mu beat tenth place, and the last three sold at 10M, 20M and 45M, so the Mu place costs about 20M–90M from zero. The sentence predates the Mu row.
- The plan recommends selling a Mu (question 1's table and question 5). The portfolio cannot do it: `smmLiquidMarketSteady` needs five sales in 14 days, and Mu had three. This is the same refusal F3 works around for the colossal, but F3's rule names only the colossal.
- Question 5's 31k–57k a patch depends on that sale.

**Fix**

1. Say that Mu is the largest bill and Stooper the second.
2. Say how a Mu is sold. The simplest way is by hand, with Sacha choosing the price, because recent prices span 10M to 47M. Otherwise extend F3's rule to it.

### 4. (P3, 0.1) Two valuable items are missing from the pause table or from question 1

**Sections:** 4 (fertilizer row), 7, 10 (F7 questions 1, 2 and 5).

**Evidence**

- **Egnaro berry.** If question 5 is approved, patches give one in about 9% of harvests, at about 37k. That is some 3.3k of the 3.9k a patch is worth without a Mu. It is ranked, its top ten (15) is held, and #1 takes 1,155 copies. So the route deposits every one, and that value never arrives as Meat. It is worth more than a gravel, which is paused.
- **Cashew.** It has its own top-ten place: 148 copies, about 0.78M–0.99M from zero. The plan pauses it but never mentions the place. Under "top ten at any price", or at a c\* of 2.8M, the route would deposit the cashews that question 2 wants to spend in the shop.

**Fix**

1. Add the Egnaro berry to the pause table: after top ten, ending as in finding 1.
2. Add the cashew to question 1's table: sell or spend at 87k, keep at 2.8M. State that question 2's purchases come first and that the cashew pause lasts until they are done.

## Notes (no deduction)

- **Whet stone and #1.** Question 1 says the daily rocks are sold on either answer "because #1 is thousands of gravel away". Whet stone's #1 is only 301 copies, about 2.1M beyond its top ten. The conclusion still holds at a 1.4M limit, but not if the price falls below about 5.9k. The shared test will handle that.
- **Hatchlings.** One of the 44 (Wullabye) already has a stored ranking. This changes nothing.

## What holds up

- **Round 7 dispositions.** All four Museum findings are done as claimed: no hatchling is deposited unpriced, the tall grass hatchlings are in section 7 and question 1, folded slabs stop counting after the claim, and very tall grass has a trigger.
- **Thresholds.** Today's pages match every count I checked: the six mushroom sizes at top ten and first place, house 4, slab 5, all nine rocks, the eight shop items, bomb 6, loam 4, cornucopia 797, the eleven rose products, the four Black Thorn pieces with their largest collections, and Stooper 15, Unspeakachu 30 and Mu 2.
- **Steady c\*.** I recomputed it from the logged purchases. The last seven buying days give a median of 87.4k, and two more dear days lift it to about 2.76M.
- **Question 1's other rows** are right at both levels, apart from the points above.
- **Mushroom rule.** 76 visits from zero for four places, fewest visits first, with no price test. Immense copies stay out of the case until question 3 is answered.
- **Counts.** 24 unlooked-up garden products, 14 waiting for the pause and seven rose products without one all agree with each other.
- **F9.** Stating the fix by its result covers both the split gap and the single stored copy. The code still counts stored copies as closing a gap that the deposit step cannot fill, so the fix is needed.
- **F7's purchase rule.** The portfolio stays outside the test, deposits what it buys, and never buys what it is selling.
- **Gravel's deadline.** About 90% of its 14-day sales fell on 12-20 and 12-21, so asking about it first is right.
