# Round 7: Museum and collection review

Score: 9.2/10

Method: I read the plan, its evidence pages, the disposition tables of rounds 3 to 6 and my specialty's papers from rounds 4 to 6. I checked the Museum claims against the code (`smmMuseumPolicy.ash`, `smmIotmRoute.ash`, `smmSpend.ash`, `smmPortfolio.ash`, `smmDailyPolicy.ash`, `dc.ash`, KoLUtils `smmUtils.ash`), KoLmafia's `items.txt` and `foldgroups.txt`, the local ranking store, 50 public Museum pages and pricegun, all on 2026-12-24. I also used the 2026-12-05 state capture, the December logs and the archived logs. No game request was made. Our counts are left out.

Deductions: F1 0.3, F2 0.2, F3 0.2, F4 0.1 (total 0.8).

F8, F9, F1 and F2 of the plan can go ahead as written. F0 needs finding 1 fixed before step 4 is run. F7 needs findings 2 and 3 before it goes to Sacha.

## Findings

### 1. (P1, 0.3) F0 step 4 puts every owned hatchling in the case, whatever it is worth and whether or not it gains a place

**Sections:** 7 (Pokéfam hatchlings), 10 (F0 step 4).

**Evidence**

- Step 4 says `keepItem` 0 and `dc addall` for "any owned hatchlings". `dc addall` moves every loose copy, storage included, and does not look at thresholds.
- Hatchlings are tradeable and dear, unlike the mushrooms in the same step:

| Hatchling | Copies to beat tenth place | Recent sales |
|---|---|---|
| Straypler | 3 | 450k–500k each |
| Squib | 3 | 450k–500k each |
| Mu (tall grass) | 2 | 10M–47M each |
| Stooper (tall grass) | 15 | 490k–1.0M each |
| Cornbeefadon (tall grass) | held | 75k–88k each |

- Read literally, "any owned hatchlings" includes the tall grass ones, not only the 44. The 12-05 capture lists hatchlings of both kinds in storage.
- A deposit that stops short of the threshold gains no place. The route never takes copies back, so somebody would have to notice and remove them by hand.
- Step 5 already has the right rule for rocks: deposit only where the place is reached and the missing copies are worth less than about 44k. Nearly every hatchling place fails that test, so step 4 settles F7's question 1 before Sacha answers it.

**Fix**

1. Take hatchlings out of step 4. Look the 44 up in step 3 as planned. Their stored copies stay put, because the route deposits only from inventory.
2. Apply step 5's rule to all hatchlings, the tall grass ones included. Anything dearer waits for question 1.
3. In section 7, replace "deposit any owned copies" with the same rule.

### 2. (P2, 0.2) The tall grass garden's own hatchlings are missing from the Museum section and from F7

**Sections:** 1 (one-off gains), 7 (Goal 1), 10 (F7 question 1).

**Evidence**

- Very tall grass gives the Unspeakachu, Stooper, Disgeist, Bowlet and Cornbeefadon. All five have stored rankings. The plan names them only as a drop in R6. Section 7 covers the 44 others and says those do not come from the garden.
- Two of the five have an open top-ten place:

| Hatchling | Beats tenth place today | Cost from zero | At 87k | At 2.8M |
|---|---|---|---|---|
| Stooper | 15 (stored list: 21; its old leader is gone) | about 8M at the 539k average, 15M at the latest sales | sell | sell |
| Unspeakachu | 30 | about 230k | sell | keep |

- Stooper is the dearest top-ten row question 1 could have, and the only one that fails the test at both levels. If Sacha answers "top ten at any price", it is also by far the largest bill.
- Stored stock of these is worth much more than a day of rocks. Stoopers sell steadily: 14 sold on 12-11 to 12-17 at about 1.0M–1.1M. The 539k average is pulled down by a dump at 100 Meat on 12-18.
- F7 and F9 together would list stored surplus, so the code would end up right. But Sacha would answer question 1 without seeing its largest item.

**Fix:** add both rows to question 1's table. Name the five hatchlings in section 7, with the Disgeist, Bowlet and Cornbeefadon places held. Include their stored counts in the private note to Sacha. If he wants to sell before F7 is built, `smm.IR.museumSell.<id>=true` already allows it for one item.

### 3. (P2, 0.2) The slab target stops too early after the tattoo, and it ignores question 1

