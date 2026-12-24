# Round 16: efficiency and valuation

**Score: 9.7 / 10.** The slot decision, daily values, horizon, thresholds and Crimbo test hold. The findings concern the candies added in round 15 and one duration.

## What I checked

I recomputed the figures from `sources.md`, recounted the train's booze in the 12-17 to 12-23 logs, queried pricegun by item ID, and reran the candy gaps from the Museum pages saved in round 15.

| Figure | Plan | Recomputed |
|---|---|---|
| Train cash a day | 174,000 | 245 × 710 = 173,950 |
| Asdon with rum | 54,000–66,000 a day | 54,300–65,900 |
| Train booze | 173 bottles a day, 88 rum in the week | 486 bottles / 1,994 steps × 710 = 173; 88 |
| 25,000 rum, rum alone | about 130 Barf days | 130 (the train's own rum included) |
| Crimbo gain | 100,000–155,000 | 101,000–155,000 |
| Crimbo break-even at worst | about 45% | 46–48%; no change needed |
| Choir break-even table | section 6.4 | all eight match |
| Pink and green hearts | about 670,000 | 671,000 (680 and 437 average, less 10%) |
| Twelve free candies | nothing to buy | all twelve hold; the four first places pass |

The five round 15 dispositions are in the plan. Finding 1 is a loose end of the first.

## Findings

1. **Minor: the plan does not say when to sell the pink and green candy hearts, and green ones can be bought back (6.2).**

   - *No timing.* They are worth about 670,000, the third-largest sale after Breathitin and Polka Pop, leaving out the booze. They are in neither "What waits for that list" nor "What does not wait". Under "Script settings", goods short of #1 other than Polka Pop wait "once the #579 list works", but the hearts are not among the names for that list.
   - *Buy-back.* The green heart's top ten needs 3,763 copies: 1.37 million counting the 619 held, 1.64 million after selling them, at the 437 average. Both lie inside the range the plan quotes for single top-ten gaps the step bought (1.28 to 1.79 million). Once a rank is stored, the step may buy this gap, which the plan's rule rejects. Pink costs 2.4 to 2.9 million, beyond that range.

   *Fix:* add green candy hearts to the #579 names. Under "What does not wait", add: "the pink and green candy hearts, with `smm.IR.keepItem.2305` and `.2309` set above the stock first, as for Polka Pop".

2. **Nit: three more candies have a rejected first place within the step's reach (6.2, snapshot).** The five candies already on the #579 list cost 716,000 to 1.7 million. After a top-ten place, candy brain costs about 640,000 at the average (701,000 at the ceiling), yellow gummi ingot 764,000 and green gummi ingot 783,000. The snapshot says that first place fails for all three, but nothing stops the step from continuing to it.

   *Fix:* add the three to the #579 names and mark their top-ten rows "by hand", as for velcro ore. Or say in the snapshot that these three purchases are accepted.

3. **Nit: "25,000 rum lasts for more than a year" counts vodka that follow-up 4 does not burn (3.1).** Of the 486 train bottles, 80 were vodka. Without them the train adds about 145 a Barf day, the rum loses about 79 a day, and 25,000 lasts about 315 Barf days.

   *Fix:* write "about 300 Barf days, leaving the vodka to be sold". The quantity to keep need not change.

## Not verified

- Wiki rules, taken from `sources.md`, and every mechanic labelled untested.
- Holdings after 12-05.
- How many days the hearts take to sell at a 15% share: pricegun returned only the latest sales.
- Whether the step would really choose the green heart gap. I read only its ordering and price limit in `smmSpend.ash`.

I read the round 15 efficiency and Museum papers during the review, not after it, and searched the efficiency papers of rounds 9 to 15 for the break-even figure. I read no other round 16 paper.
