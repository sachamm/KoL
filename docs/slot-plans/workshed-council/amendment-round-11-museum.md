# Amendment round 11: Museum and Display Case

**Score: 9.8 / 10.** I would approve after one minor fix. All three round 10 Museum dispositions are in the plan and correct, and every collection figure I recomputed holds. One path is missing: a food or drink whose pause is kept, and later lifted, would be bought back while copies are on sale.

## What I checked

- Round 10 dispositions 12 to 14. 3.4 *Finish* now places two of each accessory and Cenobite piece by hand and runs `dc refresh` for the 16 products. 6.2 sets `smm.IR.keepItem.12396` to 1. 6.4 (d) has the listing guard. All three are applied.
- KoLmafia `items.txt`, `modifiers.txt` and `outfits.txt` on `main`. The IDs are right (box 12396, Choir 12397, products 12398 to 12413, sunglasses 12414, not tradeable, case 12453). The six non-outfit accessories only change the avatar, so `keepItem` 0 for them costs nothing. The six foods and drinks are "Unspaded", so the diet will not pick or buy them.
- Pricegun (the plan's snapshot, 12-24 23:56 UTC) and museum.loathers.net for all 20 items.
- Code: `smmMuseumKeep` and `smmMuseumStock` (an explicit `keepItem` hides copies from stock), the pause (buying only), `dc refresh`, `top10Item` and `calcHighestGoalAmount` (both respect the keep), `smmSpendPlacePrice` (3,580,000 recorded is twice a 1.79 million gap), `smmTGAcquire` and `smmTGKind` (without its seed line, the sunglasses would read as `package-buy` once the box is in the package map, so follow-up 8 is right to leave it out), and the register's consumers (none pursues a case).
- Local files, read-only: no pause or `keepItem` set yet. The Choir settings are still at their defaults.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest / average | 111,000 / 170,000 | 110,895 / 168,079 |
| Two of each, latest / average | 222,000 / 340,000 | 221,790 / 336,158 |
| Lead + 11 for all 16, average / latest | 3.8M / 2.5M | 3,798,106 / 2,504,309 |
| Dearest lead + 11 | ~620,000 | 618,028 (Manhabbadon) |
| Rank with two copies | #2 to #7 | #2 to #7 by tied rank; row 8 at worst by name |
| Box: sales 12-22 to 12-24; tenth holder | 13 at 56–59M; 5 | 13 at 56.7–59.0M; 5 |
| Box as milestones at 1.79M | 29 to 33 | 29.4 to 32.7 |
| Sunglasses and case: holders | one with 1 | one with 1 |
| Food and drink sales, 12-22 to 12-24 | 11 or 12 | 11 |

## Findings

1. **Minor, 6.2 (pause review and the two-copy bullet) and 6.3 step 2.** If a food's or drink's pause is kept, the plan sets `smm.IR.keepItem.<id>` above the count held and lists later copies by hand. Nothing says what to do if a later review lifts that pause. `smmMuseumStock` subtracts an explicit `keepItem` from the copies held, so the step sees a gap of first place plus 11, less the case. With 13 or 14 in the case, that is about 10 copies of each. It buys them from other sellers while Tquilla's own copies are on sale. 6.2 already warns that hidden copies enlarge the gap, but only for blocking. *Fix (6.2, after "refresh the 16 products' ranks"):* "Before a pause is lifted, also clear any `smm.IR.keepItem.<id>` raised for hand listing (back to unset, or 0 for the six accessories), and take those copies out of the store, so the step does not buy back what is being sold."
2. **Nit, follow-up 1 (#609).** It names the pauses and `smm.IR.keepItem.12453`, but not `smm.IR.keepItem.12396` = 1, which round 10 added to 6.2. #609 is refreshed from this text, so its worker would miss the setting. *Fix:* "...with `smm.IR.keepItem.12453` set to 99 and `smm.IR.keepItem.12396` set to 1, as in 6.2."
3. **Nit, 6.2 (two-copy bullet) and 3.4 *Finish*.** 6.2 says "The four Cenobite pieces wait until the tattoo is claimed". 3.4 *Finish* places two of each Cenobite piece after the extra fights, keeping one for the tattoo. Both are safe, but they read as a contradiction. *Fix (6.2):* "The four Cenobite pieces wait until the tattoo is claimed, unless the extra fights ran (3.4 *Finish*)."

## Not verified

- The one-copy holders beyond the top ten. The API returns only the top ten, so "row 18 to 23" stays unchecked.
- How the wiki shows ties. Its pages refuse automated fetches.
- Holdings since 12-24, including whether the 12-06 Manhabbadon and 12-10 Sheolive bread are still held.
- Whether `smmSpendNet` counts a mall sale of the box in full on the day it sells. Round 9 read it as shop income, and I did not repeat that check.
