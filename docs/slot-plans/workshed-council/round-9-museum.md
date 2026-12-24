# Round 9: Museum and Display Case

**Score: 9.3/10.** The rule in section 6.2 is sound and most verdicts follow from it. The remaining faults are in how the scripts would carry it out, and in some rows.

## What I checked

- I recomputed both milestones for the priced workshed products, from the 12-23 case file, stored ranks, saved public Museum pages, the 12-05 capture and pricegun. I re-queried pricegun for 19 item IDs.
- I read `smmSpend.ash`, `smmMuseumPolicy.ash` and the 12-21 to 12-23 session logs.

**Confirmed**

- Both "sell" rows and the free placements.
- The purchase total of about 6.4 million, as priced there, and the round 8 dispositions.

## Findings

1. **Minor, fix first: storing ranks starts purchases the rule rejects.** The spending step does not stop at the top ten. Once that is reached, its next candidate is first place plus 11 (`smmSpendPortfolio`, `candidate.toTen`).
   - *Velcro and cardboard ore* have a top-ten verdict only. After that, the step would seek about 15,200 velcro (2.3 million) and 9,500 cardboard (950,000).
   - *The ten Choir equipment pieces* cost 486,000 to sole #1, but about 929,000 with the margin of 11.
   - *Goods the plan sells* can also be bought. Anti-pain cream (1.75 million), Homebodyl (1.04 million) and Fleshazole (1.95 million) have stored ranks and quotes under their averages.
   - Size is no barrier: the step paid 1.79 million for one gap in December.

   *Fix:* put velcro and cardboard on the #579 list once they reach the top ten, and add the whole "sell all but the top-ten count" row to it. Buy the Choir equipment by hand to the count wanted, without storing its ranks. (Round 5 wanted a narrower list, but the plan now sells these.)

2. **Minor: four ore rows miss copies in Hagnk's.** The 12-05 capture has these there, and 12-23 log lines still count about as many outside the case (345, 314, 287 and 91):

   | Ore | In Hagnk's | Plan's cost | Cost after placing them |
   |---|---|---|---|
   | linoleum, top ten | 343 | 181,000 | 147,000 |
   | asbestos, top ten | 309 | 316,000 | 281,000 |
   | chrome, top ten | 285 | 86,000 | 57,000 |
   | teflon, sole #1 | 89 | 317,000 | 304,000 |

   The step counts stored copies as stock but deposits only from inventory. It would buy the smaller gap and still miss the place.
   *Fix:* correct the rows. In follow-up 1, pull and place all eight ores' stored copies before buying.

3. **Minor: two "buy to sole #1" rows cannot be bought under the price cap.**
   - *Profane parrot:* the cap is 4,721. Recent sales are at 9,499 and the quote is 30,035. By the rule's own "higher of average and quote", the cost is 511,000, not 161,000.
   - *Golden pet rock:* the cap is 21,345 and the quote 30,660. Section 6.1 says so; the 6.2 row does not.

   *Fix:* mark both "when the cap allows, or with Sacha's approval", and price the parrot by the rule.

4. **Nit: the Choir equipment is bought at once while the foods wait.** Food leaders went from 4 to 13 and 1 to 12 in about three weeks, so a one-copy lead may not last.
   *Fix:* place one of each now for the top ten, and buy sole #1 when the leaders' counts have settled.

5. **Nit: these verdicts can be settled.**
   - *Pile of candy:* its saved public page shows a tenth place of 1,337. The capture held 847, so 490 more reach it: 66,000 at the average, 220,000 at the 449 quote. It passes, once the quote falls under the cap (148).
   - *Mr. Mediocrebar, Senior Mints and Daffy Taffy* need 3 to 13 million for the top ten, so they fail.
   - *Styrofoam ore:* after its top-ten place, sole #1 costs 508,000 and passes the rule. Only two copies sold recently, so say it is left out for lack of supply.

I found no missed untradeable placement.

## Not verified

- Other holdings outside the case since 12-05, and rivals' counts since the lookups.
- Mall supply, whether a garment's piece is random, and the text of #579.
