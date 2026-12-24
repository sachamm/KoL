# Round 5: Museum and collection review

Score: 9.6/10

Method: I read the plan, its evidence pages, all four disposition tables and my specialty's papers from rounds 3 and 4. I checked the Museum claims against the code (`smmMuseumPolicy.ash`, `smmIotmRoute.ash`, `smmIotmRouteCore.ash`, `smmSpend.ash`, `smmPortfolio.ash`, KoLUtils `smmUtils.ash`), KoLmafia's `items.txt`, `concoctions.txt` and `shoprows.txt`, the local ranking store, 46 public Museum pages and pricegun, all read on 2026-12-24. The findings come from reading code and one small simulation; none has been seen live. No game request was made. Holdings are left out.

Deductions: F1 0.2, F2 0.1, F3 0.1 (total 0.4).

None of these blocks F0, F8, F1 or F2. F1 below must be settled before F7 is built.

## Findings

### F1 (P2, 0.2). F7's sentence about the portfolio still breaks its purchases, whichever way it is read

**Sections:** 10 (F7), 5.2.1 (steady c\*).

**Evidence**

- F7 says the test fails when a gap costs more than half the steady c\*. It then says the portfolio "does not buy an item the test says to sell".
- The test is defined per item, by the cost of its gap. It gives an answer whether or not we hold a copy.
- **Read literally,** the portfolio skips every gap above half the steady c\*. That is round 4's problem again: no purchase can record more than the current c\*, so it can only fall. Section 5.2.1 says nothing may limit purchases this way, so the two sections disagree.
- **Read as the round 4 disposition puts it** ("skips items being sold"), the portfolio may buy a dear gap. But the deposit step uses the same test, and the cost counts copies we already hold. So `smmSpendDeposit` would refuse the copies just bought, and the surplus listing would offer them for sale. The Meat is spent and no place is gained. c\* would still rise, because `smmSpendTenGap` counts held stock as closing the gap.
- This would be common. The steady c\* is the median of twice each day's dearest gap, so about half of all buying days have a dearest gap above half of it.
- I simulated 120 days of made-up gaps from 20k to 2M with a 2.5M budget:

| Reading | Steady c\* from day 7 to the end | Days that buy a gap the deposit step refuses |
|---|---|---|
| Literal | 953k to 40k | 0 of 113 |
| Disposition | 1.04M to 1.39M | 59 of 113 |
| Fix below | 1.04M to 1.39M | 0 of 113 |

- F7's listed tests do not catch the second reading. c\* can rise, and the sale may come a day after the purchase.

**Fix**

1. Replace the sentence with: "The portfolio skips an item only while we are selling copies of it (listed, or held above the keep and due to be listed). It never skips a gap because of its cost."
2. Add: "Copies the portfolio buys for a gap go into the case at once, whatever the test says."
3. Add two tests: a gap dearer than half the steady c\*, with no copies held, is bought and deposited in the same pass; those copies are never listed on a later day.

### F2 (P3, 0.1). The cornucopia's own top-ten place is missing, and so are two pauses

**Sections:** 4 (Thanksgarden rows), 6 (absence rows), 7 (pause table, "Thanksgiving shop"), 10 (F0 step 6, F7 question 2).

**Evidence**

- The cornucopia is the Thanksgarden's main product. It is tradeable, displayable and already ranked. It takes 797 copies to beat tenth place, and our case is below it. The plan never mentions this place.
- Because the item is ranked and the place is open, the route deposits every cornucopia in inventory above the default keep of one. So the 8 to 15 from an absence (section 6 values them at 60k–150k) go into the case, not to a sale or to cashews.
- The same would happen to cornucopias bought for the shop places under F7's question 2, if a route pass runs before they are opened. F0's five are safe only if they are bought and opened in one sitting.
- The pristine piranha seed is a similar case. Its top ten is held, first place takes 188 copies, and each one sells for about 31k, more than a gravel. The route deposits it, and it is not in the pause table.

**Fix**

- Name the cornucopia place in section 7 as a buyable gap, with its cost from a fresh ranking beside bulky's 0.6M. An absence harvest fills it first.
- Add both items to the pause table: "after top ten", ending with F7's answer.
- In F0 step 6 and F7 question 2, say that cornucopias meant for opening are bought and opened in the same sitting.

### F3 (P3, 0.1). The trial's day passes can be deposited before they are used

**Sections:** 5.4 (step 2), 7 (pause table), 10 (F5).

**Evidence**

- The pause for the pressed black garden rose starts only after its top ten. Two copies beat tenth place.
- F0 waits for F8 before looking it up. From then on, the route deposits passes until the case holds that place.
- The trial buys two passes and uses one a day. If the place is still open, the second pass can go into the case overnight, and a missed day restarts the growth.
- F5's check covers keys and passes "bought for the campaign" when a chest opens. The trial comes before the campaign and opens no chest.

**Fix:** in 5.4 step 2, fill the top ten for the pass and the key first (about 54k and 160k), then buy the trial's passes. Or buy each pass on the day it is used. Extend F5's check to the trial.

## What holds up

- **Thresholds.** Today's Museum pages match every count in the plan that I checked: the six mushroom sizes at top ten and first place, the house (4), the slab (5), the three small rocks (66 / 78 / 63), the four Black Thorn pieces with their largest collections, the eight shop items, the bomb (6), loam (4) and the rose products.
- **Costs.** The eleven rose places add up to about 472k, under 0.1M a point as stated. The gravel, whet stone and milestone figures are right. So are the per-item cashew prices: 15k–20k for the can opener, 26k–35k for the bomb, 71k–96k for the turkey blaster.
- **First claim and pick order.** Fewest visits first, with no price test for the sizes that cannot be bought, follows the target register. The level rule never throws growth away. Bulky's 12 extra copies, 36 visits and 0.6M are correct.
- **F8.** Held copies still count as stock, so the portfolio cannot buy the same gap again. The two levels answer round 4's F3: cheap places still get filled, and every pause has an end.
- **Counts.** 24 unlooked-up items, 14 of them waiting for the pause, agrees with the table and with F0 step 3.
- **Shop items.** Pausing them before their lookup, and `keepItem` 0 on approval, answers round 4's F2. Bread mold is already ranked and its top ten is held, so leaving it out as a place is right.
- **Gap cost.** Counting every copy missing from the case, held or not, is the right measure for keep-or-sell. F1 above is only about applying it to fresh purchases.
- **Seeds.** Excluding every packet from route deposits, with rock as the fallback, answers round 4's F4. One Thanksgarden packet still ties for first.
- **F0's order.** The statue is hatched before its lookup, the untradeable sizes are refreshed before they are deposited, and the 9999 hold covers only the colossal, whose two sales in 14 days are below the portfolio's minimum of five.
- **Coverage.** Apart from the cornucopia's place, I found no untracked item from the owned gardens. Mushroom tea and whiskey, the piranha pot, the raw and cooked Thanksgiving foods, the berries and the medium and large rocks all have stored rankings.
- **Round 4 dispositions.** Museum findings 2, 3 and 4 are done as claimed. Finding 1 is done for the cost definition, but the wording for purchases does not say what the disposition says (F1 above).
