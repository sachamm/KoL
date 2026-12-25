# Amendment round 19: Museum and Display Case

**Score: 9.9 / 10.** I approve, with one nit. Both round 18 Museum fixes are in the text and correct. Every collection figure I recomputed still holds, and I found no path by which the scripts would misplace, buy back or look up the box, the Choir, the case or the 16 products.

## What I checked

- Round 18 dispositions 6 and 7. 6.3 step 1 and follow-up 6 now carry the accessory `keepItem` 0 step, the hand placement and `dc refresh` by name, so the Sword's copies on the shut-box path are placed and valued as gaps. 6.2 now says "#2 to #8".
- Pricegun (snapshot still 12-24 23:56) for the box, the 16 products and the case. museum.loathers.net item pages for 12396 to 12414 and 12453 (the pages list every holder, not only ten).
- Code: `smmMuseumKeep` and `smmMuseumStock` (an explicit `keepItem` replaces the default keep), `smmTGAcquire`, `smmTGKind` and `smmTGBuyable` (a `package-buy` product counts as buyable and leaves the register), `dc iotm` and `iotmtop10` (they act on a package's products, never the box key), the spending step's listings (only portfolio items with a stored goal), `smmSpendLiquidMeat` (a sale counts toward the day's net once it is Meat), and `smmDiet`'s Museum guard (held copies are collection stock until #1, so the diet does not eat Choir foods).
- garbo: it equips black sunglasses if they are held, and never names the case. No script in this repository puts a case in the shop or opens one.
- Local prefs, read only: `smm.museum.placePrice` is 3,580,000, so a milestone is 1.79 million, as 6.4 says. No Choir pause or `keepItem` is set yet.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest / average | 111,000 / 170,000 | 110,890 / 168,017 |
| Two of each, latest / average | 222,000 / 340,000 | 221,780 / 336,034 |
| One-copy holders per product | 15 to 20 | 14 to 20 (Discuit 15, Sheolive 15, the rest 16 to 20) |
| Two copies place at | #2 to #8 | #2 (pocketwatch) to #6–#8 (steak) |
| Sole #1, foods and drinks | 13 or 14 | 13 or 14 |
| Equipment first place plus 11 | 15 to 31 | 15 (harness, bib) to 31 (swizzle stick) |
| Dearest item at first place plus 11 | about 620,000 | Manhabbadon 618,000, Discuit 607,000 |
| Box sales 12-22 to 12-24 | 13, 56M to 59M | 13, 56M to 59M |
| Box tenth holder | 5 | 5 (126 holders) |
| Sunglasses / case / Choir holders | one / one / none | one with 1 / one with 1 / none |
| Box as milestones | 29 to 33; about 15 on the day | 29.4 to 32.7; 14.7 |
| Food and drink sales, 12-22 to 12-24 | 11 or 12 | 11 |

Choosing `repeatable` for the sunglasses line is right. `buyable` fits the file's wording ("Meat does get it"), but it would drop the sunglasses from the register, and buying a case fails the rule. The route's collection farming needs a zone drop chance, which the sunglasses do not have, so `repeatable` sends no turns their way.

## Findings

1. **Nit, sections 3.4 ("Markets limit every product"), 6.2 (Choir bullet, last sentence) and 6.3 step 2: "set `smm.IR.keepItem.<id>` above the count held" has no margin.** `smmMuseumStock` counts loose copies beyond the explicit keep, and once the 16 ranks are stored the route places them toward first place plus 11. If Sacha sets the keep to just one above the count held, the next repeat copies past that number go into the case, not the store. Each is a copy past sole #1 that earns nothing (rule 3) and gives up a sale of about 10,000 to 25,000. *Fix:* in all three places, write "set `smm.IR.keepItem.<id>` to 99 (as for the case), well above any count held or expected before the next hand listing".

## Not verified

- How the wiki shows ties among one-copy holders, and whether museum.loathers.net's name order is case-sensitive. That affects the "row 18 to 23" estimate only.
- Whether the spending step would really buy about 15 milestones in one day after a box sale. Per-run limits beyond the half-of-net allowance were not traced.
- Whether the Manhabbadon of 12-06 and the Sheolive bread of 12-10 are still held. No state capture after 12-05 shows them.
