# Amendment round 6: Museum and Display Case

**Score: 9.8 / 10.** I would approve after one minor fix. All three round 5 Museum dispositions (13 to 15) are applied as worded, and the figures still match the market and the Museum. One gap remains: nothing stops the route from placing a second black sunglasses case.

## What I checked

- Round 5 dispositions 13 to 15: 6.2 rule 3, the 6.1 sunglasses row, the 840,000 test in the pause review, and the opened Choir in *Appliances* and 6.4. All are there.
- museum.loathers.net pages for the box, the Choir, the 16 products, the sunglasses and the case, read today and decoded. Every product's tenth holder has 1, so one copy is a top-ten place. The box's tenth holder has 5. Nobody displays an opened Choir. One player holds one pair of sunglasses and one case.
- Pricegun for the same IDs, and the leader-plus-11 cost of all 16 first places.
- Code: `smmMuseumDepositAmount`, `smmIRGenerateMuseumDeposits` and the route's item pools (`smmIotmRoute.ash`), `smmMuseumKeep`, KoLUtils `saveAmount`, `stockItem` and `smmMuseumSaleQuantity`, the spending step's surplus listing (`smmSpend.ash`), `dc iotm`/`iotmtop10`, and `smmTGAcquire`/`smmTGKind`. `smm.museum.placePrice` is still 3,580,000, so the scripts' rank value is still 1.79 million.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest sales | 111,000 | 110,900 |
| Ten equipment pieces; Cenobite set | 30,900; 5,900 | 30,934; 5,900 |
| Leader + 11, average / latest | 3.8M / 2.5M | 3.75M / 2.47M |
| Dearest first place | about 620,000 | Discuit 606,564; Manhabbadon 591,157 (one held) |
| Box average; case average | 58.5M; 38.6M | 58,499,845; 38,593,235 |
| Box as milestones | 29 to 33 | 29.4 to 32.7 |

## Findings

1. **Minor, 6.1 sunglasses row and 6.2 pause bullet.** The pause on the case (12453) stops buying only. The route still deposits. The case's keep is 1 (it is not equipment, a gift or a tattoo kit). Once its rank is stored, which the plan says happens by itself, `smmMuseumDepositAmount` offers every copy above that keep. A second case would probably go into the Display Case: one copy is a top-ten place, worth 1.79 million to the route, and I found no 38.6 million sale value set against it. The scripts never take anything out of the case. The chance is small, but the stake is the largest of any Choir good. The route's item pool already reads `smm.IR.keepItem.<id>`. Buying is paused, so hiding copies costs nothing. *Fix (6.2, after "and the black sunglasses case (12453)"):* "Also set `smm.IR.keepItem.12453` to 99, so the route never places a case; the pause alone does not stop deposits." Add the same setting to follow-up 1.

2. **Nit, 6.1 sunglasses row.** The reason given for listing by hand, and the alternative, are both off. `smm.IR.museumSell` is read only by the guard inside `stockItem`, and no `stockItem` call names the case. The spending step lists only copies above first place plus 11 (12 cases). So no script would ever list a case, and setting `museumSell.12453` does nothing. *Fix:* "...list any case the Choir drops by hand: no script lists it (the spending step lists only copies past first place plus 11, and `museumSell` only affects named store-stocking calls)." Delete the parenthetical.

3. **Nit, 6.4 *What it costs*.** "Before the market's cut" suggests a mall fee. KoL's mall takes none. The 10% is the plan's own sale discount. *Fix:* "the 58.5 million that selling would bring (about 52.6 million after the plan's 10% sale discount)".

4. **Nit, 3.4 *Return* and the 6.2 Choir bullet.** If the 12-06 Manhabbadon and 12-10 Sheolive bread are placed, 3.4 says to list the block's copies of those two by hand. But both first places pass the 700,000 rule. Rule 2 says to place, or keep, the copies held toward first place. 6.2 plans to lift those pauses if they still pass. Selling now and buying back later loses the spread. Also, the 6.2 bullet says "place one of each food and drink" without excepting the two already placed. *Fix (3.4):* "...keep the block's copies of those two as stock toward first place (rule 2 of 6.2). List them by hand only if the 2027-01-31 review keeps their pauses." *Fix (6.2):* "...place one of each food and drink not already placed...".

## Not verified

- Mall quotes for the 16 products, so rule 1's "higher of the average and the quote".
- Whether the route's solver sets an item's sale value against a deposit. I found only a unit count in the item pool, so finding 1 says "probably".
- Holdings since 12-05. Whether the Manhabbadon and Sheolive bread are still held comes only from the logs.
- Drop rates, including the case.
