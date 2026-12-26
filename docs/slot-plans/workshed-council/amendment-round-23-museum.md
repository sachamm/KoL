# Amendment round 23: Museum and Display Case

**Score: 9.8 / 10.** I would approve after one minor fix. The collection logic, the figures and round 22's fixes all hold. The block does not yet check that the Display Case settings it depends on are in place, and none of them is set today.

## What I checked

- Round 22's three Museum dispositions are in the plan. 3.4 says about 20 fights to sole first place (about 40 with the buffer). 3.4 and 6.1 give the case at 36.9 million average and 33 million latest, so 30 to 35 million after the discount. 6.2 sets `keepItem` 0 for 12404 to 12407 once the tattoo is claimed.
- museum.loathers.net (top ten only) and pricegun for 12396 to 12414 and 12453. Pricegun still serves the 12-25 04:45 UTC snapshot. KoLmafia `items.txt` for the same IDs: 12398 to 12413 are the 16 products, the sunglasses are untradeable, and the case is tradeable and usable.
- Code: `dc iotm`, `dc iotmtop10` and `listIotM` act only on a package's products, never on the box, and `top10Item` respects `keepItem` through `calcHighestGoalAmount`. `smmTGAcquire` and `smmTGKind` work as follow-up 8 assumes: leaving the sunglasses out of the package map, with a `repeatable` seed line, keeps them a register target, and collection farming considers only monster drops, so nothing farms them. `smmMuseumPause` blocks buying only. No script auto-uses usable items, so nothing would open a dropped case.
- Local preferences, read only: no `smm.IR.museumPause` or `smm.IR.keepItem` is set for any Choir item, the box or the case. The bells read `0000000`.

| Figure | Plan | Mine |
|---|---|---|
| Equipment gaps, sole first / with buffer | 5 to 21 / 15 to 31 | 5 to 21 / 15 to 31 |
| Food and drink sole first place | 13 or 14 | 13 or 14 |
| Rank with two copies | #2 to #8 | #2 to #7 |
| Box tenth holder; opened Choir holders | 5; none | 5; none |
| Sunglasses / case holders | 1 with 1 | 1 with 1 / 1 with 1 |
| Rate table, 38.6M, keeper / visit | 1 in 4,710 to 5,180 / 7,100 to 7,200 | 4,709 to 5,178 / 7,116 to 7,217 |
| Box as milestones at 52.6M | about 29 / about 140 | 29.4 / 138 |
| Manhabbadon to the leader plus 11 | about 620,000 | 618,033; four more leader copies cross 700,000 |

## Findings

1. **Minor, 3.4 *Where* (and follow-up 7's answer (a)).** The block's checklist covers the workshed, the counters, banishes and combat settings. It does not check the Display Case settings that the rest of the plan assumes are already set. These are the buy pauses for 12396 to 12413 and 12453, `keepItem.12453` at 99, and `keepItem` 0 for the six accessories ("before the block", 6.2). *Finish* calls `dc refresh` for all 16 products, "which is safe while they are paused". The diet looks up the rank of any food or drink held, so the block's six consumables get ranks stored the same day. Today none of those settings exists. If (a) is answered before #609 has run, the spending step may buy all 16 toward the leader's count plus 11. That is about 2.5 to 3.8 million at falling prices, mostly buffer copies that rule 3 values at nothing. Those are exactly the purchases the pause exists to stop. Follow-up 8's worker reuses the 3.4 preconditions, so it has the same gap.
   *Fix:* in 3.4 *Where*, add to the checks before the first fight: "that `smm.IR.museumPause.<id>` reads `buy` for 12396 to 12413 and 12453, `smm.IR.keepItem.12453` is 99 and `smm.IR.keepItem.<id>` is 0 for 12408 to 12413 (section 6.2), on this machine; otherwise set them first". In follow-up 7, after "If the answer is (a):", add "first confirm the pauses and `keepItem` settings of follow-up 1 (6.2),".

## Not verified

- The 15 to 20 one-copy holders, so row 18 to 23 with one copy. The API returns only the top ten, and the wiki browser check in 6.2 still stands.
- Whether the 12-06 Manhabbadon and the 12-10 Sheolive bread are still held. There is no state capture after 12-05.
- How many whole gaps are for sale at the price ceiling, so how many milestones the box's sale could really buy.
- Whether garbo's own end-of-run selling could ever touch a dropped case. Nothing in this repository would.
