# Round 15: efficiency and valuation

**Score: 9.8 / 10.** The slot decision, daily values, horizon, schedule and Crimbo test hold. One step in the goods table gives up more than it gains.

## What I checked

I recomputed the figures, queried pricegun by item ID, read four public Museum pages, and read the spending step's purchases in the 12-20 to 12-23 session logs.

| Figure | Plan | Recomputed |
|---|---|---|
| Train cash a day | 174,000 | 245 × 710 = 173,950 |
| Asdon, rum as fuel | 54,000–66,000 a day | 54,000–66,000 |
| Asdon, bought fuel | 35,000–60,000 | 35,000–60,000 |
| 25,000 rum | more than a year | 490 days at a net 51 a day |
| Visits in ten days | three to four | 3.4, at 12 usable evenings in 23 |
| Crimbo gain | 100,000–155,000 | 101,000–155,000 |
| Crimbo break-even at worst | about 45% | 45% |
| Choir break-even table | 6.4 | matches |
| Gin and boxed wine, tenth place | 19,669 and 12,648 | same on the pages today |

Prices still support the sales. Breathitin averaged 47,900 and 49,400 on 12-23 and 12-24. Polka Pop sold 413 to 653 a day from 12-22 to 12-24, at about 1,770.

All eight rows of the round 14 dispositions are done in the plan, and I agree with them.

## Findings

1. **Minor: after two weeks the plan autosells whiskey that would buy a top-ten place for less than the scripts pay (6.2, base booze row).**

   - *Cost of the place:* tenth place on the whiskey page is 30,051 today (28,828 in the stored rank of 11-23). Placing 30,052 of the 36,117 held gives up 1.05 million at autosell.
   - *What the Meat buys instead:* the logs show the spending step paying 1.28, 1.43 and 1.79 million for single top-ten gaps from 12-20 to 12-23 (Bloodweiser, pulled blue taffy, triad summoning scroll). It buys cheaper gaps first, so 1.05 million of autosell Meat returns about 0.6 to 0.8 of a place.
   - *Why the rule misses it:* the fixed 700,000 line rejects the whiskey. The line is meant to keep verdicts stable, but here it triggers a sale that cannot be undone, at a price below what the same Meat costs to replace.
   - *What stays right:* listing all of it at 100 first. A bulk buyer would pay up to 3.6 million, which beats the place. Vodka and tequila do not change, since each still needs over 10,000 more bottles.

   *Fix:* in the base booze row, replace "After two weeks autosell what is left, except the vodka" with: "After two weeks autosell the tequila and spare gin that are left, and keep the vodka listed. For whiskey, read the Museum page again. If enough is left for tenth place (30,052 on 12-24, 1.05 million at autosell) and the spending step has recently paid more than that for a top-ten gap, place that number and autosell the rest. Otherwise autosell it all." Whiskey stays on the #579 list, so the step does not then buy toward first place.

   Add one sentence under the rule: "Before goods are autosold, which cannot be undone, compare the milestone with what the spending step recently paid for one, not only with the line." Correct the whiskey figure in `sources.md` and the snapshot (1.05 million, not 1.01).

## Not verified

- Wiki rules, taken from `sources.md`, and every mechanic labelled untested.
- Holdings after 12-05, except rum (about 72,800 on 12-22 in the logs, shop included). If less than 30,052 whiskey is left, finding 1 falls away.
- Whether the step will still pay over 1.05 million for a gap in two weeks. The fix checks this at the time.
- Train income on a full Barf day (none logged) and the 12 usable evenings in 23.

I read the round 14 efficiency paper and part of the round 14 Museum paper, and searched earlier rounds for whiskey and the 700,000 line, during the review rather than after it. I read no other round 15 paper.
