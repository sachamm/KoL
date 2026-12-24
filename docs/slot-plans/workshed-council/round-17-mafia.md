# Round 17: KoLmafia and ASH review

**Score: 9.7/10.** The slot plan still matches the code, and the round 16 booze fix is right. One gap remains: the do-not-buy list does not follow its own test for train candies that already have a stored rank.

## What I checked

- **Code:** `smmWorksheds.ash`, the run-start hook, preflight and `halt` handling, the stage 3 `workshed` task, the TakerSpace worker, `smmSpend.ash`, `smmMuseumPolicy.ash`, the route's deposits, KoLUtils' 10,000 limit, and KoLmafia's walk-away choices (1455, 1485, 1537 and 1643 are all included).
- **Live data (read only):** stored ranks, the case file of 12-23, the December purchase lines and train drops. Pricegun averages for the seven candies below were fetched again.
- **Round 16 dispositions in my area:**
  - *Row 1:* right. `keepItem` lowers the stock that the step counts. After the exact gin and wine are placed, the next gaps are 1.34 and 1.0 million bottles, out of reach.
  - *Row 2:* the test is stated, but the list does not fully meet it (finding 1).
  - *Rows 4 and 6:* done.

## Findings

1. **Minor: the do-not-buy list leaves out ranked train candies that meet its test (6.2 and snapshot).**

   The test covers "every" slot product whose next milestone fails the rule but costs under about 5 million. The snapshot also says that the 18 candies with a stored rank "are left to the route and the spending step". Seven of those 18 meet the test. They matter more than the unranked ones, because the step can buy them today.

   | Candy | Case | Next milestone | Cost at the average |
   |---|---|---|---|
   | rice candy | 5,735 | top ten, 14,379 | 0.93 million |
   | chocolate filthy lucre | 64,255 | first, 75,128 | 1.09 million |
   | candy cane | 2,432 | top ten, 14,519 | 1.49 million |
   | honey-dipped locust | 1,082 | first, 13,712 | 2.90 million |
   | Steal This Candy | 1,529 | first, 13,324 | 3.52 million |
   | pickle-flavored chewing gum | 25,514 | first, 63,351 | 3.78 million |
   | candied kobold | 4,216 | first, 42,124 | 3.79 million |

   First places include the step's margin of 11. Copies held outside the case would lower these costs a little.

   The 4.88 million gap that the plan quotes from 12-08 as the reason for the 5 million limit *was* chocolate filthy lucre: 48,799 copies at 100 Meat. By the stored rank it is still short of first place, and it is not on the list.

   *Fix, either of:*
   - add the seven to the list; or
   - limit the test in 6.2 to products *without* a rank stored before this plan, and say that purchases of the ranked candies are accepted.

   If filthy lucre should be finished, because most of it is already paid for, name it as an exception.

2. **Nit: "`keepItem` above what is left" needs headroom (6.2).** The setting is a fixed number, and the route deposits whatever exceeds it. The train adds about 35 boxed wines and 24 gins on a Barf day (98 and 66 in 1,994 steps). A value just above the 792 boxed wines left would be passed within days. The route would then place each day's bottles. The 10,000 limit does not help: it applies to the amount deposited, which would be small.

   *Fix:* "set `keepItem` far above the stock, for example 1,000,000, for all six boozes".

## Not verified

- Stock outside the case after 12-05, and whether the mall lists enough of each candy at the step's price limit.
- Current Museum leaders for the seven candies. Their stored ranks are from 11-23 to 12-23.
- The untested mechanics in section 2. The plan labels and gates them.

**Independence:** I read the round 16 KoLmafia, Museum and efficiency papers, and the round 15 Museum paper before finishing my own check. I opened no other round 17 paper. After writing the findings, a text search showed me one line of the round 17 Museum paper, that explosion-flavored gum has no pricegun price. My own query had also returned none, so I removed a remark about that gum.
