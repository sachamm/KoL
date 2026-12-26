# Amendment round 32: Museum and Display Case

**Score: 9.9 / 10.** I approve, with nits only. Round 31's Museum fixes are in the plan, and every Choir figure I recomputed matches it. The scripts cannot buy, place, list or wrongly look up the box, the case or the products once 6.2's settings are made.

## What I checked

- **Round 31's dispositions.** All ten are in the text. 6.2 now says `all` stops only the portfolio's buying, and that the keeps guard against the `dc` commands. The sunglasses row has "shown second". The 700,000 note appears once. Section 1 item 5 reads 48,000.
- **Prices.** Pricegun (item IDs only) for 12396, 12398 to 12413, 12453 and 9537. This is the same snapshot as amendment-sources.md.
- **Museum.** museum.loathers.net item API for 12396 to 12414 and 12453.
- **Code.** `smmMuseumPolicy.ash`: the pause levels, `smmMuseumGoal` (a lookup when nothing is stored; `first` 11 when nobody holds an item), `smmMuseumHeld` and `smmMuseumDepositAmount`. `dc.ash`: `iotmtop10`, `calcHighestGoalAmount` and `top10Item`. `smmTargets.ash`: the package map. I also read KoLUtils' `saveAmount` and `smmMuseumReservedCopies` in the local scripts folder, read only.
- **Local files (read only).** The bells read `0000000`, and no demon has been fought. No Choir pause or `keepItem` is set on this machine. The 12-06 Manhabbadon and the 12-10 Sheolive bread were acquired, and no later log eats, sells or cases them.

| Figure | Plan | Mine |
|---|---|---|
| One of each product, latest | about 111,000 | 110,890 |
| Gaps to sole first place, equipment / food | 5 to 21 / 13 or 14 | 5 to 21 / 13 or 14 |
| Two copies reach | #2 to #8 | #2 to #8 (by name order) |
| Sword gaps less the block's copy, ×0.675 / ×0.9 | 420,000 / 560,000 | 420,000 / 560,000 |
| Food and drink sales, 12-22 to 12-24 | 11 or 12 | 11 |
| Equipment sales a piece a day | 5 to 7 | 5.7 to 6.7 |
| Case rate, keeper / visit, at 36.9M | 1 in 4,050–4,450 / 6,120–6,200 | the same |
| Box: 90% of average; tenth holder; Choir holders | 52.6M; 5; none | 52.65M; 5; none |
| Sunglasses / case holders | 1 / 1, name before Tquilla's | 1 / 1 |

This settles one point that round 31 could not check. `smmMuseumReservedCopies` reserves owned copies up to the #1 target and never reads `keepItem`. So a `keepItem` of 99 does not make the diet treat a held Choir food as spare. If the item is unranked, every copy is reserved.

## Findings

1. **Nit, 6.2, first bullet ("this plan keeps `buy`").** This was the third part of round 31's fix, and it was not applied. The next bullet pauses the box and the case at `all`, so the sentence now contradicts it. A reader setting the pauses could take `buy` as the rule for all 18 items.
   *Fix:* "this plan keeps `buy` for the 16 products, because it places their first copies by hand and lets the route fill the rest once ranks are stored; the box and the case are paused at `all` (next bullet)."

2. **Nit, section 1, item 2: the two keeps are missing.** Item 2 sets only the `all` pauses. 6.2 says that `keepItem.12453` 99 and `keepItem.12396` 1 are the only guard against the `dc` commands, which ignore the pause. Someone working from the section 1 checklist would skip them.
   *Fix:* After "(`smm.IR.museumPause.<id>=all`)", add "and set `smm.IR.keepItem.12453` to 99 and `smm.IR.keepItem.12396` to 1 (6.2)".

3. **Nit, 3.4, introduction: "five of the six foods and drinks last sold on 12-22 or 12-23".** This is not true for the snapshot cited. Steak Tartarus last sold on 12-24 and Vesperebus on 12-25 (UTC). That leaves four, or three in Arizona time, where Sheolive bread and Hades Bee's Knees last sold on 12-21. The point that the market is thin still stands.
   *Fix:* "four of the six foods and drinks last sold on 12-22 or 12-23, and the other two once each on 12-24 and 12-25 (UTC), which shows how thin their market is".

## Not verified

- How the wiki shows ties, and the 15 to 20 one-copy holders behind rows 18 to 23. The API returns only the top ten.
- Whether some KoLUtils code outside this repository reprices every store listing. If it did, it could touch a case or products listed by hand. No repository script does.
- Whether the two older Choir goods are still held. There has been no state capture since 12-05.
- How many whole gaps are for sale at the ceiling. That limits the box's 29 to 140 milestones.
- The first-day Sword surplus: I get about 810,000 against the plan's 765,000. It is not counted, so nothing depends on it.
