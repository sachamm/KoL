# Amendment round 4: Museum and Display Case

**Score: 9.8 / 10.** I would approve after minor fixes. Every Museum disposition from rounds 1 to 3 is applied, and the box, the case and the goods are safe from the scripts. One statement about how far the route places Choir goods is still wrong, and that changes when copies can be sold.

## What I checked

- I checked that round 3 dispositions 10 to 14 and the earlier Museum ones (round 1: 1, 3, 4, 5, 7; round 2: 10 to 13) appear in 3.4, 6.1, 6.2, 6.3 and follow-ups 1, 7 and 8. All are there.
- Item IDs 12396 to 12414 and 12453 in KoLmafia's `items.txt` on `main`. The 16 products are 12398 to 12413. The box and the case are tradeable. The opened Choir and the sunglasses are not.
- The museum.loathers.net pages for all 20 items, read today. Nobody displays an opened Choir. One player holds one pair of sunglasses and one case. With one copy of any product, a player is ranked 10th or better. The box has 124 holders, and the tenth has 5.
- Pricegun for the same IDs, and the code: `smmMuseumBounds`, `smmMuseumDepositAmount`, `smmMuseumMilestone`, `smmSpendSurplus`, `smmTGAcquire`/`smmTGKind`, `dc.ash` (`top10Item`, `listIotM`) and `smmEconMarketShare`. I also read the prefs and the rank store (read-only) and searched the session logs for Choir goods.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest / average | 111,000 / 170,000 | 110,900 / 168,199 |
| Leader + 11, average / latest | 3.8M / 2.5M | 3.80M / 2.50M |
| Dearest item at leader + 11 | about 620,000 | Manhabbadon 618,028 |
| Consumables sold 12-22 to 12-25 | 11 or 12 | 12 |
| Equipment sold a day | 5 to 7 | 17 to 20 in about 3 days |
| Box: milestones / on the day | 29 to 33 / about 15 | 29.4 to 32.7 / 14.7 |
| Sunglasses rate at 38.6M (keeper / visit) | 1 in 4,710–5,180 / 7,100–7,200 | same |

## Findings

1. **Minor, 3.4 *Markets* and 6.3 step 2.** "The route places every copy until first place is held, and only then does the spending step list the surplus." In the code, deposits run to `goal.first`, which `smmMuseumBounds` sets to the strongest other count plus `smm.IR.museumBuffer` (11). Surplus also starts there. So the route places about ten copies past first place: 23 or 24 of each food and drink, and up to 31 swizzle sticks. Round 2's disposition 12 fixed the order but not the count. As a result, 6.3 step 2's "After that the copies sell" does not happen by itself. The same holds for the overdressed repeat's sale value of about 23,000 a day. *Fix (3.4):* "...the route places every copy until first place plus the buffer of 11 (`smm.IR.museumBuffer`) is held, the same count the step buys to. Only then does the spending step list the surplus." *Fix (6.3 step 2):* "After that, set `smm.IR.keepItem.<id>` above the count held and list later copies by hand. Otherwise the route places about ten more of each, which rule 3 of 6.2 values at nothing."

2. **Nit, 6.2 "Place now".** Tquilla acquired one Manhabbadon on 12-06 and one Sheolive bread on 12-10. No later log line uses or sells them. One copy of either is a top-ten place today, but the route holds one copy back, so it will not place either. Their stored ranks are stale: the store shows leaders of 1 and 4, against 12 and 13 today. *Fix:* "After the Choir pause is set, confirm and place the Manhabbadon and Sheolive bread held since 12-06 and 12-10 (`display put 1`), and do not buy those two. Refresh the 16 products' ranks (`dc refresh <item>`) before any pause is lifted."

3. **Nit, 6.2 Choir pause.** "A leader who gains three copies pushes one over." With three, Manhabbadon needs 26 copies at 26,871 each, which is 698,646 and still under the line. With four it needs 27, which is 725,517. *Fix:* "four copies".

4. **Nit, 6.2 wording.** "Place after the block" and "after the block" in the "Sell all" row mean the purchase pause. But sections 1, 3.4, 6.1 and 6.4 use "block" for the locket morning, so a reader may hold the wines and creams until the Choir block. In 4.1 rule 2, "Value both" now covers three candidates. *Fix:* "Place after the pause" and "after the pause"; "Value each".

5. **Nit, 6.4.** The plan says opening loses no Display Case place. Selling loses none either: the tenth holder of the box has 5, so one box is outside the top ten. *Fix:* add "The one box holds no place either: the tenth holder has five."

## Not verified

- Whether mall proceeds from a box sale count in `smmSpendNet` that day, so whether about 15 milestones really come by themselves.
- Drop rates, whether locket repeats drop the conditional foods and drinks, and whether garbo or KoLmafia would ever use a black sunglasses case unasked. No repository script does.
- Holdings since 12-05. The latest state capture is from 12-05, so the two singles in finding 2 are inferred from the logs.
