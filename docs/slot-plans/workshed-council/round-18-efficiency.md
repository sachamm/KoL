# Round 18: efficiency and valuation

**Score: 9.9 / 10.** I would approve the plan. The slot decision, daily values, horizon, thresholds, Crimbo test and sale verdicts all hold. The two nits change no decision about the slot.

## What I checked

I recomputed the headline figures from `sources.md` and fetched fresh public pricegun averages and daily volumes. I read the purchase pass in `smmSpend.ash` and `smmMuseumPolicy.ash`, the stored ranks of the ores, diner items and booze, and the December logs for Feel Envy.

| Figure | Plan | Recomputed |
|---|---|---|
| Train set, ordinary day | 174,000 cash, 14,000–63,000 items | 173,950; 14,200–63,190 |
| Asdon with rum, a day | 54,000–66,000 | 54,300–66,000 |
| Asdon with bought fuel, a day | 35,000–60,000 | 35,300–60,400 |
| 25,000 rum | about 315 Barf days | 315 |
| Visits in ten days | three to four | 3.4, at 12 usable evenings in 23 |
| Crimbo gain | 100,000–155,000 | 101,000–155,000 |
| Crimbo break-even at worst | about 45% | 41% alone; 48% with a displaced TakerSpace visit at 12,000 |
| Choir break-even table | section 6.4 | all eight match |
| Breathitin / Polka Pop, less 10% | 5.5M / 1.26M | 5.49M / 1.26M |

**Round 17 dispositions in my area: done and right.**

- *Polka Pop:* 1,041 copies at 1,868 is 1.94 million. With `smm.spend.rankPass` set to `false`, `smmSpendGapOffer` returns no whole-gap offer. Only copies at least 20% under the average can still be bought.
- *"Place now" and "after #579":* the split matches the do-not-buy list. The ores that stop at the top ten and are not on the list (linoleum, asbestos, chrome, bubblewrap) need over 5 million for first place, so leaving them off is right.
- *Feel Envy:* cast on 5 of the 23 days from 12-01 to 12-23, and only on 12-16 after 12-05.

Volumes support the sale times. Breathitin is back at 47,900 to 49,400.

## Findings

1. **Nit: the two drop wishes in 6.3 step 2 do not repay equally, and the later one has no price test.**
   - The plan says of the foods and drinks: "The six copies are then the main repayment."
   - At the latest sales the three foods are worth about 47,000 (17,966, 12,000 and 17,000). The three drinks are worth about 32,000 (5,000, 18,000 and 9,300).
   - Each wish costs about 50,000. Adding the locket phase's 10,000 for a monster, the food wish pays (57,000) and the drink wish does not quite (42,000), unless repeat fights sell.
   - Both wait for the #579 list, and the plan itself assumes that these prices halve about every three weeks. By then the copies may repay half as much.

   *Fix:* in step 2, replace the sentence with: "At the latest sales the foods repay about 47,000 of the first wish and the drinks about 32,000 of the second. Reprice before each. If the three copies would cost under about 40,000 to buy, the wish is mainly a locket purchase, so ask for it as one."

2. **Nit: the low end of the Artist quest is slightly low (6.1, section 1 step 5, follow-up question).** Seven turns at 4,592 are 32,100, not 31,000. With one garment the range starts at about 45,000, not 43,000. The high ends are right.

   *Fix:* write 32,000 and 45,000.

## Noted, no change needed

The Choir equipment income (45,000 a day at a 15% share) fits the sales of 12-19 to 12-22. On 12-23 each piece sold only 3 to 7 copies, which would give roughly half of that. The plan uses the figure as an upper limit, so the recommendation only gets stronger.

## Not verified

- Wiki rules, and every mechanic labelled untested.
- Holdings after 12-05.
- Today's Museum pages. I used stored ranks and the counts quoted in the source paper.
- The value of the locket fights that repeated demons would displace.

I searched the earlier papers while checking the hearts, Polka Pop and the locket income, before my view was final. I opened no other round 18 paper.
