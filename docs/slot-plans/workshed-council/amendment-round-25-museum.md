# Amendment round 25: Museum and Display Case

**Score: 9.9 / 10.** I approve, with one nit. Round 24's Museum fixes are in place. Every Choir figure I recomputed matches the plan. I found no step that would make the scripts buy, place, list or look up the box, the case or the products wrongly.

## What I checked

- **Round 24's dispositions.** 6.2 now reads "about #2 to #8, depending on the day's leaders (#2 to #7 on 12-25)". The sunglasses table uses the price after the 10% discount. The pause check in 3.4 *Where* names 12396, 12398 to 12413 and 12453, and leaves out the Choir itself (12397).
- **Prices.** Pricegun still serves the 12-25 snapshot. I sent only item IDs.
- **Museum data.** I used the museum.loathers.net item API, which returns the top ten only, for 12396 to 12414, 12453 and the five appliances.
- **KoLmafia `items.txt`.** The box and the case are tradeable. The Choir and the sunglasses are not. Autosell is 66 for the three base pieces and 6 for each accessory and each food or drink.
- **Code.** In `smmMuseumPolicy.ash`, `smmMuseumKeep` honours `keepItem`, and `smmMuseumDepositAmount` subtracts it. So `keepItem.12397`=1 and `keepItem.12453`=99 stop deposits even though the opened Choir has no holders, which would make its "first place" 11. `smmMuseumStock` leaves out shop copies, which is why 6.2 takes listed copies out of the store before a pause is lifted. In `smmSpend.ash`, only items with a stored rank are quoted, surplus is listed at a paced quantity, and no ask is more than 10% under the market. So with `keepItem` at 99 the case never counts as surplus. The `dc top10` calls in the unrestricted and realm scripts are named store and reward calls only.
- **Local files (read only).** No Choir pause or `keepItem` is set yet. The bells read `0000000`. Only Sheolive bread and Manhabbadon have stored ranks. The 12-24 and 12-25 logs show no Choir product bought or used.

| Figure | Plan | Mine |
|---|---|---|
| One of each product, latest sales | about 111,000 | 110,890 |
| Two of each, latest / average | 222,000 / 340,000 | 221,780 / 335,909 |
| Equipment gaps, sole first / with buffer | 5 to 21 / 15 to 31 | 5 to 21 / 15 to 31 |
| Food and drink sole first place | 13 or 14 | 13 or 14 |
| Foods and drinks to sole first, averages (snapshot) | 200,000 to 350,000 | 198,000 to 349,000 |
| Manhabbadon / Discuit to the leader plus 11 | up to about 620,000 | 618,033 / 606,556 |
| Rate needed at 36.9M, keeper / visit | 1 in 4,050 to 4,450 / 6,120 to 6,200 | 4,052 to 4,455 / 6,123 to 6,209 |
| Rate needed at 15M, keeper / visit | 1,650 to 1,810 / 2,490 to 2,520 | 1,647 to 1,811 / 2,489 to 2,524 |
| Box sales, 12-22 to 12-24 | 13, at 56M to 59M | 13, at 56.0M to 59.0M |
| Box as milestones at 52.6M | about 29 / about 140 | 29.4 / 138 |
| Box tenth holder; opened Choir holders | 5; none | 5; none |
| Sunglasses holders | 1 with 1 | 1 with 1 |
| Rank with two copies | #2 to #7 on 12-25 | #2 (pocketwatch) to #7 |
| TakerSpace row if placed | 9 | 9 |

## Findings

1. **Nit, 6.2 (*Set the pause now* bullet).** Before a pause is lifted, the plan says to clear any `keepItem` raised for hand listing "back to unset, or 0 for the six accessories". The "two of each" bullet says the four Cenobite pieces (12404 to 12407) also go to 0 once the tattoo is claimed. "Unset" would bring back the default keep of three for those pieces. Then three copies of each stay out of the case, and the spending step sees each gap three larger. The cost is small: at most about 33,000 of extra buys at the averages. But the two bullets disagree.
   *Fix:* "back to unset, or 0 for the six accessories and, once the tattoo is claimed, for the four Cenobite pieces (12404 to 12407)".

## Not verified

- **One-copy ties.** I could not check the 15 to 20 one-copy holders, or row 18 to 23 for one copy, because the API returns only the top ten. On those rows museum.loathers.net sorts names case-sensitively ("CK_" comes before "CafeBabe"), and the Museum spells the character "TQuilla". This changes no decision, and the plan's browser check of the wiki still stands.
- **The two held copies.** I could not check whether the Manhabbadon from 12-06 and the Sheolive bread from 12-10 are still held. There is no state capture after 12-05.
- **Gaps for sale.** I did not count how many whole gaps are for sale at the price ceiling. That number decides how many of the box's 29 to 140 milestones could really be bought.
- **garbo's selling.** I did not check whether garbo's own end-of-run selling could ever touch a dropped case. Nothing in this repository would.
