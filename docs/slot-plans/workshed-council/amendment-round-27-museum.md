# Amendment round 27: Museum and Display Case

**Score: 9.9 / 10.** I approve, with two nits. Round 26's Museum fix is in the plan, and every Choir figure I recomputed matches it. No step would make the scripts buy, place, list, consume or look up the box, the case or the products wrongly.

## What I checked

- **Round 26's dispositions.** The unopened-case option is in 6.1. 6.2 names #590's `all` and `top10` levels. I read `smmMuseumPolicy.ash` to check why the plan keeps `buy`. `top10` still lets the portfolio buy up to the top ten. `all` stops deposits but not buying. So `buy` plus `keepItem` is the right pair for the box, the case and the 16 products.
- **Prices.** Pricegun still serves the 12-25 snapshot. I sent only item IDs. **Museum:** I used the museum.loathers.net item API for 12396 to 12414 and 12453.
- **Code paths that could look up or place Choir items.**
  - `smmMuseumGoal` looks up any item it has never seen, so I traced its callers.
  - `smmMuseumRetainGains` looks up and holds whatever a route step gains. That is harmless here: `keepItem` 99 stops a case being deposited, and the pause stops buying.
  - The daily close's verify pass fetches only items whose case count rose that day.
  - `dcMuseumRotationItems` covers only the case and the store, so the box is never reached.
  - `smmPortfolioSurplus` lists nothing without a rank.
  - `smmIRGenerateCollectionFarming` targets only untradeable direct drops in zones. It can never chase the sunglasses, which come from a tradeable case dropped by a monster with no zone.
  - No script uses containers in bulk.
- **Opened Choir.** It has no holders, so a lookup would make `smmMuseumNobodyHas` give a first place of 11. Follow-ups 7 and 8's `keepItem.12397`=1 is therefore needed, and it is in the plan.
- **Local files (read only).** The bells read `0000000`. No Choir pause or `keepItem` is set yet. The 12-24 and 12-25 logs show no Choir product bought. `smm.museum.placePrice` is 753,160, which is twice the 376,580 gap of 12-24. That confirms 6.4's "about 140".

| Figure | Plan | Mine |
|---|---|---|
| One of each product, latest sales | about 111,000 | 110,890 |
| Two of each, latest / average | 222,000 / 340,000 | 221,780 / 335,908 |
| All products to the leader plus 11, average / latest | 3.8M / 2.5M | 3,795,589 / 2,504,224 |
| Dearest item at the leader plus 11 | about 620,000 (Manhabbadon, Discuit) | 618,028 / 606,564 |
| Rank with two copies | #2 to #7 | #2 (pocketwatch) to #7 |
| Equipment gaps to sole first place | 5 to 21 | 5 to 21 |
| Cenobite set, latest / average | 5,900 / 11,000 | 5,890 / 10,976 |
| Box sales 12-22 to 12-24; tenth holder | 13; 5 | 13; 5 |
| Box as milestones at 52.6M | about 29 / about 140 | 29.4 / 139.7 |
| Rate needed at 36.9M, keeper / visit | 4,050 to 4,450 / 6,120 to 6,200 | 4,052 to 4,455 / 6,123 to 6,209 |

## Findings

1. **Nit, 6.1 (black sunglasses row), the unopened-case option.** The text says to place the case "instead" because it "gives the same tie for #1". But the case (12453) and the sunglasses (12414) are separate Display Case items. Each has its own page, and today each has one holder with one copy (Mme_Defarge). A cased case fills the case's page and leaves the sunglasses' page empty. The goal counts both pages, so meeting both would take two cases. Both still fail the 700,000 rule, so no decision changes. But "instead" and "the same tie" suggest that one case covers the sunglasses target.
   *Fix:* "If Sacha wants a Museum place but not the sunglasses' use, place the case itself unopened (`display put 1 black sunglasses case`). This ties for #1 on the case's own page (12453), not the sunglasses' page (12414), which stays open. The case can be taken out and sold later, while opening cannot be undone."
2. **Nit, 6.1 (same row), the listing price.** The row says to list a dropped case "at or near its latest sales, never under 90% of pricegun's average without Sacha's yes". On 12-25 those two rules disagree. The latest sale was 33.0 million. 90% of the 36.87 million average is 33.18 million. So a listing at the latest sale already needs Sacha's yes. The case's sales range from 14 to 85 million, so the gap will often be wider.
   *Fix:* "list it by hand at the higher of its latest sale and 90% of pricegun's average (about 33.2 million on 12-25); lower only with Sacha's yes".

## Not verified

- **One-copy ties.** The ties for one copy (row 18 to 23). The API returns only the top ten.
- **Held copies.** Whether the Manhabbadon of 12-06 and the Sheolive bread of 12-10 are still held. There is no state capture after 12-05.
- **Gaps for sale.** How many whole gaps are for sale at the price ceiling. That number limits the box's 29 to 140 milestones.
- **KoLUtils and garbo.** KoLUtils' `saveAmount` defaults (one for the box, three for equipment) and garbo's end-of-run selling. Both are outside this repository.
