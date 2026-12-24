# Round 17: efficiency and valuation

**Score: 9.7 / 10.** The slot decision, daily values, horizon, thresholds and Crimbo test hold. All findings concern the do-not-buy list and the timing rules added in round 16.

## What I checked

I recomputed the figures from `sources.md`. I then priced both milestones of the tradeable slot products (not the Choir's) from the case file, the 12-05 stock, stored ranks, saved Museum pages and fresh pricegun averages, and read the purchase pass in `smmSpend.ash`.

| Figure | Plan | Recomputed |
|---|---|---|
| Asdon with rum | 54,000–66,000 a day | 54,400–65,800 |
| 25,000 rum, vodka not burned | about 315 Barf days | 315 |
| Crimbo gain | 100,000–155,000 | 101,000–155,000 |
| Choir break-even table | section 6.4 | all eight match |

The round 16 dispositions in my area are done. Train cash and the Polka Pop sum also agree.

## Findings

1. **Minor: the do-not-buy list omits six train candies that meet its own test (snapshot).** The test covers any slot product "whose next milestone fails the 700,000 rule but costs under about 5 million". The 18 candies with a stored rank are "left to the route and the spending step" and were never priced. The step only buys items with a stored rank, so these matter most.

   | Candy | Next milestone | Cost at the average |
   |---|---|---|
   | chocolate filthy lucre | #1 | 1.09 million |
   | candy cane | top ten | 1.49 million |
   | honey-dipped locust | #1 | 2.7 million |
   | Steal This Candy | #1 | 3.4 million |
   | pickle-flavored chewing gum | #1 | 3.78 million |
   | candied kobold | #1 | 3.79 million |

   The step has paid up to 4.88 million for one gap.

   *Fix:* add the six names and say that ranked candies take the same test. Or, if Sacha accepts these purchases, say that they are exempt and why.

2. **Nit: the "Place" row gives the wrong timing for eight items (6.2; section 1, step 2).** It marks only anti-freeze creams, velcro and cardboard ore as "after #579". Medical-Grade Wine and seven of the twelve free candies (Sugar Cog, smidgen, bale, pinch, pack of chewing gum, lime-and-chile gum, Elvish delight) are on the list too, so they also wait.

   *Fix:* split the row into "now" and "after #579".

3. **Nit: some goods to sell have no timing (6.2, snapshot).** The plan sells Yummy Tummy bean, Senior Mints, Cold Hots candy and Mr. Mediocrebar, so the test puts them on the list, but they are not there. Their top-ten gaps cost 5.3 to 13.6 million, beyond the step's reach. Groggles and Goldschlepper, past the #1 target, are in neither timing group.

   *Fix:* limit the test to products whose next milestone the step could buy, and add these six to "These do not wait".

4. **Nit: the accepted Polka Pop risk has no size (6.2).** With the 791 copies hidden or listed, the top-ten gap grows from 250 copies (0.47 million) to 1,041 (1.94 million). That is more than the sale brings, and the step can usually afford it. The chance is low: no rank is stored, and the daily Museum report looks up only items whose case count rose. Selling now is still right, since the price fell from 2,465 to 1,771 in two weeks.

   *Fix:* write "up to 1.9 million, only if its rank gets stored". Check for a stored rank (item 4342) during the sale. If one appears, set `smm.spend.rankPass` to `false` until the list works.

## Not verified

- Wiki rules and every mechanic labelled untested.
- Holdings after 12-05, and whether the mall lists enough of the six candies. The step skips a gap it cannot fill.
- Explosion-flavored chewing gum and Comet Pop: pricegun gave no price.
- Current Museum pages for the 18 ranked candies. I used stored ranks from 11-23 to 12-23.

I read several round 12, 15 and 16 papers during the review, not after it. A final search for overlap listed the names of two other round 17 papers; I did not open them.
