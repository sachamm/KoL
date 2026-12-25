# Amendment round 22: Museum and Display Case

**Score: 9.9 / 10.** I would approve with three nits. The Choir goods, the box and the case are safe from the scripts, the 700,000 figures hold against fresh Museum data, and round 21's fix is in.

## What I checked

- Round 21's one Museum finding is applied: the `keepItem.12396` sentence in 6.2 now says follow-ups 7 and 8 set 12397 once the box is opened. Rounds 19 and 20 (`keepItem` 99, and the box's value given as a sale that buys no milestones by itself) are still in place.
- I fetched museum.loathers.net for 12396 to 12414 and 12453 (top ten only), pricegun for the same IDs, and KoLmafia `items.txt`.
- Code: `dc refresh` (a bare refresh renews only stored and cased items, so never the box), `smmMuseumKeep` and `smmMuseumStock` (`keepItem` replaces the default keep; listed copies leave stock), `smmSpend`'s surplus listing (paced to a week of sales, never more than 10% under the market), the close's `museumVerifyLookups` (only items whose case count rose that day, so copies placed before the next run's opening snapshot are not looked up), `smmTGRefresh` and collection farming (neither reaches the case), and the diet guard (it never eats copies short of first place).
- Local files, read only: no Choir pause or `keepItem` is set yet. The bells read `0000000`. The 12-05 capture holds one box. The 12-06 Manhabbadon and 12-10 Sheolive bread dropped in garbo fights, and only the diet's rank lookups followed. No log shows either one bought or eaten.

| Figure | Plan | Mine (12-25 data) |
|---|---|---|
| 16 singles, latest / average | 111,000 / 170,000 | 110,890 / 168,017 |
| Buying to the leader plus 11 | 3.8M / 2.5M; up to 620,000 | 3.80M / 2.50M; 618,028 (Manhabbadon), 606,564 (Discuit) |
| Equipment gaps, sole first / with buffer | 5 to 21 / 15 to 31 | 5 to 21 / 15 to 31 |
| Rank with two copies | #2 to #8 | #2 to #7 |
| Sword gaps after discount and easing | 420,000 to 560,000 | 420,000 to 585,000 |
| Box: sales, tenth holder | 13 at 56M to 59M; 5 | 13 at 56.7M to 59.0M; 5 |
| Opened Choir, sunglasses, case holders | 0; 1 with 1; n/a | 0; 1 with 1; 1 with 1 |
| Case price | 38.6M average, 40M (12-23) | 36.9M average, 33M latest (12-25) |

## Findings

1. **Nit, 3.4 *Extra overdressed fights*.** "About 11 to 47 fights to sole first place (30 to 59 with the buffer)" is the time to fill one accessory gap of 5 to 21 copies at 0.45 a fight. It is not where the plan's stop rule ends. With the 12-25 gaps and latest sales, after one block copy each, the goods of open pieces fall under about 6,500 when the pocketwatch gap closes. That is about 20 fights to sole first place, and about 42 with the buffer. That matches the plan's own "20 fights" value.
   *Fix:* "about 20 fights to sole first place at the 12-25 gaps (about 40 with the buffer), or at the 66 cap".
2. **Nit, 3.4 (the black sunglasses case) and 6.1.** 3.4 says its prices are the latest sales in the 12-25 snapshot. That snapshot shows the case at 33 million (12-25), with pricegun's average at 36.9 million. The plan still uses 38.6 million and 40 million, and "about 35 million after the discount". No decision changes: the 15 million row covers the trend, and the rule fails by far.
   *Fix:* "38.6 million on average to 12-23 (36.9 million on 12-25; latest sale 33 million on 12-25)", and in 6.1 "about 30 to 35 million after the discount".
3. **Nit, 6.2 (*Two of each*) and 6.1 (Cenobite row).** "Keep the default for the four Cenobite pieces until the tattoo is claimed" never says what happens afterwards. The default keep of three for equipment (`saveAmount`) then holds three of each piece out of the case forever. They are not counted as stock and not listed for sale: about 18,000 at the latest sales, idle.
   *Fix:* add "Once the tattoo is claimed, set `smm.IR.keepItem.<id>` to 0 for the mask, harness, chaps and face-knife (12404 to 12407), as for the six accessories."

## Not verified

- The 15 to 20 one-copy holders, and so row 18 to 23 with one copy. The API returns only the top ten. The wiki browser check in 6.2 still stands.
- Whether the Manhabbadon and Sheolive bread are still held. There is no state capture after 12-05.
- How many whole gaps are for sale at the price ceiling, and so how many milestones the box's sale could really buy.
- Whether garbo's own end-of-run selling could touch a dropped case. I found nothing in this repository that would.
