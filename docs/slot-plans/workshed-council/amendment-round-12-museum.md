# Amendment round 12: Museum and Display Case

**Score: 9.8 / 10.** I would approve after two minor fixes. The round 11 Museum dispositions are applied and correct, and every collection figure I recomputed still holds. Two instructions would make a script or worker do the wrong thing: `dc refresh` given an item number, and follow-up 1 buying only one copy of each Choir product.

## What I checked

- Round 11 dispositions 6 to 8. 6.2 now clears a raised `keepItem` and delists before a pause is lifted. Follow-up 1 names `smm.IR.keepItem.12396`. 6.2 says "unless the extra fights ran". All three are applied.
- Pricegun (12-24 23:56 UTC, the plan's snapshot) and the museum.loathers.net API for 12396 to 12414 and 12453. The counts have not changed since round 11.
- Code: `smmMuseumGoal`, `smmMuseumKeep`, `smmMuseumStock`, `smmMuseumDepositAmount`, `smmIRGenerateMuseumDeposits`, `smmMuseumRetainGains`, the pause, `smmSpendNet`, `smmTGRank` (reads stored ranks only, never looks one up) and `dc.ash`'s `refresh` branch.
- Local files, read-only. No pause or `keepItem` is set yet. `smm.museum.placePrice` is 3,580,000. The 12-06 Manhabbadon rank came from the diet's Museum lookup (`diet.turngen`), so the diet will also store ranks for any Choir food or drink held. That is harmless while the pause is set.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest / average | 111,000 / 170,000 | 110,895 / 168,079 |
| Two of each, latest / average | 222,000 / 340,000 | 221,790 / 336,158 |
| Leader + 11 for all 16, average / latest | 3.8M / 2.5M | 3,798,106 / 2,504,309 |
| Dearest leader + 11 | ~620,000 | 618,028 (Manhabbadon) |
| Rank with two copies | #2 to #7 | #2 to #7 |
| Equipment leader + 11 | 15 to 31 | 15 (harness, bib) to 31 (swizzle stick) |
| Feel Envy, all ten pieces | 30,900 | 30,929 |
| Box: tenth holder; opened Choir holders | 5; none | 5; none |
| Box as milestones at 1.79M | 29 to 33 | 29.4 to 32.7 |
| Extra fights' stop | 30 to 59 | about 44 at +800% with no hand copies |

## Findings

1. **Minor, 3.4 *Finish* and 6.2 (pause review).** Both say `dc refresh <item>`. In `dc.ash`, an argument that `is_integer()` is a count, not an item. So `dc refresh 12404` renews up to 12,404 of the stalest stored rankings, one a second. That is about 3,575 items in rotation, close to an hour of lookups, and it still leaves the 16 products unranked. The plan names the Choir goods by number everywhere, so a worker or follow-up 8 could easily write it that way. The extra fights' copies would then never be placed. *Fix (both places):* "`dc refresh <item name>`, by name (for example `dc refresh Hellish harness`); a bare number is read as how many stale rankings to renew".
2. **Minor, follow-up 1 (#609).** It says "Buy the single Choir copies that the locket block or the wishes of follow-up 6 did not supply". Since round 7, 6.2 says one copy only joins a tie of 15 to 20 holders ordered by name, below the wiki's top ten, and that two copies are needed. #609 is refreshed from this text, so its worker would stop at one copy. *Fix:* "Buy what the locket block, the first locket repeats (6.2) or the wishes of follow-up 6 did not supply, up to two of each Choir product, except the Cenobite set, which that follow-up buys."
3. **Nit, follow-up 1.** "as in 6.2, as in 6.2." repeats itself. *Fix:* drop one.
4. **Nit, 6.2 (last sentence of the two-copy bullet) and 6.3 step 2.** "Sole first place is held (12 to 14 copies)". The food and drink leaders hold 12, and 13 for Sheolive bread (12-25, unchanged today). So sole first place is 13 or 14. Twelve copies would only tie. *Fix:* "13 or 14 copies".

## Not verified

- How the wiki shows ties. Its pages refuse automated fetches.
- The one-copy holders beyond the top ten ("row 18 to 23"). The API returns only ten.
- Holdings since 12-24, including whether the 12-06 Manhabbadon and 12-10 Sheolive bread are still held.
- Whether garbo or KoLmafia ever uses, autosells or mall-sells a sunglasses case or Choir equipment. Nothing in this repository does.
- I did not confirm that KoLmafia's `to_item("[12405]")` resolves a bracketed number. Names are the safe form.
