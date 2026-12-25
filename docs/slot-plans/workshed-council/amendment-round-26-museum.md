# Amendment round 26: Museum and Display Case

**Score: 9.9 / 10.** I approve, with one nit. Round 25's Museum fix is in place. Every Choir figure I recomputed matches the plan. No step would make the scripts buy, place, list, consume or look up the box, the case or the products wrongly.

## What I checked

- **Round 25's disposition.** 6.2 now resets a hand-listing keep to "unset, or 0 for the six accessories and, once the tattoo is claimed, for the four Cenobite pieces (12404 to 12407)". The other round 25 rows (Möbius ring, #598, one to three hits, armed-morning stop, opening only on a qualifying evening) are also in the text.
- **Prices.** Pricegun still serves the 12-25 snapshot. I sent only item IDs.
- **Museum data.** I used the museum.loathers.net item API (top ten only) for 12396 to 12414 and 12453.
- **Box as milestones.** The session logs confirm the dearest whole gaps: 1,790,000 (triad summoning scroll, 12-23) and 376,580 (tiny bowler, 12-24).
- **Code.** `smmIRMayConsume` (Cup of 13s) and the diet's Museum spare count both honour `keepItem`. So `keepItem` 99 on the case and 1 on the box also stop them being consumed. No Choir item is in KoLmafia's `cup_of_13s.txt`. `dcUnrankedOwned` only lists unranked items and never looks them up. `dcSaveAmount` is `smmMuseumKeep`, so `dc iotmtop10` also respects `keepItem`. KoLmafia's `fullness.txt` and `inebriety.txt` still give the six foods and drinks 0 adventures ("Unspaded").
- **Local files (read only).** The bells read `0000000`, and no Choir pause or `keepItem` is set yet. Only Manhabbadon and Sheolive bread have stored ranks, and both are stale. The 12-24 and 12-25 logs show no Choir product bought or used, and no spending-step purchase yet on 12-25.

| Figure | Plan | Mine |
|---|---|---|
| One of each product, latest sales | about 111,000 | 110,890 |
| Two of each, average | 340,000 | 335,908 |
| Rank with two copies (12-25) | #2 to #7 | #2 (pocketwatch) to #7 |
| Equipment gaps, sole first place | 5 to 21 | 5 (harness, bib) to 21 (swizzle stick) |
| Food and drink sole first place | 13 or 14 | 13, or 14 (Sheolive bread) |
| Box sales 12-22 to 12-24; average | 13; 58.5M | 13; 58,499,845 |
| Box as milestones at 52.6M | about 29 / about 140 | 29.4 / 139.7 |
| Box tenth holder; opened Choir holders | 5; none | 5; none |
| Sunglasses / case holders | 1 with 1 | 1 with 1 on each page |
| Rate needed at 36.9M, keeper / visit | 1 in 4,050 to 4,450 / 6,120 to 6,200 | 4,052 to 4,455 / 6,123 to 6,209 |
| Overdressed fight at +800% / Feel Envy | 15,000 / 30,900 | 15,219 / 30,924 |
| Equipment sold a day, 12-22 to 12-24 | 5 to 7 | 5.7 to 6.7 an item |
| Foods and drinks sold, 12-22 to 12-24 | 11 or 12 | 11 |

## Findings

1. **Nit, 6.1 (black sunglasses row).** The only Museum use the plan gives a dropped case is to open it and place the pair. But the case (12453) is a Display Case item too. Its page, like the sunglasses' page, has one holder with one copy. So one case placed unopened gives the same visible tie for #1. It can also be taken out of the case and sold later, while opening turns a tradeable case worth about 33 million into untradeable sunglasses for good. Both forms fail the 700,000 rule, so this changes nothing unless Sacha chooses to keep a case. The route would not place it either way, because `keepItem.12453` is 99, but a hand placement works.
   *Fix:* after "Only if Sacha decides to open one, place the pair by hand (...)", add: "If Sacha wants the Museum place but not the sunglasses' use, place the case itself unopened instead (`display put 1 black sunglasses case`). Its page also has one holder, so it gives the same tie for #1, and it can be taken out and sold later. Opening cannot be undone."

## Not verified

- **One-copy ties.** The 15 to 20 one-copy holders, and so row 18 to 23 with one copy. The API returns only the top ten. The plan's browser check of the wiki still stands.
- **The two held copies.** Whether the Manhabbadon of 12-06 and the Sheolive bread of 12-10 are still held. There is no state capture after 12-05.
- **Gaps for sale.** How many whole gaps are for sale at the price ceiling. That number decides how many of the box's 29 to 140 milestones could really be bought.
- **garbo's selling.** Whether garbo's own end-of-run selling could ever touch a dropped case. Nothing in this repository would.
- **Meat figures.** I did not recheck the 261 to 601 million rise or the 2 to 35 million of unspent allowance in 6.4.
