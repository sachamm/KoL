# Amendment round 31: Museum and Display Case

**Score: 9.8 / 10.** I approve after one small fix. Round 30's Museum fixes are in the plan, and every Choir figure I recomputed still matches it. But the move to `all` for the box and the case left 6.2 explaining its guards as if they were still `buy`. The text now gives the wrong reason why the `keepItem` settings matter.

## What I checked

- **Round 30's dispositions.** All nine are applied. `all` for 12396 and 12453 is in sections 1, 3.4 *Where*, 6.2 and follow-up 1. The box is 52.6 million at 90% of the average. Two of each product cost about 228,000 or 350,000. The counts read 36 goods and the 16 products. The `repeatable` line now carries its warning, and the daily-average wish basis is about 230,000.
- **Prices.** Pricegun (item IDs only), 12-25 snapshot, for 12396, 12398 to 12413, 12453 and 9537.
- **Museum.** museum.loathers.net item API for 12396 to 12414 and 12453.
- **Code.** `smmMuseumPolicy.ash` (pause levels, `smmMuseumPauseBlocksBuy`, `smmMuseumHeldFrom`), `smmSpend.ash` (`smmSpendBuyBlockFrom`, the portfolio's listing pace) and `dc.ash` (`top10Item`, `calcHighestGoalAmount`, `iotmtop10`).
- **Local files (read only).** The bells read `0000000`, and no demon has been fought. No Choir pause or `keepItem` is set on this machine. No log of 12-24 or 12-25 mentions the box or the case.

| Figure | Plan | Mine |
|---|---|---|
| One of each product, latest | about 111,000 | 110,890 |
| Two of each plus third Cenobite set, latest / average | 228,000 / 350,000 | 227,700 / 346,900 |
| Gaps to sole first place, equipment / food | 5 to 21 / 13 or 14 | 5 to 21 / 13 or 14 |
| Two copies reach | #2 to #8 | #2 to #7 or lower (ties) |
| Sword gaps with the buffer, ×0.675 / ×0.9 | 420,000 / 560,000 | 424,000 / 565,000 |
| Box: latest; 90% of average; tenth holder | 59.0M; 52.6M; 5 | 59.0M; 52.65M; 5 |
| Box as milestones at 1.79M / 0.38M | about 29 / 140 | 29.4 / 139.5 |
| Sunglasses / case / opened Choir holders | 1 / 1 / none | 1 / 1 / none |

The listing step paces surplus to our market share (`smmListingQuantity` with the daily rate), so the Sword's surplus will not flood a market of 5 to 7 sales a day.

## Findings

1. **Minor, section 6.2 (*Set the pause now* and *Before an item on the list is blocked*): the guards are described as if the box and case were still at `buy`.** Three problems:
   - *Set the pause now* says "Also set `smm.IR.keepItem.12453` to 99 … the pause alone stops buying, not deposits." That is false at `all`. `smmMuseumPauseStopsDeposits("all")` is true. The sentence also repeats the keep it gave in the sentence before.
   - *Before an item* says "the pause stops buying, and the route's default keep of one stops it placing the single box". At `all` the pause stops deposits. It stops only the portfolio's buying.
   - The real reason the keeps matter is never stated. `dc` ignores the pause. `top10Item` and `calcHighestGoalAmount` use only `dcSaveAmount`, which is `smmMuseumKeep`. Follow-up 8 adds the box, the Choir and the case to the package map that `dc iotmtop10` walks. The case's page has one holder, so a hand `dc iotmtop10` would place a held case unless its keep is 99.

   *Fix:* In *Set the pause now*, replace "`keepItem.12453` 99 … not deposits." with: "Also set `smm.IR.keepItem.12453` to 99 and `smm.IR.keepItem.12396` to 1. The pause does not bind the `dc` commands, which honour only the keep. Once follow-up 8 adds the box and the case to the package map, `dc iotmtop10` reaches both." In *Before an item*, write "the pause stops the portfolio's buying and every automatic deposit, and the keep stops `dc`". In 6.2's first bullet, write "this plan keeps `buy` for the products".

2. **Nit, section 6.2: `all` does not block every purchase.** The policy comment and `smmSpendBuyBlockFrom` say `all` stops only the portfolio. The buy map, `smmSpendGuardedBuy` and the KoLUtils acquisition adapter still go through. `buy` blocked those paths. No row or call names either item today, so nothing changes in practice.
   *Fix:* After "(no buying through the portfolio, no deposits, no listing)", add "(the buy map and guarded buys are not stopped by `all`; neither names these items, and neither should)".

3. **Nit, section 6.1, black sunglasses row: "a tie for #1".** The one current holder's name sorts before Tquilla's, and the site orders ties by name, as 6.2 notes. A pair would show second, which is still in the top ten. The same goes for a case placed unopened on 12453.
   *Fix:* "(a tie for #1, shown second because ties are ordered by name)".

4. **Nit, follow-up 8, target-sources line:** the parenthesis states twice that a case costs about 33 to 36.9 million and fails the 700,000 rule.
   *Fix:* Drop the second statement and keep "source: the black sunglasses case from the attentive demon".

## Not verified

- The one-copy tie of 15 to 20 holders, so rows 18 to 23. The API returns only the top ten.
- How the wiki shows ties.
- Whether the 12-06 Manhabbadon and the 12-10 Sheolive bread are still held. There is no state capture after 12-05.
- KoLUtils' `saveAmount` and `smmMuseumReservedCopies`, which are outside this repository. So I could not check whether a `keepItem` of 99 makes the diet treat a held Choir food as spare.
- How many whole gaps are for sale at the ceiling. That limits the box's 29 to 140 milestones.