**Sections:** 5.2 (rule 3 and the definition of *covered*), 5.2.1 (slab order), 7 (pause table), 10 (F3, F7 question 1).

**Evidence**

- *Covered* counts "slabs held, displayed or folded". The number wanted is nine until Mushroom Masquerade is claimed, and five after that.
- The four folded pieces are still held after the claim, until an ascension. They cannot become slabs again: `foldgroups.txt` lists only the cap, shield, pants and badge. They are quest items, so they cannot go into the case.
- So right after the claim, four folded pieces plus **one** slab already count as five. Rule 3 switches off with one slab for the case, and the top-ten place (five copies) stays open.
- The drop from nine to five came from a round 6 note about ascension, when the folded pieces are gone. Without an ascension it double-counts.
- The slab's top ten also costs about 450k from zero at 90k each. That is close to the whet stone's 563k, which question 1 marks "sell" at 87k. Yet the slab is not in that table, and 5.2.1 and the pause table fill its place whatever Sacha answers.

**Fix**

1. After the claim, count only unfolded slabs (held, displayed, or inside held immense mushrooms) toward the five.
2. Add the slab to question 1's table: 450k, sell at 87k, keep at 2.8M. If the answer is "sell", the number wanted is four until the claim and zero after.
3. Add a test: tattoo claimed, four pieces folded, one loose slab. Rule 3 still applies.

### 4. (P3, 0.1) "Fertilizer is never used on the grass" compares it with the wrong product

**Sections:** 5.3, 6, 10 (F7).

**Evidence**

- 5.3 compares fertilizer with an ordinary patch. Its better use is growing very tall grass for a hatchling.
- The archived logs show this done several times in one day. In 33 cases one hatchling took 8 to 11 fertilizers, most often 8. At 14.85k each, 8 cost about 119k.
- The same logs have 81 of these hatchlings, 12 of them Stoopers. At today's averages the other four add about 33k to an average hatchling.

| Stooper price | Average hatchling | Against 119k of fertilizer |
|---|---|---|
| 539k (average) | about 113k | about even |
| 1.0M (latest sales) | about 181k | about 60k better |

- Break-even is a Stooper at about 580k. Twelve in 81 is a small sample, and Stoopers already held must sell first, so this is not a reason to change the schedule now.

**Fix:** reword 5.3 to "not now". Add a trigger to section 6: once held Stoopers are sold and new ones still sell above about 600k, use saved fertilizer on the grass instead of selling it.

## Notes (no deduction)

- **Piranha pollen.** Section 4 values the eleven digs at 4.5k a day. Only 79 pollen sold in 14 days, so our 15% share is less than one a day. The rest is Museum progress past a top ten we hold. No decision depends on it.
- **F9** moves stored copies only alongside a purchase. An item whose stored copies already reach top ten triggers no purchase, so its place stays open. F0 step 5 and F8 cover the garden's items. The F9 issue should say that other items need a separate look.

## What holds up

- **Round 6 dispositions.** All three Museum findings are done as claimed: F0 step 5 with exact counts, F9 for the buying fault, the cornucopia measured from our case, and both c\* levels with the three-day rule.
- **The storage fault is real.** `smmMuseumStock` counts closet and storage, while `smmMuseumDepositAmount` and `smmSpendSurplus` read only the inventory. F9's fix and its tests fit.
- **Steady c\*.** The logged values give a median of 87,420 over the last seven buying days. Two more dear days lift it to about 2.8M, as stated.
- **Question 1's existing rows.** Gravel 1.14M, whet stone 563k, lodestone 356k and the six other rocks under 50k are right at today's prices, and so are the answers at each level.
- **Thresholds.** Today's pages match every count I checked: six mushroom sizes at top ten and first place, all nine rocks, the eight shop items, slab 5, house 4, bomb 6 and cornucopia 797.
- **"Sold on either answer".** First place in gravel, fertilizer and colossals costs far more than 1.4M, so those claims hold at both levels.
- **First claim.** The untradeable sizes come first, fewest visits first, with no price test. Immense stays out of the case until question 3 is answered.
- **Pauses.** Each has an end, held copies still count as stock, and one setting with three levels also serves #579.
- **F7's purchase rule.** The portfolio does not use the test, deposits what it buys at once, and never buys an item it is selling. No reading of it lowers c\* any more.
