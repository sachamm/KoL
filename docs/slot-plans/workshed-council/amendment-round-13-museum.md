# Amendment round 13: Museum and Display Case

**Score: 9.8 / 10.** I would approve after one minor fix. The round 12 Museum dispositions are applied and correct, and every collection figure I recomputed still holds. One gap remains: between follow-ups 1 and 6, nobody buys the second copy of each Cenobite piece, and under (a) follow-up 6 may buy a set the block already supplied.

## What I checked

- Round 12 dispositions 10 to 12. *Finish* and 6.2 now say `dc refresh <item name>`, by name, and explain the bare number. Follow-up 1 now buys up to two of each product. 6.2 and 6.3 say "13 or 14 copies". All three are applied.
- Pricegun for 12396 to 12413 and 12453. The snapshot is still 12-24 23:56 UTC, the plan's own. museum.loathers.net for the same items, 12397 and 12414. Nothing has changed since round 12.
- Code: `smmMuseumGoal` (a lookup only outside cache-only mode), `smmMuseumKeep`, `smmMuseumStock`, `smmMuseumDepositAmount`, `smmIRGenerateMuseumDeposits` (stored rank or hold only), `dcMuseumRotationItems` (case contents plus stored ranks, so a bare `dc refresh` never reaches the box), `smmSpendPlacePrice` (twice the gap, so 3.58 million recorded means a 1.79 million gap), `smmSpendLiquidMeat`, and `kSmmCPackages` (reads `item_amount` only).
- Local files, read-only. `hellsBellChoirBells` is `0000000`, `_workshedItemUsed` is false, and no pause or Choir `keepItem` is set. The session logs to 12-24 show no box use and no Choir goods.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest / average | 111,000 / 170,000 | 110,895 / 168,079 |
| Feel Envy, all ten pieces | 30,900 | 30,929 |
| Cenobite set, latest | 5,900 to 7,600 | 5,895 to 7,560 |
| Food and drink sales, 12-22 to 12-24 | 11 or 12 | 11 (12 with 12-25) |
| Equipment sales a day | 5 to 7 | 5.0 to 6.7 |
| Box sales, 12-22 to 12-24 | 13, 56M to 59M | 13, 56.0M to 59.0M |
| Box as milestones at 1.79M; on the sale day | 29 to 33; about 15 | 29.4 to 32.7; 14.7 to 16.3 |
| Leader + 11, dearest | about 620,000 | 618,033 (Manhabbadon) |
| Manhabbadon over the line after | four more copies | four (three gives 698,600) |
| Sunglasses rate at 38.6M, keeper / visit | 4,710–5,180 / 7,100–7,200 | 4,709–5,178 / 7,116–7,217 |
| Box tenth holder; opened Choir holders; sunglasses | 5; none; one with 1 | 5; none; one with 1 |

The box is safe from the scripts. The pause stops buying it. The default keep of one, and `keepItem.12396` = 1, stop a deposit. No rotation or close lookup reaches it. The case is protected by its pause, `keepItem.12453` = 99 and the hand-listing guard.

## Findings

1. **Minor, follow-ups 1 and 6 (and 6.3 step 1).** 6.2 says each of the 16 products needs two copies for the visible top ten. It says to "buy the rest by hand" after the block or the wishes. Follow-up 1 buys "up to two of each Choir product, except the Cenobite set, which that follow-up buys". Follow-up 6 buys only one set, "if the first wish did not supply it". This causes two problems:
   - *Box shut, wish refused or declined.* 6.3 step 1 buys one set for the tattoo, and no locket repeat follows. So the four pieces stay at one copy each, in the name-ordered tie below the wiki's top ten. Nothing buys the second copy.
   - *Answer (a).* No wish happens, so follow-up 6's condition is literally met. Its worker would buy a set that the block's Feel Envy already supplied. 6.1 says to buy only "what does not drop". The cost is small, but the purchase is unplanned.

   *Fix (follow-up 1):* "…up to two of each Choir product. For the four Cenobite pieces, follow-up 6 supplies the first copy (the tattoo set) and this follow-up the second." *Fix (follow-up 6):* "then the Cenobite pieces that neither the locket block (if the box is opened) nor the first wish supplied".
2. **Nit, 6.4 (cost of the box, and the precedent).** The plan relies on four price figures that neither source paper contains: older workshed boxes at 80 to 280 million, the Asdon voucher's 2.11 billion on 11-20, and the precedent boxes at 60 to 103 million. Earlier councils checked them, but the Evidence line says the source papers cite every price. *Fix:* add one line to amendment-sources.md "Prices", giving each item's number, its pricegun average or sale and the date read.

## Not verified

- How the wiki shows ties, and the one-copy holders past row 10 ("row 18 to 23"). The wiki refuses automated fetches, and the API returns only ten holders.
- Holdings since 12-24, including whether the 12-06 Manhabbadon and the 12-10 Sheolive bread are still held.
- Whether garbo or KoLmafia itself ever uses, autosells or mall-sells a sunglasses case or Choir equipment. Nothing in this repository does.
- Whether mall proceeds reach `smmSpendLiquidMeat` on the day of a box sale. They count only once the store's Meat is withdrawn, so "about 15" milestones may come a day later.
- The older box and voucher prices in finding 2.
