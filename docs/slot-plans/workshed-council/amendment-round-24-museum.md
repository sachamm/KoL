# Amendment round 24: Museum and Display Case

**Score: 9.9 / 10.** I approve, with one nit. Round 23's Display Case fix is in place, and every Choir figure I recomputed matches the plan. No step would make the scripts buy, place, list or look up the box, the case or the products wrongly.

## What I checked

- **Round 23's dispositions.** 3.4 *Where* now checks the buy pauses for 12396 to 12413 and 12453, `keepItem.12453` at 99 and `keepItem` 0 for 12408 to 12413. Follow-up 7's answer (a) confirms them first. The case price (36.9 million average, 33 million latest) is now in 3.4, 6.1, the rate table, follow-up 8 and amendment-sources.md.
- **Item numbers.** I checked KoLmafia `items.txt`. 12398 to 12403 are the six foods and drinks, 12404 to 12407 the Cenobite set, and 12408 to 12413 the six avatar accessories. The sunglasses (12414) are untradeable, and the case (12453) is tradeable and usable. The foods and drinks are "Unspaded" with 0 adventures, so the diet has no reason to eat them.
- **Prices and Museum data.** I used pricegun (still the 12-25 snapshot) and the museum.loathers.net item API (top ten only) for all 20 items.
- **Code.** A bare `dc refresh` renews only cased and stored items, so it never reaches the box. `dc refresh <name>` only looks the item up. `top10Item` moves only owned stock and never buys. `smmMuseumStock` takes off `keepItem`, so 99 leaves the case with no stock and no surplus to list. `smmTGKind` reads a seed line before buyability, so follow-up 8's `repeatable` line works as intended.
- **Local files (read only).** No Choir pause or `keepItem` is set yet. The bells read `0000000`. Only Manhabbadon and Sheolive bread have stored ranks, and the box has none. The 12-25 session log so far mentions nothing about the Choir. No log shows a Choir product bought.

| Figure | Plan | Mine |
|---|---|---|
| One of each product, latest sales | about 111,000 | 110,890 |
| Two of each, latest / average | 222,000 / 340,000 | 221,780 / 335,909 |
| Foods / drinks, latest | 47,000 / 33,000 | 46,966 / 33,000 |
| Equipment gaps, sole first / with buffer | 5 to 21 / 15 to 31 | 5 to 21 / 15 to 31 |
| Food and drink sole first place | 13 or 14 | 13 or 14 |
| All 16 to leader plus 11, average / latest | 3.8M / 2.5M | 3.80M / 2.50M |
| Dearest item to leader plus 11 | about 620,000 | 618,028 (Manhabbadon) |
| Rate needed at 36.9M, keeper / visit | 1 in 4,500 to 4,950 / 6,800 to 6,890 | 4,502 to 4,950 / 6,803 to 6,899 |
| Rate needed at 15M, keeper / visit | 1,830 to 2,010 / 2,770 to 2,800 | 1,830 to 2,012 / 2,765 to 2,805 |
| Equipment sales a day, 12-22 to 12-24 | 5 to 7 | 5.7 to 7.3 an item |
| Food and drink sales, 12-22 to 12-24 | 11 or 12 | 11 |
| Box: tenth holder; opened Choir holders | 5; none | 5; none |
| Sunglasses holders | 1 with 1 | 1 with 1 |
| Rank with two copies | #2 to #8 | #2 to #7 |

## Findings

1. **Nit, 6.2 (two-copy bullet).** "Two copies reach #2 to #8" is slightly out of date. On today's top tens, two copies rank #2 (pocketwatch) to #7 (Sheolive bread, Discuit, Vesperebus). Nothing depends on the figure, and the leaders are still moving.
   *Fix:* "two copies reach #2 to #7 (12-25)".

## Not verified

- The 15 to 20 one-copy holders, and so row 18 to 23 with one copy. The API returns only the top ten, and the plan's browser check of the wiki still stands.
- Whether the Manhabbadon from 12-06 and the Sheolive bread from 12-10 are still held. There is no state capture after 12-05.
- How many whole gaps are for sale at the price ceiling. That number decides how many milestones the box's sale could actually buy.
- Whether garbo's own end-of-run selling could ever touch a dropped case. Nothing in this repository would. I could not find `smmMuseumFetch`'s source here, so I did not check whether it has a daily lookup cap.
