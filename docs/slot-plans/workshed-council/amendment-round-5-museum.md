# Amendment round 5: Museum and Display Case

**Score: 9.8 / 10.** I would approve after one minor fix. All five round 4 Museum dispositions are applied, the figures still match the market, and nothing in the plan would make the scripts buy, sell or place the box or its goods wrongly. One rule still reads two ways for a dropped sunglasses case.

## What I checked

- Round 4 dispositions 7 to 11 in 3.4 *Markets*, 6.2, 6.3 step 2 and 6.4. All are there, with the same wording the papers asked for.
- KoLmafia `items.txt` on `main`: the box is 12396, the Choir 12397, the products 12398 to 12413 (the face-knife is an accessory, so "seven accessories" is right), the sunglasses 12414 and the case 12453. The six foods and drinks are "Unspaded" in `fullness.txt` and `inebriety.txt`, so `diet.ash` will not choose them.
- Pricegun, read today, for the box, the 16 products, the case and the older workshed boxes.
- Code: `smmTGAcquire`, `smmTGKind` and the seed file format (`smmTargets.ash`), `iotmItems` and its callers (`dc.ash`, `smmTargets.ash`), `smmSpendNet` and `smmSpendPlacePrice` (`smmSpend.ash`), and the installed KoLUtils `smmMuseumSaleQuantity` and `stockItem`. I also read the prefs, read-only: `smm.museum.placePrice` is still 3,580,000, which is twice the 1.79 million gap.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest / average | 111,000 / 170,000 | 110,900 / 168,199 |
| Box average; sales since 12-22 | 58.5M; 13 | 58,499,845; 13 |
| Case average; latest | 38.6M; 40M | 38,593,235; 40,000,000 |
| Cenobite set, latest / average | 5,900 / 11,100 | 5,900 / 11,092 |
| Ten equipment pieces, latest | 30,900 | 30,934 |
| Older workshed boxes | 80 to 280M | 79.9M to 280M |
| Box as milestones | 29 to 33 | 29.4 to 32.7 |

A box sale would count toward the day's net: `smmSpendNet` is the change in liquid Meat. So "about 15 by themselves" holds, within the step's other limits.

## Findings

1. **Minor, 6.1 sunglasses row (and 6.2 rule 3).** The row says "sole #1 would need a second case, which fails the rule". That implies the first pair passes. It does not. The only way to get a pair is to open a case, and by rule 1 a milestone costs what the copies held would bring: about 38.6 million, or 35 million after the discount. So even the top-ten place fails the line. The row's last sentence ("sell any case") already reaches the right answer, but rule 3 says the opposite for a single case. It says to "keep only the copies that hold a top-ten place, as `smmMuseumSaleQuantity` does". One case ties for the top ten (one holder has one). The guard in `stockItem` protects exactly that copy, so the case could only be sold by hand, or with `smm.IR.museumSell.12453=true`. The same guard protects the one box too: the threshold is 6 and one is held. *Fix (6.2 rule 3):* "...keep only the copies that hold a top-ten place already reached. A place not yet reached is a milestone and is priced by rule 1." *Fix (6.1):* "One pair would reach the top ten (a tie for #1). But a pair costs a case's sale value, about 35 million after the discount, so even the first pair fails the rule. List any case the Choir drops by hand: the store guard keeps one copy as a top-ten copy. Only if Sacha decides to open one, place the pair by hand (`display put 1`)..."

2. **Nit, 6.2 Choir pause review.** "Lift each item's pause only if that figure is under the line on the day." Once one copy of an item is placed (the Manhabbadon and Sheolive bread now, all 16 after the block), rule 4 lets it stay in until 840,000. The test is stricter than the plan's own rule, and it does not say what happens if an item crosses the line after its pause is lifted. *Fix:* "...under the line on the day (840,000 for an item already placed, rule 4). Set the pause again if a later review finds it over."

3. **Nit, 6.2 *Appliances* and 6.4.** Nobody displays an opened Choir, and between visits it is idle, like the TakerSpace. The appliance paragraph does not mention it. 6.4 says opening "loses no Display Case place". In fact, opening adds the one possible place that selling never gives. *Fix (6.2):* add "An opened Choir would be a sole #1. It is the same kind of exception, so ask Sacha before placing it." *Fix (6.4):* "...so opening loses no Display Case place, and it allows one more if Sacha ever cases the Choir."

## Not verified

- Mall quotes for the 16 products. I used averages and latest sales, so I could not check rule 1's "higher of the average and the quote".
- Leaders' counts on the Museum pages today. I relied on round 4's reading.
- Drop rates, whether locket repeats drop the conditional foods and drinks, and holdings since 12-05.
