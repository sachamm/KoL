# Amendment round 14: Museum and Display Case

**Score: 9.9 / 10.** I would approve with one nit. The round 13 Museum dispositions are applied and correct. Every collection figure I recomputed still holds. The only gap: two of the 16 products already have stored ranks, which the plan's wording does not allow for. This changes no step.

## What I checked

- Round 13 dispositions 11 and 12. Follow-up 1 now buys the second Cenobite copy. Follow-up 6 buys only pieces that neither the block nor the wish supplied. amendment-sources.md now lists the older box, voucher and precedent prices, with item numbers and dates. I also checked dispositions 1 to 10 in the text (3.4 fill times and the +70,000 case, 6.4 delay cost, 6.3 wish ceiling, `refresh status`, arming, the `finally` clearing). All are present.
- I fetched pricegun for 12396 to 12413 and 12453. The snapshot is still 12-24 23:56 UTC. I fetched museum.loathers.net for 12396 to 12414.
- Code: `smmMuseumKeep`, `smmMuseumStock`, `smmMuseumDepositAmount`, `smmMuseumRetainGains`, `smmMuseumSpareCopies`, `smmMuseumProgress`, `dcMuseumRotationItems`, `smmTGPackage`, `smmSpendLiquidMeat`. I also confirmed that no Choir item is in KoLmafia's `cup_of_13s.txt`, so the route's Cup of 13s step cannot take the box.
- Local files, read-only: preferences, the rank store and the session logs. `hellsBellChoirBells` is `0000000`. `smm.museum.placePrice` is 3,580,000. No pause and no Choir `keepItem` is set. No log uses, sells or places the box or any Choir good.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest / average | 111,000 / 170,000 | 110,895 / 168,079 |
| Two of each, latest / average | 222,000 / 340,000 | 221,790 / 336,158 |
| Leader + 11, all 16, average / latest | 3.8M / 2.5M | 3.80M / 2.50M |
| Dearest leader + 11; Manhabbadon over the line after | 620,000; four | 618,028; four (three gives 698,646) |
| Two copies reach | #2 to #7 | #2 to #7 |
| Equipment sales a day, 12-22 to 12-24 | 5 to 7 | 5.7 to 6.7 |
| Food and drink sales, 12-22 to 12-24 | 11 or 12 | 11 (12 with 12-25) |
| Box as milestones at 1.79M | 29 to 33 | 29.4 to 32.7 |
| Box tenth holder; Choir holders; sunglasses | 5; none; one with 1 | 5; none; one with 1 |
| Sunglasses case sales | 21, 14M to 85M | 21 (volume), 14M to 84.9M |

The box and the case are safe. Neither has a stored rank. The pause stops buying them. The default keep of one and `keepItem.12396` = 1 stop the box being placed, and `keepItem.12453` = 99 stops the case being placed. The spending step never lists either one.

## Findings

1. **Nit, 3.4 *Finish* and 6.2.** *Finish* says "Without a stored rank the route places none of them, and the daily close's ten lookups never reach these item numbers." That is not true for two of the 16. `data/smm-museum-ranks-2771003.txt` stores Manhabbadon (12402) and Sheolive bread (12399). The diet wrote them. On 12-06 and 12-10, during `diet.turngen`, the log shows `[12402]Manhabbadon @ 62000` and `[12399]Sheolive bread @ 20902`, each followed by `_smm.museumLookupsUsed` rising to 1. `smmDietLoadMuseumSpare` calls `smmMuseumSpareCopies`, which looks up any displayable food or drink that is held. Both ranks are stale. They show Manhabbadon's leader at 1 copy (today 12) and Sheolive bread's at 4 (today 13). Three effects follow:
   - Both items are in the `dc refresh` rotation, which covers every stored item.
   - If the block's copies are not placed by hand before the next run, the route places one of each. That matches the intended two, so no harm is done.
   - The stale Manhabbadon rank sets first place at 2 copies. Without the pause, the spending step would buy toward 13 today, not only "once a rank is stored". The plan's "set the pause now" already covers this.

   Later locket repeats will also get their food and drink ranks stored at the next diet run. *Fix:* in 6.2, change "the daily close, the route and `dc refresh` look ranks up by themselves" to "the daily close, the route, the diet (for any food or drink held) and `dc refresh` look ranks up by themselves; Manhabbadon and Sheolive bread already have stale ranks from the diet (12-06, 12-10)". In *Finish*, change "Without a stored rank the route places none of them" to "Without a stored rank the route places none of them (Manhabbadon and Sheolive bread already have stale ones)".

## Not verified

- How the wiki shows ties, and the one-copy holders below row 10. The wiki refuses automated fetches, and the API returns only ten holders.
- Holdings since 12-24. The logs show the 12-06 Manhabbadon and the 12-10 Sheolive bread were never eaten, sold or placed, but I have no live inventory.
- What else follows from the route's valuation after *Finish*'s `dc refresh`. `smmMuseumProgress` values each copy toward a milestone at half of `smm.museum.placePrice` (1.79 million), so the route will rate an overdressed locket repeat at millions until the gaps close. This matches the plan's intent (the route repeats that demon). I did not trace whether that rating also moves any other route spending.
- Whether garbo or KoLmafia itself ever sells a sunglasses case or Choir equipment. Nothing in this repository does.
